import { LightningElement, api, track } from 'lwc';

export default class Ri_BrizaCredentialInputForm extends LightningElement {
    @api carrierId = null;
    @api fields = [];
    @api values = {};
    @api type = null;
    @track formValues 

    connectedCallback() {
        this.formValues = { ...this.values };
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

    handleSave() {
        this.dispatchEvent(new CustomEvent('save', {
            detail: {
                carrierId: this.carrierId,
                values: this.formValues
            },
            bubbles: true,
            composed: true
        }));
    }
}