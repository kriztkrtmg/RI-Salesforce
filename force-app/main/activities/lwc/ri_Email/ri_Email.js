import { LightningElement, api, track, wire } from 'lwc';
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
import getRecentEmailsForRecord from '@salesforce/apex/RI_EmailController.getRecentEmailsForRecord';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import { convertToParagraphBasedHtml } from 'c/ri_SendEmailUtils';


export default class RiEmail extends LightningElement {
    @api recordId;
    @api objectApiName;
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
    @track recentEmails = [];
    @track isEmailLoaded = false;
    @track contactValidationError = '';
    @track submitError = '';
    @track _submitErrorTimer;

    // AI Composer variables
    @track isAIComposerOpen = false; // Flag to control AI popup modal
    @track showAIContent = false; // Flag to control template display
    @track aiContent = '';
    @track userRichTextContent = ''; // Track the actual rich text input
    @track isImproveMode = false; // Flag to control AI improve mode

    // Wire adaptor results for refreshing
    _wiredRecentEmails;

    @wire(getRecentEmailsForRecord, { recordId: '$recordId' })
    wiredRecentEmails(result) {
        this._wiredRecentEmails = result;
        const { error, data } = result;
        const statusMap = {
            0: 'New',
            1: 'Read',
            2: 'Replied',
            3: 'Sent',
            4: 'Forwarded',
            5: 'Draft'
        };
        if (data) {
            this.isEmailLoaded = data.length > 0;
            this.recentEmails = data.map(email => {
                let body = email.HtmlBody || email.TextBody || '';
                let plainBody = body.replace(/<[^>]+>/g, ' ');
                let truncatedBody = plainBody.length > 100 ? plainBody.slice(0, 100) + '...' : plainBody;
                let formattedDate = '';
                if (email.MessageDate) {
                    const d = new Date(email.MessageDate);
                    formattedDate = d.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' });
                }
                return {
                    id: email.Id,
                    subject: email.Subject,
                    from: email.FromAddress,
                    to: email.ToAddress,
                    date: email.MessageDate,
                    status: email.Status,
                    statusLabel: statusMap[email.Status] !== undefined ? statusMap[email.Status] : email.Status,
                    createdBy: email.CreatedBy ? email.CreatedBy.Name : '',
                    body: body,
                    truncatedBody: truncatedBody,
                    formattedDate: formattedDate,
                    link: '/' + email.Id
                };
            });
        } else if (error) {
            console.error('Error fetching recent emails:', error);
            this.recentEmails = [];
        }
    }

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
            })
            .catch(error => {
                console.error('Error fetching email folders:', error);
            });
    }

    handleFolderChange(event) {
        this.selectedFolderId = event.detail.value;
        const RENEWALS_EMAIL = 'renewals@renegadeinsurance.com';
        const selectedFolderLabel = this.folderOptions.find(opt => opt.value === this.selectedFolderId);

        if (selectedFolderLabel && selectedFolderLabel.label === 'Mortgage Email Template') {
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
            const wasRenewalsSelected = this.fromAddress === RENEWALS_EMAIL;
            this.fromOptions = this.fromOptions.filter(option => option.value !== RENEWALS_EMAIL);
            if (wasRenewalsSelected && this.fromOptions.length > 0) {
                this.fromAddress = this.fromOptions[0].value;
            }
        }

        this.fetchTemplates();
        this.emailTemplateAlert = '';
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

        this.fetchEmailFolders();
        this.emailBodyHtml = 'No preview available.';
        this.renderEmailBodyPreview();
        this.mergeTemplate();
    }

    fetchContacts() {
        getContactsForRecord({ recordId: this.recordId })
            .then(contacts => {
                this.contacts = contacts.map(contact => ({
                    label: `${contact.Name} - ${contact.Email}`,
                    value: contact.Id
                }));

                if (this.contacts.length === 0) {
                    this.contactValidationError = this.getContactValidationErrorMessage();
                } else {
                    this.contactValidationError = '';
                    if (this.contacts.length === 1) {
                        this.selectedContactId = this.contacts[0].value;
                    }
                }
            })
            .catch(error => {
                console.error('Error fetching contacts:', error);
                this.contactValidationError = this.getContactValidationErrorMessage();
            });
    }

    fetchMortgageContacts() {
        getMortgageContacts()
            .then(contacts => {
                this.contacts = contacts.map(contact => ({
                    label: `${contact.Name} - ${contact.Email}`,
                    value: contact.Id
                }));
                
                if (this.contacts.length === 0) {
                    this.contactValidationError = this.getContactValidationErrorMessage();
                } else {
                    this.contactValidationError = '';
                    if (this.contacts.length === 1) {
                        this.selectedContactId = this.contacts[0].value;
                    }
                }
            })
            .catch(error => {
                console.error('Error fetching contacts:', error);
                this.contactValidationError = this.getContactValidationErrorMessage();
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

    _sendEmail() {
        // Clear any existing error
        this.submitError = '';
        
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
            this.showToast('Error', this.submitError, 'error');
            // Ensure JIT visibility inside modal
            requestAnimationFrame(() => {
                const el = this.template.querySelector('.submission-error');
                if (el && typeof el.scrollIntoView === 'function') {
                    el.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
                }
            });
            // Auto-clear after ~7 seconds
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
                getRecordNotifyChange([{ recordId: this.recordId }]);
                this.dispatchEvent(new CustomEvent('closeparentmodal', { bubbles: true, composed: true }));
                this.refreshActivities();
                // Close modal only on success
                this.closeModal();
            })
            .then(() => {
                refreshApex(this._wiredRecentEmails);
            })
            .catch(error => {
                console.error('Error sending email:', error);
                const errorMessage = error.body?.message || 'An error occurred while sending the email.';
                this.submitError = errorMessage;
                this.showToast('Error', this.submitError, 'error');
                // Ensure JIT visibility inside modal
                requestAnimationFrame(() => {
                    const el = this.template.querySelector('.submission-error');
                    if (el && typeof el.scrollIntoView === 'function') {
                        el.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
                    }
                });
                // Auto-clear after ~7 seconds
                if (this._submitErrorTimer) {
                    clearTimeout(this._submitErrorTimer);
                }
                this._submitErrorTimer = setTimeout(() => {
                    this.submitError = '';
                    this._submitErrorTimer = null;
                }, 7000);
            })
            .finally(() => {
                this.isLoading = false;
                // Only close modal on success (handled in .then())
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
        this.contactValidationError = '';
        this.submitError = '';
        if (this._submitErrorTimer) {
            clearTimeout(this._submitErrorTimer);
            this._submitErrorTimer = null;
        }

        // Reset AI-related properties
        this.showAIContent = false;
        this.aiContent = '';
        this.userRichTextContent = '';
        this.isImproveMode = false;
    }

    showToast(title, message, variant) {
        // For error messages, use custom event to avoid duplicate with inline banner; bubble message only
        if (variant === 'error') {
            this.dispatchEvent(new CustomEvent('emailvalidationerror', {
                detail: { message },
                bubbles: true,
                composed: true
            }));
        } else {
            // Keep standard toast for success messages
            const evt = new ShowToastEvent({
                title: title,
                message: message,
                variant: variant,
            });
            this.dispatchEvent(evt);
        }
    }

    // Open modal
    // And then fetch contacts 
    // This is such that in recordpage if email is changed, then contact is fetched again
    openModal() {
        this.isModalOpen = true;
        this.fetchContacts();
    }

    // Close modal
    closeModal() {
        this.isModalOpen = false;
        this.isImproveMode = false;
        // Clear error when modal closes
        this.submitError = '';
        if (this._submitErrorTimer) {
            clearTimeout(this._submitErrorTimer);
            this._submitErrorTimer = null;
        }
    }

    renderEmailBodyPreview() {
        const div = this.template.querySelector('.email-body-preview');
        if (div) {
            div.innerHTML = this.emailBodyHtml;
        }
    }

    get hasRecentEmails() {
        return this.isEmailLoaded && this.recentEmails.length > 0;
    }

    get isSendDisabled() {
        // Disable when there are no valid contacts OR while the email is sending
        return this.isLoading || this.contacts.length === 0 || this.contactValidationError !== '';
    }

    getContactValidationErrorMessage() {
        return this.objectApiName === 'Partner__c' 
            ? 'Please enter email in partner details to send email.'
            : 'Please enter email in contact to send email.';
    }

    refreshActivities() {
        // Send message to refresh activities timeline
        window.postMessage({
            source: 'ri_email',
            action: 'refreshActivities',
            recordId: this.recordId,
            timestamp: Date.now()
        }, '*');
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

    handleAIComposerClose() {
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