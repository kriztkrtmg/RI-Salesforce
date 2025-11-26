/**
 * @description       : Landing page for Lead Bank pipeline with pill-based filters and data table
 * @author            : Sumee
 * @group             : Lead Bank
 */
import { LightningElement, track } from 'lwc';
import getLeadBankPipelineData from '@salesforce/apex/RI_LeadBankPipelineController.getLeadBankPipelineData';
import getLeadBankPipelineCounts from '@salesforce/apex/RI_LeadBankPipelineController.getLeadBankPipelineCounts';
import checkLeadAdminAccess from '@salesforce/apex/RI_LeadBankPipelineController.checkLeadAdminAccess';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import USER_ID from '@salesforce/user/Id';

export default class Ri_LeadPipelineLandingPage extends NavigationMixin(LightningElement) {
    @track leads = [];
    @track summary = {};
    @track loading = false;
    @track error = null;
    pageSize = 25;
    pageNumber = 1;
    totalRecords = 0;
    totalPages = 0;
    @track filters = {
        ownership: '', // Will be updated after permission check
        statuses: [],
        search: '',
        effectiveDateFromFilter: '',
        effectiveDateToFilter: '',
        addedDateFromFilter: '',
        addedDateToFilter: '',
        lobFilter: [],
        riskStateFilter: [],
        tagFilter: [],
        statusFilter: []
    };
    @track activeFilterSections = [];

    currentUserId = USER_ID;
    searchDebounceTimeout = null;
    sortBy;
    sortDirection;
    @track modals = {
        filter: false,
        addNew: false,
        assign: false,
        claim: false
    };
    hasLeadAdminAccess = false;
    rowId = null;
    actionRow = null;

    get ownershipOptions() {
        if (this.hasLeadAdminAccess) {
            // Lead Admin: Unassigned and Assigned
            return [
                { label: 'Unassigned', value: 'unassigned'},
                { label: 'Assigned', value: 'assigned'}
            ];
        } else {
            // Normal User: Assigned and Claimed
            return [
                { label: 'Assigned', value: 'assigned'},
                { label: 'Claimed', value: 'claimed'}
            ];
        }
    }

    get ownershipOptionsWithSelection() {
        return this.ownershipOptions.map(opt => ({
            ...opt,
            isSelected: opt.value === this.filters.ownership,
            dynamicClass: this.getOwnershipClass(opt.value === this.filters.ownership),
            count: this.getOwnershipCount(opt.value)
        }));
    }

    get tableHeightClass() {
        return 'table-container filters-open';
    }

    /**
     * @description Checks if sensitive columns (Account, Email, Phone) should be shown
     * For admin users: always show
     * For non-admin users: only show if they have at least one claimed lead (with visible data)
     */
    get shouldShowSensitiveColumns() {
        if (this.hasLeadAdminAccess) {
            return true;
        }
        
        // For non-admin users, check if any lead has been claimed (has accountName, email, or phone data)
        return this.leads && this.leads.some(lead => 
            lead.accountName != null || lead.email != null || lead.phone != null
        );
    }

    get columns() {
        const baseColumns = [];
        
        // Add Tag column first
        baseColumns.push({
            label: 'Tag',
            fieldName: 'leadBankTag',
            type: 'customTag',
            initialWidth: 130,
            sortable: false,
            typeAttributes: {
                tagValue: { fieldName: 'leadBankTag' }
            }
        });
        
        // Define view conditions
        const isNonAdminAssigned = !this.hasLeadAdminAccess && this.filters.ownership === 'assigned';
        const isAdminAssigned = this.hasLeadAdminAccess && this.filters.ownership === 'assigned';
        const isAdminUnassigned = this.hasLeadAdminAccess && this.filters.ownership === 'unassigned';
        const isNonAdminClaimed = !this.hasLeadAdminAccess && this.filters.ownership === 'claimed';
        
        // Add Policy column - clickable for admin users, show for non-admin in Claimed tab only
        if (this.hasLeadAdminAccess) {
            // Admin users: Always show clickable Policy column
            baseColumns.push({
                label: 'Policy',
                fieldName: 'policyUrl',
                type: 'url',
                initialWidth: 150,
                sortable: false,
                typeAttributes: {
                    label: { fieldName: 'Name' },
                    target: '_blank'
                }
            });
        } else if (!isNonAdminAssigned) {
            // Non-admin users: Show Policy column in Claimed tab (not in Assigned tab)
            baseColumns.push({
                label: 'Policy',
                fieldName: 'Name',
                type: 'text',
                sortable: false,
            });
        }
        
        // Add Department column - only in Admin Assigned and Unassigned tabs
        if (isAdminAssigned || isAdminUnassigned) {
            baseColumns.push({
                label: 'Department',
                fieldName: 'department',
                type: 'text',
                initialWidth: 130,
                sortable: false,
                cellAttributes: { alignment: 'left' }
            });
        }
        
        // Add Policy Type column - only in Non-admin Assigned tab
        if (isNonAdminAssigned) {
            baseColumns.push({
                label: 'Policy Type',
                fieldName: 'policyType',
                type: 'text',
                sortable: false
            });
        }
        
        // Add common columns
        baseColumns.push(
            { label: 'Risk State', fieldName: 'riskState', type: 'text', sortable: false },
            { label: 'Effective Date', fieldName: 'Effective_Date__c', type: 'date', sortable: true }
        );
        
        // Add Email column only if shouldShowSensitiveColumns is true
        if (this.shouldShowSensitiveColumns) {
            baseColumns.push({ label: 'Email', fieldName: 'email', type: 'email', sortable: false });
        }
        
        // Add common columns
        baseColumns.push(
            { label: 'Target Premium', fieldName: 'targetPremium', type: 'currency', sortable: true, typeAttributes: { currencyCode: 'USD' }, cellAttributes: { alignment: 'left' }}
        );
        
        // Add Phone column only if shouldShowSensitiveColumns is true
        if (this.shouldShowSensitiveColumns) {
            baseColumns.push({ label: 'Phone', fieldName: 'phone', type: 'phone', sortable: false });
        }
        
        // Add remaining common columns (conditionally for non-admin users)
        // For non-admin users: Hide Added Date, Source, Status in Assigned tab; Hide Added Date in Claimed tab
        // isNonAdminClaimed already defined above
        
        // Added Date: Hide for non-admin in both Assigned and Claimed tabs
        if (!isNonAdminAssigned && !isNonAdminClaimed) {
            baseColumns.push({ label: 'Added Date', fieldName: 'createdDate', type: 'date', sortable: true });
        }
        
        // Source and Status: Hide only for non-admin in Assigned tab (show in Claimed tab)
        if (!isNonAdminAssigned) {
            baseColumns.push(
                { label: 'Source', fieldName: 'ReferralSource', type: 'text', sortable: false },
                { label: 'Status', fieldName: 'Status__c', type: 'text', sortable: false }
            );
        }

        // Add Lead Status column after Status column for admin only (but not in Unassigned view)
        if (this.hasLeadAdminAccess && this.filters.ownership !== 'unassigned') {
            baseColumns.push({
                label: 'Lead Status',
                fieldName: 'isClaimed',
                type: 'customStatus',
                initialWidth: 150,
                sortable: true,
                typeAttributes: {
                    isClaimed: { fieldName: 'isClaimed' },
                    claimDate: { fieldName: 'claimDate' }
                }
            });
        }

        // Add Owner column (hide for non-admin in Assigned and Claimed tabs)
        if (!isNonAdminAssigned && !isNonAdminClaimed) {
            baseColumns.push(
                { label: 'Owner', fieldName: 'ownerName', type: 'text', sortable: false }
            );
        }

        // Add Assigned To column (but not in Unassigned admin view, and hide for non-admin in Assigned tab)
        if (!(this.hasLeadAdminAccess && this.filters.ownership === 'unassigned') && !isNonAdminAssigned) {
            baseColumns.push(
                { label: 'Assigned To', fieldName: 'assignedToName', type: 'text', sortable: false }
            );
        }

        // Add Assigned Window column
        // Show for: Admin "Assigned" tab, Normal user "Assigned" view
        const shouldShowAssignedWindow = 
            (this.hasLeadAdminAccess && this.filters.ownership === 'assigned') ||
            (!this.hasLeadAdminAccess && this.filters.ownership === 'assigned');
        
        if (shouldShowAssignedWindow) {
            baseColumns.push({
                label: 'Assigned Window',
                fieldName: 'assignedWindow',
                type: 'date',
                sortable: false,
                initialWidth: 130
            });
        }

        // Add Actions column
        baseColumns.push(
            { label: 'Actions', type: 'customAction', fixedWidth: 100, sortable: false, typeAttributes: { rowId: { fieldName: 'Id' }, actionButtons: { fieldName: 'actionButtons' } } }
        );

        return baseColumns;
    }
    // Getter for filter summary chips to display on landing page
    get filterSummaryChips() {
        const chips = [];
        
        // Effective Date
        if (this.filters.effectiveDateFromFilter || this.filters.effectiveDateToFilter) {
            const from = this.filters.effectiveDateFromFilter || 'Any';
            const to = this.filters.effectiveDateToFilter || 'Any';
            chips.push({
                // label: `Effective Date: ${from} - ${to}`,
                label: 'Effective Date',
                key: 'effectiveDate',
                type: 'dateRange'
            });
        }

        // Added Date
        if (this.filters.addedDateFromFilter || this.filters.addedDateToFilter) {
            const from = this.filters.addedDateFromFilter || 'Any';
            const to = this.filters.addedDateToFilter || 'Any';
            chips.push({
                // label: `Added Date: ${from} - ${to}`,
                label: 'Added Date',
                key: 'addedDate',
                type: 'dateRange'
            });
        }

        // LOB
        if (this.filters.lobFilter && this.filters.lobFilter.length > 0) {
            chips.push({
                // label: `LOB: ${this.filters.lobFilter.join(', ')}`,
                label: 'Policy Type',
                key: 'lob',
                type: 'multiSelect'
            });
        }

        // Risk State
        if (this.filters.riskStateFilter && this.filters.riskStateFilter.length > 0) {
            chips.push({
                // label: `Risk State: ${this.filters.riskStateFilter.join(', ')}`,
                label: 'Risk State',
                key: 'riskState',
                type: 'multiSelect'
            });
        }

        // Tag
        if (this.filters.tagFilter && this.filters.tagFilter.length > 0) {
            chips.push({
                // label: `Tag: ${this.filters.tagFilter.join(', ')}`,
                label: 'Tag',
                key: 'tag',
                type: 'multiSelect'
            });
        }

        // Status
        if (this.filters.statusFilter && this.filters.statusFilter.length > 0) {
            chips.push({
                // label: `Status: ${this.filters.statusFilter.join(', ')}`,
                label: 'Status',
                key: 'status',
                type: 'multiSelect'
            });
        }

        return chips;
    }

    get hasActiveFilters() {
        return this.filterSummaryChips.length > 0;
    }

    get isPreviousPageDisabled() {
        return this.pageNumber <= 1 || this.loading;
    }

    get isNextPageDisabled() {
        return this.pageNumber >= this.totalPages || this.loading;
    }

    /**
     * @description Gets active filter sections based on current filters
     */
    getActiveFilterSections() {
        const sections = [];
        if (this.filters.effectiveDateFromFilter || this.filters.effectiveDateToFilter) {
            sections.push('effectiveDate');
        }
        if (this.filters.addedDateFromFilter || this.filters.addedDateToFilter) {
            sections.push('addedDate');
        }
        if (this.filters.lobFilter && this.filters.lobFilter.length > 0) {
            sections.push('lob');
        }
        if (this.filters.riskStateFilter && this.filters.riskStateFilter.length > 0) {
            sections.push('riskState');
        }
        if (this.filters.tagFilter && this.filters.tagFilter.length > 0) {
            sections.push('tag');
        }
        if (this.filters.statusFilter && this.filters.statusFilter.length > 0) {
            sections.push('status');
        }
        return sections;
    }

    connectedCallback() {
        this.checkPermission().then(() => {
            this.init();
        }).catch(error => {
            this.error = 'Unable to verify user permissions.'
            this.loading = false;
        });
    }

    async checkPermission() {
        try {
            this.hasLeadAdminAccess = await checkLeadAdminAccess();
            console.log('hasLeadAdminAccess', this.hasLeadAdminAccess);
            this.filters.ownership = this.hasLeadAdminAccess ? 'unassigned' : 'assigned';
        } catch (error) {
            throw new Error('Permission check failed: ' + (error.body?.message || error.message));
        }
    }

    async init() {
        await this.executeWithLoading(async () => {
            await Promise.all([this.fetchTotalCount(), this.loadData(), this.loadCounts()]);
        });
	}

    async executeWithLoading(asyncFunction) {
		this.loading = true;
		this.error = null;
		try {
			await asyncFunction();
        } catch (error) {
            this.error = this.extractErrorMessage(error);
            this.leads = [];
		} finally {
			this.loading = false;
		}
	}

    extractErrorMessage(err) {
		return (err && err.body && err.body.message) ||
			(err && err.message) ||
			"An error occurred while loading data";
	}

    async fetchTotalCount() {
        try {
            // Use the existing getLeadBankPipelineCounts to get total count
            // We'll use the ownership-specific count based on current filter
            const counts = await getLeadBankPipelineCounts();
            
            // Determine which count to use based on current ownership filter
            if (this.hasLeadAdminAccess) {
                if (this.filters.ownership === 'assigned') {
                    this.totalRecords = counts.assigned || 0;
                } else if (this.filters.ownership === 'unassigned') {
                    this.totalRecords = counts.unassigned || 0;
                } else {
                    // Default to total for admin
                    this.totalRecords = counts.total || 0;
                }
            } else {
                if (this.filters.ownership === 'claimed') {
                    this.totalRecords = counts.claimed || 0;
                } else if (this.filters.ownership === 'assigned') {
                    this.totalRecords = counts.assigned || 0;
                } else {
                    // Default to assigned for producer
                    this.totalRecords = counts.assigned || 0;
                }
            }
            
            this.totalPages = Math.ceil(this.totalRecords / this.pageSize);
        } catch (err) {
            console.error('Error fetching count:', err);
            this.totalRecords = 0;
            this.totalPages = 0;
        }
    }

    async loadData() {
		this.loading = true;
		this.error = null;
        try {
            const params = {
                searchTerm: this.filters.search,
                ownership: this.filters.ownership,
                statuses: this.filters.statuses,
                effectiveDateFromFilter: this.filters.effectiveDateFromFilter,
                effectiveDateToFilter: this.filters.effectiveDateToFilter,
                addedDateFromFilter: this.filters.addedDateFromFilter,
                addedDateToFilter: this.filters.addedDateToFilter,
                lobFilter: this.filters.lobFilter,
                riskStateFilter: this.filters.riskStateFilter,
                tagFilter: this.filters.tagFilter,
                statusFilter: this.filters.statusFilter,
                pageSize: this.pageSize,
                pageNumber: this.pageNumber
            };
            const data = await getLeadBankPipelineData({ params: params });
            // Add action buttons to each lead based on assignment status
            this.leads = (data || []).map(lead => ({
                ...lead,
                actionButtons: this.getActionButtons(lead)
            }));
        } catch (err) {
            console.error("Error loading data:", err);
            throw err
		} finally {
            this.loading = false;
        }
	}

    getActionButtons(lead) {
        const buttons = [];
        
        if (this.hasLeadAdminAccess) {
            // Lead Admin: Show "Assign" button for unassigned leads
            if (!lead.assignedTo) {
                buttons.push({
                    label: 'Assign',
                    eventName: 'assign'
                });
            } else if (this.filters.ownership === 'assigned') {
                // In "Assigned" view: Check if lead is claimed
                if (lead.isClaimed) {
                    // If claimed, show "View" button instead of "Re-Assign"
                    buttons.push({
                        label: 'View',
                        eventName: 'view'
                    });
                } else {
                    // If not claimed, show "Re-Assign" button
                    buttons.push({
                        label: 'Re-Assign',
                        eventName: 're-assign'
                    });
                }
            }
        } else {
            // Producer view
            if (this.filters.ownership === 'assigned') {
                // In "Assigned" view: Show "Claim" button for all leads
                buttons.push({
                    label: 'Claim',
                    eventName: 'claim'
                });
            } else if (this.filters.ownership === 'claimed') {
                // In "Claimed" view: Show "View" button for all leads
                buttons.push({
                    label: 'View',
                    eventName: 'view'
                });
            }
        }
        
        return buttons;
    }

    async loadCounts() {
        try {
            this.summary = await getLeadBankPipelineCounts();
        } catch (err) {
            console.error("Error loading counts:", err);
            this.summary = {};
            throw err
        }
    }

    getOwnershipClass(isSelected) {
        return isSelected ? 'pill-selected' : 'pill-unselected';
    }

    async handleOwnershipFilter(event) {
        const value = event.target.dataset.value || event.target.closest('button')?.dataset.value;
        if (value !== undefined) {
            // Toggle the ownership filter
            if (this.filters.ownership === value) {
                this.filters.ownership = '';
            } else {
                this.filters.ownership = value;
            }
            // Clear status filters when ownership changes
            this.filters.statuses = [];
            this.pageNumber = 1; // Reset to first page when filter changes
            await this.init();
        }
	}

    async handleSearch(event) {
        const { searchTerm } = event.detail;
        this.filters.search = searchTerm;
        this.pageNumber = 1; // Reset to first page when search changes
        await this.init();
    }

    handleSort(event) {
        const { fieldName, sortDirection } = event.detail;
        // Find column by fieldName
        const column = this.columns.find(col => col.fieldName === fieldName);
        
        if (column && column.sortable) {
            this.sortBy = fieldName;
            this.sortDirection = sortDirection;
            this.sortData(fieldName, sortDirection);
        }
    }

    sortData(fieldName, direction) {
        // Clone the data to avoid mutating the original
        const data = [...this.leads];
        
        // Sort the data
        data.sort((a, b) => {
            let aValue = a[fieldName];
            let bValue = b[fieldName];
            
            // Handle boolean values (for isClaimed field)
            if (typeof aValue === 'boolean' || typeof bValue === 'boolean') {
                aValue = aValue === true ? 1 : (aValue === false ? 0 : -1);
                bValue = bValue === true ? 1 : (bValue === false ? 0 : -1);
            }
            
            // Handle null/undefined values
            if (aValue === null || aValue === undefined) aValue = '';
            if (bValue === null || bValue === undefined) bValue = '';
            
            // Handle currency values (remove $ and commas)
            if (typeof aValue === 'string' && aValue.includes('$')) {
                aValue = parseFloat(aValue.replace(/[$,]/g, '')) || 0;
                bValue = parseFloat(bValue.replace(/[$,]/g, '')) || 0;
            }
            
            // Handle date values
            if (aValue instanceof Date) {
                aValue = aValue.getTime();
                bValue = bValue instanceof Date ? bValue.getTime() : 0;
            }
            
            // Handle string comparison
            if (typeof aValue === 'string') {
                aValue = aValue.toLowerCase();
                bValue = bValue.toLowerCase();
            }
            
            // Compare values
            if (aValue < bValue) {
                return direction === 'asc' ? -1 : 1;
            } else if (aValue > bValue) {
                return direction === 'asc' ? 1 : -1;
            }
            return 0;
        });
        
        this.leads = data;
    }

    handleAddNew() {
        this.modals.addNew = true;
    }

    handleCloseAddNewModal() {
        this.modals.addNew = false;
    }

    async handleLeadCreated(event) {
        this.modals.addNew = false;
        await this.init();
    }

    handleOpenFilterModal() {
        this.modals.filter = true;
    }

    handleCloseFilterModal() {
        this.modals.filter = false;
    }

    async handleFilterChange(event) {
        const filterChanges = event.detail?.filters || event.detail;

        // Create a new filters object to trigger reactivity
        this.filters = {
            ...this.filters,
            ...filterChanges
        };
        
        // Update active filter sections
        this.activeFilterSections = this.getActiveFilterSections();
        
        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init();
    }

    handleActiveSectionsChange(event) {
        this.activeFilterSections = event.detail.activeSections;
    }

    async handleResetFilters() {
        // Reset to default filters based on user role
        this.filters = {
            ownership: this.hasLeadAdminAccess ? 'unassigned' : 'assigned',
            statuses: [],
            search: '',
            effectiveDateFromFilter: '',
            effectiveDateToFilter: '',
            addedDateFromFilter: '',
            addedDateToFilter: '',
            lobFilter: [],
            riskStateFilter: [],
            tagFilter: [],
            statusFilter: []
        };
        this.activeFilterSections = [];
        this.pageNumber = 1; // Reset to first page when filters are reset
        await this.init();
    }

    /**
     * @description Navigates to the previous page
     */
    async handlePreviousPage() {
        if (this.isPreviousPageDisabled) return;
        await this.navigateToPage(this.pageNumber - 1);
    }

    /**
     * @description Navigates to the next page
     */
    async handleNextPage() {
        if (this.isNextPageDisabled) return;
        await this.navigateToPage(this.pageNumber + 1);
    }

    /**
     * @description Navigates to a specific page
     * @param {number} pageNumber - The page number to navigate to
     */
    async navigateToPage(pageNumber) {
        this.loading = true;
        this.error = null;
        try {
            this.pageNumber = pageNumber;
            await this.loadData();
        } catch (err) {
            this.error = this.extractErrorMessage(err);
            this.leads = [];
        } finally {
            this.loading = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    getOwnershipCount(ownership) {
        if (!this.summary) return 0;
        
        switch (ownership) {
            case 'assigned':
                return this.summary.assigned || 0;
            case 'unassigned':
                return this.summary.unassigned || 0;
            case 'claimed':
                // For producers, "claimed" shows leads that have been claimed
                return this.summary.claimed || 0;
            default:
                return 0;
        }
    }

    handleActionEvent(event) {
        event.stopPropagation();
        this.rowId = event.detail.rowId;
        this.actionRow = this.leads.find(lead => lead.Id === event.detail.rowId);

        switch (event.detail.eventName) {
            case 'assign':
            case 're-assign':
                this.handleOpenAssignModal(event.detail.eventName);
                break;
            case 'claim':
                this.handleOpenClaimModal();
                break;
            case 'view':
                this.handleViewLead();
                break;
            default:
                break;
        }
    }

    handleOpenAssignModal(assignType) {
        this.modals.assign = true;
        this.assignType = assignType || 'assign';
    }

    handleCloseAssignModal() {
        this.modals.assign = false;
        this.rowId = null;
        this.actionRow = null;
    }

    async handleAssignSuccess(event) {
        this.modals.assign = false;
        this.rowId = null;
        this.actionRow = null;
        // Reload data to reflect the assignment
        await this.init();
    }

    handleOpenClaimModal() {
        this.modals.claim = true;
    }

    handleCloseClaimModal() {
        this.modals.claim = false;
        this.rowId = null;
        this.actionRow = null;
    }

    async handleClaimSuccess(event) {
        this.modals.claim = false;
        this.rowId = null;
        this.actionRow = null;
        // Switch to "claimed" view for producers
        if (!this.hasLeadAdminAccess) {
            this.filters.ownership = 'claimed';
        }
        // Reload data to reflect the claim
        await this.init();
    }

    handleViewLead() {
        if (!this.rowId) return;
        
        // Navigate to the policy record
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.rowId,
                actionName: 'view'
            }
        });
    }
}
