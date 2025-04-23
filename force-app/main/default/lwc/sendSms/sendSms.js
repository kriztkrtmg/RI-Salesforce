import { LightningElement,track ,api, wire} from 'lwc';
import getSMSTemplates from '@salesforce/apex/RI_SMSController.getSMSTemplates';
import sendTwilioSMS from '@salesforce/apex/RI_SMSController.sendTwilioSMS';
import createTwilioEvent from '@salesforce/apex/RI_SMSController.createTwilioEvent';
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
    @track selectedCategory = 'All';
    @track categoryOptions = [];
    @track allTemplates = [];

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
                this.allTemplates = templates;
                const categories = new Set(templates.map(template => template.Category__c));
                this.categoryOptions = [
                    { label: 'All', value: 'All' },
                    ...Array.from(categories).map(category => ({
                        label: category,
                        value: category
                    }))
                ];
                
                this.updateTemplateOptions();
            })
            .catch(error => {
                console.error('Error fetching SMS templates:', error);
                this.smsTemplateOptions = [{ label: 'None', value: '' }];
                this.categoryOptions = [{ label: 'All', value: 'All' }];
            });
    }

    updateTemplateOptions() {
        const filteredTemplates = this.selectedCategory === 'All' 
            ? this.allTemplates 
            : this.allTemplates.filter(template => template.Category__c === this.selectedCategory);

        this.smsTemplateOptions = [
            { label: 'None', value: '' },
            ...filteredTemplates.map(template => ({
                label: template.Name__c,
                value: template.Id,
                body: template.Body__c,
            }))
        ];
    }

    handleSMSCategoryChange(event) {
        this.selectedCategory = event.target.value;
        this.updateTemplateOptions();
        this.selectedSMSTemplateId = '';
        this.isTemplateNone = true;
        this.isTemplateSelected = false;
        this.smsBodyPreview = '';
    }

    handleSMSTemplateChange(event) {
        this.selectedSMSTemplateId = event.target.value;
        if (this.selectedSMSTemplateId === '') {
            this.isTemplateNone = true;
            this.isTemplateSelected = false;
            this.smsBodyPreview = '';
        } else {
            const selectedTemplate = this.smsTemplateOptions.find(
                option => option.value === this.selectedSMSTemplateId
            );
    
            if (selectedTemplate) {
                this.isTemplateNone = false;
                this.isTemplateSelected = true;
                this.smsBodyPreview = selectedTemplate.body;
            } else {
                this.isTemplateNone = true;
                this.isTemplateSelected = false;
                this.smsBodyPreview = '';
            }
        }
    }

    renderedCallback() {
        if (this.smsBodyPreview) {
            this.renderEmailBodyPreview();
        }
    }

    resetForm() {
        this.selectedSMSTemplateId = '';
        this.smsBodyPreview = '';
        this.isTemplateNone = true;
        this.isTemplateSelected = false;
        this.selectedCategory = 'All';
        this.updateTemplateOptions();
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

    async sendTwiloSMS() {
        if (!this.selectedContactPhone) {
            this.showToast('Error', 'Please select a contact with a phone number', 'error');
            return;
        }

        if (!this.smsBodyPreview) {
            this.showToast('Error', 'Please select a template', 'error');
            return;
        }

        this.isLoading = true;

        sendTwilioSMS({
            toNumber: this.selectedContactPhone,
            messageBody: this.smsBodyPreview,
            policyId: this.recordId
        })
        .then(result => {
            this.createTwilioEvent();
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

    async createTwilioEvent() {
        createTwilioEvent({
            whatId: this.recordId,
            messageBody: this.smsBodyPreview
        })
        .then(result => {
        })
        .catch(error => {
            console.error('Error creating Twilio event:', error);
            this.showToast('Error', error.body?.message || 'Failed to create Twilio event', 'error');
        }).finally(() => {
            this.isLoading = false;
        });
    }
}