import { LightningElement, api } from 'lwc';

const COLUMNS = [
    { label: 'Added Date', fieldName: 'CreatedDate', type: 'date' },
    { label: 'Account', fieldName: 'VRNA__First_Named_Insured__c' },
    { label: 'Policy Name', fieldName: 'Name' },
    { label: 'Status', fieldName: 'VRNA__Status__c' },
    { label: 'Effective Date', fieldName: 'VRNA__Effective_Date__c', type: 'date' },
    { label: 'Premium Amount', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency' },
    { label: 'Email', fieldName: 'email' },
    { label: 'Phone', fieldName: 'phone' }
];

export default class PolicyPipelineTable extends LightningElement {
    @api policies = [];
    columns = COLUMNS;
    handleRowAction(event) {
       console.log('Row action triggered', event.detail.row);
    }
}
