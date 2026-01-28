import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class RiBindingConsentModal extends LightningElement {
    @api showModal = false;
    
    consentProvided = false;
    
    // Consent statements
    consentStatements = [
        'Billing has been completed.',
        'Minimum Earned Premium (25%) requirement has been met.',
        'All required documents (invoice, proof of payment, and finance agreement if applicable) have been uploaded and verified.'
    ];

    handleConsentChange(event) {
        this.consentProvided = event.target.checked;
    }

    handleConfirm() {
        if (!this.consentProvided) {
            this.showError('Please check "I Agree" to confirm binding consent.');
            return;
        }
        
        this.dispatchEvent(new CustomEvent('consentconfirmed', {
            detail: { consentProvided: this.consentProvided }
        }));
    }

    handleCancel() {
        this.consentProvided = false;
        this.dispatchEvent(new CustomEvent('consentcancelled'));
    }

    showError(message) {
        this.dispatchEvent(new ShowToastEvent({
            title: 'Validation Error',
            message,
            variant: 'error',
            mode: 'sticky'
        }));
    }
}
