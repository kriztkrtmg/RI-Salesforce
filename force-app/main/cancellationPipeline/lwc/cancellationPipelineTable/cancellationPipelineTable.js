import { LightningElement, api } from 'lwc';

const COLUMNS = [
    {
        label: 'Tag',
        fieldName: 'tag',
        type: 'customTag',
        initialWidth: 150,
        typeAttributes: {
            tagValue: { fieldName: 'tag' }
        }
    },
    {
        label: 'Policy Name',
        fieldName: 'policyLink',
        type: 'url',
        wrapText: true,
        typeAttributes: { 
            label: { fieldName: 'Name' }, 
            target: '_blank',
        }
    },
    { label: 'Status', fieldName: 'VRNA__Status__c' },
    { label: 'Effective Date', fieldName: 'VRNA__Effective_Date__c', type: 'date'  },
    { label: 'Cancellation Date', fieldName: 'VRNA__Cancellation_Date__c', type: 'date' },
    { label: 'Risk Category', fieldName: 'Risk_Category__c', initialWidth: 80 },
    { label: 'Lost Reason', fieldName: 'Lost_Reason__c' },
    { label: 'Premium', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency',
        initialWidth: 75,
        cellAttributes:{
                alignment:'left'
            } 
    },
    { label: 'Email', fieldName: 'email', type:'email', initialWidth: 90 },
    { label: 'Phone', fieldName: 'phone', type:'phone', initialWidth: 90 },
    { label: 'Superseded By', 
        fieldName: 'Superseded_By_Deep_Link__c', 
        type: 'url', 
        initialWidth: 50,
        typeAttributes: { label: 'View', target: '_blank' } },
    { label: 'Superseded Policy Status', fieldName: 'supersededByStatus' }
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


