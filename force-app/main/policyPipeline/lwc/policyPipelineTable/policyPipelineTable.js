import { LightningElement, api } from 'lwc';

const COLUMNS = [
    {
        label: 'Tag',
        fieldName: 'tag',
        type: 'customTag',
        initialWidth: 120,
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
    
    /**
     * @description Resets all selected rows in the data table
     * @api
     */
    @api
    resetSelection() {
        // Get a reference to the datatable
        // const datatable = this.template.querySelector('c-policy-pipeline-datatable');
        
        // First emit an empty selection event to clear the parent's record of selected rows
        this.dispatchEvent(new CustomEvent('rowselected', {
            detail: {
                selectedRows: []
            }
        }));
        
        // // Try to reset the datatable's selectedRows directly if possible
        // if (datatable && typeof datatable.selectedRows !== 'undefined') {
        //     try {
        //         datatable.selectedRows = [];
        //     } catch (error) {
        //         console.error('Error resetting datatable selection:', error);
        //     }
        // }
    }
    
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


