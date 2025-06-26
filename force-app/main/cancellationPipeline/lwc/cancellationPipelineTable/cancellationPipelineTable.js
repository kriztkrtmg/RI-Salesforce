import { LightningElement, api } from 'lwc';

const COLUMNS = [
    {
        label: 'Tag',
        fieldName: 'tag',
        type: 'customTag',
        initialWidth: 160,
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
            target: '_self',
        }
    },
    { label: 'Status', fieldName: 'VRNA__Status__c' },
    { label: 'Effective Date', fieldName: 'VRNA__Effective_Date__c', type: 'text', initialWidth: 100 },
    { label: 'Cancellation Date', fieldName: 'VRNA__Cancellation_Date__c', type: 'text', initialWidth: 100 },
    { label: 'Risk Category', fieldName: 'Risk_Category__c', initialWidth: 80 },
    { label: 'Lost Reason', fieldName: 'Lost_Reason__c', wrapText: true },
    { label: 'Premium', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency',
        initialWidth: 75,
        cellAttributes:{
                alignment:'left'
            }
    },
    { label: 'Renewal Shell',
        fieldName: 'Superseded_By_Deep_Link__c',
        type: 'url',
        initialWidth: 70,
        typeAttributes: { label: 'View', target: '_blank' } },
    { label: 'Renewal Shell Status', fieldName: 'supersededByStatus' },
    {
        label: 'Quick Action',
        fieldName: 'quickAction',
        type: 'quickActionCell',
        initialWidth: 160,
        hideDefaultActions: true,
        typeAttributes: {
            rowId: { fieldName: 'Id' }
        }
    }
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


