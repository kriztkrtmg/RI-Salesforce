import { api, LightningElement, track } from 'lwc';
import sendPortalLinks from '@salesforce/apex/RI_RenewalPipelineExtractor.sendPortalLinks';
import updateFollowUp from '@salesforce/apex/RI_PolicyPipelineExtractor.updateFollowUp';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Ri_RenewalAccordion extends LightningElement {

    // Properties for Due Today Section
    @api dueToday;
    @api totalDueTodayCount;
    @track selectedDueTodayRows = [];
    openDueToday = true;
    dueTodayPageNumber = 1;
    get selectedDueTodayRowsLength() {
        return this.selectedDueTodayRows.length;
    }

    // Properties for Over Due Section
    @api overDue;
    @api totalOverDueCount;
    @track selectedOverDueRows = [];
    openOverDue = false;
    overDuePageNumber = 1;
    get selectedOverDueRowsLength() {
        return this.selectedOverDueRows.length;
    }

    // Properties for Future Due Section
    @api futureDue;
    @api totalFutureDueCount;
    @track selectedFutureDueRows = [];
    openFutureDue = false;
    futureDuePageNumber = 1;
    get selectedFutureDueRowsLength() {
        return this.selectedFutureDueRows.length;
    }

    // Common Properties for All Sections
    @api loading;
    @api pageSize;
    @track showBulkResultModal = false;
    @track bulkActionResult = null;
    @track currentBulkActionCategory = null; // 'dueToday', 'overDue', 'futureDue', or null
    @track isUpdateFollowUpModalOpen = false;
    @track selectedPoliciesForBulkUpdateFollowUp = [];

    // Controls the opening and closing of the accordion sections
    handleSectionToggle(event) {
        const { category } = event.detail;
        if (category === 'dueToday') {
            this.openDueToday = !this.openDueToday;
            if (this.openDueToday) {
                this.openOverDue = false;
                this.selectedOverDueRows = [];
                this.openFutureDue = false;
                this.selectedFutureDueRows = [];
            } else {
                this.selectedDueTodayRows = [];
            }
        } else if (category === 'overDue') {
            this.openOverDue = !this.openOverDue;
            if (this.openOverDue) {
                this.openDueToday = false;
                this.selectedDueTodayRows = [];
                this.openFutureDue = false;
                this.selectedFutureDueRows = [];
            } else {
                this.selectedOverDueRows = [];
            }
        } else if (category === 'futureDue') {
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
    }
    
    // Controls the pagination of the accordion sections
    handleSectionPageNavigate(event) {
        const { category, method } = event.detail;
        let pageNumberValue = 1; // Default value
        if (category === 'dueToday') {
            if (method === 'previousPage') {
                this.dueTodayPageNumber = this.dueTodayPageNumber - 1;
            } else if (method === 'nextPage') {
                this.dueTodayPageNumber = this.dueTodayPageNumber + 1;
            }
            pageNumberValue = this.dueTodayPageNumber;
        } else if (category === 'overDue') {
            if (method === 'previousPage') {
                this.overDuePageNumber = this.overDuePageNumber - 1;
            } else if (method === 'nextPage') {
                this.overDuePageNumber = this.overDuePageNumber + 1;
            }
            pageNumberValue = this.overDuePageNumber;
        } else if (category === 'futureDue') {
            if (method === 'previousPage') {
                this.futureDuePageNumber = this.futureDuePageNumber - 1;
            } else if (method === 'nextPage') {
                this.futureDuePageNumber = this.futureDuePageNumber + 1;
            }
            pageNumberValue = this.futureDuePageNumber;
        }
        this.dispatchEvent(new CustomEvent ('pagenavigate', {
            bubbles: true,
            composed: true,
            detail: {
                category: category,
                pageNumber: pageNumberValue
            }
        }));
    }

    // Controls the selection of the rows in the accordion sections
    handleRowSelection(event) {
        const { category, rows } = event.detail;
        if (category === 'dueToday') {
            this.selectedDueTodayRows = rows.map(row => row.Id);
        } else if (category === 'overDue') {
            this.selectedOverDueRows = rows.map(row => row.Id);
        } else if (category === 'futureDue') {
            this.selectedFutureDueRows = rows.map(row => row.Id);
        } else {
            console.error('Invalid category in row selection event:', category);
        }
    }
    
    // Controls the opening of the bulk action modal
    get isBulkActionModalOpen() {
        return this.currentBulkActionCategory !== null;
    }

    handleOpenBulkActionModal(event) {
        event.stopPropagation();
        const { category } = event.detail;
        this.currentBulkActionCategory = category;
    }

    handleCloseBulkActionModal() {
		this.currentBulkActionCategory = null;
	}

    handleSendPortalLink() {
        const category = this.currentBulkActionCategory;
        if (!category) {
            this.showToast('Warning', 'Please select at least one policy for bulk action.', 'warning');
            return;
        }
        let selectedRows;
        if (category === 'dueToday') {
            selectedRows = this.selectedDueTodayRows;
        } else if (category === 'overDue') {
            selectedRows = this.selectedOverDueRows;
        } else if (category === 'futureDue') {
            selectedRows = this.selectedFutureDueRows;
        }
		this.handleCloseBulkActionModal();
		this.sendPortalLinks(selectedRows, category);
	}

    openUpdateFollowUpModal() {
        const category = this.currentBulkActionCategory;
        if (!category) {
            this.showToast('Warning', 'Please select at least one policy for bulk action.', 'warning');
            return;
        }
        let selectedRows;
        let fullDataArray = [];
        if (category === 'dueToday') {
            selectedRows = this.selectedDueTodayRows;
            fullDataArray = this.dueToday;
        } else if (category === 'overDue') {
            selectedRows = this.selectedOverDueRows;
            fullDataArray = this.overDue;
        } else if (category === 'futureDue') {
            selectedRows = this.selectedFutureDueRows;
            fullDataArray = this.futureDue;
        }

        if (!selectedRows || selectedRows.length === 0) {
            this.showToast('Warning', 'Please select at least one policy to update follow up.', 'warning');
            return;
        }

        const selectedPolicies = fullDataArray.filter(policy => selectedRows.includes(policy.Id));
        this.isUpdateFollowUpModalOpen = true;
        this.selectedPoliciesForBulkUpdateFollowUp = selectedPolicies;
    }

    async handleUpdateFollowUp(event) {
        this.loading = true;
        const category = this.currentBulkActionCategory;
        const updateFollowUpData = event.detail.updateFollowUpData;
        try {
            await updateFollowUp({
                requestDto: updateFollowUpData,
            });
            this.showToast(
                'Success',
                'Follow up updated successfully',
                'success'
            );
            if (category === 'dueToday') {
                this.selectedDueTodayRows = [];
            }
            if (category === 'overDue') {
                this.selectedOverDueRows = [];
            }
            if (category === 'futureDue') {
                this.selectedFutureDueRows = [];
            }
            console.log('Clearing table selection for category:', category);
			this.clearTableSelection(category);
            this.handleCloseUpdateFollowUpModal();
            this.handleRefreshData();
        } catch (error) {
            this.showToast(
                'Error',
                'Error updating follow up: ' + (error?.body?.message || error?.message || 'Unknown error'),
                'error'
            );
        } finally {
            this.loading = false;
        }
	}

    handleCloseUpdateFollowUpModal() {
        this.isUpdateFollowUpModalOpen = false;
        this.selectedPoliciesForBulkUpdateFollowUp = [];
        this.handleCloseBulkActionModal();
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
            // Query for accordion section components
            const sections = this.template.querySelectorAll('c-ri-_-renewal-accordion-section');
            const sectionComponent = Array.from(sections).find(
                // section.category because we used category param for renewalAccordionSection lwc
                section => section.category === category
            );
            if (sectionComponent && typeof sectionComponent.clearTableSelection === 'function') {
                // Call renewalAccordionSection's clearTableSelection method to clear the table selection
                sectionComponent.clearTableSelection();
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

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }
}