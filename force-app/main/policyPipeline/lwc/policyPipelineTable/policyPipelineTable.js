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
        label: 'Account',
        fieldName: 'accountLink',
        type: 'url',
        typeAttributes: { label: { fieldName: 'accountName' }, target: '_blank' }
    },
    {
        label: 'Policy Name',
        fieldName: 'policyLink',
        type: 'url',
        wrapText: true,
        typeAttributes: { label: { fieldName: 'Name' }, target: '_blank' }
    },
    { label: 'Added Date', fieldName: 'CreatedDate', type: 'date' },
    { label: 'Status', fieldName: 'VRNA__Status__c' },
    { label: 'Effective Date', fieldName: 'VRNA__Effective_Date__c', type: 'date' },
    { label: 'Premium', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency', cellAttributes:{
        alignment:'left'
    } },
    { label: 'Email', fieldName: 'email', type:'email' },
    { label: 'Phone', fieldName: 'phone', type:'phone' }
];

export default class PolicyPipelineTable extends LightningElement {
    @api policies;
    @api loading;
    columns = COLUMNS;
    handleRowSelection(event) {  
        this.dispatchEvent(new CustomEvent('rowselected', {
            detail: {
                selectedRows: event.detail.selectedRows.map(row => ({
                    Id: row.Id,
                    Name: row.Name,
                    tag: row.tag
                }))
            }
        }));
    }
}


