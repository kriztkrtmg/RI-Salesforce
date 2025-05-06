import { LightningElement, api } from 'lwc';

const COLUMNS = [
    {
        label: 'Tag',
        fieldName: 'tag',
        type: 'customTag',
        typeAttributes: {
            tagValue: { fieldName: 'tag' }
        }
    },
    {
        label: 'Risk Category',
        fieldName: 'Risk_Category__c',
        type: 'Picklist'
    },
    {
        label: 'Policy',
        fieldName: 'policyLink',
        type: 'url',
        typeAttributes: { label: { fieldName: 'Name' }, target: '_blank' }
    },
    { label: 'Status', fieldName: 'VRNA__Status__c', type: 'text' },
    { 
        label: 'Issuing Carrier', 
        fieldName: 'VRNA__Issuing_Carrier__c',
        type: 'text'
    },
    { label: 'Premium', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency', cellAttributes:{
        alignment:'left'
    } },
    { label: 'Policy Number', fieldName: 'VRNA__Policy_Number__c', type: 'text' },
    { 
        label: 'Renewal Shell', 
        fieldName: 'Superseded_By_Deep_Link__c', 
        type: 'renewalShellLink',
        typeAttributes: { label: { fieldName: 'Superseded_By_Deep_Link__c' }, target: '_blank' }
    },
    { label: 'Renewal Premium', fieldName: 'VRNA__Superseded_By__r.VRNA__Initial_Premium_Amount__c', type: 'currency', cellAttributes:{
        alignment:'left'
    } },
    { label: 'Renewal Shell Status', fieldName: 'VRNA__Superseded_By__r.VRNA__Status__c', type: 'Picklist' },
    { label: 'Email', fieldName: 'email', type:'email' },
    { label: 'Phone', fieldName: 'phone', type:'phone' },
    { label: 'Expiration Date', fieldName: 'VRNA__Expiration_Date__c', type: 'date' }
];

export default class PolicyPipelineTable extends LightningElement {
    @api policies
    @api loading
    columns = COLUMNS;

    //This is for bulk actions
    handleRowAction(event) {
		//To be implemented
        
    }
  
}


