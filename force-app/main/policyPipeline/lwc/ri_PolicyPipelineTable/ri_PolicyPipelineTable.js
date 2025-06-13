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
    { label: 'Added Date', fieldName: 'CreatedDate', type: 'date', },
    { label: 'Status', fieldName: 'VRNA__Status__c' },
    { label: 'Effective Date', fieldName: 'VRNA__Effective_Date__c', type: 'text' },
    { label: 'Premium', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency', cellAttributes:{
        alignment:'left'
    } },
    { label: 'Email', fieldName: 'email', type:'email'  },
    { label: 'Phone', fieldName: 'phone', type:'phone' },
    {
        label: "Next Actions",
        type: "customAction",
        wrapText: true,
        initialWidth: 280,
        hideDefaultActions: true,
        typeAttributes: {
            rowId: { fieldName: 'Id' },
            actionButtons: [{ label: 'Request Document', eventName: 'documentrequest' }, 
                {label:'Explore Markets', eventName: 'exploremarkets'},
                {label:'Send E-Sign Request', eventName: 'esign'}
            ]
        }
    }
];

export default class Ri_PolicyPipelineTable extends LightningElement {
    @api policies;
    @api loading;
    columns = COLUMNS;
    _selectedRows = [];
    @track modals = {
        documentRequest: false,
        exploreMarkets: false,
        esign: false
    };

    /**
     * @description Resets all selected rows in the data table
     * @api
     */
    @api
    resetSelection() {
        // Get a reference to the datatable
        const datatable = this.template.querySelector('c-ri-_-policy-pipeline-datatable');

          // Reset the datatable's selectedRows 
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

    }

    handleCloseDocumentRequestModal() {
        this.modals.documentRequest = false;
    }

    handleOpenDocumentRequestModal() {
        this.modals.documentRequest = true;
    }

    handleOpenExploreMarketsModal() {
        this.modals.exploreMarkets = true;
    }

    handleCloseExploreMarketsModal() {
        this.modals.exploreMarkets = false;
    }

    handleOpenEsignModal() {
        this.modals.esign = true;
    }

    handleCloseEsignModal() {
        this.modals.esign = false;
    }

    handleActionEvent(event) {
        event.stopPropagation();
        console.log('event.detail.eventName', event.detail.eventName);
        if (event.detail.eventName === 'documentrequest') {
            this.rowId = event.detail.rowId;
            const selectedRow = this.policies.find(policy => policy.Id === event.detail.rowId);
            this.department = selectedRow.VRNA__Department__c;
            this.policyType = selectedRow.VRNA__Policy_Type__c;
            this.handleOpenDocumentRequestModal();
        }

        if (event.detail.eventName === 'exploremarkets') {
            this.rowId = event.detail.rowId;
            this.raterAvailable = true;
            this.handleOpenExploreMarketsModal();
        }

        if (event.detail.eventName === 'esign') {
            this.rowId = event.detail.rowId;
            this.handleOpenEsignModal();
        }
    }

    handleDocumentRequest() {
        this.handleCloseDocumentRequestModal();
        // This event is bubbled up to the parent component from the child component
        // and the parent component will handle the document request
    }
}


