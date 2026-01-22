/**
 * @description       : Renewal Pipeline Table Component
 * @author            : Renegade
 * @group             : Renewal Pipeline
 * @last modified on  : 01-09-2026
 * @last modified by  : Renegade
 **/
import { LightningElement, api, track } from 'lwc';

export default class Ri_renewalTable extends LightningElement {
    @api policies = [];
    @api loading = false;
    @api totalCount = 0;
    @api pageSize = 25;
    @api pageNumber = 1;

    @track selectedRows = [];

    // Table columns configuration
    columns = [
        { label: 'Policy / Account Name', fieldName: 'accountLink', type: 'url', 
          typeAttributes: { label: { fieldName: 'name' }, target: '_blank' }},
        { label: 'Policy Number / Carrier', fieldName: 'carrierDisplay', type: 'text'},
        { label: 'Stage', fieldName: 'tagValue', type: 'text'},
        { label: 'Renewal Premium', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency'},
        { label: 'Follow-up Date / Reason', fieldName: 'followUpDate', type: 'text'},
        { label: 'Producer / AM', fieldName: 'primaryProducer', type: 'text'},
    ];

    get totalPages() {
        return Math.ceil(this.totalCount / this.pageSize) || 1;
    }

    get hasPolicies() {
        return this.policies && this.policies.length > 0;
    }

    get disablePrevious() {
        return this.pageNumber <= 1;
    }

    get disableNext() {
        return this.pageNumber >= this.totalPages;
    }

    get startRecord() {
        if (this.totalCount === 0) return 0;
        return ((this.pageNumber - 1) * this.pageSize) + 1;
    }

    get endRecord() {
        const end = this.pageNumber * this.pageSize;
        return end > this.totalCount ? this.totalCount : end;
    }

    handleRowSelection(event) {
        this.selectedRows = event.detail.selectedRows;
        // Dispatch event to parent
        this.dispatchEvent(new CustomEvent('rowselection', {
            detail: { selectedRows: this.selectedRows }
        }));
    }

    handlePreviousPage() {
        if (this.pageNumber > 1) {
            this.pageNumber--;
            this.dispatchPageNavigate();
        }
    }

    handleNextPage() {
        if (this.pageNumber < this.totalPages) {
            this.pageNumber++;
            this.dispatchPageNavigate();
        }
    }

    dispatchPageNavigate() {
        this.dispatchEvent(new CustomEvent('pagenavigate', {
            detail: { pageNumber: this.pageNumber }
        }));
    }

    handleRefresh() {
        this.dispatchEvent(new CustomEvent('refreshdata'));
    }

    handleSort(event) {
        const sortBy = event.detail.fieldName;
        const sortDirection = event.detail.sortDirection;
        
        this.dispatchEvent(new CustomEvent('sortchange', {
            detail: { sortBy, sortDirection }
        }));
    }
}
