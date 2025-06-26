import { LightningElement, api, track } from 'lwc';

export default class Ri_PolicyInformation extends LightningElement {
    @api formData = {};
    @track localFormData = {
        issuingCarrier: '',
        billingCompany: '',
        policyEffectiveDate: '',
        policyExpirationDate: '',
        policyBoundDate: '',
        policyNumber: '',
        premium: '',
        address: '',
    };

    connectedCallback() {
        // Initialize with existing form data if available
        if (this.formData && Object.keys(this.formData).length > 0) {
            this.localFormData = { ...this.formData };
        } else {
            // Initialize with won quote data
            this.localFormData.issuingCarrier = this.wonQuote?.CarrierName || '';
            this.localFormData.premium = this.wonQuote?.Premium__c || '';
        }
    }

    handleFieldChange(event) {
        const fieldName = event.target.name;
        const fieldValue = event.target.value;
        this.localFormData[fieldName] = fieldValue;
    }

    handleSaveAndContinue() {
        // Dispatch event with the correct structure expected by parent
        this.dispatchEvent(new CustomEvent('formupdate', { 
            detail: {
                modalKey: 'policyInformation',
                formData: this.localFormData
            }
        }));
    }
}