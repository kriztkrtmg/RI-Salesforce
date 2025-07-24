 import { LightningElement, track, api } from 'lwc';

export default class RI_QuickSubmissionBilling extends LightningElement {
    @api recordId;

    handleSuccess(event) {
        this.dispatchEvent(new CustomEvent('submitted'));
    }

    handleError(event) {
        this.dispatchEvent(new CustomEvent('error'));
    }
} 
