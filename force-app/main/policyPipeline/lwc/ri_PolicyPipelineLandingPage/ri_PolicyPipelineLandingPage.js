import { LightningElement, track } from 'lwc';
import getPolicyPipelineData from '@salesforce/apex/RI_PolicyPipelineExtractor.getPolicyPipelineData';
import getPolicyPipelineCount from '@salesforce/apex/RI_PolicyPipelineExtractor.getPolicyPipelineCount';
import getTotalOpportunityData from '@salesforce/apex/RI_PolicyPipelineExtractor.getTotalOpportunityData';
import getDaysSinceStatusChange from '@salesforce/apex/RI_RenewalPipelineUtils.getDaysSinceStatusChange';
import imageUrl from '@salesforce/resourceUrl/RI_Stay_Tuned';
import createFollowUp from '@salesforce/apex/RI_PolicyPipelineExtractor.createFollowUp';
import markAsLost from '@salesforce/apex/RI_PolicyPipelineExtractor.markAsLost';
import sendPortalLinks from '@salesforce/apex/RI_PolicyPipelineExtractor.sendPortalLinks';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import saveDocumentRequest from '@salesforce/apex/RI_DocumentRequestHandler.saveDocumentRequest';
import { createCacheUtils, getCurrentUserId } from 'c/genericCacheUtils';
import saveUserFilters from '@salesforce/apex/RI_PipelineCacheController.saveUserFilters';
import loadUserFilters from '@salesforce/apex/RI_PipelineCacheController.loadUserFilters';
import clearUserFilters from '@salesforce/apex/RI_PipelineCacheController.clearUserFilters';
import getCacheStats from '@salesforce/apex/RI_PipelineCacheController.getCacheStats';
// import hasPermission from "@salesforce/customPermission/RNG_Beta_User_Visibility";

export default class Ri_PolicyPipelineLandingPage extends LightningElement {
    // Create cache utilities for this pipeline
    cacheUtils = createCacheUtils({
        saveUserFilters,
        loadUserFilters,
        clearUserFilters,
        getCacheStats
    }, 'PolicyPipeline');

    policies = [];
    error;
    loading = true;
    pageSize = 25;
    pageNumber = 1;
    totalRecords = 0;
    totalPages = 0;
    totalPremium = null;
    tagCounts = {};
    @track selectedRows;
    stayTunedImageUrl = imageUrl;
    @track modals = {
        filter: false,
        bulkAction: false,
        followUp: false,
        markAsLost: false,
        documentRequest: false,
        exploreMarkets: false,
        esign: false,
        submitPolicy: false,
        addQuote: false,
        quoteAssist: false,
        productOfferings: false,
        activities: false
    };
    @track bulkActionResult = null;
    @track showBulkResultModal = false;
    @track activeFilterSections = [];
    @track rowId;
    @track actionRow;
    @track accountId;
    @track selectedPolicies = [];
    @track filters = {
        limitSize: null,
        offsetSize: null,
        searchTerm: '',
        tagFilter: ['Fresh', 'Cross-sell', 'Follow-up', 'Win-back', 'Late'], // Set default tags (excluding Recently Sold)
        statusFilter: [],
        addedDateFromFilter: '',
        addedDateToFilter: '',
        expirationDateFromFilter: '',
        expirationDateToFilter: '',
        effectiveDateFromFilter: '',
        effectiveDateToFilter: '',
        initialPremiumMinimumFilter: '',
        initialPremiumMaximumFilter: '',
        primaryProducerFilter: [],
        accountManagerFilter: [],
        csrFilter: [],
        agencyBusinessTypeFilter: [],
        leadSourceFilter: [],
        referralPartnerFilter: [],
        houseFilter: null,
        branchFilter: [],
        departmentFilter: [],
        lobFilter: [],
        sortBy: 'CreatedDate',
        sortDirection: 'DESC'
    };
    @track isSidebarVisible = true;
    timeoutId;
    
      
    @track totalOpportunities = {};
    connectedCallback() {
        this.loadPersistedFilters().then(() => {
            this.init();
        });
    }


    // Component visible to only Beta Users
    // Commented to make it visible to all users
    get hasBetaPermission() {
        // return hasPermission;
        return true;
    }

    get isMarkAsLostBulkModalOpen() {
        return this.modals.markAsLost && this.selectedRows && this.selectedRows.length > 1;
    }

    get isMarkAsLostSingleModalOpen() {
        return this.modals.markAsLost && this.selectedPolicies && this.selectedPolicies.length === 1;
    }

    get totalPolicies() {
        return this.policies.length;
    }
    get selectedPoliciesLength() {
        return this.selectedRows?.length || 0;
    }
    get isActionButtonDisabled() {
        return this.selectedPoliciesLength < 1;
    }

    get actionButtonVariant() {
        return this.isActionButtonDisabled ? 'brand-outline' : 'brand';
    }

    get isPreviousPageDisabled() {
        return this.pageNumber <= 1 || this.loading;
    }

    get isNextPageDisabled() {
        return this.pageNumber >= this.totalPages || this.loading;
    }

    get selectedQuickFilters() {
        return [...(this.filters.tagFilter || []), ...(this.filters.statusFilter || [])];
    }
    
    get mainContentClass() {
        return this.isSidebarVisible ? 'main-content' : 'main-content main-content-full';
    }
    
    get hasActiveFilters() {
        return this.checkHasActiveFilters();
    }
    
    handleToggleFilters() {
        // Toggle sidebar visibility
        this.isSidebarVisible = !this.isSidebarVisible;
    }
    
    /**
     * @description Checks if there are any active filters
     * @returns {boolean} True if any filters are active
     */
    /**
     * @description Checks if there are any active filters
     * Only considers: Status, Effective Date, Expiration Date, Added Date, Premium amount, 
     * House (Yes/No only), Branch, Department, Line of Business, Producer, Account Manager, CSR
     * Excludes: tagFilter, searchTerm
     * @returns {boolean} True if any filters are active
     */
    checkHasActiveFilters() {
        if (!this.filters) {
            return false;
        }
        
        const filters = this.filters;
        
        // Check statusFilter - only return true if has items
        if (filters.statusFilter && Array.isArray(filters.statusFilter) && filters.statusFilter.length > 0) {
            return true;
        }
        
        // Check all array filters - only return true if array has items
        const arrayFilters = [
            'primaryProducerFilter',
            'accountManagerFilter',
            'csrFilter',
            'lobFilter',
            'branchFilter',
            'departmentFilter',
            'agencyBusinessTypeFilter',
            'leadSourceFilter',
            'referralPartnerFilter'
        ];
        
        for (const filterKey of arrayFilters) {
            const value = filters[filterKey];
            if (Array.isArray(value) && value.length > 0) {
                return true;
            }
        }
        
        // Check houseFilter - only return true if boolean is true or false (not null)
        // If "All" is selected, houseFilter is null, which we count as no filter
        if (filters.houseFilter === true || filters.houseFilter === false) {
            return true;
        }
        
        // Check date filters - only return true if non-empty
        const dateFilters = [
            'addedDateFromFilter',
            'addedDateToFilter',
            'expirationDateFromFilter',
            'expirationDateToFilter',
            'effectiveDateFromFilter',
            'effectiveDateToFilter'
        ];
        
        for (const filterKey of dateFilters) {
            if (filters[filterKey] && typeof filters[filterKey] === 'string' && filters[filterKey].trim() !== '') {
                return true;
            }
        }
        
        // Check premium filters - only return true if non-empty
        if (filters.initialPremiumMinimumFilter && typeof filters.initialPremiumMinimumFilter === 'string' && filters.initialPremiumMinimumFilter.trim() !== '') {
            return true;
        }
        if (filters.initialPremiumMaximumFilter && typeof filters.initialPremiumMaximumFilter === 'string' && filters.initialPremiumMaximumFilter.trim() !== '') {
            return true;
        }
        
        return false;
    }

    /**
     * @description Loads and merges filters from multiple sources (URL, Platform Cache, localStorage, defaults)
     * Priority: URL > Platform Cache > localStorage > defaults
     */
    async loadPersistedFilters() {
        try {
            const userId = getCurrentUserId();
            
            // Load filters from different sources using cross-browser loading
            const crossBrowserFilters = await this.cacheUtils.loadFiltersCrossBrowser(userId);
            
            // Merge filters with priority
            this.filters = this.cacheUtils.mergeFilters(this.filters, crossBrowserFilters);
            
            // Start with all sections collapsed by default
            // Only expand sections if filters are already applied
            this.activeFilterSections = [];
            
        } catch (error) {
            console.error('Error loading persisted filters:', error);
            // Fallback to default filters
            this.filters = {
                limitSize: null,
                offsetSize: null,
                searchTerm: '',
                tagFilter: ['Fresh', 'Cross-sell', 'Follow-up', 'Win-back', 'Late'], // Set default tags (excluding Recently Sold)
                statusFilter: [],
                addedDateFromFilter: '',
                addedDateToFilter: '',
                expirationDateFromFilter: '',
                expirationDateToFilter: '',
                effectiveDateFromFilter: '',
                effectiveDateToFilter: '',
                initialPremiumMinimumFilter: '',
                initialPremiumMaximumFilter: '',
                primaryProducerFilter: [],
                accountManagerFilter: [],
                csrFilter: [],
                agencyBusinessTypeFilter: [],
                leadSourceFilter: [],
                referralPartnerFilter: [],
                houseFilter: null,
                branchFilter: [],
                departmentFilter: [],
            };
        }
    }


    /**
     * @description Determines which filter sections should be open based on active filters
     * @returns {Array} Array of active section names
     */
    getActiveFilterSections() {
        const activeSections = [];
        
        if (this.filters.tagFilter?.length > 0) {
            activeSections.push('tag');
        }
        if (this.filters.statusFilter?.length > 0) {
            activeSections.push('status');
        }
        if (this.filters.addedDateFromFilter || this.filters.addedDateToFilter) {
            activeSections.push('addedDate');
        }
        if (this.filters.expirationDateFromFilter || this.filters.expirationDateToFilter) {
            activeSections.push('expirationDate');
        }
        if (this.filters.effectiveDateFromFilter || this.filters.effectiveDateToFilter) {
            activeSections.push('effectiveDate');
        }
        if (this.filters.initialPremiumMinimumFilter || this.filters.initialPremiumMaximumFilter) {
            activeSections.push('premium');
        }
        if (this.filters.primaryProducerFilter?.length > 0) {
            activeSections.push('primaryProducer');
        }
        if (this.filters.accountManagerFilter?.length > 0) {
            activeSections.push('accountManager');
        }
        if (this.filters.csrFilter?.length > 0) {
            activeSections.push('csr');
        }
        if (this.filters.houseFilter) {
            activeSections.push('house');
        }
        if (this.filters.branchFilter?.length > 0) {
            activeSections.push('branch');
        }
        if (this.filters.departmentFilter?.length > 0) {
            activeSections.push('department');
        }
        if (this.filters.agencyBusinessTypeFilter?.length > 0) {
            activeSections.push('agencyBusinessType');
        }
        if (this.filters.leadSourceFilter?.length > 0) {
            activeSections.push('leadSource');
        }
        if (this.filters.referralPartnerFilter?.length > 0) {
            activeSections.push('referralPartner');
        }
        
        return activeSections;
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
            await Promise.all([this.fetchTotalCount(), this.loadData(), this.fetchTotalOpportunityData()]);
        } catch (err) {
            this.error = err;
            this.policies = [];
        } finally {
            this.loading = false;
        }
    }

    /**
	 * @description Refreshes the data while maintaining current filters and page
	 */
	async handleRefresh() {
		await this.init();
	}

    async fetchTotalCount() {
        try {
            const countParams = {
                searchTerm: this.filters.searchTerm,
                tagFilter: this.filters.tagFilter,
                statusFilter: this.filters.statusFilter,
                addedDateFromFilter: this.filters.addedDateFromFilter,
                addedDateToFilter: this.filters.addedDateToFilter,
                expirationDateFromFilter: this.filters.expirationDateFromFilter,
                expirationDateToFilter: this.filters.expirationDateToFilter,
                effectiveDateFromFilter: this.filters.effectiveDateFromFilter,
                effectiveDateToFilter: this.filters.effectiveDateToFilter,
                initialPremiumMinimumFilter:
                    this.filters.initialPremiumMinimumFilter,
                initialPremiumMaximumFilter:
                    this.filters.initialPremiumMaximumFilter,
                primaryProducerFilter: this.filters.primaryProducerFilter,
                accountManagerFilter: this.filters.accountManagerFilter,
                csrFilter: this.filters.csrFilter,
                branchFilter: this.filters.branchFilter,
                departmentFilter: this.filters.departmentFilter,
                lobFilter: this.filters.lobFilter,
                agencyBusinessTypeFilter: this.filters.agencyBusinessTypeFilter,
                leadSourceFilter: this.filters.leadSourceFilter,
                referralPartnerFilter: this.filters.referralPartnerFilter,
            };
            // Only include houseFilter if it's not null (null means "All" - don't filter)
            if (this.filters.houseFilter !== null && this.filters.houseFilter !== undefined) {
                countParams.houseFilter = this.filters.houseFilter;
            }
            const count = await getPolicyPipelineCount({
                params: countParams,
            });
            this.totalRecords = count;
            this.totalPages = Math.ceil(count / this.pageSize);
            // console.log('🔵 [PolicyPipeline] Total count updated:', count, '| Total pages:', this.totalPages, '| Page size:', this.pageSize);
        } catch (err) {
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
                statusFilter: this.filters.statusFilter,
                addedDateFromFilter: this.filters.addedDateFromFilter,
                addedDateToFilter: this.filters.addedDateToFilter,
                expirationDateFromFilter: this.filters.expirationDateFromFilter,
                expirationDateToFilter: this.filters.expirationDateToFilter,
                effectiveDateFromFilter: this.filters.effectiveDateFromFilter,
                effectiveDateToFilter: this.filters.effectiveDateToFilter,
                initialPremiumMinimumFilter:
                    this.filters.initialPremiumMinimumFilter,
                initialPremiumMaximumFilter:
                    this.filters.initialPremiumMaximumFilter,
                primaryProducerFilter: this.filters.primaryProducerFilter,
                accountManagerFilter: this.filters.accountManagerFilter,
                csrFilter: this.filters.csrFilter,
                branchFilter: this.filters.branchFilter,
                departmentFilter: this.filters.departmentFilter,
                lobFilter: this.filters.lobFilter,
                agencyBusinessTypeFilter: this.filters.agencyBusinessTypeFilter,
                leadSourceFilter: this.filters.leadSourceFilter,
                referralPartnerFilter: this.filters.referralPartnerFilter,
                // Add sorting parameters
                sortBy: this.filters.sortBy || 'CreatedDate',
                sortDirection: this.filters.sortDirection || 'DESC',
            };
            // Only include houseFilter if it's not null (null means "All" - don't filter)
            if (this.filters.houseFilter !== null && this.filters.houseFilter !== undefined) {
                params.houseFilter = this.filters.houseFilter;
            }
            
            // Log the final filter object right before hitting Apex backend
            // console.log('🔵 [PolicyPipeline] Final filter object for Apex query (Page ' + this.pageNumber + '):', JSON.parse(JSON.stringify(params)));
            
            const data = await getPolicyPipelineData({ params: params });
            
            // Fetch days since status change for all policies in batch
            const policyIds = data.map(policy => policy.Id).filter(id => id);
            let daysMap = {};
            if (policyIds.length > 0) {
                try {
                    daysMap = await getDaysSinceStatusChange({ policyIds: policyIds }) || {};
                } catch (err) {
                    console.error('Error fetching days since status change:', err);
                }
            }
            
            const formattedData = data.map((policy) => {
                const daysInStage = daysMap[policy.Id] || null;
                return {
                    ...policy,
                    email: policy?.VRNA__Account__r?.VRNA__Email__c || '',
                    phone: policy?.VRNA__Account__r?.Phone || '',
                    accountLink: policy?.VRNA__Account__r?.Id
                        ? `/lightning/r/Account/${policy.VRNA__Account__r.Id}/view`
                        : '',
                    accountName: policy?.VRNA__Account__r?.Name || '',
                    policyLink: policy?.Id
                        ? `/lightning/r/VRNA__Policy__c/${policy.Id}/view`
                        : '',
                    tag: policy?.Tag__c || '',
                    Name: policy?.Name || '',
                    CreatedDate: policy?.CreatedDate || null,
                    VRNA__Status__c: policy?.VRNA__Status__c || '',
                    VRNA__Effective_Date__c: policy?.VRNA__Effective_Date__c
                        ? new Date(
                              policy.VRNA__Effective_Date__c + 'T00:00:00'
                          ).toLocaleDateString('en-US', {
                              year: 'numeric',
                              month: 'short',
                              day: '2-digit',
                          })
                        : '',
                    VRNA__Initial_Premium_Amount__c:
                        policy?.VRNA__Initial_Premium_Amount__c || 0,
                    VRNA__Expiration_Date__c: policy?.VRNA__Expiration_Date__c
                        ? new Date(
                              policy.VRNA__Expiration_Date__c + 'T00:00:00'
                          ).toLocaleDateString('en-US', {
                              year: 'numeric',
                              month: 'short',
                              day: '2-digit',
                          })
                        : '',
                    VRNA__Policy_Type__c: policy?.VRNA__Policy_Type__c || '',
                    VRNA__Department__c: policy?.VRNA__Department__c || '',
                    VRNA__Branch__c: policy?.VRNA__Branch__c || '',
                    ReferralSource: policy?.VRNA__Account__r?.VRNA__Referral_Source__c || '',
                    daysInStage: daysInStage,
                };
            });

            this.policies = formattedData;
        } catch (err) {
            console.error('Error loading data:', err);
            throw err;
        }
    }

    async fetchTotalOpportunityData() {
        try {
            const params = {
                searchTerm: this.filters.searchTerm,
                statusFilter: this.filters.statusFilter,
                addedDateFromFilter: this.filters.addedDateFromFilter,
                addedDateToFilter: this.filters.addedDateToFilter,
                expirationDateFromFilter: this.filters.expirationDateFromFilter,
                expirationDateToFilter: this.filters.expirationDateToFilter,
                effectiveDateFromFilter: this.filters.effectiveDateFromFilter,
                effectiveDateToFilter: this.filters.effectiveDateToFilter,
                initialPremiumMinimumFilter:
                    this.filters.initialPremiumMinimumFilter,
                initialPremiumMaximumFilter:
                    this.filters.initialPremiumMaximumFilter,
                primaryProducerFilter: this.filters.primaryProducerFilter,
                accountManagerFilter: this.filters.accountManagerFilter,
                csrFilter: this.filters.csrFilter,
                branchFilter: this.filters.branchFilter,
                departmentFilter: this.filters.departmentFilter,
                lobFilter: this.filters.lobFilter,
                agencyBusinessTypeFilter: this.filters.agencyBusinessTypeFilter,
                leadSourceFilter: this.filters.leadSourceFilter,
                referralPartnerFilter: this.filters.referralPartnerFilter,
                // Add sorting parameters
                sortBy: this.filters.sortBy || 'CreatedDate',
                sortDirection: this.filters.sortDirection || 'DESC',
            };
            // Only include houseFilter if it's not null (null means "All" - don't filter)
            if (this.filters.houseFilter !== null && this.filters.houseFilter !== undefined) {
                params.houseFilter = this.filters.houseFilter;
            }
            const totalOpportunitiesData = await getTotalOpportunityData({ params: params });
            this.totalOpportunities = totalOpportunitiesData;
        } catch (err) {
            console.error('Error fetching total opportunity data:', err);
            throw err;
        }
    }

    async handleQuickFilterChange(event) {
        // Update both tagFilter and statusFilter from the quick filter component
        this.filters.tagFilter = event.detail.tagFilter || [];
        this.filters.statusFilter = event.detail.statusFilter || [];
        // Don't call init() here - it will be called by handleFilterChange
        // This prevents duplicate calls when both events fire from Apply Filters

        // Debounce persistFilters()
        clearTimeout(this.timeoutId);
        this.timeoutId = setTimeout(() => {
            this.persistFilters();
        }, 5000); // debounce delay (ms)
    }

    async handleFilterChange(event) {
        // Update filters object with new filter values from event
        const filterChanges = event.detail;
        Object.keys(filterChanges).forEach((key) => {
            this.filters[key] = filterChanges[key];
        });
        
        // Don't auto-expand sections when filters change
        // User can manually expand the sections they want to see
        this.activeFilterSections = [];

        // Persist filters
        this.persistFilters();
        
        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init(); // Reload data with new filter
    }

    async handleResetFilters() {
        this.filters = {
            limitSize: null,
            offsetSize: null,
            searchTerm: '',
            tagFilter: ['Fresh', 'Cross-sell', 'Follow-up', 'Win-back', 'Late'], // Reset to default tags (excluding Recently Sold)
            statusFilter: [],
            addedDateFromFilter: '',
            addedDateToFilter: '',
            expirationDateFromFilter: '',
            expirationDateToFilter: '',
            effectiveDateFromFilter: '',
            effectiveDateToFilter: '',
            initialPremiumMinimumFilter: '',
            initialPremiumMaximumFilter: '',
            primaryProducerFilter: [],
            accountManagerFilter: [],
            csrFilter: [],
            houseFilter: null,
            branchFilter: [],
            departmentFilter: [],
            agencyBusinessTypeFilter: [],
            leadSourceFilter: [],
            referralPartnerFilter: [],
        };
        
        // Clear persisted filters
        this.clearPersistedFilters();
        
        // Reset table sort state
        const tableComponent = this.template.querySelector('c-ri-_-policy-pipeline-table');
        if (tableComponent) {
            tableComponent.resetSortState();
        }
        
        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init(); // Reload data with new filter
    }

    /**
     * @description Resets column widths to defaults when Quick Filters Reset is clicked
     */
    handleResetColumnWidths() {
        const customTable = this.template.querySelector('c-ri-_-policy-pipeline-custom-table');
        if (customTable) {
            customTable.resetColumnWidths();
        }
    }

    /**
     * @description Handles search event from search bar component
     * @param {CustomEvent} event - Search event with searchTerm
     */
    async handleSearch(event) {
        this.filters.searchTerm = event.detail.searchTerm;
        
        // Persist filters
        this.persistFilters();
        
        this.pageNumber = 1; // Reset to first page when search changes
        await this.init(); // Reload data with new filter
    }

    /**
     * @description Handles page navigation event from the custom table component
     * @param {Event} event - The event object containing page navigation details
     */
    async handlePageNavigate(event) {
        try {
            const { pageNumber } = event.detail;
            this.loading = true;
            this.error = null;
            try {
                this.pageNumber = pageNumber;
                await this.loadData();
            } catch (err) {
                this.error = err;
                this.policies = [];
            } finally {
                this.loading = false;
            }
        } catch (error) {
            console.error('Error in handlePageNavigate:', error);
            throw error;
        }
    }

    /**
     * @description Handles action click event from the custom table component
     * @param {Event} event - The event object containing action details
     */
    handleActionClick(event) {
        const { policyId, eventName } = event.detail;
        this.rowId = policyId;
        this.actionRow = this.policies.find(policy => policy.Id === policyId);
        this.selectedPolicies = [this.actionRow];
        
        // Extract account ID
        this.accountId = this.actionRow?.VRNA__Account__r?.Id || 
                        this.actionRow?.VRNA__Account__c || 
                        null;

        // Handle different action events
        switch (eventName) {
            case 'exploremarkets':
                this.handleOpenExploreMarketsModal();
                break;
            case 'quoteassist':
                this.handleOpenQuoteAssistModal();
                break;
            case 'addquote':
                this.handleOpenAddQuoteModal();
                break;
            case 'submitpolicy':
                if (!this.accountId) {
                    console.error('Account ID not found for policy:', this.rowId);
                    this.showToast('Error', 'Account ID not found for this policy', 'error');
                    break;
                }
                this.handleOpenSubmitPolicyModal();
                break;
            case 'sendportallink':
                this.handleSendPortalLinkSingle();
                break;
            case 'markaslost':
                this.handleOpenMarkAsLostModal();
                break;
            case 'productofferings':
                this.handleOpenProductOfferingsModal();
                break;
            case 'communication':
                this.handleOpenActivitiesModal();
                break;
        }
    }


    handleOpenBulkActionModal() {
        this.modals.bulkAction = true;
    }

    handleCloseBulkActionModal() {
        this.modals.bulkAction = false;
    }

    handleOpenFollowUpModal() {
        this.handleCloseBulkActionModal();
        this.modals.followUp = true;
    }

    handleCloseFollowUpModal() {
        this.modals.followUp = false;
    }

    handleOpenMarkAsLostModal() {
        this.handleCloseBulkActionModal();
        this.modals.markAsLost = true;
    }

    handleCloseMarkAsLostModal() {
        this.modals.markAsLost = false;
    }

    /**
     * @description Handles sending portal links to selected policies
     */
    handleSendPortalLink() {
        this.handleCloseBulkActionModal();
        this.sendPortalLinks();
    }

    /**
     * @description Creates follow-up tasks for selected policies
     * @param {CustomEvent} event - Event with follow-up form data
     */
    async handleCreateFollowUp(event) {
        this.loading = true;
        const formData = event.detail;
        // Extract policy IDs from selected policies
        const policyIds = this.selectedRows.map((policy) => policy.Id);

        // Create a single DTO with multiple policy IDs
        const requestDto = {
            policyIds: policyIds,
            followUpDate: formData.followUpDate,
            priority: formData.priority,
            subject: formData.followUpMode,
            description: formData.description,
        };

        try {
            // Call Apex method to create follow-up tasks
            await createFollowUp({
                requestDto: requestDto,
            });

            this.showToast(
                'Success',
                'Follow-up tasks created successfully',
                'success'
            );
            this.clearTableSelection();
            await this.init();
        } catch (error) {
            this.showToast(
                'Error',
                'Error creating follow-up tasks: ' +
                    (error?.message || error?.body?.message || 'unknown error'),
                'error'
            );
        } finally {
            this.loading = false;
        }
    }

    async handleMarkAsLost(event) {
        this.loading = true;
        const policies = event.detail.lostPoliciesData;
        try {
            await markAsLost({
                requestDto: policies,
            });

            this.showToast(
                'Success',
                'Policies marked as lost successfully',
                'success'
            );
            this.clearTableSelection();
            await this.init();
        } catch (error) {
            this.showToast(
                'Error',
                'Error marking policies as lost: ' +
                    (error?.message || error?.body?.message || 'unknown error'),
                'error'
            );
        } finally {
            this.loading = false;
        }
    }

    async handleMarkAsLostSingle(event) {
        this.loading = true;
        const policies = event.detail.lostPoliciesData;
        try {
            await markAsLost({
                requestDto: policies,
            });

            this.showToast(
                'Success',
                'Policy marked as lost successfully',
                'success'
            );
            this.handleCloseMarkAsLostModal();
            await this.init();
        } catch (error) {
            this.showToast(
                'Error',
                'Error marking policy as lost: ' +
                    (error?.message || error?.body?.message || 'unknown error'),
                'error'
            );
        } finally {
            this.loading = false;
        }
    }

    /**
     * @description Handles document request event from the child component
     * @param {CustomEvent} event - Event with document request data
     */
    async handleDocumentRequest(event) {
        event.stopPropagation();
        const documentTypes = event.detail.documentTypes;
        const otherDocuments = event.detail.otherDocuments;
        const recordId = event.detail.recordId;
        try {
            this.loading = true;
            await saveDocumentRequest({
                documentTypes: documentTypes,
                otherDocuments: otherDocuments,
                recordId: recordId,
            });
            this.showToast(
                'Success',
                'Document request created successfully. Email will be sent to the customer.',
                'success'
            );
        } catch (error) {
            this.showToast(
                'Error',
                'Error saving document request: ' +
                    (error?.message || error?.body?.message || 'unknown error'),
                'error'
            );
            console.error('Error saving document request:', error);
        } finally {
            this.loading = false;
        }
    }

    /**
     * @description Resets the selection in the datatable
     */
    resetTableSelection() {
        const dataTable = this.template.querySelector(
            'c-ri-_-policy-pipeline-table'
        );
        if (dataTable) {
            dataTable.resetSelection();
        }
    }
    // Show toast notification
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant,
            })
        );
    }

    handleBulkResultModalClose() {
        this.showBulkResultModal = false;
        this.bulkActionResult = null;
    }

    handleRowSelection(event) {
        this.selectedRows = event.detail.dispatchedRows || event.detail.selectedRows || [];
    }

    /**
     * @description Persists current filters to Platform Cache, localStorage
     */
    async persistFilters() {
        try {
            const userId = getCurrentUserId();
            
            // Use cross-browser persistence (Platform Cache + localStorage)
            await this.cacheUtils.persistFiltersCrossBrowser(this.filters, userId);
        } catch (error) {
            console.error('Error persisting filters:', error);
        }
    }

    /**
     * @description Clears all persisted filters from Platform Cache, localStorage
     */
    async clearPersistedFilters() {
        try {
            const userId = getCurrentUserId();
            
            // Use cross-browser clearing (Platform Cache + localStorage)
            await this.cacheUtils.clearFiltersCrossBrowser(userId);
        } catch (error) {
            console.error('Error clearing persisted filters:', error);
        }
    }

    /**
     * @description Handles sorting changes from the sorting component
     * @param {Event} event - The event object containing sort details
     */
    async handleSortChange(event) {
        // Update filters with new sorting parameters
        this.filters = {
            ...this.filters,
            sortBy: event.detail.sortBy,
            sortDirection: event.detail.sortDirection,
        };
        
        // Reset to first page when sorting changes
        this.pageNumber = 1;
        await this.init();
    }

    // Modal handlers for actions
    handleOpenExploreMarketsModal() {
        this.modals.exploreMarkets = true;
    }

    handleCloseExploreMarketsModal(event) {
        this.modals.exploreMarkets = false;
        if (event && event.detail && event.detail.refresh) {
            this.init();
        }
    }

    handleOpenQuoteAssistModal() {
        this.modals.quoteAssist = true;
    }

    handleCloseQuoteAssistModal() {
        this.modals.quoteAssist = false;
    }

    handleOpenAddQuoteModal() {
        this.modals.addQuote = true;
    }

    handleCloseAddQuoteModal() {
        this.modals.addQuote = false;
    }

    handleOpenSubmitPolicyModal() {
        this.modals.submitPolicy = true;
    }

    handleCloseSubmitPolicyModal() {
        this.modals.submitPolicy = false;
    }

    handleOpenMarkAsLostModal() {
        this.modals.markAsLost = true;
    }

    handleCloseMarkAsLostModal() {
        this.modals.markAsLost = false;
    }

    handleOpenProductOfferingsModal() {
        this.modals.productOfferings = true;
    }

    handleCloseProductOfferingsModal() {
        this.modals.productOfferings = false;
    }

    handleOpenActivitiesModal() {
        this.modals.activities = true;
    }

    handleCloseActivitiesModal() {
        this.modals.activities = false;
    }

    handleOpenDocumentRequestModal() {
        this.modals.documentRequest = true;
    }

    handleCloseDocumentRequestModal() {
        this.modals.documentRequest = false;
    }

    handleOpenEsignModal() {
        this.modals.esign = true;
    }

    handleCloseEsignModal() {
        this.modals.esign = false;
    }

    async handleSendPortalLinkSingle() {
        this.loading = true;
        try {
            const result = await sendPortalLinks({ policyIds: [this.rowId] });
            if (result.success) {
                this.showToast('Success', 'Portal link sent successfully.', 'success');
            } else {
                this.showToast('Error', result.policyResults[0].reason || 'Failed to send portal link', 'error');
            }
            await this.init();
        } catch (error) {
            this.showToast('Error', 'Error sending portal link: ' + (error?.body?.message || error?.message || 'Unknown error'), 'error');
        } finally {
            this.loading = false;
        }
    }

    /**
     * @description Sends portal links to selected policies
     */
    async sendPortalLinks() {
        try {
            this.loading = true;
            
            // Extract policy IDs from selected policies
            const policyIds = this.selectedRows.map((policy) => policy.Id);
            
            if (policyIds.length === 0) {
                this.showToast('Warning', 'Please select at least one policy to send portal links.', 'warning');
                return;
            }

            // Call the Apex method to send portal links
            const result = await sendPortalLinks({ policyIds: policyIds });
            
            // Show detailed result modal
            this.bulkActionResult = result;
            this.showBulkResultModal = true;
            
            // Clear selection after operation
            this.selectedRows = [];
            this.clearTableSelection();
            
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

    /**
     * @description Clears the table selection by calling the table component's clearSelection method
     */
    clearTableSelection() {
        try {
            const tableComponent = this.template.querySelector('c-ri-_-policy-pipeline-custom-table');
            if (tableComponent && typeof tableComponent.clearSelection === 'function') {
                tableComponent.clearSelection();
            }
        } catch (error) {
            console.error('Error clearing policy pipeline table selection:', error);
        }
    }
}
