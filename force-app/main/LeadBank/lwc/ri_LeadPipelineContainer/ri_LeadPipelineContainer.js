import { LightningElement, api, track } from 'lwc';

export default class Ri_LeadPipelineContainer extends LightningElement {

    @api isAdmin;
    @api loading;
    @api pageSize;
    @api category;
    @api totalCount;
    @api policies;
    @api pageNumber;
    @api selectedRowsLength;
    
    get totalPages() {
        return Math.ceil(this.totalCount / this.pageSize);
    }

    get hasTable() {
        return this.policies && this.policies.length > 0;
    }

    get isActionButtonDisabled() {
        return this.selectedRowsLength === 0;
    }

    get isPreviousPageDisabled() {
        return this.pageNumber <= 1 || this.loading;
    }

    get isNextPageDisabled() {
        return this.pageNumber >= this.totalPages || this.loading;
    }

    handleRowSelection(event) {
        try {
            if (event.detail && event.detail.dispatchedRows) {
                this.dispatchEvent(new CustomEvent('rowselection', {
                    detail: { 
                        category: this.category,
                        rows: event.detail.dispatchedRows 
                    }
                }));
            } else {
                console.error('Invalid row selection event structure in ' + this.category + ' table:', event.detail);
            }
        } catch (error) {
            console.error('Error in handleRowSelection in ' + this.category + ' table:', error);
        }
    }

    handleOpenBulkActionModal(event) {
        event.stopPropagation();
        this.dispatchEvent(new CustomEvent('openbulkaction', {
            detail: { category: this.category }
        }));
    }

    stopPropagation(event) {
        event.stopPropagation();
    }

    handlePreviousPage() {
        this.dispatchEvent(new CustomEvent('sectionpagenavigate', {
            detail: { 
                category: this.category, 
                method: 'previousPage'
            }
        }));
    }

    handleNextPage() {
        this.dispatchEvent(new CustomEvent('sectionpagenavigate', {
            detail: { 
                category: this.category, 
                method: 'nextPage'
            }
        }));
    }

    handleRefreshData() {
        this.dispatchEvent(new CustomEvent('refreshdata', {
            detail: { category: this.category },
            bubbles: true,
            composed: true
        }));
    }

    // cleartableSelection
    // @api clearTableSelection Needed to write here
}