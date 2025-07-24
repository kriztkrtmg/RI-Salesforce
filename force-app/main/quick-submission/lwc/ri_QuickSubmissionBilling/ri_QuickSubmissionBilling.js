 import { LightningElement, track, api } from 'lwc';

export default class RI_QuickSubmissionBilling extends LightningElement {
    @api recordId;

    get fields() {
        return [
        'VRNA__Billing_Type__c',
        'VRNA__Billing_Frequency__c',
        'Billed_Via_Broker__c',
        'VRNA__Billing_Company__c',
        'Payment_Type__c',
        'Post_Bind_Inspection_Required__c',
        'Offered_300K_Personal_Liability_limit__c',
        'VRNA__Initial_Premium_Amount__c',
        'Initial_Amount_Collected__c',
        'VRNA__Agency_Code__c',
        'Pay_Mode__c'
        ];
    }

    handleSuccess(event) {
        // Move to next step
    }

    handleError(event) {
        // Optionally handle errors
    }
} 