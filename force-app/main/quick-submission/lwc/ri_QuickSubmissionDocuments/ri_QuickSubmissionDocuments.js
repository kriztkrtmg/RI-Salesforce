import { LightningElement, api } from 'lwc';

export default class RiQuickSubmissionDocuments extends LightningElement {
    @api account;
    @api policy;

    handleDocumentsComplete(event) {
        this.dispatchEvent(new CustomEvent('documentscomplete', {
            detail: event.detail
        }));
    }
} 