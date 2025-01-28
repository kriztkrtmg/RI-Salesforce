import { LightningElement, api, wire, track } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import createSubmission from '@salesforce/apex/RI_DocuSealSubmissionController.createSubmission';
import getTemplates from '@salesforce/apex/RI_DocuSealTemplateController.getTemplates';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import Id from '@salesforce/user/Id';
import userEmailFIELD from '@salesforce/schema/User.Email';

const POLICY_FIELDS = [
    'VRNA__Policy__c.Name',
    'VRNA__Policy__c.VRNA__Account__r.Name',
    'VRNA__Policy__c.VRNA__Account__r.VRNA__Email__c',
    'VRNA__Policy__c.VRNA__Account__r.Phone',
    'VRNA__Policy__c.VRNA__Custom_Fee_2__c',
    'VRNA__Policy__c.VRNA__Primary_Producer__r.Email',
    'VRNA__Policy__c.VRNA__Primary_Producer__r.Name',
    'VRNA__Policy__c.VRNA__Primary_Producer__r.Phone'
];

export default class Ri_DocuSealPolicyESign extends LightningElement {
    @api recordId;
    @track policyRecord;
    @track selectedTemplate;
    @track previewImageUrl;
    @track previewPdfUrl;
    @track isLoading = false;
    @track showPreviewModal = false;
    @track submissionResponse;
    currentUserEmail = '';

    @wire(getRecord, { recordId: Id, fields: [userEmailFIELD]}) 
    currentUserInfo({error, data}) {
        if (data) {
            this.currentUserEmail = data.fields.Email.value;
        } else if (error) {
            this.error = error ;
        }
    }

    @wire(getRecord, { 
        recordId: '$recordId', 
        fields: POLICY_FIELDS 
    })
    wiredPolicy({ error, data }) {
        if (data) {
            this.policyRecord = data;
        } else if (error) {
            this.showToast('Error', 'Could not load policy details', 'error');
        }
    }

    @wire(getTemplates, { folder: 'Renegade' })
    wiredTemplates({ error, data }) {
        if (data) {
            // Find the specific template for agent consent
            this.selectedTemplate = data.find(
                template => template.name === 'Agent Fee Consent Form'
            );
            if (this.selectedTemplate) {
                this.previewImageUrl = this.selectedTemplate.documents[0]?.preview_image_url;
                this.previewPdfUrl = this.selectedTemplate.documents[0]?.url;
            }
        } else if (error) {
            this.showToast('Error', 'Could not load templates', 'error');
        }
    }

    previewPDF(){
        window.open(this.previewPdfUrl);   
    }

    prepareSubmitterDetails() {
        if (!this.policyRecord || !this.selectedTemplate) return [];

        const account = this.policyRecord.fields.VRNA__Account__r.value;
        return [{
            name: account.fields.Name.value,
            email: account.fields.VRNA__Email__c.value,
            phone: account.fields.Phone.value,
            role: 'Customer',
            fields: [
                {
                    name: 'Agent Fee',
                    default_value: this.policyRecord.fields.VRNA__Custom_Fee_2__c.value,
                    readonly : true,
                    description : 'string'
                },
                {
                    name: 'Total Fee',
                    default_value: this.policyRecord.fields.VRNA__Custom_Fee_2__c.value,
                    readonly : true,
                    description : 'string'
                }
            ]
        }];
    }

    handlePreview() {
        this.showPreviewModal = true;
    }

    async handleSubmit() {
        if(!this.validateInputs()) return;
        alert('user email:'+ this.currentUserEmail);

        this.isLoading = true;
        try {
            const result = await createSubmission({
                templateId: this.selectedTemplate.id,
                externalId: this.recordId,
                submitterDetails: this.prepareSubmitterDetails(),
                additionalConfig: { 
                    bcc_completed: this.currentUserEmail,
                    reply_to: this.currentUserEmail
                }
            });

            const parsedResult = JSON.parse(result)[0];
            this.showToast('Success'
                , `eSign request ${parsedResult.status} successfully to ${parsedResult.email}`
                , 'success');
            this.showPreviewModal = false;
        } catch (error) {
            this.showToast('Error', error.body?.message || 'Submission failed', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    validateInputs() {
        let isValid = true;
        const account = this.policyRecord.fields.VRNA__Account__r.value;

        if (!account.fields.Name.value
            || account.fields.Name.value.length === 0) {
            this.showToast('Validation Error', 'Name of the customer is required', 'error');
            isValid = false;
        }
        if (!account.fields.VRNA__Email__c.value 
            || account.fields.VRNA__Email__c.value.length === 0) {
            this.showToast('Validation Error', 'Email of the customer is required', 'error');
            isValid = false;
        }
        if (!this.policyRecord.fields.VRNA__Custom_Fee_2__c.value 
            || this.policyRecord.fields.VRNA__Custom_Fee_2__c.value.length === 0) {
            this.showToast('Validation Error', 'Agent Fee is a required field on the Policy', 'error');
            isValid = false;
        }
        return isValid;
    }

    closeModal() {
        this.showPreviewModal = false;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant })
        );
    }
}