import { LightningElement, api, track } from 'lwc';

const COLUMNS = [
    {
        label: 'Partner Name',
        fieldName: 'Name',
        type: 'text',
    },
    {
        label: 'Partner Type',
        fieldName: 'Partner_Type__c',
        type: 'text',
    },
    {
        label: 'Lead Potential',
        fieldName: 'Lead_Potential__c',
        type: 'text',
    },
    {
        label: 'Address',
        fieldName: 'Partner_Full_Address__c',
        type: 'address',
    },
    {
        label: 'Added Date',
        fieldName: 'CreatedDate',
        type: 'date',
    },
    ];

export default class Ri_PartnerBankTable extends LightningElement {
    @api partners;
    @api loading;
    columns = COLUMNS;
    _selectedRows = [];
    @track modals = {
        documentRequest: false,
        exploreMarkets: false,
        esign: false
    };
    @track actionRow;
    
    @api
    resetSelection() {
        // Get a reference to the datatable
        const datatable = this.template.querySelector('c-ri-_-partner-bank-datatable');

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
                dispatchedRows: this._selectedRows,
            }
        }));
    }

    handleRowSelection(event) {  
        this._selectedRows = event.detail.selectedRows.map(row => ({
            Id: row.Id,
            Name: row.Name
        }));

        this.dispatchEvent(new CustomEvent('rowselected', {
            detail: {
                dispatchedRows: this._selectedRows,
            }
        }));
    }

    handleActionEvent(event) {
        event.stopPropagation();
        this.rowId = event.detail.rowId;
        this.actionRow = this.partners.find(partner => partner.Id === event.detail.rowId);

        switch (event.detail.eventName) 
        {
            case 'claim':
                this.handleOpenClaimModal();
                break;
        }
    }
}