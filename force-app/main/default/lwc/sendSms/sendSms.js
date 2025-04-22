import { LightningElement,track ,api, wire} from 'lwc';
import getSMSTemplates from '@salesforce/apex/RI_SMSController.getSMSTemplates';
import sendSMS from '@salesforce/apex/RI_SMSController.sendSMS';
import createEvent from '@salesforce/apex/RI_SMSController.createEvent';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getRecord } from 'lightning/uiRecordApi';
import ACCOUNT_PHONE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__r.Phone';

export default class SendSms extends LightningElement {
    @track isModalOpen = false;
    @api recordId;
    isLoading = false;
    isTemplateNone = true;
    isTemplateSelected = false;
    @track smsBodyPreview = '';
    @track selectedSMSTemplateId = '';
    @track smsTemplateOptions = [];
    @track selectedContactPhone = '';
    @track emailBody = '';
    @track characterCount = 0;

    @wire(getRecord, { recordId: '$recordId', fields: [ACCOUNT_PHONE_FIELD] })
    wiredPolicy({ error, data }) {
        if (data) {
            this.selectedContactPhone = data.fields?.VRNA__Account__r?.value?.fields?.Phone?.value || '';
        } else if (error) {
            console.error('Error fetching account phone:', error);
            this.showToast('Error', error.body?.message || 'Failed to fetch account phone', 'error');
        }
    }

    connectedCallback() {
        this.fetchSMSTemplates();
    }

    fetchSMSTemplates() {
        getSMSTemplates()
            .then(templates => {
                this.smsTemplateOptions = [
                    { label: 'None', value: '' },
                    ...templates.map(template => ({
                        label: template.Name__c,
                        value: template.Id,
                        body: template.Body__c,
                    }))
                ];
                this.resetForm();
            })
            .catch(error => {
                console.error('Error fetching SMS templates:', error);
                this.smsTemplateOptions = [{ label: 'None', value: '' }];
            });
    } 

    handleSMSTemplateChange(event) {
        this.selectedSMSTemplateId = event.target.value;
        if (this.selectedSMSTemplateId === '') {
            this.isTemplateNone = true;
            this.isTemplateSelected = false;
            this.smsBodyPreview = '';
            this.emailBody = '';
        } else {
            const selectedTemplate = this.smsTemplateOptions.find(
                option => option.value === this.selectedSMSTemplateId
            );
    
            if (selectedTemplate) {
                this.isTemplateNone = false;
                this.isTemplateSelected = true;
                this.smsBodyPreview = selectedTemplate.body;
                this.emailBody = '';
            } else {
                this.isTemplateNone = true;
                this.isTemplateSelected = false;
                this.smsBodyPreview = '';
                this.emailBody = '';
            }
        }
        this.updateCharacterCount();
        

        setTimeout(() => {
            this.renderEmailBodyPreview();
        }, 0);
    }

    handleInputChange(event) {
        this.emailBody = event.target.value;
        this.smsBodyPreview = this.emailBody;
        this.updateCharacterCount();
    }

    updateCharacterCount() {
        this.characterCount = this.smsBodyPreview.length;
    }

    resetForm() {
        this.selectedSMSTemplateId = '';
        this.smsBodyPreview = '';
        this.emailBody = '';
        this.isTemplateNone = true;
        this.isTemplateSelected = false;
        this.characterCount = 0;
        this.updateCharacterCount();
        this.renderEmailBodyPreview();
    }

    clearForm() {
        this.resetForm();
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
        });
        this.dispatchEvent(evt);
    }

    openModal() {
        this.isModalOpen = true;
        this.resetForm();
        this.fetchSMSTemplates();
    }

    closeModal() {
        this.isModalOpen = false;
        this.resetForm();
    }

    renderEmailBodyPreview() {
        const div = this.template.querySelector('.sms-body-preview');
        if (div) {
            div.textContent = this.smsBodyPreview;
        }
    }

    async _sendSMS() {
        if (!this.selectedContactPhone) {
            this.showToast('Error', 'Please select a contact with a phone number', 'error');
            return;
        }

        if (!this.smsBodyPreview) {
            this.showToast('Error', 'Please enter a message body', 'error');
            return;
        }

        this.isLoading = true;

        sendSMS({
            toNumber: this.selectedContactPhone,
            messageBody: this.smsBodyPreview,
            contactId: this.recordId
        })
        .then(result => {
            this._createEvent();
            this.showToast('Success', 'SMS sent successfully!', 'success');
            this.closeModal();
        })
        .catch(error => {
            console.error('Error sending SMS:', error);
            this.showToast('Error', error.body?.message || 'Failed to send SMS', 'error');
        }).finally(() => {
            this.isLoading = false;
        });
    }

    async _createEvent() {
        createEvent({
            whatId: this.recordId,
            messageBody: this.smsBodyPreview
        })
        .then(result => {
        })
        .catch(error => {
            console.error('Error creting evenet SMS:', error);
            this.showToast('Error', error.body?.message || 'Failed to send SMS', 'error');
        }).finally(() => {
            this.isLoading = false;
        });
    }
}