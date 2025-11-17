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

    // Properties for Renewed Section
    @api renewedData;
    @api totalRenewedCount;
    @track selectedRenewedRows = [];
    openRenewed = false;
    renewedPageNumber = 1;
    

    // Common Properties for All Sections
    @api loading;
    @api pageSize;
    @track showBulkResultModal = false;
    @track bulkActionResult = null;
    @track currentBulkActionCategory = null; // 'dueToday', 'overDue', 'futureDue', or null
    @track isUpdateFollowUpModalOpen = false;
    @track selectedPoliciesForBulkUpdateFollowUp = [];

    // ============================================
    // CONFIGURATION: Single Source of Truth
    // ============================================
    CATEGORIES = {
        dueToday: {
            openKey: 'openDueToday',
            selectedRowsKey: 'selectedDueTodayRows',
            pageNumberKey: 'dueTodayPageNumber',
            dataKey: 'dueToday',
            totalCountKey: 'totalDueTodayCount'
        },
        overDue: {
            openKey: 'openOverDue',
            selectedRowsKey: 'selectedOverDueRows',
            pageNumberKey: 'overDuePageNumber',
            dataKey: 'overDue',
            totalCountKey: 'totalOverDueCount'
        },
        futureDue: {
            openKey: 'openFutureDue',
            selectedRowsKey: 'selectedFutureDueRows',
            pageNumberKey: 'futureDuePageNumber',
            dataKey: 'futureDue',
            totalCountKey: 'totalFutureDueCount'
        },
        renewed: {
            openKey: 'openRenewed',
            selectedRowsKey: 'selectedRenewedRows',
            pageNumberKey: 'renewedPageNumber',
            dataKey: 'renewedData',
            totalCountKey: 'totalRenewedCount'
        }
    };

    // ============================================
    // COMPUTED PROPERTIES (Getters)
    // ============================================
    get selectedDueTodayRowsLength() {
        return this.selectedDueTodayRows.length;
    }

    get selectedOverDueRowsLength() {
        return this.selectedOverDueRows.length;
    }

    get selectedFutureDueRowsLength() {
        return this.selectedFutureDueRows.length;
    }

    get selectedRenewedRowsLength() {
        return this.selectedRenewedRows.length;
    }

    get isBulkActionModalOpen() {
        return this.currentBulkActionCategory !== null;
    }

    // Accordion Section Toggle Handler
    handleSectionToggle(event) {
        const { category } = event.detail;
        const config = this.CATEGORIES[category];
        if (!config) {
            console.error('Invalid category:', category);
            return;
        }

        // Toggle the current section
        const isOpen = !this[config.openKey];
        this[config.openKey] = isOpen;
        if (isOpen) {
            // Close all other sections and clear their selections
            this._closeOtherSections(category);
        } else {
            // Clear only this section's selection
            this[config.selectedRowsKey] = [];
        }
    }

    _closeOtherSections(exceptCategory) {
        Object.entries(this.CATEGORIES).forEach(([categoryKey, config]) => {
            if (categoryKey !== exceptCategory) {
                this[config.openKey] = false;
                this[config.selectedRowsKey] = [];
            }
        });
    }

    _validateCategorySelection(category) {
        if(!category) {
            this.showToast('Warning', 'Please select at least one policy for bulk action.', 'warning');
            return false;
        }
        return true;
    }

    _getSelectedRows(category) {
        const config = this.CATEGORIES[category];
        return config ? this[config.selectedRowsKey] : [];
    }

    _clearSelectedRows(category) {
        const config = this.CATEGORIES[category];
        if (config) {
            this[config.selectedRowsKey] = [];
        }
    }

    _getDataArray(category) {
        const config = this.CATEGORIES[category];
        return config ? this[config.dataKey] : [];
    }

    handleSectionPageNavigate(event) {
        const { category, method } = event.detail;
        const config = this.CATEGORIES[category];

        if (!config) {
            console.error('Invalid category:', category);
            return;
        }

        // Update page number
        const delta = method === 'previousPage' ? -1 : method === 'nextPage' ? 1 : 0;
        this[config.pageNumberKey] += delta;

        this.dispatchEvent(new CustomEvent ('pagenavigate', {
            bubbles: true,
            composed: true,
            detail: {
                category: category,
                pageNumber: this[config.pageNumberKey]
            }
        }));
    }

    handleRowSelection(event) {
        const { category, rows } = event.detail;
        const config = this.CATEGORIES[category];
        if (!config) {
            console.error('Invalid category in row selection event:', category);
            return;
        }
        this[config.selectedRowsKey] = rows.map(row => row.Id);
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
        if (!this._validateCategorySelection(category)) {
            return;
        }
        const selectedRows = this._getSelectedRows(category);
		this.handleCloseBulkActionModal();
		this.sendPortalLinks(selectedRows, category);
	}

    openUpdateFollowUpModal() {
        const category = this.currentBulkActionCategory;
        if (!this._validateCategorySelection(category)) {
            return;
        }

        const selectedRows = this._getSelectedRows(category);
        const fullDataArray = this._getDataArray(category);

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
            this._clearSelectedRows(category);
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

            this._clearSelectedRows(category);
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
        Object.values(this.CATEGORIES).forEach(config => {
            this[config.pageNumberKey] = 1;
        });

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