import { api, LightningElement, track } from 'lwc';
import sendPortalLinks from '@salesforce/apex/RI_RenewalPipelineExtractor.sendPortalLinks';

export default class Ri_RenewalAccordion extends LightningElement {

    // Properties for Due Today Section
    @api dueToday;
    @api totalDueTodayCount;
    @track selectedDueTodayRows = [];
    openDueToday = true;
    dueTodayPageNumber = 1;

    // Properties for Over Due Section
    @api overDue;
    @api totalOverDueCount;
    @track selectedOverDueRows = [];
    openOverDue = false;
    overDuePageNumber = 1;

    // Properties for Future Due Section
    @api futureDue;
    @api totalFutureDueCount;
    @track selectedFutureDueRows = [];
    openFutureDue = false;
    futureDuePageNumber = 1;

    // Common Properties for All Sections
    @api loading;
    @api pageSize;
    @track modals = { dueTodayBulkAction: false, overDueBulkAction: false, futureDueBulkAction: false };
    @track showBulkResultModal = false;
    @track bulkActionResult = null;

    // **********************************************************************
    // START --- LOGICAL FUNCTIONS FOR DUE TODAY SECTION --- START
    // **********************************************************************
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

    handleSendDueTodayPortalLink() {
        this.handleSendPortalLink(this.selectedDueTodayRows, 'dueToday');
    }
    // **********************************************************************
    // END --- LOGICAL FUNCTIONS FOR DUE TODAY SECTION --- END
    // **********************************************************************

    //    ###################### SECTION BREAKER ######################
    // ######################### SECTION BREAKER ############################
    //    ###################### SECTION BREAKER ######################

    // **********************************************************************
    // START --- LOGICAL FUNCTIONS FOR OVER DUE SECTION --- START
    // **********************************************************************
    get totalOverDuePages() {
        return Math.ceil(this.totalOverDueCount / this.pageSize);
    }

    get openOverDueTable() {
        return this.overDue.length > 0;
    }

    get toggleOverDueIconClass() {
        return this.handleToggleIcon(this.openOverDue);
    }

    get selectedOverDueRowsLength() {
        return this.selectedOverDueRows.length;
    }

    get isOverDueActionButtonDisabled() {
		return this.selectedOverDueRows.length === 0;
	}

    get isOverDuePreviousPageDisabled() {
        return this.overDuePageNumber <= 1 || this.loading;
    }

    get isOverDueNextPageDisabled() {
        return this.overDuePageNumber >= this.totalOverDuePages || this.loading;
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

    handleOverDueRowSelection(event) {
		try {
			if (event.detail && event.detail.dispatchedRows) {
				this.selectedOverDueRows = event.detail.dispatchedRows.map(row => row.Id);
			} else {
				console.error('Invalid row selection event structure in overdue table:', event.detail);
			}
		} catch (error) {
			console.error('Error in handleOverDueRowSelection:', error);
		}
	}

    handleOverDuePreviousPage() {
        if (this.isOverDuePreviousPageDisabled) return;
        this.overDuePageNumber = this.overDuePageNumber - 1;
        this.dispatchEvent(new CustomEvent ('pagenavigate', {
            bubbles: true,
            composed: true,
            detail: { category: 'overDue', pageNumber: this.overDuePageNumber }
        }));
    }

    handleOverDueNextPage() {
        if (this.isOverDueNextPageDisabled) return;
        this.overDuePageNumber = this.overDuePageNumber + 1;
        this.dispatchEvent(new CustomEvent ('pagenavigate', {
            bubbles: true,
            composed: true,
            detail: { category: 'overDue', pageNumber: this.overDuePageNumber }
        }));
    }

    handleOpenOverDueBulkActionModal(event) {
        event.stopPropagation();
        this.modals.overDueBulkAction = true;
    }

    handleSendOverDuePortalLink() {
        this.handleSendPortalLink(this.selectedOverDueRows, 'overDue');
    }
    // **********************************************************************
    // END --- LOGICAL FUNCTIONS FOR OVER DUE SECTION --- END
    // **********************************************************************

    //    ###################### SECTION BREAKER ######################
    // ######################### SECTION BREAKER ############################
    //    ###################### SECTION BREAKER ######################
    
    // **********************************************************************
    // START --- LOGICAL FUNCTIONS FOR FUTURE DUE SECTION --- START
    // **********************************************************************
    get totalFutureDuePages() {
        return Math.ceil(this.totalFutureDueCount / this.pageSize);
    }

    get openFutureDueTable() {
        return this.futureDue.length > 0;
    }

    get toggleFutureDueIconClass() {
        return this.handleToggleIcon(this.openFutureDue);
    }

    get selectedFutureDueRowsLength() {
        return this.selectedFutureDueRows.length;
    }

    get isFutureDueActionButtonDisabled() {
		return this.selectedFutureDueRows.length === 0;
	}

    get isFutureDuePreviousPageDisabled() {
        return this.futureDuePageNumber <= 1 || this.loading;
    }

    get isFutureDueNextPageDisabled() {
        return this.futureDuePageNumber >= this.totalFutureDuePages || this.loading;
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

    handleFutureDueRowSelection(event) {
		try {
			if (event.detail && event.detail.dispatchedRows) {
				this.selectedFutureDueRows = event.detail.dispatchedRows.map(row => row.Id);
			} else {
				console.error('Invalid row selection event structure in future due table:', event.detail);
			}
		} catch (error) {
			console.error('Error in handleFutureDueRowSelection:', error);
		}
	}

    handleFutureDuePreviousPage() {
        if (this.isFutureDuePreviousPageDisabled) return;
        this.futureDuePageNumber = this.futureDuePageNumber - 1;
        this.dispatchEvent(new CustomEvent ('pagenavigate', {
            bubbles: true,
            composed: true,
            detail: { category: 'futureDue', pageNumber: this.futureDuePageNumber }
        }));
    }

    handleFutureDueNextPage() {
        if (this.isFutureDueNextPageDisabled) return;
        this.futureDuePageNumber = this.futureDuePageNumber + 1;
        this.dispatchEvent(new CustomEvent ('pagenavigate', {
            bubbles: true,
            composed: true,
            detail: { category: 'futureDue', pageNumber: this.futureDuePageNumber }
        }));
    }

    handleOpenFutureDueBulkActionModal(event) {
        event.stopPropagation();
        this.modals.futureDueBulkAction = true;
    }

    handleSendFutureDuePortalLink() {
        this.handleSendPortalLink(this.selectedFutureDueRows, 'futureDue');
    }
    // **********************************************************************
    // END --- LOGICAL FUNCTIONS FOR FUTURE DUE SECTION --- END
    // **********************************************************************

    //    ###################### SECTION BREAKER ######################
    // ######################### SECTION BREAKER ############################
    //    ###################### SECTION BREAKER ######################

    // **********************************************************************
    // START --- COMMON FUNCTIONS FOR ALL SECTIONS --- START
    // **********************************************************************
    handleToggleIcon(toggleFlag){
        if (toggleFlag) {
            return 'utility:up';
        } else {
            return 'utility:down';
        }
    }

    handleSendPortalLink(selectedRows, category) {
		this.handleCloseBulkActionModal();
		this.sendPortalLinks(selectedRows, category);
	}

    handleCloseBulkActionModal() {
		this.modals.dueTodayBulkAction = false;
        this.modals.overDueBulkAction = false;
        this.modals.futureDueBulkAction = false;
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

    handleRefreshData() {
        this.dueTodayPageNumber = 1;
        this.overDuePageNumber = 1;
        this.futureDuePageNumber = 1;
        this.dispatchEvent(new CustomEvent ('refreshdata', {
            bubbles: true,
            composed: true,
            detail: {
                message: 'Data refresh requested',
                timestamp: new Date().toISOString()
            }
        }));
    }
    // **********************************************************************
    // END --- COMMON FUNCTIONS FOR ALL SECTIONS --- END
    // **********************************************************************
}