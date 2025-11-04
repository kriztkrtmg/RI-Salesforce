import { api, LightningElement, track } from 'lwc';
import sendPortalLinks from '@salesforce/apex/RI_RenewalPipelineExtractor.sendPortalLinks';

export default class Ri_RenewalAccordion extends LightningElement {
    
    @api futureDue;
    @api overDue;
    @api totalFutureDueCount;
    @api totalOverDueCount;
    @api loading;
    @api pageSize;
    @track modals = { dueTodayBulkAction: false, overDueBulkAction: false, futureDueBulkAction: false };
    @track showBulkResultModal = false;

    openFutureDue = false;
    openOverDue = false;
    futureDuePageNumber = 1;
    overDuePageNumber = 1;
    @track selectedFutureDueRows = [];
    @track selectedOverDueRows = [];

    @track bulkActionResult = null;

    // Due Today Section Start
    @api dueToday;
    @api totalDueTodayCount;
    @track selectedDueTodayRows = [];
    openDueToday = true;
    dueTodayPageNumber = 1;

    get totalDueTodayPages() {
        return Math.ceil(this.totalDueTodayCount / this.pageSize);
    }

    get openDueTodayTable() {
        return this.dueToday.length > 0;
    }

    get toggleDueTodayIconClass() {
        return this.handleToggleIcon(this.openDueToday);
    }

    get selectedDueTodayRowsLength() {
        return this.selectedDueTodayRows.length;
    }

    get isDueTodayActionButtonDisabled() {
		return this.selectedDueTodayRows.length === 0;
	}

    get isDueTodayPreviousPageDisabled() {
        return this.dueTodayPageNumber <= 1 || this.loading;
    }

    get isDueTodayNextPageDisabled() {
        return this.dueTodayPageNumber >= this.totalDueTodayPages || this.loading;
    }

    handleToggleDueToday() {
        this.openDueToday = !this.openDueToday;
        if (this.openDueToday) {
            this.openOverDue = false;
            this.selectedOverDueRows = [];
            this.openFutureDue = false;
            this.selectedFutureDueRows = [];
        } else {
            this.selectedDueTodayRows = [];
        }
    }

    handleDueTodayRowSelection(event) {
		try {
			if (event.detail && event.detail.dispatchedRows) {
				this.selectedDueTodayRows = event.detail.dispatchedRows.map(row => row.Id);
			} else {
				console.error('Invalid row selection event structure in due today table:', event.detail);
			}
		} catch (error) {
			console.error('Error in handleDueTodayRowSelection:', error);
		}
	}

    handleDueTodayPreviousPage() {
        if (this.isDueTodayPreviousPageDisabled) return;
        this.dueTodayPageNumber = this.dueTodayPageNumber - 1;
        this.dispatchEvent(new CustomEvent ('pagenavigate', {
            bubbles: true,
            composed: true,
            detail: {
                category: 'dueToday',
                pageNumber: this.dueTodayPageNumber
            }
        }));
    }

    handleDueTodayNextPage() {
        if (this.isDueTodayNextPageDisabled) return;
        this.dueTodayPageNumber = this.dueTodayPageNumber + 1;
        this.dispatchEvent(new CustomEvent ('pagenavigate', {
            bubbles: true,
            composed: true,
            detail: {
                category: 'dueToday',
                pageNumber: this.dueTodayPageNumber
            }
        }));
    }

    handleOpenDueTodayBulkActionModal(event) {
        event.stopPropagation();
        this.modals.dueTodayBulkAction = true;
    }

    handleCloseDueTodayBulkActionModal() {
        this.modals.dueTodayBulkAction = false;
    }

    handleSendDueTodayPortalLink() {
        this.handleSendPortalLink(this.selectedDueTodayRows, 'dueToday');
    }
    
    // Due Today Section End

    // Other Remainings

    get totalFutureDuePages() {
        return Math.ceil(this.totalFutureDueCount / this.pageSize);
    }

    get totalOverDuePages() {
        return Math.ceil(this.totalOverDueCount / this.pageSize);
    }

    get openFutureDueTable() {
        return this.futureDue.length > 0;
    }

    get openOverDueTable() {
        return this.overDue.length > 0;
    }

    get toggleOverDueIconClass() {
        return this.handleToggleIcon(this.openOverDue);
    }
    
    get toggleFutureDueIconClass() {
        return this.handleToggleIcon(this.openFutureDue);
    }

    
    handleToggleOverDue() {
        this.openOverDue = !this.openOverDue;
        if (this.openOverDue) {
            this.openDueToday = false;
            this.selectedDueTodayRows = [];
            this.openFutureDue = false;
            this.selectedFutureDueRows = [];
        } else {
            this.selectedOverDueRows = [];
        }
    }

    handleToggleFutureDue() {
        this.openFutureDue = !this.openFutureDue;
        if (this.openFutureDue) {
            this.openDueToday = false;
            this.selectedDueTodayRows = [];
            this.openOverDue = false;
            this.selectedOverDueRows = [];
        } else {
            this.selectedFutureDueRows = [];
        }
    }

    // Reusable functions for all categories (dueToday, futureDue, overDue)
    handleToggleIcon(toggleFlag){
        if (toggleFlag) {
            return 'utility:up';
        } else {
            return 'utility:down';
        }
    }

	handleCloseBulkActionModal() {
		this.modals.dueTodayBulkAction = false;
        this.modals.overDueBulkAction = false;
        this.modals.futureDueBulkAction = false;
	}

    handleSendPortalLink(selectedRows, category) {
		this.handleCloseBulkActionModal();
		this.sendPortalLinks(selectedRows, category);
	}

    async sendPortalLinks(selectedRows, category) {
		try {
			this.loading = true;
			const policyIds = selectedRows; // selectedRows already contains policy IDs
			if (policyIds.length === 0) {
				this.showToast('Warning', 'Please select at least one policy to send portal links.', 'warning');
				return;
			}
			const result = await sendPortalLinks({ policyIds: policyIds });
			this.bulkActionResult = result;
			this.showBulkResultModal = true;

            if (category === 'dueToday') {
                this.selectedDueTodayRows = [];
            }
            if (category === 'overDue') {
                this.selectedOverDueRows = [];
            }
            if (category === 'futureDue') {
                this.selectedFutureDueRows = [];
            }
			this.clearTableSelection(category);
		} catch (error) {
			this.showToast(
				'Error',
				'Error sending portal links: ' + (error?.body?.message || error?.message || 'Unknown error'),
				'error'
			);
			console.error('Error sending portal links:', error);
		} finally {
			this.loading = false;
		}
	}

    clearTableSelection(category) {
		try {
			const tables = this.template.querySelectorAll('c-ri-_renewal-pipeline-table');
            // Find the specific table by its tableSelector property
            const tableComponent = Array.from(tables).find(table => table.tableSelector === category);
			if (tableComponent && typeof tableComponent.clearSelection === 'function') {
				tableComponent.clearSelection();
			}
		} catch (error) {
			console.error('Error clearing table selection:', error);
		}
	}

    handleBulkResultModalClose() {
		this.showBulkResultModal = false;
		this.bulkActionResult = null;
	}
}