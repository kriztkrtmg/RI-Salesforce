import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import USER_ID from '@salesforce/user/Id';
import createTemplate from '@salesforce/apex/RI_DocuSealTemplateController.createTemplate';
import fetchPDF from '@salesforce/apex/RI_DocuSealSubmissionController.fetchPDF';
import generateEmailPreview from '@salesforce/apex/RI_ProposalEmailHelper.generateEmailPreview';
import generatePagePreview from '@salesforce/apex/RI_ProposalVisualForcePageHelper.generatePagePreview';
import getContactsForRecord from '@salesforce/apex/RI_EmailController.getContactsForRecord';
import getSelectedDocIds from '@salesforce/apex/RI_QuickProposal.getSelectedDocIds';
import sendEmailWithFiles from '@salesforce/apex/RI_EmailController.sendEmailWithFiles';

/**
 * @description Quick Create inline email send step.
 *              Renders the form + email preview without modal chrome.
 *              The parent (ri_quickCreateProposal) owns the header and footer buttons.
 *
 * Events fired:
 *   sendsuccess: { detail: { toEmail: string } }
 *   loadingchange: { detail: { isLoading: boolean } }
 */
export default class Ri_quickProposalEmailSendModal extends LightningElement {
    // ============================================================
    // API Properties
    // ============================================================

    @api policyId;
    @api policyName;
    @api contactName;
    @api accountId;
    @api isProposalWon = false;
    @api replyToEmailAddress = '';

    _policiesAndProposals = null;
    _flowPending = false; // true when policiesAndProposals arrived before wire resolved

    @api
    get policiesAndProposals() {
        return this._policiesAndProposals;
    }
    set policiesAndProposals(value) {
        this._policiesAndProposals = value;
        if (value && Object.keys(value).length > 0) {
            this.resetState();
            if (this.selectedContactId) {
                // Wire already resolved — start immediately
                this.initializeFlow();
            } else {
                // Wire hasn't resolved yet — wiredContacts will kick it off
                this._flowPending = true;
            }
        }
    }

    _selectedProposals = [];

    @api
    get selectedProposals() {
        return this._selectedProposals;
    }
    set selectedProposals(value) {
        this._selectedProposals = value || [];
    }

    _selectedSlides = [];

    @api
    get selectedSlides() {
        return this._selectedSlides;
    }
    set selectedSlides(value) {
        this._selectedSlides = value || [];
    }

    // ============================================================
    // Tracked Properties
    // ============================================================

    @track isLoading = false;
    @track isDisabledSend = true;

    @track contacts = [];
    @track selectedContactId = '';
    @track subject = '';
    @track emailBodyHtml = '';
    @track emailBodyPlain = '';
    @track introductoryComment = '';
    @track recommendationText = '';

    // Non-tracked internal state
    toEmailAddress = '';
    selectedContactName = '';
    additionalParams = [];
    docIds = [];
    templateResponse = '';
    proposalHtmlContent = '';
    pdfBase64 = '';
    pdfFileName = '';
    base64Files = [];

    // ============================================================
    // Wire
    // ============================================================

    @wire(getContactsForRecord, { recordId: '$policyId' })
    wiredContacts({ data, error }) {
        if (data && data.length > 0) {
            this.contacts = data.map((contact, index) => ({
                label: `${contact.Name} - ${contact.Email}`,
                value: contact.Id,
                email: contact.Email,
                name: contact.Name,
                selected: index === 0
            }));
            this.selectedContactId = this.contacts[0].value;
            this.toEmailAddress = this.contacts[0].email;
            this.selectedContactName = this.contacts[0].name;

            // policiesAndProposals arrived first but bailed waiting for contactId — retry now
            if (this._flowPending) {
                this._flowPending = false;
                this.initializeFlow();
            }
        } else if (error) {
            console.error('Error fetching contacts:', error);
            this.contacts = [];
            this.selectedContactId = '';
            this._flowPending = false;
        }
    }

    // ============================================================
    // Core Flow
    // ============================================================

    resetState() {
        this.emailBodyHtml = '';
        this.emailBodyPlain = '';
        this.subject = '';
        this.introductoryComment = '';
        this.recommendationText = '';
        this.additionalParams = [];
        this.docIds = [];
        this.templateResponse = '';
        this.proposalHtmlContent = '';
        this.pdfBase64 = '';
        this.pdfFileName = '';
        this.base64Files = [];
        this.isDisabledSend = true;
    }

    async initializeFlow() {
        this._setLoading(true);
        try {
            await this.fetchDocIds();
            await Promise.all([this.generateEmail(), this.generatePDF()]);
        } catch (error) {
            console.error('Error initializing email/send flow:', error);
        } finally {
            this._setLoading(false);
        }
    }

    // ============================================================
    // Doc IDs
    // ============================================================

    async fetchDocIds() {
        try {
            if (this._selectedProposals.length > 0) {
                this.docIds = await getSelectedDocIds({ quoteDetails: this._selectedProposals });
            }
        } catch (error) {
            console.warn('No Doc IDs found, continuing without:', error);
            this.docIds = [];
        }
    }

    // ============================================================
    // Email Preview
    // ============================================================

    async generateEmail() {
        try {
            const result = await generateEmailPreview({
                selectedProposals: this._selectedProposals,
                additionalParams: this.additionalParams,
                policiesAndProposals: this._policiesAndProposals,
                contactId: this.selectedContactId,
                docIds: this.docIds
            });

            if (result) {
                this.isDisabledSend = false;
                this.emailBodyHtml = result.body;
                this.emailBodyPlain = result.plainBody;
                this.subject = result.subject;
                this.renderEmailBodyPreview();
            }
        } catch (error) {
            this.isDisabledSend = true;
            this.showToast('Error', 'No contact found for the selected account.', 'error');
            console.error('Error generating email preview:', error);
        }
    }

    renderEmailBodyPreview() {
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            const div = this.template.querySelector('.email-preview');
            if (div) {
                div.innerHTML = this.emailBodyHtml;
            }
        }, 0);
    }

    // ============================================================
    // PDF Generation
    // ============================================================

    async generatePDF() {
        try {
            const htmlResult = await generatePagePreview({
                policiesAndProposals: this._policiesAndProposals,
                additionalParams: this.additionalParams,
                contactId: this.selectedContactId,
                docIds: this.docIds,
                selectedPageSections: this._selectedSlides
            });

            if (!htmlResult) {
                throw new Error('Failed to generate preview content.');
            }
            this.proposalHtmlContent = htmlResult;

            const templateResult = await createTemplate({
                templateName: this.selectedContactName || this.policyName || 'Proposal',
                htmlContent: this.proposalHtmlContent,
                folderName: 'Renegade Proposals',
                additionalConfig: {
                    html_footer: `<html><body>
                        <p>
                          <span class="pageNumber"
                                style="margin-left: 15px;
                                       margin-bottom: 200px;
                                       background-color: #fff;
                                       font-size: 14px;">
                          </span>
                        </p>
                      </body></html>`
                }
            });

            if (templateResult) {
                const parsedResult = JSON.parse(templateResult);
                if (parsedResult.documents && parsedResult.documents.length > 0) {
                    this.templateResponse = parsedResult.documents[0].url;
                    this.pdfFileName = parsedResult.documents[0].filename;
                    this.showToast('Info', 'The proposal PDF will download shortly...', 'info');
                    window.open(this.templateResponse, '_blank');
                }
            }
        } catch (error) {
            console.error('Error generating PDF:', error);
            this.showToast('Error', error.body?.message || error.message || 'An error occurred.', 'error');
        }
    }

    async attachPDF() {
        try {
            if (this.templateResponse) {
                this.pdfBase64 = await fetchPDF({ url: this.templateResponse });
            }
        } catch (error) {
            console.error('Error fetching PDF:', error);
        }
    }

    // ============================================================
    // Event Handlers
    // ============================================================

    handleFieldChange(event) {
        const field = event.target.name;
        const value = event.target.value;

        if (field === 'selectedContactId') {
            const contact = this.contacts.find((c) => c.value === value);
            this.selectedContactId = value;
            this.toEmailAddress = contact?.email || '';
            this.selectedContactName = contact?.name || '';
            this.regenerateEmail();
        } else if (field === 'subject') {
            this.subject = value;
        } else if (field === 'introductoryComment') {
            this.introductoryComment = value.replace(/^<p>|<\/p>$/g, '');
            this.additionalParams = [
                { introductoryComment: this.introductoryComment },
                { recommendationText: this.recommendationText }
            ];
            this.regenerateEmail();
        } else if (field === 'recommendationText') {
            this.recommendationText = value.replace(/^<p>|<\/p>$/g, '');
            this.additionalParams = [
                { introductoryComment: this.introductoryComment },
                { recommendationText: this.recommendationText }
            ];
            this.regenerateEmail();
        }
    }

    async regenerateEmail() {
        this._setLoading(true);
        try {
            await this.generateEmail();
        } finally {
            this._setLoading(false);
        }
    }

    // ============================================================
    // Public Methods
    // ============================================================

    /**
     * Called by the parent "Send Proposal" footer button.
     */
    @api
    async send() {
        if (this.isProposalWon) {
            this.showToast('Failed to send email', 'The selected policy already has one proposal won.', 'error');
            return;
        }

        this._setLoading(true, 'Sending proposal...');
        try {
            if (!this.templateResponse) {
                await this.generatePDF();
            }

            await this.attachPDF();

            if (this.pdfBase64) {
                this.base64Files = [{ fileName: this.pdfFileName, base64String: this.pdfBase64 }];
            }

            await sendEmailWithFiles({
                request: {
                    toAddress: null,
                    fromAddress: 'donotreply@renegadeinsurance.com',
                    bccAddress: null,
                    ccAddress: null,
                    subject: this.subject,
                    body: this.emailBodyHtml,
                    templateId: null,
                    whatId: this.policyId,
                    contactId: this.selectedContactId,
                    replyTo: this.replyToEmailAddress,
                    base64Files: this.base64Files
                }
            });

            this.showToast('Success', 'Proposal sent successfully!', 'success');

            const logs = this._selectedProposals.map((proposal) => ({
                action: 'Proposal Sent',
                description: 'Proposal sent to the customer: ' + JSON.stringify(proposal),
                sObjectType: 'VRNA__Policy__c',
                status: 'Success',
                recordId: this.policyId,
                numberOfRecords: 1,
                ownerId: USER_ID,
                user: USER_ID,
                account: this.accountId,
                contact: this.selectedContactId,
                policy: this.policyId,
                proposedCarrier: proposal.Id
            }));

            this.refs.logger?.log({ tasks: logs });

            this.dispatchEvent(new CustomEvent('sendsuccess', { detail: { toEmail: this.toEmailAddress, contactName: this.selectedContactName } }));
        } catch (error) {
            console.error('Error sending email:', error);
            this.showToast('Error', error.body?.message || error.message || 'Error sending proposal.', 'error');
        } finally {
            this._setLoading(false);
        }
    }

    // ============================================================
    // Helpers
    // ============================================================

    _setLoading(value, message) {
        this.isLoading = value;
        this.dispatchEvent(new CustomEvent('loadingchange', { detail: { isLoading: value, message } }));
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
