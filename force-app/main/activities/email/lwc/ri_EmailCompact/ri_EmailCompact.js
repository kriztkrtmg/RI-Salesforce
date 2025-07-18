import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getRecord } from 'lightning/uiRecordApi';
import USER_NAME_FIELD from '@salesforce/schema/User.Name';
import getAllAvailableEmailTemplates from '@salesforce/apex/RI_EmailTemplateService.getAllAvailableEmailTemplates';
import checkTemplateMortgageFolder from '@salesforce/apex/RI_EmailTemplateService.checkTemplateMortgageFolder';
import getCurrentUserEmail from '@salesforce/apex/RI_ContactService.getCurrentUserEmail';
import getContactsForRecord from '@salesforce/apex/RI_ContactService.getContactsForRecord';
import getMortgageContacts from '@salesforce/apex/RI_ContactService.getMortgageContacts';
import getEmailTemplateContent from '@salesforce/apex/RI_EmailTemplateService.getEmailTemplateContent';
import sendEmail from '@salesforce/apex/RI_EmailService.sendEmail';
import removeFile from '@salesforce/apex/RI_FileService.removeFile';
import getRecentEmailsForRecord from '@salesforce/apex/RI_EmailHistoryService.getRecentEmailsForRecord';
import Renegade_Email_Template_Footer from "@salesforce/resourceUrl/Renegade_Email_Template_Footer";
import Renegade_Email_Template_Header from "@salesforce/resourceUrl/Renegade_Email_Template_Header";
import Id from '@salesforce/user/Id';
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
    @track selectedTemplateId = '';
    @track isTemplateNone = true;
    @track uploadedFileNames = [];
    @track fromOptions = [];
    @track emailTemplateOptions = [];
    @track contacts = [];
    @track showAiComposeButton = false; // Future AI compose feature
    @track isMortgageContactVisible = false;
    @track showCcBcc = false; // Toggle for CC/BCC fields
    @track templatesLoaded = false;
    @track currentUserName = '';
    @track policyContactName = '';

    // Wire methods for reactive data
    @wire(getCurrentUserEmail)
    wiredCurrentUserEmail({ error, data }) {
        if (data) {
            this.fromAddress = data;
            this.fromOptions = [
                { label: data, value: data },
                { label: 'donotreply@renegadeinsurance.com', value: 'donotreply@renegadeinsurance.com' },
                { label: 'plchanges@renegadeinsurance.com', value: 'plchanges@renegadeinsurance.com' }
            ];
        } else if (error) {
            this.showToast('Error', 'Failed to load user email', 'error');
        }
    }

    @wire(getContactsForRecord, { recordId: '$recordId' })
    wiredContacts({ error, data }) {
        if (data) {
            this.contacts = data.map(contact => ({
                label: `${contact.Name} - ${contact.Email}`,
                value: contact.Id
            }));

            // Auto-prefill if only one contact
            if (this.contacts.length === 1) {
                this.selectedContactId = this.contacts[0].value;
            }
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

    @wire(getRecord, { recordId: Id, fields: [USER_NAME_FIELD]})
    currentUserInfo({error, data}) {
        if (data) {
            this.currentUserName = data.fields.Name.value;
        } else if (error) {
            this.error = error ;
        }
    }

    @wire(getRecord, { recordId: '$recordId', fields: [
        'VRNA__Policy__c.VRNA__Account__r.VRNA__First_Name__c'
    ] })
    wiredPolicy({ error, data }) {
        if (data) {
            try{
                if(!!data.fields.VRNA__Account__r.value.fields.VRNA__First_Name__c.value){
                    this.policyContactName = data.fields.VRNA__Account__r.value.fields.VRNA__First_Name__c.value;
                }
            }
            catch(e) {
                console.error('@@error in get policyContact:', JSON.stringify(e.message));
            }
        } else if (error) {
            console.error('@@error in get policyContact:', JSON.stringify(error));
        }
    }

    // Event handlers
    openModal() {
        this.isModalOpen = true;
        this.loadAllAvailableTemplates();
        if (!this.selectedTemplateId) {
            this.loadDefaultBody();
        }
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

    toggleCcBcc() {
        this.showCcBcc = !this.showCcBcc;
    }
    handleInputChange(event) {
        const field = event.target.dataset.id;
        const value = event.target.value;

        switch (field) {
            case 'ccAddress':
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

    async handleTemplateChange(event) {
        this.selectedTemplateId = event.detail.value;
        this.isTemplateNone = !this.selectedTemplateId;

        if (this.selectedTemplateId) {
            await this.loadTemplateContent();
        } else {
            this.loadDefaultBody();
            this.subject = '';
            // Clear the preview
            const previewElement = this.template.querySelector('.email-body-preview');
            if (previewElement) {
                previewElement.innerHTML = '';
            }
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

    // Future AI compose functionality
    handleAiCompose() {
        // TODO: Implement AI compose functionality
        this.showToast('Info', 'AI compose feature coming soon!', 'info');
    }

    clearForm() {
        this.selectedContactId = '';
        this.ccAddress = '';
        this.bccAddress = '';
        this.subject = '';
        this.emailBody = '';
        this.selectedTemplateId = '';
        this.isTemplateNone = true;
        this.uploadedFileNames = [];
        this.loadDefaultBody();
    }

    async _sendEmail() {
        if (!this.validateForm()) {
            return;
        }

        this.isLoading = true;

        try {
            const selectedContact = this.contacts.find(contact => contact.value === this.selectedContactId);
            const toAddress = selectedContact ? selectedContact.label : '';

            const emailRequest = {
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
            };

            await sendEmail({ params: emailRequest });

            this.showToast('Success', 'Email sent successfully', 'success');
            this.closeModal();
        } catch (error) {
            this.showToast('Error', 'Failed to send email: ' + error.body.message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // Helper methods
    async loadAllAvailableTemplates() {
        this.templatesLoaded = false;
        try {
            const templates = await getAllAvailableEmailTemplates({ recordId: this.recordId });

            this.emailTemplateOptions = [
                { label: 'None', value: '' },
                ...templates.map(template => ({
                    label: template.Name,
                    value: template.Id,
                    subject: template.Subject,
                    body: template.Body
                }))
            ];
        } catch (error) {
            this.showToast('Error', 'Failed to load email templates', 'error');
            // this.emailTemplateOptions = [{ label: 'None', value: '' }];
        } finally {
            this.templatesLoaded = true;
        }
    }

    async loadTemplateContent() {
        try {
            const content = await getEmailTemplateContent({
                templateId: this.selectedTemplateId,
                recordId: this.recordId,
                contactId: this.selectedContactId
            });

            // Parse the JSON response to get both subject and body
            const templateContent = JSON.parse(content);
            this.emailBody = templateContent.body;
            this.subject = templateContent.subject;

            // Check if template is from mortgage folder and switch contacts if needed
            try {
                const isFromMortgageFolder = await checkTemplateMortgageFolder({ templateId: this.selectedTemplateId });
                if (isFromMortgageFolder) {
                    await this.switchToMortgageContacts();
                } else if (this.isMortgageContactVisible) {
                    await this.switchToRegularContacts();
                }
            } catch (error) {
                this.showToast('Error', 'Failed to load appropriate contact', 'error');
                // this.emailTemplateOptions = [{ label: 'None', value: '' }];
            }

            // Update the preview
            const previewElement = this.template.querySelector('.email-body-preview');
            if (previewElement) {
                previewElement.innerHTML = templateContent.body;
            }
        } catch (error) {
            this.showToast('Error', 'Failed to load template content', 'error');
            // this.emailTemplateOptions = [{ label: 'None', value: '' }];
        }
    }

    // Method to switch to mortgage contacts
    async switchToMortgageContacts() {
        try {
            const mortgageContacts = await getMortgageContacts();
            this.contacts = mortgageContacts.map(contact => ({
                label: `${contact.Name} - ${contact.Email}`,
                value: contact.Id
            }));

            // Auto-prefill if only one contact
            if (this.contacts.length === 1) {
                this.selectedContactId = this.contacts[0].value;
            }

            // Add renewals email to FROM options
            const RENEWALS_EMAIL = 'renewals@renegadeinsurance.com';
            if (!this.fromOptions.some(option => option.value === RENEWALS_EMAIL)) {
                this.fromOptions = [
                    ...this.fromOptions,
                    { label: RENEWALS_EMAIL, value: RENEWALS_EMAIL }
                ];
                this.fromAddress = RENEWALS_EMAIL;
            }

            this.isMortgageContactVisible = true;
        } catch (error) {
            this.showToast('Error', 'Failed to load mortgage contacts', 'error');
        }
    }

    // Switch back to regular contacts
    async switchToRegularContacts() {
        try {
            const regularContacts = await getContactsForRecord({ recordId: this.recordId });
            this.contacts = regularContacts.map(contact => ({
                label: `${contact.Name} - ${contact.Email}`,
                value: contact.Id
            }));

            // Auto-prefill if only one contact
            if (this.contacts.length === 1) {
                this.selectedContactId = this.contacts[0].value;
            }

            // Remove renewals email from FROM options
            const RENEWALS_EMAIL = 'renewals@renegadeinsurance.com';
            this.fromOptions = this.fromOptions.filter(option => option.value !== RENEWALS_EMAIL);

            // Reset to user's email if renewals was selected
            if (this.fromAddress === RENEWALS_EMAIL && this.fromOptions.length > 0) {
                this.fromAddress = this.fromOptions[0].value;
            }

            this.isMortgageContactVisible = false;
        } catch (error) {
            this.showToast('Error', 'Failed to load regular contacts', 'error');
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

    // Add template header/footer merge functionality
    loadDefaultBody() {
        this.emailBody = `
        <div style="text-align: left;">
            <img src="${Renegade_Email_Template_Header}" alt="Header" style="width: 100%; max-width: 600px;"/>
            ${this.buildSalutation()}
            <div style="text-align: left; padding-left: 20px; padding-right: 20px; min-height: 20px; max-height: 450px;">
            <i>Type your email content here...</i><p><p>
            </div>
            ${this.buildSignature()}
            <img src="${Renegade_Email_Template_Footer}" alt="Footer" style="width: 100%; max-width: 600px;"/>
        </div>`;
    }

    buildSalutation() {
        if (this.policyContactName) {
            return  '<div style="text-align: left; padding-left: 20px; padding-right: 20px; margin-bottom: 20px;">' +
                    `Dear ${this.policyContactName},` +
                    '</div>';
        }
        return '';
    }

    buildSignature() {
        if (this.currentUserName) {
            return  '<div style="text-align: left; padding-left: 20px; padding-right: 20px; margin-top: 20px; margin-bottom: 20px;">' +
                    'Regards,' +
                    `<p><strong>${this.currentUserName}</strong></p>` +
                    '</div>';
        }
        return '';
    }

    // Getter for accepted file formats
    get acceptedFormats() {
        return ['.pdf', '.png', '.jpg', '.jpeg', '.gif', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.txt'];
    }

    // Getter for To label
    get toLabel() {
        return this.isMortgageContactVisible ? "To - Mortgage Contacts" : "To:";
    }
}