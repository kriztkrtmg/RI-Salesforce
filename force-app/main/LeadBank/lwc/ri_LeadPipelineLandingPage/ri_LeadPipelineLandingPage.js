import { LightningElement, track } from 'lwc';

const DEFAULT_PAGE_SIZE = 25;
const DEFAULT_FILTERS = {
    limitSize: null,
    offsetSize: null,
    searchTerm: '',
    effectiveDateFromFilter: '',
    effectiveDateToFilter: '',
    addedDateFromFilter: '',
    addedDateToFilter: '',
    lobFilter: [],
    riskStateFilter: [],
    tagFilter: [],
    statusFilter: []
};

export default class Ri_LeadPipelineLandingPage extends LightningElement {
    // Create cache utilities for lead pipeline
    // cacheUtils = createCacheUtils({
    //     saveUserFilters,
    //     loadUserFilters,
    //     clearUserFilters,
    //     getCacheStats
    // }, 'LeadPipeline');

    // For admin, we need both unassigned and assigned leads
    // For non-admin, we only need assigned leads
    @track unassignedLead = [];
    totalUnassignedLeadCount = 0;
    @track selectedUnassignedLeadRows = [];
    unassignedLeadPageNumber = 1;

    @track assignedLead = [];
    totalAssignedLeadCount = 0;
    @track selectedAssignedLeadRows = [];
    assignedLeadPageNumber = 1;

    pageSize = DEFAULT_PAGE_SIZE;
    @track loading = true;
    error;
    pageNumber = 1;
    @track modals = {
        filter: false,
        addNew: false
    };
    @track filters = { ...DEFAULT_FILTERS };
    timeoutId;
    @track activeFilterSections = [];
    @track isAdmin = false;
    selectedTabId = 'unassignedLeads';

    get selectedUnassignedLeadLength() {
        return this.selectedUnassignedLeadRows.length;
    }

    get selectedAssignedLeadLength() {
        return this.selectedAssignedLeadRows.length;
    }

    // Getter for filter summary chips to display on landing page
    get filterSummaryChips() {
        const chips = [];
        
        // Effective Date
        if (this.filters.effectiveDateFromFilter || this.filters.effectiveDateToFilter) {
            const from = this.filters.effectiveDateFromFilter || 'Any';
            const to = this.filters.effectiveDateToFilter || 'Any';
            chips.push({
                label: `Effective Date: ${from} - ${to}`,
                key: 'effectiveDate',
                type: 'dateRange'
            });
        }

        // Added Date
        if (this.filters.addedDateFromFilter || this.filters.addedDateToFilter) {
            const from = this.filters.addedDateFromFilter || 'Any';
            const to = this.filters.addedDateToFilter || 'Any';
            chips.push({
                label: `Added Date: ${from} - ${to}`,
                key: 'addedDate',
                type: 'dateRange'
            });
        }

        // LOB
        if (this.filters.lobFilter && this.filters.lobFilter.length > 0) {
            chips.push({
                label: `LOB: ${this.filters.lobFilter.join(', ')}`,
                key: 'lob',
                type: 'multiSelect'
            });
        }

        // Risk State
        if (this.filters.riskStateFilter && this.filters.riskStateFilter.length > 0) {
            chips.push({
                label: `Risk State: ${this.filters.riskStateFilter.join(', ')}`,
                key: 'riskState',
                type: 'multiSelect'
            });
        }

        // Tag
        if (this.filters.tagFilter && this.filters.tagFilter.length > 0) {
            chips.push({
                label: `Tag: ${this.filters.tagFilter.join(', ')}`,
                key: 'tag',
                type: 'multiSelect'
            });
        }

        // Status
        if (this.filters.statusFilter && this.filters.statusFilter.length > 0) {
            chips.push({
                label: `Status: ${this.filters.statusFilter.join(', ')}`,
                key: 'status',
                type: 'multiSelect'
            });
        }

        return chips;
    }

    get hasActiveFilters() {
        return this.filterSummaryChips.length > 0;
    }

    connectedCallback() {
        this.fetchUserCategory().then(() => {
            this.init();
        });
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

    async fetchUserCategory() {
        this.isAdmin = true;
    }

    async init() {
        await this.executeWithLoading(async () => {
            await Promise.all([this.fetchTotalCount(), this.loadData()]);
        });
    }

    CATEGORIES = {
        unassignedLeads : {
            selectedRowsKey: 'selectedUnassignedLeads',
            pageNumberKey: 'unassignedLeadsPageNumber',
            dataKey: 'unassignedLeads'
        },
        assignedLeads : {
            selectedRowsKey: 'selectedAssignedLeads',
            pageNumberKey: 'assignedLeadsPageNumber',
            dataKey: 'assignedLeads'
        }
    }

    async fetchTotalCount() {
        if (this.isAdmin) {
            this.totalUnassignedLeads = 100;
            this.totalAssignedLeads = 50;
        } else {
            this.totalAssignedLeads = 100;
        }
    }

    async loadData() {
        try{
            const params = this.buildQueryParams();
            if (this.isAdmin) {
                this.unassignedLeads = [];
                this.assignedLeads = [];
            } else {
                this.assignedLeads = [];
            }
        } catch (err) {
            console.error("Error loading data:", err);
            throw err;
        }
    }

    buildQueryParams() {
		const offset = (this.pageNumber - 1) * this.pageSize;
		const params = {
			...this.filters,
			limitSize: this.pageSize,
			offsetSize: offset
		};
		return params;
	}

    async executeWithLoading(asyncFunction) {
		this.loading = true;
		this.error = null;

		try {
			await asyncFunction();
		} catch (err) {
			this.error = this.extractErrorMessage(err);
			this.unassignedLeads = [];
			this.assignedLeads = [];
		} finally {
			this.loading = false;
		}
	}

    extractErrorMessage(err) {
		return (err && err.body && err.body.message) ||
			(err && err.message) ||
			"An error occurred while loading data";
	}

    /**
     * @description Handles search functionality
     * @param {Event} event - The event object containing search term
     */
    async handleSearch(event) {
        const searchTerm = event.detail?.searchTerm || event.target?.value || '';
        this.filters.searchTerm = searchTerm;
        
        // Reload data with new search term
        this.pageNumber = 1;
        await this.init();
    }

    get moreFiltersStyle() {
        return "filter-button";
    }

    handleOpenFilterModal() {
        this.modals.filter = true;
    }

    handleCloseFilterModal() {
        this.modals.filter = false;
    }

    /**
     * @description Handle Add New button click
     */
    handleAddNew() {
        this.modals.addNew = true;
    }

    /**
     * @description Handle close Add New modal
     */
    handleCloseAddNewModal() {
        this.modals.addNew = false;
    }

    /**
     * @description Handle lead created successfully
     */
    handleLeadCreated(event) {
        this.modals.addNew = false;
        // Refresh the data to show the new lead
        this.init();
    }

    /**
     * @description Handles general filter changes
     * @param {Event} event - The event object containing filter changes
     */
    async handleFilterChange(event) {
        const filterChanges = event.detail.filters || event.detail;

        // Create a new filters object to trigger reactivity
        this.filters = {
            ...this.filters,
            ...filterChanges
        };
        
        // Update active filter sections
        this.activeFilterSections = this.getActiveFilterSections();
        
        // Reload data with new filters
        this.pageNumber = 1;
        await this.init();
    }


    handleActiveSectionsChange(event) {
        this.activeFilterSections = event.detail.activeSections;
    }

    /**
     * @description Resets all filters to their default values
     */
    async handleResetFilters() {
        this.filters = { ...DEFAULT_FILTERS };
        this.activeFilterSections = [];
        
        this.pageNumber = 1;
        await this.init();
    }

    handleTabSelect(event) {
        const selectedTab = event.detail.tabId;
        // Handle tab selection logic here
        console.log('Tab selected:', selectedTab);
    }

    handleRowSelection(event) {
        const category = event.detail.category;
        const selectedRows = event.detail.selectedRows;
        
        if (category === 'unassignedLead') {
            this.selectedUnassignedLeadRows = selectedRows;
        } else if (category === 'assignedLead') {
            this.selectedAssignedLeadRows = selectedRows;
        }
    }

    handleOpenBulkActionModal(event) {
        // Handle bulk action modal opening
        console.log('Open bulk action modal');
    }

    handleSectionPageNavigate(event) {
        const category = event.detail.category;
        const pageNumber = event.detail.pageNumber;
        
        if (category === 'unassignedLead') {
            this.unassignedLeadPageNumber = pageNumber;
        } else if (category === 'assignedLead') {
            this.assignedLeadPageNumber = pageNumber;
        }
        
        this.init();
    }

    handleRefreshData() {
        this.init();
    }
}

