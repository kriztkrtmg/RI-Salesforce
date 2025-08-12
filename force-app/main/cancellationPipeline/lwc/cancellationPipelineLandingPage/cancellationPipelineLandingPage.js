/**
 * @description       : 
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 08-05-2025
 * @last modified by  : Sumee
**/
import { LightningElement, track } from 'lwc';
import getCancellationPipelineData from '@salesforce/apex/RI_CancellationPipelineExtractor.getCancellationPipelineData';
import getCancellationPipelineCount from '@salesforce/apex/RI_CancellationPipelineExtractor.getCancellationPipelineCount';
import getCancellationPipelineCounterData from '@salesforce/apex/RI_CancellationPipelineExtractor.getCancellationPipelineCounterData';

// Constants
const DEFAULT_PAGE_SIZE = 25;
const DEFAULT_FILTERS = {
    limitSize: null,
    offsetSize: null,
    searchTerm: '',
    quickFilters: {
        Tag: ["Not Started", "In Progress"]
    }
};

export default class CancellationPipelineLandingPage extends LightningElement {
    policies = [];
    error;
    loading = true;
    pageSize = DEFAULT_PAGE_SIZE;
    pageNumber = 1;
    totalRecords = 0;
    totalPages = 0;
    isModalOpen = false;  
    @track activeFilterSections = [];
    @track filters = { ...DEFAULT_FILTERS };
    @track isQuickFiltersCollapsed = false;
    @track counterData = {};

    connectedCallback() {
        this.init();
        // Add scroll event listener for auto-collapse
        window.addEventListener('scroll', this.handleScroll.bind(this));
    }

    disconnectedCallback() {
        // Clean up scroll event listener
        window.removeEventListener('scroll', this.handleScroll.bind(this));
    }

    handleScroll() {
        const scrollTop = document.documentElement.scrollTop;
        const windowHeight = window.innerHeight;
        const documentHeight = document.documentElement.scrollHeight;
        
        // Check if scrolled to bottom
        if (scrollTop + windowHeight >= documentHeight) {
            if (!this.isQuickFiltersCollapsed) {
                this.isQuickFiltersCollapsed = true;
            }
        }
    }

	// Collapsible quick filters getters and methods
	get getQuickFiltersIconName() {
		return this.isQuickFiltersCollapsed ? 'utility:chevronright' : 'utility:chevrondown';
	}

	get quickFiltersToggleLabel() {
		return this.isQuickFiltersCollapsed ? 'Show Filters' : 'Hide Filters';
	}

	get quickFiltersStyle() {
		return this.isQuickFiltersCollapsed ? 'flex-direction: row; width: 100%; gap: 1rem; margin-top: -1rem;' : 'flex-direction: column;';
	}

	get quickFiltersContainerStyle() {
		return `justify-content: ${this.isQuickFiltersCollapsed ? 'flex-start' : 'space-between'};`;
	}

	handleToggleQuickFilters() {
		this.isQuickFiltersCollapsed = !this.isQuickFiltersCollapsed;
	}

    /**
     * @description Handles active sections change event from filter component
     * @param {CustomEvent} event - Event with active sections detail
     */
    handleActiveSectionsChange(event) {
        this.activeFilterSections = event.detail.activeSections;
    }
    
    /**
     * @description Initializes component by loading policy data and count
     * Handles loading state and error handling
     * Fetches total count and policy data in parallel using Promise.all for better performance
     */
    async init() {
        this.loading = true;
        this.error = null;
        try {
            await Promise.all([
                this.fetchTotalCount(),
                this.loadData(),
                this.loadCounterData()
            ]);
        } catch (err) {
            this.error = err;
            this.policies = [];
        } finally {
            this.loading = false;
        }
    }



    async fetchTotalCount() {
        try {
            const countParams = this.buildApexParams(this.filters);
            console.log('fetchTotalCount - params being sent to Apex:', JSON.stringify(countParams, null, 2));
            const count = await getCancellationPipelineCount({
                params: countParams
            });
            this.totalRecords = count;
            console.log('fetchTotalCount - total records:', this.totalRecords);
            this.totalPages = Math.ceil(count / this.pageSize);
        } catch(err) {
            console.error('Error fetching count:', err);
            throw err;
        }
    }

    /**
     * @description Constructs properly formatted parameters for Apex calls
     * @param {Object} filters - The filters object
     * @param {Object} additionalParams - Additional parameters to include
     * @returns {Object} Properly formatted parameters object
     */
    buildApexParams(filters = {}, additionalParams = {}) {
        // Ensure quickFilters is properly structured for Apex consumption
        const quickFilters = filters?.quickFilters || {};
        
        // Ensure all arrays in quickFilters are properly formatted
        const formattedQuickFilters = {};
        for (const [key, value] of Object.entries(quickFilters)) {
            formattedQuickFilters[key] = Array.isArray(value) ? value : [];
        }
        
        const params = {
            limitSize: additionalParams?.limitSize || filters?.limitSize || null,
            offsetSize: additionalParams?.offsetSize || filters?.offsetSize || null,
            searchTerm: filters?.searchTerm || '',
            quickFilters: formattedQuickFilters,
            expirationDateFromFilter: filters?.expirationDateFromFilter || '',
            expirationDateToFilter: filters?.expirationDateToFilter || '',
            // Add the missing advanced filter parameters
            billingCompanyFilter: filters?.billingCompanyFilter || [],
            houseFilter: filters?.houseFilter || false,
            lobFilter: filters?.lobFilter || [],
            primaryProducerFilter: filters?.primaryProducerFilter || [],
            accountManagerFilter: filters?.accountManagerFilter || [],
            ...additionalParams
        };
        
        return params;
    }

    async loadData() {
        try {
            const params = this.buildApexParams(this.filters, {
                limitSize: this.pageSize,
                offsetSize: (this.pageNumber - 1) * this.pageSize
            });
            console.log('loadData - params being sent to Apex:', JSON.stringify(params, null, 2));
            const data = await getCancellationPipelineData({params: params});
            this.policies = data.map(policy => {
                return {
                    ...policy,
                    policyLink: policy?.Id ? `/lightning/r/VRNA__Policy__c/${policy.Id}/view` : '',
                    Superseded_By_Deep_Link__c: policy?.VRNA__Superseded_By__r && 
                                               !policy?.VRNA__Superseded_By__r?.CCV_Policy__c &&
                                               policy?.VRNA__Superseded_By__r?.VRNA__Status__c !== 'Not Written (Not Sold)' ?
                                               `/lightning/r/VRNA__Policy__c/${policy.VRNA__Superseded_By__r.Id}/view` : 
                                               null,
                    hasSupersededByLink: policy?.VRNA__Superseded_By__r && 
                                       !policy?.VRNA__Superseded_By__r?.CCV_Policy__c &&
                                       policy?.VRNA__Superseded_By__r?.VRNA__Status__c !== 'Not Written (Not Sold)',
                    tag: policy?.Cancellation_Tag__c || '',
                    supersededByStatus: policy?.VRNA__Superseded_By__r && 
                                       policy?.VRNA__Superseded_By__r?.VRNA__Status__c && 
                                       !policy?.VRNA__Superseded_By__r?.CCV_Policy__c
                        ? policy.VRNA__Superseded_By__r.VRNA__Status__c 
                        : '',
                    Name: policy?.Name || '',
                    VRNA__Status__c: policy?.VRNA__Status__c || '',
                    VRNA__Effective_Date__c: policy?.VRNA__Effective_Date__c
                        ? new Date(policy.VRNA__Effective_Date__c + 'T00:00:00').toLocaleDateString('en-US', {
                            year: 'numeric',
                            month: 'short',
                            day: '2-digit'
                        })
                        : "",
                    VRNA__Cancellation_Date__c: policy?.VRNA__Cancellation_Date__c
                        ? new Date(policy.VRNA__Cancellation_Date__c + 'T00:00:00').toLocaleDateString('en-US', {
                            year: 'numeric',
                            month: 'short',
                            day: '2-digit'
                        })
                        : "",
                    cancellationType: policy?.Latest_Cancellation_Reason__c || '',
                    primaryProducer: policy?.VRNA__Primary_Producer__r?.Name || "",
                    billingCompany: policy?.VRNA__Billing_Company__r?.Name || "",
                    remarketBillingCompany: policy?.VRNA__Superseded_By__r && 
                        !policy.VRNA__Superseded_By__r.CCV_Policy__c 
                        ? policy.VRNA__Superseded_By__r.VRNA__Billing_Company__r?.Name || "" 
                        : ""};
            });
        } catch(err) {
            console.error('Error loading data:', err);
            throw err;
        }
    }

    /**
     * @description Loads the counter data for quick filters summary
     */
    async loadCounterData() {
        try {
            const counterParams = {
                searchTerm: this.filters.searchTerm,
                tagFilter: this.filters.tagFilter,
                lobFilter: this.filters.lobFilter,
                statusFilter: this.filters.statusFilter,
                addedDateFromFilter: this.filters.addedDateFromFilter,
                addedDateToFilter: this.filters.addedDateToFilter,
                expirationDateFromFilter: this.filters.expirationDateFromFilter,
                expirationDateToFilter: this.filters.expirationDateToFilter,
                effectiveDateFromFilter: this.filters.effectiveDateFromFilter,
                effectiveDateToFilter: this.filters.effectiveDateToFilter,
                cancellationDateFromFilter: this.filters.cancellationDateFromFilter,
                cancellationDateToFilter: this.filters.cancellationDateToFilter,
                initialPremiumMinimumFilter: this.filters.initialPremiumMinimumFilter,
                initialPremiumMaximumFilter: this.filters.initialPremiumMaximumFilter
            };
            const counterData = await getCancellationPipelineCounterData({
                params: counterParams
            });
            this.counterData = counterData;
        } catch(err) {
            console.error('Error loading counter data:', err);
            this.counterData = {};
        }
    }



    /**
     * @description Handles quick filter changes (e.g., tag filters)
     * @param {Event} event - The event object containing filter details
     */
    async handleQuickFilterChange(event) {
        console.log("handleQuickFilterChange filters:", event.detail.filters);

        // Create a completely new filters object to trigger reactivity
        this.filters = {
            ...this.filters,
            quickFilters: { ...event.detail.filters } // Create a new object reference
        };

        const quickFiltersComponent = this.template.querySelector('c-cancellation-pipeline-quick-filters');
        if (quickFiltersComponent) {
            quickFiltersComponent.selectedQuickFilter = this.filters.quickFilters;
        }

        this.pageNumber = 1;
        await this.init();
    }

    async handleFilterChange(event) {
        // Update filters object with new filter values from event
        const filterChanges = event.detail;
        
        // Create a new filters object to trigger reactivity
        this.filters = {
            ...this.filters,
            ...filterChanges
        };
        
        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init(); // Reload data with new filter
    }

    async handleResetFilters() {
        this.filters = { ...DEFAULT_FILTERS };
        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init(); // Reload data with new filter
    }

    async handleSearch(event) {
        this.filters = {
            ...this.filters,
            searchTerm: event.detail.searchTerm
        };
        this.pageNumber = 1;
        await this.init();
    }

    handleOpenModal() {
        this.isModalOpen = true;
    }

    handleCloseModal() {
        this.isModalOpen = false;
    }

    async handlePreviousPage() {
        if (this.pageNumber > 1) {
            this.pageNumber--;
            await this.init();
        }
    }

    async handleNextPage() {
        if (this.pageNumber < this.totalPages) {
            this.pageNumber++;
            await this.init();
        }
    }

    get isPreviousPageDisabled() {
        return this.pageNumber <= 1;
    }

    get isNextPageDisabled() {
        return this.pageNumber >= this.totalPages;
    }

    /**
     * @description Handles refresh data event from table component
     */
    async handleRefreshData() {
        await this.init();
    }
}