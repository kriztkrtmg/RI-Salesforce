import { LightningElement, api, track } from 'lwc';
import { updateRecord } from 'lightning/uiRecordApi';
import VRNA__ISSUING_CARRIER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__c';
import VRNA__EFFECTIVE_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Effective_Date__c';
import VRNA__EXPIRATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';
import DATE_BOUND_FIELD from '@salesforce/schema/VRNA__Policy__c.Date_Bound__c';
import VRNA__POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Number__c';
import VRNA__INITIAL_PREMIUM_AMOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Premium_Amount__c';

export default class Ri_PolicyInformation extends LightningElement {
    @api recordId;
    @api formData = {};
    
    @track localFormData = {
        issuingCarrier: {
            id: '',
            name: ''
        },
        policyEffectiveDate: '',
        policyExpirationDate: '',
        policyBoundDate: '',
        policyNumber: '',
        premium: '',
        address: '',
    };
    @track isLoading = false;

    connectedCallback() {
        this.localFormData = { ...this.formData };
    }

    handleFieldChange(event) {
        const fieldName = event.target.name;
        const fieldValue = event.target.value;
        this.localFormData[fieldName] = fieldValue;
        
        // Clear validation error when user starts typing
        this.clearFieldError(fieldName);
    }

    handleIssuingCarrierChange(event) {
        const { recordId, record } = event.detail;
        this.localFormData.issuingCarrier.id = recordId;
        this.localFormData.issuingCarrier.name = record ? record.Name : '';
        this.clearFieldError('issuingCarrier');
    }

    clearFieldError(fieldName) {
        const field = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (field) {
            field.setCustomValidity('');
            field.reportValidity();
        }
    }

    async handleSaveAndContinue() {
        try {
            console.log('handleSaveAndContinue', JSON.stringify(this.localFormData));
            this.isLoading = true;
            
            // Validate required fields
            if (!this.validateFields()) {
                this.isLoading = false;
                return;
            }
            console.log('field validation success');
            
            // Clean the premium value to remove any currency symbols
            const cleanPremium = this.localFormData.premium ? 
                this.localFormData.premium.toString().replace(/[$,]/g, '') : '';
            
            // Prepare fields for update
            const fields = {
                Id: this.recordId,
                [VRNA__ISSUING_CARRIER_FIELD.fieldApiName]: this.localFormData.issuingCarrier.id,
                [VRNA__EFFECTIVE_DATE_FIELD.fieldApiName]: this.localFormData.policyEffectiveDate,
                [VRNA__EXPIRATION_DATE_FIELD.fieldApiName]: this.localFormData.policyExpirationDate,
                [DATE_BOUND_FIELD.fieldApiName]: this.localFormData.policyBoundDate,
                [VRNA__POLICY_NUMBER_FIELD.fieldApiName]: this.localFormData.policyNumber,
                [VRNA__INITIAL_PREMIUM_AMOUNT_FIELD.fieldApiName]: cleanPremium
            };

            console.log('fields to update:', JSON.stringify(fields));

            // Update the record
            await updateRecord({ fields });
            console.log('record update success');
            
            // Dispatch event to parent to refresh state and close modal
            this.dispatchEvent(new CustomEvent('formupdate', { 
                detail: {
                    modalKey: 'policyInformation',
                    formData: this.localFormData,
                    success: true,
                    refreshData: true
                }
            }));
            console.log('form update event dispatched');
        } catch (error) {
            console.error('Error updating policy information:', error);
            // Show error message to user
        } finally {
            this.isLoading = false;
        }
    }

    validateFields() {
        let isValid = true;
        this.resetFieldErrors();
        
        // Validate issuing carrier
        if (!this.localFormData.issuingCarrier.id || this.localFormData.issuingCarrier.id.toString().trim() === '') {
            this.showFieldError('issuingCarrier', 'Issuing Carrier is required');
            isValid = false;
        }

        // Validate other required fields
        const requiredFields = [
            'policyEffectiveDate',
            'policyExpirationDate',
            'policyBoundDate',
            'policyNumber',
            'premium'
        ];

        requiredFields.forEach(fieldName => {
            if (!this.localFormData[fieldName] || this.localFormData[fieldName].toString().trim() === '') {
                this.showFieldError(fieldName, `${this.getFieldLabel(fieldName)} is required`);
                isValid = false;
            }
        });

        return isValid;
    }

    showFieldError(fieldName, message) {
        const field = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (field) {
            field.setCustomValidity(message);
            field.reportValidity();
        }
    }

    resetFieldErrors() {
        const fields = this.template.querySelectorAll('lightning-input, lightning-combobox, lightning-record-picker');
        fields.forEach(field => {
            field.setCustomValidity('');
            field.reportValidity();
        });
    }

    getFieldLabel(fieldName) {
        const fieldLabels = {
            'policyEffectiveDate': 'Policy Effective Date',
            'policyExpirationDate': 'Policy Expiration Date',
            'policyBoundDate': 'Policy Bound Date',
            'policyNumber': 'Policy Number',
            'premium': 'Premium'
        };
        return fieldLabels[fieldName] || fieldName;
    }

}