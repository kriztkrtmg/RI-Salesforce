import { LightningElement, api, wire, track } from 'lwc';
import getEmailTemplates from '@salesforce/apex/RI_EmailController.getEmailTemplates';
import getEmailFolders from '@salesforce/apex/RI_EmailController.getEmailFolders';
import sendEmail from '@salesforce/apex/RI_EmailController.sendEmail';
import getCurrentUserEmail from '@salesforce/apex/RI_EmailController.getCurrentUserEmail';
import getContactsForRecord from '@salesforce/apex/RI_EmailController.getContactsForRecord';
import getMortgageContacts from '@salesforce/apex/RI_EmailController.getMortgageContacts';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getEmailTemplateContent from '@salesforce/apex/RI_EmailController.getEmailTemplateContent';
import removeFile from '@salesforce/apex/RI_EmailController.removeFile';
import getEmailTemplateAlert from '@salesforce/apex/RI_EmailController.getEmailTemplateAlert';
import Renegade_Email_Template_Footer from "@salesforce/resourceUrl/Renegade_Email_Template_Footer"; // Static resource
import Renegade_Email_Template_Header from "@salesforce/resourceUrl/Renegade_Email_Template_Header"; // Static resource
import { convertToParagraphBasedHtml } from 'c/ri_SendEmailUtils';

export default class EmailSender extends LightningElement {
    @api recordId;
    @api embeddedMode; // When true, show form directly without modal wrapper
    @api defaultFolderName; // When set, auto-selects the matching folder on load
    @track toAddress = '';
    fromAddress = '';
    bccAddress = '';
    ccAddress = '';
    subject = '';
    emailBody = '';
    selectedTemplateId = '';
    fileIds = [];
    fromOptions = [];
    emailTemplateOptions = [];
    contacts = [];
    selectedContactId = '';
    isTemplateNone = true;
    @track emailBodyHtml = 'No preview available.';
    @track uploadedFileNames = [];
    isLoading = false;
    @track selectedFolderId = '';
    @track folderOptions = [];
    @track isModalOpen = false;
    emailTemplateAlert = '';
    @track isMortgageContactVisible = false;
    @track selectedFolderLabel;
    @track submitError = ''; // For inline validation error display

    // AI Composer variables
    @track isAIComposerOpen = false; // Flag to control AI popup modal
    @track showAIContent = false; // Flag to control template display
    @track aiContent = '';
    @track userRichTextContent = ''; // Track the actual rich text input
    @track isImproveMode = false; // Flag to control AI improve mode

    fetchTemplates() {
        getEmailTemplates({ recordId: this.recordId, folderId: this.selectedFolderId })
            .then(templates => {
                this.emailTemplateOptions = [
                    { label: 'None', value: '' },
                    ...templates.map(template => ({
                        label: template.Name,
                        value: template.Id,
                        subject: template.Subject,
                        body: template.Body
                    }))
                ];
                this.selectedTemplateId = '';
                this.isTemplateNone = true;
                this.subject = '';
                this.emailBodyHtml = 'No preview available.';
                this.renderEmailBodyPreview();
            })
            .catch(error => {
                console.error('Error fetching email templates:', error);
                this.emailTemplateOptions = [{ label: 'None', value: '' }];
            });
    }

    mergeTemplate() {
        let templateContent = '';

        if (this.showAIContent) {
            templateContent = `
            <div style="text-align: left;">
                <div style="text-align: center;">
                    <img src="${Renegade_Email_Template_Header}" alt="Header" style="width: 100%; max-width: 600px;"/>
                </div>
                <br>
                <div style="text-align: left; margin: 20px; padding: 20px;">
                    <p style="text-align: left; margin: 0; padding: 0;">${this.aiContent}</p>
                </div>
                <br><br><br>
                <div style="text-align: center;">
                    <img src="${Renegade_Email_Template_Footer}" alt="Footer" style="width: 100%; max-width: 600px;"/>
                </div>
            </div>`;
        } else {
            templateContent = `
            <div style="text-align: left;">
                <div style="text-align: center;">
                    <img src="${Renegade_Email_Template_Header}" alt="Header" style="width: 100%; max-width: 600px;"/>
                </div>
                <br>
                <div style="text-align: left; margin: 20px; padding: 20px;">
                    <p style="text-align: left; margin: 0; padding: 0;">Your email content here...</p>
                </div>
                <br><br><br>
                <div style="text-align: center;">
                    <img src="${Renegade_Email_Template_Footer}" alt="Footer" style="width: 100%; max-width: 600px;"/>
                </div>
            </div>`;
        }

        this.emailBody = convertToParagraphBasedHtml(templateContent);
    }

    fetchEmailFolders() {
        getEmailFolders()
            .then(folderDtos => {
                this.folderOptions = folderDtos.map(folderDto => ({
                    label: folderDto.name,
                    value: folderDto.id
                }));
                this.selectedTemplateId = '';
                this.isTemplateNone = true;
                this.subject = '';
                this.emailBodyHtml = 'No preview available.';
                this.renderEmailBodyPreview();
                this.emailTemplateOptions = [{ label: 'None', value: '' }];
                this.emailTemplateAlert = '';

                // Auto-select folder if defaultFolderName is provided
                if (this.defaultFolderName) {
                    const matchingFolder = this.folderOptions.find(
                        opt => opt.label === this.defaultFolderName
                    );
                    if (matchingFolder) {
                        this.selectedFolderId = matchingFolder.value;
                        this.applyFolderSelection(matchingFolder.label);
                    }
                }
            })
            .catch(error => {
                console.error('Error fetching email folders:', error);
            });
    }

    handleFolderChange(event) {
        this.selectedFolderId = event.detail.value;
        const selectedFolder = this.folderOptions.find(opt => opt.value === this.selectedFolderId);
        this.applyFolderSelection(selectedFolder?.label);
    }

    /**
     * Shared folder selection logic used by both handleFolderChange and auto-select.
     * @param {String} folderLabel - The label of the selected folder
     */
    applyFolderSelection(folderLabel) {
        const RENEWALS_EMAIL = 'renewals@renegadeinsurance.com';

        if (folderLabel === 'Mortgage Email Template') {
            this.isMortgageContactVisible = true;
            this.fetchMortgageContacts();

            // Add the renewals email to the FROM options
            if (!this.fromOptions.some(option => option.value === RENEWALS_EMAIL)) {
                this.fromOptions = [
                    ...this.fromOptions,
                    { label: RENEWALS_EMAIL, value: RENEWALS_EMAIL }
                ];
                this.fromAddress = RENEWALS_EMAIL;
            }
        } else {
            this.isMortgageContactVisible = false;
            this.fetchContacts();

            // Optionally remove renewals email if not Mortgage folder
            this.fromOptions = this.fromOptions.filter(option => option.value !== RENEWALS_EMAIL);
        }

        this.fetchTemplates();
        this.emailTemplateAlert = '';
    }

    get showStandaloneButton() {
        return !this.embeddedMode;
    }

    get showForm() {
        return this.isModalOpen || this.embeddedMode;
    }

    get modalSectionClass() {
        return this.embeddedMode 
            ? 'embedded-mode' 
            : 'slds-modal slds-fade-in-open';
    }

    get modalContainerClass() {
        return this.embeddedMode 
            ? 'embedded-container' 
            : 'slds-modal__container';
    }

    get modalHeaderClass() {
        return this.embeddedMode 
            ? 'hidden' 
            : 'slds-modal__header';
    }

    get formContentClass() {
        return this.embeddedMode 
            ? 'slds-p-around_medium' 
            : 'slds-modal__content slds-p-around_medium';
    }

    get footerClass() {
        return this.embeddedMode 
            ? 'slds-m-top_medium slds-text-align_right' 
            : 'slds-modal__footer';
    }

    get backdropClass() {
        return this.embeddedMode 
            ? 'hidden' 
            : 'slds-backdrop slds-backdrop_open';
    }

    connectedCallback() {
        getCurrentUserEmail()
            .then(email => {
                this.fromOptions = [
                    { label: email, value: email },
                    { label: 'donotreply@renegadeinsurance.com', value: 'donotreply@renegadeinsurance.com' },
                    { label: 'plchanges@renegadeinsurance.com', value: 'plchanges@renegadeinsurance.com' },
                    { label: 'cancellations@renegadeinsurance.com', value: 'cancellations@renegadeinsurance.com' }
                ];
                this.fromAddress = email;
            })
            .catch(error => {
                console.error('Error fetching current user email:', error);
            });

        this.fetchContacts();
        this.fetchEmailFolders();
        this.emailBodyHtml = 'No preview available.';
        this.mergeTemplate();
    }

    renderedCallback() {
        this.renderEmailBodyPreview();
    }

    fetchContacts() {
        getContactsForRecord({ recordId: this.recordId })
            .then(contacts => {
                this.contacts = contacts.map(contact => ({
                    label: `${contact.Name} - ${contact.Email}`,
                    value: contact.Id
                }));

                if (this.contacts.length === 1) {
                    this.selectedContactId = this.contacts[0].value;
                }
            })
            .catch(error => {
                console.error('Error fetching contacts:', error);
            });
    }

    fetchMortgageContacts() {
        getMortgageContacts()
            .then(contacts => {
                this.contacts = contacts.map(contact => ({
                    label: `${contact.Name} - ${contact.Email}`,
                    value: contact.Id
                }));
                if (this.contacts.length === 1) {
                    this.selectedContactId = this.contacts[0].value;
                }
            })
            .catch(error => {
                console.error('Error fetching contacts:', error);
            });
    }

    handleInputChange(event) {
        const field = event.target.dataset.id;
        this[field] = event.target.value;

        // Track the actual rich text input
        if (field === 'emailBody') {
            this.userRichTextContent = event.target.value;
        }
    }

    handleTemplateChange(event) {
        this.selectedTemplateId = event.target.value;

        if (this.selectedTemplateId === '') {
            this.isTemplateNone = true;
            this.subject = '';
            this.emailBodyHtml = 'No preview available.';
            this.renderEmailBodyPreview();
            this.emailTemplateAlert = '';
        } else {
            this.isTemplateNone = false;
            getEmailTemplateAlert({ recordId: this.recordId, templateId: this.selectedTemplateId })
                .then(alertMessage => {
                    this.emailTemplateAlert = alertMessage;
                    if (!alertMessage || alertMessage.trim() === '') {
                        getEmailTemplateContent({
                            templateId: this.selectedTemplateId,
                            recordId: this.recordId,
                            contactId: this.selectedContactId
                        })
                            .then(markupContent => {
                                this.emailBodyHtml = markupContent;
                                this.renderEmailBodyPreview();
                            })
                            .catch(error => {
                                console.error('Error fetching template content:', error);
                            });
                    } else {
                        this.selectedTemplateId = '';
                        this.emailBodyHtml = 'No preview available.';
                        this.renderEmailBodyPreview();
                        this.isTemplateNone = true;

                    }
                })
                .catch(error => {
                    console.error('Error fetching template alert:', error);
                    getEmailTemplateContent({
                        templateId: this.selectedTemplateId,
                        recordId: this.recordId,
                        contactId: this.selectedContactId
                    })
                        .then(markupContent => {
                            this.emailBodyHtml = markupContent;
                            this.renderEmailBodyPreview();
                        })
                        .catch(error => {
                            console.error('Error fetching template content:', error);
                        });
                });
        }
    }


    handleFromChange(event) {
        this.fromAddress = event.target.value;
    }

    handleContactChange(event) {
        this.selectedContactId = event.target.value;
    }

    handleFileUpload(event) {
        const uploadedFiles = event.detail.files;

        uploadedFiles.forEach(file => {
            this.uploadedFileNames = [...this.uploadedFileNames, { name: file.name, id: file.contentVersionId }];
        });

        this.fileIds = this.uploadedFileNames.map(file => file.id);
    }

    handleRemoveFile(event) {
        const fileIdToRemove = event.target.dataset.id;

        this.uploadedFileNames = this.uploadedFileNames.filter(file => file.id !== fileIdToRemove);

        removeFile({ fileIds: [fileIdToRemove] })
            .then(() => {
                this.showToast('Success', 'File removed successfully.', 'success');
            })
            .catch(error => {
                console.error('Error removing file:', error);
                this.showToast('Error', 'File removal failed.', 'error');
            });
    }

    get isSendDisabled() {
        // Disable while the email is sending
        return this.isLoading;
    }

    _sendEmail() {
        // Clear any existing error
        this.submitError = '';
        
        console.log('emailBody', this.emailBody);
        let errorMessage = '';
        
        if (!this.selectedTemplateId && (!this.subject || !this.emailBody)) {
            errorMessage = 'Either template or both subject and body are required.';
        } else if (!this.selectedContactId) {
            errorMessage = 'Recipient is required.';
        } else if (!this.fromAddress) {
            errorMessage = 'Sender is required.';
        }
        
        if (errorMessage) {
            this.submitError = errorMessage;
            // Scroll to error message to ensure visibility
            requestAnimationFrame(() => {
                const el = this.template.querySelector('.submission-error');
                if (el && typeof el.scrollIntoView === 'function') {
                    el.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
                }
            });
            // Auto-clear after 7 seconds
            if (this._submitErrorTimer) {
                clearTimeout(this._submitErrorTimer);
            }
            this._submitErrorTimer = setTimeout(() => {
                this.submitError = '';
                this._submitErrorTimer = null;
            }, 7000);
            return;
        }

        this.isLoading = true;
        sendEmail({
            toAddress: this.toAddress,
            fromAddress: this.fromAddress,
            bccAddress: this.bccAddress,
            ccAddress: this.ccAddress,
            subject: this.subject,
            body: this.emailBody,
            fileIds: this.fileIds,
            templateId: this.selectedTemplateId,
            whatId: this.recordId,
            contactId: this.selectedContactId
        })
            .then(() => {
                this.showToast('Success', 'Email sent successfully!', 'success');
                this.clearForm();
                
                // Post message to refresh activity timeline
                window.postMessage({
                    source: 'ri_email',
                    action: 'refreshActivities',
                    recordId: this.recordId
                }, window.location.origin);
                
                // If embedded mode, close parent modal
                if (this.embeddedMode) {
                    this.dispatchEvent(new CustomEvent('closeparentmodal', { bubbles: true, composed: true }));
                }
            })
            .catch(error => {
                console.error('Error sending email:', error);
                this.showToast('Error', error.body.message, 'error');
            })
            .finally(() => {
                this.isLoading = false;
                if (!this.embeddedMode) {
                    this.closeModal();
                }
            });
    }

    clearForm() {
        this.toAddress = '';
        this.bccAddress = '';
        this.ccAddress = '';
        this.subject = '';
        this.emailBody = ''; // Clear email body after sending
        this.mergeTemplate();
        this.selectedTemplateId = '';
        this.emailTemplateOptions = [{ label: 'None', value: '' }];
        this.emailBodyHtml = 'No preview available.';
        this.fileIds = [];
        this.uploadedFileNames = [];
        this.isTemplateNone = true;
        this.renderEmailBodyPreview();
        this.selectedFolderId = '';
        this.emailTemplateAlert = '';
        this.submitError = ''; // Clear validation errors

        // Reset AI-related properties
        this.showAIContent = false;
        this.aiContent = '';
        this.userRichTextContent = '';
        this.isImproveMode = false;
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
        });
        this.dispatchEvent(evt);
    }

    // Open modal
    openModal() {
        this.isModalOpen = true;
    }

    // Close modal
    closeModal() {
        this.isModalOpen = false;
        this.isImproveMode = false;
    }

    renderEmailBodyPreview() {
        const div = this.template.querySelector('.email-body-preview');
        if (div) {
            div.innerHTML = this.emailBodyHtml;
        }
    }

    // AI Email Composer Methods
    handleAIComposer() {
        this.isImproveMode = false;
        this.isAIComposerOpen = true;
    }

    handleAIImprove() {
        this.isImproveMode = true;
        this.isAIComposerOpen = true;
    }

    handleAIComposerClose(event) {
        this.isAIComposerOpen = false;
        this.isImproveMode = false;
    }

    handleAIGenerate(event) {
        const { aiContent, subject } = event.detail;
        this.aiContent = aiContent;
        this.subject = subject;
        this.showAIContent = true;
        this.userRichTextContent = aiContent; // Set the rich text content to AI content
        this.mergeTemplate();
        this.isAIComposerOpen = false;
        this.isImproveMode = false;
    }

    // Extract user content from email body (removes header and footer)
    get userEmailContent() {
        if (this.userRichTextContent) {
            return this.stripHtmlTags(this.userRichTextContent);
        }

        // Fallback: if no content found, return empty
        return '';
    }

    // Check if there's email content to determine which AI button to show
    get hasEmailContent() {
        return this.userEmailContent && this.userEmailContent.trim().length > 0;
    }

    // Helper method to strip HTML tags
    stripHtmlTags(htmlContent) {
        if (!htmlContent) return '';
        return htmlContent.replace(/<[^>]+>/g, '').trim();
    }
}