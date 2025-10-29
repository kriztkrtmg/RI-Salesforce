import { LightningElement, track } from 'lwc';
import getPolicyPipelineData from '@salesforce/apex/RI_PolicyPipelineExtractor.getPolicyPipelineData';
import getPolicyPipelineCount from '@salesforce/apex/RI_PolicyPipelineExtractor.getPolicyPipelineCount';
import getTotalOpportunityData from '@salesforce/apex/RI_PolicyPipelineExtractor.getTotalOpportunityData';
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
    };
    @track bulkActionResult = null;
    @track showBulkResultModal = false;
    @track activeFilterSections = [];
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
        houseFilter: false,
        branchFilter: [],
        departmentFilter: [],
        lobFilter: [],
        sortBy: 'CreatedDate',
        sortDirection: 'DESC'
    };
    @track isQuickFiltersCollapsed = false;
    timeoutId;
    
      
    @track totalOpportunities = {};
    connectedCallback() {
        this.loadPersistedFilters().then(() => {
            this.init();
        });
        this.addScrollListener();
    }

    disconnectedCallback() {
        this.removeScrollListener();
    }

    addScrollListener() {
        window.addEventListener('scroll', this.handleScroll.bind(this));
    }

    removeScrollListener() {
        window.removeEventListener('scroll', this.handleScroll.bind(this));
    }

    handleScroll() {
        const scrollTop = document.documentElement.scrollTop;
        const windowHeight = window.innerHeight;
        const documentHeight = document.documentElement.scrollHeight;
        
        //Check if scrolled to bottom
        if (scrollTop + windowHeight >= documentHeight) {
            if (!this.isQuickFiltersCollapsed) {
                this.isQuickFiltersCollapsed = true;
            }
        }
    }

    // Component visible to only Beta Users
    // Commented to make it visible to all users
    get hasBetaPermission() {
        // return hasPermission;
        return true;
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

    get isPreviousPageDisabled() {
        return this.pageNumber <= 1 || this.loading;
    }

    get isNextPageDisabled() {
        return this.pageNumber >= this.totalPages || this.loading;
    }

    get selectedQuickFilters() {
        return [...(this.filters.tagFilter || []), ...(this.filters.statusFilter || [])];
    }
    get getQuickFiltersIconName() {
        return this.isQuickFiltersCollapsed ? 'utility:chevronright' : 'utility:chevrondown';
    }
    get quickFiltersToggleLabel() {
        return 'Quick Filters';
    }
    
    get quickFiltersStyle() {
        return this.isQuickFiltersCollapsed ? 'flex-direction: row; width: 100%; gap: 1rem; margin-top: -2rem;' : 'flex-direction: column;';
    }
    get quickFiltersContainerStyle() {
        return `justify-content: ${this.isQuickFiltersCollapsed ? 'flex-start' : 'space-between'};`;
      }
      

    handleToggleQuickFilters() {
        this.isQuickFiltersCollapsed = !this.isQuickFiltersCollapsed;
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
            
            // Update active filter sections if we have filters
            if (this.hasActiveFilters()) {
                this.activeFilterSections = this.getActiveFilterSections();
            }
            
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
                houseFilter: false,
                branchFilter: [],
                departmentFilter: [],
            };
        }
    }

    /**
     * @description Checks if there are any active filters
     * @returns {boolean} True if any filters are active
     */
    hasActiveFilters() {
        const { tagFilter, statusFilter, ...otherFilters } = this.filters;
        
        // Check tag and status filters
        if ((tagFilter && tagFilter.length > 0) || (statusFilter && statusFilter.length > 0)) {
            return true;
        }
        
        // Check other filters
        for (const [, value] of Object.entries(otherFilters)) {
            if (value !== null && value !== undefined && value !== '' && value !== false) {
                if (Array.isArray(value) && value.length > 0) {
                    return true;
                } else if (!Array.isArray(value)) {
                    return true;
                }
            }
        }
        
        return false;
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
                houseFilter: this.filters.houseFilter,
                branchFilter: this.filters.branchFilter,
                departmentFilter: this.filters.departmentFilter,
            };
            const count = await getPolicyPipelineCount({
                params: countParams,
            });
            this.totalRecords = count;
            this.totalPages = Math.ceil(count / this.pageSize);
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
                houseFilter: this.filters.houseFilter,
                branchFilter: this.filters.branchFilter,
                departmentFilter: this.filters.departmentFilter,
                lobFilter: this.filters.lobFilter,
                // Add sorting parameters
                sortBy: this.filters.sortBy || 'CreatedDate',
                sortDirection: this.filters.sortDirection || 'DESC',
            };
            const data = await getPolicyPipelineData({ params: params });
            const formattedData = data.map((policy) => {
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
            const totalOpportunitiesData = await getTotalOpportunityData();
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
        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init(); // Reload data with new filter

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
            houseFilter: false,
            branchFilter: [],
            departmentFilter: [],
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
            this.error = err;
            this.policies = [];
        } finally {
            this.loading = false;
        }
    }

    handleOpenFilterModal() {
        this.modals.filter = true;
    }

    handleCloseFilterModal() {
        this.modals.filter = false;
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
        this.selectedRows = event.detail.dispatchedRows;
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
            const tableComponent = this.template.querySelector('c-ri-_-policy-pipeline-table');
            if (tableComponent && typeof tableComponent.clearSelection === 'function') {
                tableComponent.clearSelection();
            }
        } catch (error) {
            console.error('Error clearing policy pipeline table selection:', error);
        }
    }
}
