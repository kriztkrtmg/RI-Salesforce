import { LightningElement, api, track } from 'lwc';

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
        initialWidth: 150,
        typeAttributes: { label: { fieldName: 'accountName' }, target: '_blank' }
    },
    {
        label: 'Policy Name',
        fieldName: 'policyLink',
        type: 'url',
        initialWidth: 400,
        wrapText: true,
        typeAttributes: { label: { fieldName: 'Name' }, target: '_self' }
    },
    { label: 'Added Date', fieldName: 'CreatedDate', type: 'date', initialWidth: 120 },
    { label: 'Status', fieldName: 'VRNA__Status__c', initialWidth: 200 },
    { label: 'Effective Date', fieldName: 'VRNA__Effective_Date__c', type: 'text', initialWidth: 140 },
    { label: 'Premium', fieldName: 'VRNA__Initial_Premium_Amount__c', initialWidth: 120, type: 'currency', cellAttributes:{
        alignment:'left'
    } },
    { label: 'Email', fieldName: 'email', type:'email', initialWidth: 180 },
    { label: 'Phone', fieldName: 'phone', type:'phone', initialWidth: 150 },
    {
        label: "Next Actions",
        type: "customAction",
        wrapText: true,
        typeAttributes: {
            rowId: { fieldName: 'Id' },
            policyType: { fieldName: 'VRNA__Policy_Type__c' },
            department: { fieldName: 'VRNA__Department__c' },
            actionButton: { label: 'Document Request', eventName: 'documentrequest' },
        }
    }
];

export default class Ri_PolicyPipelineTable extends LightningElement {
    @api policies;
    @api loading;
    columns = COLUMNS;
    _selectedRows = [];
    @track modals = {
        documentRequest: false
    };
    
    /**
     * @description Resets all selected rows in the data table
     * @api
     */
    @api
    resetSelection() {
        // Get a reference to the datatable
        const datatable = this.template.querySelector('c-ri-_-policy-pipeline-datatable');

          // Eeset the datatable's selectedRows 
          if (datatable && typeof datatable.selectedRows !== 'undefined') {
            try {
                datatable.selectedRows = [];
            } catch (error) {
                console.error('Error resetting datatable selection:', error);
            }
        }
        
        this.dispatchEvent(new CustomEvent('rowselected', {
            detail: {
                selectedRows: []
            }
        }));
        
      
    }
    
    handleRowSelection(event) {  
        // Store current scroll position
        // const scrollPosition = document.documentElement.scrollTop;
        
        this._selectedRows = event.detail.selectedRows.map(row => ({
            Id: row.Id,
            Name: row.Name,
            tag: row.tag,
            VRNA__Expiration_Date__c: row.VRNA__Expiration_Date__c
        }));

        this.dispatchEvent(new CustomEvent('rowselected', {
            detail: {
                dispatchedRows: this._selectedRows,
            }
        }));

        // // Restore scroll position after a small delay
        // setTimeout(() => {
        //     window.scrollTo(0, scrollPosition, {
        //         behavior: 'smooth'
        //     });
        // }, 0);
    }

    handleCloseDocumentRequestModal() {
        this.modals.documentRequest = false;
    }

    handleOpenDocumentRequestModal() {
        this.modals.documentRequest = true;
    }

    handleActionEvent(event) {
        event.stopPropagation();
        if (event.detail.eventName === 'documentrequest') {
            this.rowId = event.detail.rowId;
            this.policyType = event.detail.policyType;
            this.department = event.detail.department;
            this.handleOpenDocumentRequestModal();
        }
    }

    handleDocumentRequest() {
        this.handleCloseDocumentRequestModal();
        // This event is bubbled up to the parent component from the child component
        // and the parent component will handle the document request
    }
}


