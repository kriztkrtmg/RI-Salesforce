import { LightningElement, api } from 'lwc';

export default class RiBindingConsentModal extends LightningElement {
    @api showModal = false;
    
    consentProvided = false;
    
    // Consent statements
    consentStatements = [
        'Billing has been completed.',
        'Minimum Earned Premium (25%) requirement has been met.',
        'All required documents (invoice, proof of payment, and finance agreement if applicable) have been uploaded and verified.'
    ];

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
