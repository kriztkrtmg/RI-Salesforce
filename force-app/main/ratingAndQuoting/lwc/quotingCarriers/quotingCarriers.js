import { LightningElement, api } from 'lwc';

export default class QuotingCarriers extends LightningElement {
    @api policyId;

    connectedCallback() {
        if (this.policyId) {
            console.log('Received Policy ID:', this.policyId);
        }
    }
}