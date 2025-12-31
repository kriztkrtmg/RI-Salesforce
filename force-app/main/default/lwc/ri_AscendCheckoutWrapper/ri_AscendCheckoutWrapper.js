import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getLatestBillingIdByPolicy from '@salesforce/apex/RI_AscendCheckoutController.getLatestBillingIdByPolicy';

export default class Ri_AscendCheckoutWrapper extends LightningElement {
    @api recordId;
    @track billingId;

    @wire(getLatestBillingIdByPolicy, { policyId: '$recordId' })
    wiredBillingId({ error, data }) {
        if (data) {
            this.billingId = data;
        } else if (error) {
            console.error('Error loading billing ID:', error);
            this.showToast('Error', 'Failed to load Billing record.', 'error');
        } else {
            this.billingId = null;
        }
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
}