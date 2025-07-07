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
    { label: 'Tier', fieldName: 'tier', type: 'text' },
    {
        label: 'Policy',
        fieldName: 'policyLink',
        type: 'url',
        wrapText: true,
        typeAttributes: {
            label: { fieldName: 'Name' },
            target: '_self',
        }
    },
    { label: 'Cancellation Type', fieldName: 'cancellationType', wrapText: true },
    { label: 'Producer', fieldName: 'primaryProducer', type: 'text' },
    { label: 'Billing Company', fieldName: 'billingCompany', type: 'text'},
    { label: 'Cancellation Date', fieldName: 'VRNA__Cancellation_Date__c', type: 'text' },
    { label: 'Premium', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency',
        initialWidth: 75,
        cellAttributes:{
                alignment:'left'
            }
    },
    { label: 'Remarket Policy',
        fieldName: 'Superseded_By_Deep_Link__c',
        type: 'url',
        initialWidth: 70,
        typeAttributes: { label: 'View', target: '_blank' } },
    { label: 'Remarket Billing', fieldName: 'remarketBillingCompany', type: 'text' },
    { label: 'Remarket Status', fieldName: 'supersededByStatus' },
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


