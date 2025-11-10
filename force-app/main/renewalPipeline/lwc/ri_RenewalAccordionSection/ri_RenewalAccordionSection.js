import { LightningElement, api } from 'lwc';

export default class Ri_RenewalAccordionSection extends LightningElement {

    @api title;
    @api totalCount;
    @api policies;
    @api category;
    @api loading;
    @api pageSize;
    @api isOpen;
    @api selectedRowsLength;
    @api pageNumber;

    get totalPages() {
        return Math.ceil(this.totalCount / this.pageSize);
    }

    get hasTable() {
        return this.policies && this.policies.length > 0;
    }

    get toggleIconClass() {
        return this.isOpen ? 'utility:up' : 'utility:down';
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

    handleToggle(event) {
        event.stopPropagation();
        this.dispatchEvent(new CustomEvent('sectiontoggle', {
            detail: {
                category: this.category
            }
        }));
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

    @api
    clearTableSelection() {
        try {
            // Query for the table component
            const table = this.template.querySelector('c-ri-_renewal-pipeline-table');
            // Call the table component's clearSelection method to clear the table selection
            if (table && typeof table.clearSelection === 'function') {
                table.clearSelection();
            } else {
                console.error('Table component not found in ' + this.category + ' table');
            }
        } catch (error) {
            console.error('Error clearing table selection in ' + this.category + ' table:', error);
        }
    }
}