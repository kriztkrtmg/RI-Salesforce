import { LightningElement, api, track } from 'lwc';

export default class Ri_BrizaCredentialInputForm extends LightningElement {
    @api carrierId = null;
    @api fields = [];
    @api values = {};
    @api type = null;
    @track formValues 
    @track error = null;

    connectedCallback() {

        this.formValues = { ...this.values };
        console.log('formValues:', JSON.stringify(this.formValues));
    }

    handleFieldChange(event) {
        const { name, value } = event.target;
        this.formValues[name] = value;
    }

    get IsSetupForm() {
        return this.type === 'Setup';
    }
    
    get IsUpdateForm() {
        return this.type === 'Update';
    }

    get fieldsWithValues() {
        return this.fields.map(field => ({
            ...field,
            value: this.formValues[field.name] || ''
        }));
    } 

    validateRequiredFields() {
        // Clear any previous custom validity messages
        const inputFields = this.template.querySelectorAll('lightning-input');
        inputFields.forEach(field => {
            field.setCustomValidity('');
            field.reportValidity();
        });

        this.error = null;        
        const requiredFields = this.fields.filter(field => field.required);
        const missingFields = requiredFields.filter(field => !this.formValues[field.name] || this.formValues[field.name].trim() === '');
        
        if (missingFields.length > 0) {
            missingFields.forEach(field => {
                const inputField = this.template.querySelector(`lightning-input[name="${field.name}"]`);
                if (inputField) {
                    inputField.reportValidity();
                }
            });
            this.error = 'Please fill in all required fields before saving.';
            return false;
        }
        return true;
    }


    handleSave() {
        if (!this.validateRequiredFields()) {
            return;
        }

        this.dispatchEvent(new CustomEvent('save', {
            detail: {
                carrierId: this.carrierId,
                values: this.formValues
            },
            bubbles: true
        }));
    }
}