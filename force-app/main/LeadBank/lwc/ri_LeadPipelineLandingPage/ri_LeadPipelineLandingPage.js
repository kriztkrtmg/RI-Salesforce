import { LightningElement, track } from 'lwc';


const DEFAULT_PAGE_SIZE = 25;
const DEFAULT_FILTERS = {
    limitSize: null,
    offsetSize: null,
    searchTerm: ''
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
    isModalOpen = false;
    @track filters = { ...DEFAULT_FILTERS };
    timeoutId;
    @track activeFilterSections = [];
    @track isAdmin = false;

    get selectedUnassignedLeadLength() {
        return this.selectedUnassignedLeadRows.length;
    }

    get selectedAssignedLeadLength() {
        return this.selectedAssignedLeadRows.length;
    }

    connectedCallback() {
        this.fetchUserCategory().then(async () => {
            await this.loadPersistedFilters();
            this.init();
        });
    }

    async loadPersistedFilters() {
        console.log('loadPersistedFilters section');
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

    handleSearch(event) {
        console.log('handleSearch', event);
    }

    get moreFiltersStyle() {
        return "filter-button";
    }

    handleOpenModal() {
        console.log('handleOpenModal');
    }

    handleResetFilters() {
        console.log('handleResetFilters');
    }

    fetchTotalCount() {
        console.log('fetchTotalCount');
    }

    loadData() {
        console.log('loadData');
    }
}

