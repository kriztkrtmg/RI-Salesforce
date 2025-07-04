import { LightningElement, api, track } from 'lwc';
import { logInteraction } from 'c/ri_PolicyPipelineUtils';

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
        label: 'Status',
        fieldName: 'VRNA__Status__c',
        type: 'customStatus',
        initialWidth: 170,
        typeAttributes: {
            statusValue: { fieldName: 'VRNA__Status__c' }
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
        initialWidth: 320,
        wrapText: true,
        typeAttributes: { label: { fieldName: 'Name' }, target: '_self' }
    },
    { label: 'Added Date', fieldName: 'CreatedDate', type: 'date' },
    { label: 'Effective Date', fieldName: 'VRNA__Effective_Date__c', type: 'text' },
    { label: 'Premium', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency', cellAttributes:{
        alignment:'left'
    } },
    {
        label: 'Quick Action',
        fieldName: 'quickAction',
        type: 'quickActionCell',
        initialWidth: 160,
        hideDefaultActions: true,
        typeAttributes: {
            rowId: { fieldName: 'Id' }
        }
    },
    {
        label: "Next Actions",
        type: "customAction",
        wrapText: true,
        initialWidth: 200,
        hideDefaultActions: true,
        typeAttributes: {
            rowId: { fieldName: 'Id' },
            actionButtons: [{label:'Explore Markets', eventName: 'exploremarkets'},
                {label:'Submit Policy', eventName: 'submitpolicy'}
            ]
        }
    }
];

export default class Ri_PolicyPipelineTable extends LightningElement {
    @api policies;
    @api loading;
    @api isQuickFiltersCollapsed;
    columns = COLUMNS;
    _selectedRows = [];
    @track modals = {
        documentRequest: false,
        exploreMarkets: false,
        esign: false,
        submitPolicy: false
    };
    @track actionRow;

    @api isAppending;

    get tableHeightStyle() {
        return `height: ${this.isQuickFiltersCollapsed ? 'calc(100vh - 320px)' : 'calc(100vh - 420px)'}; position: relative;`;
    }
      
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
        logInteraction({ actionName: 'Document Request Button', description: 'Document Request button clicked.', policyId: this.rowId });
    }

    handleOpenExploreMarketsModal() {
        this.modals.exploreMarkets = true;
        logInteraction({ actionName: 'Explore Markets Button', description: 'Explore Markets button clicked.', policyId: this.rowId });
    }

    handleCloseExploreMarketsModal() {
        this.modals.exploreMarkets = false;
    }

    handleOpenEsignModal() {
        this.modals.esign = true;
        logInteraction({ actionName: 'E-Sign Request Button', description: 'E-Sign Request button clicked.', policyId: this.rowId });
    }

    handleCloseEsignModal() {
        this.modals.esign = false;
    }

    handleOpenSubmitPolicyModal() {
        this.modals.submitPolicy = true;
    }

    handleCloseSubmitPolicyModal() {
        this.modals.submitPolicy = false;
    }

    handleActionEvent(event) {
        event.stopPropagation();
        this.rowId = event.detail.rowId;
        this.actionRow = this.policies.find(policy => policy.Id === event.detail.rowId);

        switch (event.detail.eventName)
        {
            case 'documentrequest':
                this.handleOpenDocumentRequestModal();
                break;
            case 'exploremarkets':
                this.handleOpenExploreMarketsModal();
                break;
            case 'esign':
                this.handleOpenEsignModal();
                break;
            case 'submitpolicy':
                this.handleOpenSubmitPolicyModal();
                break;
        }
    }

    handleDocumentRequest() {
        this.handleCloseDocumentRequestModal();
        // This event is bubbled up to the parent component from the child component
        // and the parent component will handle the document request
    }

    handleLoadMore() {
        this.dispatchEvent(new CustomEvent('loadmore', { bubbles: true, composed: true }));
    }
}


