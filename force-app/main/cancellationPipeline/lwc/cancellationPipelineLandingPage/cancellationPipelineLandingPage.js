import { LightningElement, track } from 'lwc';
import getCancellationPipelineData from '@salesforce/apex/RI_CancellationPipelineExtractor.getCancellationPipelineData';
import getCancellationPipelineCount from '@salesforce/apex/RI_CancellationPipelineExtractor.getCancellationPipelineCount';
import hasPermission from "@salesforce/customPermission/RNG_Beta_User_Visibility";
import imageUrl from "@salesforce/resourceUrl/RI_Stay_Tuned";

export default class CancellationPipelineLandingPage extends LightningElement {
    policies = [];
    error;
    loading = true;
    pageSize = 25;
    pageNumber = 1;
    totalRecords = 0;
    totalPages = 0;
    stayTunedImageUrl = imageUrl
    isModalOpen = false;  
    @track activeFilterSections = [];
    @track filters = {
        limitSize: null,
        offsetSize: null,
        searchTerm: '',
        tagFilter: [],
        lobFilter: [],
        statusFilter: [],
        addedDateFromFilter: '',
        addedDateToFilter: '',
        expirationDateFromFilter: '',
        expirationDateToFilter: '',
        effectiveDateFromFilter: '',
        effectiveDateToFilter: '',
        initialPremiumMinimumFilter: '',
        initialPremiumMaximumFilter: '',
        cancellationDateFromFilter: '',
        cancellationDateToFilter: ''
    };

    connectedCallback() {
        this.init();
    }

    // Component visible to only Beta Users
    get hasBetaPermission(){
        return hasPermission;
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
                this.loadData()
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
            const countParams = {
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
            console.log('countParams', JSON.stringify(countParams));
            const count = await getCancellationPipelineCount({
                params: countParams
            });
            console.log('count', count);
            this.totalRecords = count;
            this.totalPages = Math.ceil(count / this.pageSize);
        } catch(err) {
            console.error('Error fetching count:', err);
            throw err;
        }
    }

    async loadData() {
        const offset = (this.pageNumber - 1) * this.pageSize;
        try {
            const params = {
                limitSize: this.pageSize,
                offsetSize: offset,
                tagFilter: this.filters.tagFilter,
                searchTerm: this.filters.searchTerm,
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
            console.log('params', JSON.stringify(params));
            const data = await getCancellationPipelineData({params: params});
            console.log('data', data);
            this.policies = data.map(policy => {
                return {
                    ...policy,
                    email: policy.VRNA__Account__r.VRNA__Email__c,
                    phone: policy.VRNA__Account__r.Phone,
                    policyLink: `/lightning/r/VRNA__Policy__c/${policy.Id}/view`,
                    tag: policy.Cancellation_Tag__c,
                    supersededByStatus: policy.VRNA__Superseded_By__r && policy.VRNA__Superseded_By__r.VRNA__Status__c 
                        ? policy.VRNA__Superseded_By__r.VRNA__Status__c 
                        : ''
                };
            });
        } catch (err) {
            console.error('Error loading data:', err);
            throw err;
        }
    }

    async handleQuickFilterChange(event) {
        // Update the tagFilter with the array of filters from the quick filter component
        this.filters.tagFilter = event.detail.filter || [];
        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init(); // Reload data with new filter
    }

    async handleFilterChange(event) {
        // Update filters object with new filter values from event
        const filterChanges = event.detail;
        Object.keys(filterChanges).forEach(key => {
            this.filters[key] = filterChanges[key];
        });
        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init(); // Reload data with new filter
    }

    async handleResetFilters() {
        this.filters = {
            limitSize: null,
            offsetSize: null,
            searchTerm: '',
            tagFilter: [],
            lobFilter: [],
            statusFilter: [],
            addedDateFromFilter: '',
            addedDateToFilter: '',
            expirationDateFromFilter: '',
            expirationDateToFilter: '',
            effectiveDateFromFilter: '',
            effectiveDateToFilter: '',
            initialPremiumMinimumFilter: '',
            initialPremiumMaximumFilter: '',
            cancellationDateFromFilter: '',
            cancellationDateToFilter: ''
        };
        
        console.log('Filters reset in parent component:', JSON.stringify(this.filters));
        
        // Force filter component to refresh if modal is open
        if (this.isModalOpen) {
            const filterComponent = this.template.querySelector('c-cancellation-pipeline-filters');
            if (filterComponent) {
                filterComponent.resetLocalFilters();
            }
        }
        
        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init(); // Reload data with new filter
    }
    

    /**
     * @description Handles search event from search bar component
     * @param {CustomEvent} event - Search event with searchTerm
     */
    async handleSearch(event) {
        console.log('Search event received:', JSON.stringify(event.detail));
        this.filters.searchTerm = event.detail.searchTerm;
        console.log('searchTerm set to:', this.filters.searchTerm);
        this.pageNumber = 1; // Reset to first page when search changes
        await this.init(); // Reload data with new filter
    }

    handleOpenModal() {
        this.isModalOpen = true;
    }

    handleCloseModal() {
        console.log('handleCloseModal called');
        this.isModalOpen = false;
    }

    get isPreviousPageDisabled() {
        return this.pageNumber <= 1 || this.loading;
    }

    get isNextPageDisabled() {
        return this.pageNumber >= this.totalPages || this.loading;
    }

    async handlePreviousPage() {
        if (!this.isPreviousPageDisabled) {
            this.loading = true;
            this.error = null;
            try {
                this.pageNumber--;
                await this.loadData();
            } catch (err) {
                this.error = err;
                this.policies = [];
            } finally {
                this.loading = false;
            }
        }
    }

    async handleNextPage() {
        if (!this.isNextPageDisabled) {
            this.loading = true;
            this.error = null;
            try {
                this.pageNumber++;
                await this.loadData();
            } catch (err) {
                this.error = err;
                this.policies = [];
            } finally {
                this.loading = false;
            }
        }
    }
}