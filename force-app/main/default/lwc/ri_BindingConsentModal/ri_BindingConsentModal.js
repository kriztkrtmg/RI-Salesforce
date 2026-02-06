import { LightningElement, api } from 'lwc';

export default class RiBindingConsentModal extends LightningElement {
    @api showModal = false;
    
    consentProvided = false;

    get isConfirmDisabled() {
        return !this.consentProvided;
    }

    handleConsentChange(event) {
        this.consentProvided = event.target.checked;
    }

    handleConfirm() {
        this.dispatchEvent(new CustomEvent('consentconfirmed', {
            detail: { consentProvided: this.consentProvided }
        }));
    }

    handleCancel() {
        this.consentProvided = false;
        this.dispatchEvent(new CustomEvent('consentcancelled'));
    }
}
