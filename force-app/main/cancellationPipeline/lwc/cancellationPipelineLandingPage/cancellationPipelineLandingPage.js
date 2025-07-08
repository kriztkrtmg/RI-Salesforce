import { LightningElement, track } from 'lwc';
import getCancellationPipelineData from '@salesforce/apex/RI_CancellationPipelineExtractor.getCancellationPipelineData';
import getCancellationPipelineCount from '@salesforce/apex/RI_CancellationPipelineExtractor.getCancellationPipelineCount';

export default class CancellationPipelineLandingPage extends LightningElement {
    policies = [];
    error;
    loading = true;
    pageSize = 25;
    pageNumber = 1;
    totalRecords = 0;
    totalPages = 0;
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
            const count = await getCancellationPipelineCount({
                params: countParams
            });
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
            const data = await getCancellationPipelineData({params: params});
            this.policies = data.map(policy => {
                return {
                    ...policy,
                    email: policy?.VRNA__Account__r?.VRNA__Email__c || '',
                    phone: policy?.VRNA__Account__r?.Phone || '',
                    policyLink: policy?.Id ? `/lightning/r/VRNA__Policy__c/${policy.Id}/view` : '',
                    Superseded_By_Deep_Link__c: policy?.VRNA__Superseded_By__r && 
                                               !policy?.VRNA__Superseded_By__r?.CCV_Policy__c &&
                                               policy?.Superseded_By_Deep_Link__c
                        ? policy.Superseded_By_Deep_Link__c
                        : '',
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
                    Risk_Category__c: policy?.Risk_Category__c || '',
                    Lost_Reason__c: policy?.Lost_Reason__c || '',
                    cancellationType: policy?.VRNA__Change_Requests_Endorsements__r?.length > 0 
                        ? policy.VRNA__Change_Requests_Endorsements__r[0].VRNA__Cancellation_Reason__c || ''
                        : '',
                    VRNA__Initial_Premium_Amount__c: policy?.VRNA__Initial_Premium_Amount__c || 0,
                    primaryProducer: policy?.VRNA__Primary_Producer__r?.Name || "",
                    billingCompany: policy?.VRNA__Billing_Company__r?.Name || "",
                    tier: policy?.VRNA__Account__r?.Customer_Tier__c || "",
                    remarketBillingCompany: policy?.VRNA__Superseded_By__r?.VRNA__Billing_Company__r?.Name || ""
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
                
        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init(); // Reload data with new filter
    }
    

    /**
     * @description Handles search event from search bar component
     * @param {CustomEvent} event - Search event with searchTerm
     */
    async handleSearch(event) {
        this.filters.searchTerm = event.detail.searchTerm;
        this.pageNumber = 1; // Reset to first page when search changes
        await this.init(); // Reload data with new filter
    }

    handleOpenModal() {
        this.isModalOpen = true;
    }

    handleCloseModal() {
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