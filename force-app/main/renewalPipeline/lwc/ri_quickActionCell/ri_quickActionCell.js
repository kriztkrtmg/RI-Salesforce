import { LightningElement, api } from 'lwc';

export default class QuickActionCell extends LightningElement {
    @api typeAttributes;
    showDocumentModal = false;
    showNotesModal = false;
    showEmailModal = false;
    showCallModal = false;

    handleCallClick() {       
        this.showCallModal = true;
    }

    handleEmailClick() {
        this.showEmailModal = true;
    }

    handleNoteClick() {
        this.showNotesModal = true;
    }

    handleDocumentClick() {
        this.showDocumentModal = true;
    }

    closeCallModal() {
        this.showCallModal = false;
    }

    closeEmailModal() {
        this.showEmailModal = false;
    }

    closeNotesModal() {
        this.showNotesModal = false;
    }

    closeDocumentModal() {
        this.showDocumentModal = false;
    }
} 