import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getEmailFolders from '@salesforce/apex/RI_EmailFolderService.getEmailFolders';
import getAvailableEmailTemplates from '@salesforce/apex/RI_EmailTemplateService.getAvailableEmailTemplates';
import getEmailTemplateAlert from '@salesforce/apex/RI_EmailTemplateService.getEmailTemplateAlert';
import getCurrentUserEmail from '@salesforce/apex/RI_ContactService.getCurrentUserEmail';
import getContactsForRecord from '@salesforce/apex/RI_ContactService.getContactsForRecord';
import getEmailTemplateContent from '@salesforce/apex/RI_EmailTemplateService.getEmailTemplateContent';
import sendEmail from '@salesforce/apex/RI_EmailService.sendEmail';
import removeFile from '@salesforce/apex/RI_FileService.removeFile';
import getRecentEmailsForRecord from '@salesforce/apex/RI_EmailHistoryService.getRecentEmailsForRecord';

export default class RiEmailCompact extends LightningElement {
    @api recordId;
    @track isModalOpen = false;
    @track isLoading = false;
    @track isEmailLoaded = false;
    @track recentEmails = [];
    @track fromAddress = '';
    @track selectedContactId = '';
    @track ccAddress = '';
    @track bccAddress = '';
    @track subject = '';
    @track emailBody = '';
    @track selectedFolderId = '';
    @track selectedTemplateId = '';
    @track emailTemplateAlert = '';
    @track isTemplateNone = true;
    @track uploadedFileNames = [];
    @track fromOptions = [];
    @track folderOptions = [];
    @track emailTemplateOptions = [];
    @track contacts = [];

    // Wire methods for reactive data
    @wire(getEmailFolders)
    wiredEmailFolders({ error, data }) {
        if (data) {
            this.folderOptions = data.map(folder => ({
                label: folder.name,
                value: folder.id
            }));
        } else if (error) {
            this.showToast('Error', 'Failed to load email folders', 'error');
        }
    }

        @wire(getCurrentUserEmail)
    wiredCurrentUserEmail({ error, data }) {
        if (data) {
            this.fromAddress = data;
            this.fromOptions = [{ label: data, value: data }];
        } else if (error) {
            this.showToast('Error', 'Failed to load user email', 'error');
        }
    }

    @wire(getContactsForRecord, { recordId: '$recordId' })
    wiredContacts({ error, data }) {
        if (data) {
            this.contacts = data.map(contact => ({
                label: contact.Name,
                value: contact.Id
            }));
        } else if (error) {
            this.showToast('Error', 'Failed to load contacts', 'error');
        }
    }

    @wire(getRecentEmailsForRecord, { recordId: '$recordId' })
    wiredRecentEmails({ error, data }) {
        if (data) {
            this.recentEmails = data.map(email => ({
                id: email.Id,
                subject: email.Subject || 'No Subject',
                truncatedBody: this.truncateText(email.TextBody || email.HtmlBody || '', 100),
                statusLabel: email.Status,
                formattedDate: this.formatDate(email.MessageDate),
                createdBy: email.CreatedBy?.Name || 'Unknown',
                link: `/${email.Id}`
            }));
            this.isEmailLoaded = true;
        } else if (error) {
            this.showToast('Error', 'Failed to load recent emails', 'error');
        }
    }

    // Event handlers
    openModal() {
        this.isModalOpen = true;
    }

    closeModal() {
        this.isModalOpen = false;
        this.clearForm();
    }

    handleFromChange(event) {
        this.fromAddress = event.detail.value;
    }

    handleContactChange(event) {
        this.selectedContactId = event.detail.value;
    }

    handleInputChange(event) {
        const field = event.target.dataset.id;
        const value = event.target.value;

        switch (field) {
            case         'ccAddress':
                this.ccAddress = value;
                break;
            case 'bccAddress':
                this.bccAddress = value;
                break;
            case 'subject':
                this.subject = value;
                break;
            case 'emailBody':
                this.emailBody = value;
                break;
        }
    }

    async handleFolderChange(event) {
        this.selectedFolderId = event.detail.value;
        this.selectedTemplateId = '';
        this.emailTemplateOptions = [];
        this.emailTemplateAlert = '';
        this.isTemplateNone = true;

        if (this.selectedFolderId        ) {
            await this.loadEmailTemplates();
        }
    }

    async handleTemplateChange(event) {
        this.selectedTemplateId = event.detail.value;
        this.isTemplateNone = !this.selectedTemplateId;

        if (this.selectedTemplateId) {
            await this.loadTemplateContent();
            await this.checkTemplateAlert();
        } else {
            this.emailBody = '';
            this.subject = '';
            this.emailTemplateAlert = '';
        }
    }

    handleFileUpload(event) {
        const uploadedFiles = event.detail.files;
        this.uploadedFileNames = uploadedFiles.map(file => ({
            id: file.documentId,
            name: file.name
        }));
    }

    handleRemoveFile(event) {
        const fileId = event.target.dataset.id;
        this.uploadedFileNames = this.uploadedFileNames.filter(file => file.id !== fileId);

        removeFile({ contentVersionIds: [fileId] })
            .catch(error => {
                this.showToast('Error', 'Failed to remove file', 'error');
            });
    }

    clearForm() {
        this.selectedContactId = '';
        this.ccAddress = '';
        this.bccAddress = '';
        this.subject = '';
        this.emailBody = '';
        this.selectedFolderId = '';
        this.selectedTemplateId = '';
        this.emailTemplateOptions = [];
        this.emailTemplateAlert = '';
        this.isTemplateNone = true;
        this.uploadedFileNames = [];
    }

    async _sendEmail() {
        if (!this.validateForm()) {
            return;
        }

        this.isLoading = true;

        try {
            const selectedContact = this.contacts.find(contact => contact.value === this.selectedContactId);
            const toAddress = selectedContact ? selectedContact.label : '';

            await sendEmail({
                toAddress: toAddress,
                fromAddress: this.fromAddress,
                bccAddress: this.bccAddress,
                ccAddress: this.ccAddress,
                subject: this.subject,
                body: this.emailBody,
                fileIds: this.uploadedFileNames.map(file => file.id),
                templateId: this.selectedTemplateId,
                whatId: this.recordId,
                contactId: this.selectedContactId
            });

            this.showToast('Success', 'Email sent successfully', 'success');
            this.closeModal();
        } catch (error) {
            this.showToast('Error', 'Failed to send email: ' + error.body.message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // Helper methods
    async loadEmailTemplates() {
                try {
            const templates = await getAvailableEmailTemplates({
                recordId: this.recordId,
                folderId: this.selectedFolderId
            })            ;

            this.emailTemplateOptions = templates.map(template => ({
                label: template.Name,
                value: template.Id
            }));
        } catch (error) {
            this.showToast('Error', 'Failed to load email templates', 'error');
        }
    }

    async loadTemplateContent() {
        try {
            const content = await getEmailTemplateContent({
                templateId: this.selectedTemplateId,
                recordId: this.recordId,
                contactId: this.selectedContactId
                        });

                        this.emailBody = content;

            // Update the preview
            const previewElement = this.template.querySelector('.email-body-preview');
            if (previewElement) {
                previewElement.innerHTML = content;
            }
        } catch (error) {
            this.showToast('Error', 'Failed to load template content', 'error');
        }
    }

    async checkTemplateAlert() {
        try {
            const alert = await getEmailTemplateAlert({
                recordId: this.recordId,
                templateId: this.selectedTemplateId
            });

            this.emailTemplateAlert = alert;
        } catch (error) {
            this.showToast('Error', 'Failed to check template compatibility', 'error');
        }
    }

    validateForm() {
        if (!this.selectedContactId) {
            this.showToast('Error', 'Please select a recipient', 'error');
            return false;
        }

        if (!this.subject.trim()) {
            this.showToast('Error', 'Please enter a subject', 'error');
            return false;
        }

        if (!this.emailBody.trim()) {
            this.showToast('Error', 'Please enter email body', 'error');
            return false;
        }

        return true;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }

    truncateText(text, maxLength) {
        if (!text) return '';
        return text.length > maxLength ? text.substring(0, maxLength) + '...' : text;
    }

    formatDate(date) {
        if (!date) return '';
                        return new Date(date).toLocaleDateString();
    }
}