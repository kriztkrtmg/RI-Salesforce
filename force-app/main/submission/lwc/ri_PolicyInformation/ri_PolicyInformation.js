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
        this.localFormData = { ...this.formData };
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