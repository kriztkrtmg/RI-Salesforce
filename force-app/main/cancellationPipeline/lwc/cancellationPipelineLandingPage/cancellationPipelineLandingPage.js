/**
 * @description       : 
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 09-23-2025
 * @last modified by  : Ranjan Koirala
**/
import { LightningElement, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { encodeDefaultFieldValues } from 'lightning/pageReferenceUtils';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import getCancellationPipelineData from '@salesforce/apex/RI_CancellationPipelineExtractor.getCancellationPipelineData';
import getCancellationPipelineCount from '@salesforce/apex/RI_CancellationPipelineExtractor.getCancellationPipelineCount';
import getCancellationPipelineCounterData from '@salesforce/apex/RI_CancellationPipelineExtractor.getCancellationPipelineCounterData';
import sendPortalLinks from '@salesforce/apex/RI_CancellationPipelineExtractor.sendPortalLinks';
import { createCacheUtils, getCurrentUserId } from 'c/genericCacheUtils';
import saveUserFilters from '@salesforce/apex/RI_PipelineCacheController.saveUserFilters';
import loadUserFilters from '@salesforce/apex/RI_PipelineCacheController.loadUserFilters';
import clearUserFilters from '@salesforce/apex/RI_PipelineCacheController.clearUserFilters';
import getCacheStats from '@salesforce/apex/RI_PipelineCacheController.getCacheStats';
import CHANGE_REQUEST_OBJECT from '@salesforce/schema/VRNA__Change_Request_Endorsement__c';

// Constants
const DEFAULT_PAGE_SIZE = 25;
const DEFAULT_FILTERS = {
    limitSize: null,
    offsetSize: null,
    searchTerm: '',
    quickFilters: {
        Tag: ["Not Started", "In Progress"]
    },
    sortBy: 'Cancellation_Notice_Received_Date__c',
    sortDirection: 'ASC'
};

export default class CancellationPipelineLandingPage extends NavigationMixin(LightningElement) {
    // Create cache utilities for this pipeline
    cacheUtils = createCacheUtils({
        saveUserFilters,
        loadUserFilters,
        clearUserFilters,
        getCacheStats
    }, 'CancellationPipeline');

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
    @track selectedRows = [];
    @track modals = {
        bulkAction: false
    };
    @track bulkActionResult = null;
    @track showBulkResultModal = false;
    @track isSidebarVisible = true;
    changeRequestRecordTypeIds = {};

    // Wire to get Change Request Endorsement object info for record types
    @wire(getObjectInfo, { objectApiName: CHANGE_REQUEST_OBJECT })
    handleChangeRequestObjectInfo({ data, error }) {
        if (data) {
            const recordTypes = data.recordTypeInfos;
            
            for (let rtId in recordTypes) {
                const rt = recordTypes[rtId];
                const rtName = rt.name || '';
                const rtDevName = rt.developerName || '';
                
                // Match PL record types (starts with "PL" or contains "Personal")
                if (rtName.startsWith('PL') || rtDevName.startsWith('PL') || 
                    rtName.includes('Personal') || rtDevName.includes('Personal')) {
                    this.changeRequestRecordTypeIds.pl = rt.recordTypeId;
                }
                // Match CL record types (starts with "CL" or contains "Commercial")
                else if (rtName.startsWith('CL') || rtDevName.startsWith('CL') || 
                         rtName.includes('Commercial') || rtDevName.includes('Commercial')) {
                    this.changeRequestRecordTypeIds.cl = rt.recordTypeId;
                }
            }
        } else if (error) {
            console.error('Error fetching Change Request record types:', error);
        }
    }
    timeoutId;

    async connectedCallback() {
        await this.loadPersistedFilters();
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
        return 'Quick Filters';
    }

    get quickFiltersStyle() {
        return this.isQuickFiltersCollapsed ? 'flex-direction: row; width: 100%; gap: 1rem; margin-top: -1rem;' : 'flex-direction: column;';
    }

    get quickFiltersContainerStyle() {
        return `justify-content: ${this.isQuickFiltersCollapsed ? 'flex-start' : 'space-between'};`;
    }

    get selectedPoliciesLength() {
        return this.selectedRows?.length || 0;
    }

    get isActionButtonDisabled() {
        return this.selectedPoliciesLength < 1;
    }

    get totalPolicies() {
        return this.policies.length;
    }

    get mainContentClass() {
        return this.isSidebarVisible ? 'main-content' : 'main-content main-content-full';
    }

    get hasActiveFilters() {
        return this.checkHasActiveFilters();
    }

    handleToggleFilters() {
        this.isSidebarVisible = !this.isSidebarVisible;
    }

    handleToggleQuickFilters() {
        this.isQuickFiltersCollapsed = !this.isQuickFiltersCollapsed;
    }

    /**
     * @description Checks if there are any active filters (different from defaults)
     * @returns {boolean} True if any filters are active
     */
    checkHasActiveFilters() {
        if (!this.filters) {
            return false;
        }
        
        const filters = this.filters;
        
        // Check searchTerm
        if (filters.searchTerm && typeof filters.searchTerm === 'string' && filters.searchTerm.trim() !== '') {
            return true;
        }
        
        // Check quickFilters - must have at least one key with non-empty array
        // Compare against default quickFilters to exclude default Tag values
        if (filters.quickFilters && typeof filters.quickFilters === 'object' && !Array.isArray(filters.quickFilters)) {
            const defaultQuickFilters = DEFAULT_FILTERS.quickFilters || {};
            const quickFilterEntries = Object.entries(filters.quickFilters);
            
            if (quickFilterEntries.length > 0) {
                for (const [key, value] of quickFilterEntries) {
                    if (Array.isArray(value) && value.length > 0) {
                        // Check if this filter differs from default
                        const defaultValue = defaultQuickFilters[key];
                        if (!defaultValue || !this.arraysEqual(value, defaultValue)) {
                            return true;
                        }
                    }
                }
            }
        }
        
        // Check all array filters - only return true if array has items
        const arrayFilters = [
            'billingCompanyFilter',
            'primaryProducerFilter',
            'accountManagerFilter',
            'csrFilter',
            'lobFilter',
            'branchFilter',
            'departmentFilter'
        ];
        
        for (const filterKey of arrayFilters) {
            const value = filters[filterKey];
            if (Array.isArray(value) && value.length > 0) {
                return true;
            }
        }
        
        // Check boolean filters - only return true if boolean is true
        if (filters.houseFilter === true) {
            return true;
        }
        
        // Check cancellation date filters - only return true if non-empty
        if (filters.cancellationDateFromFilter && typeof filters.cancellationDateFromFilter === 'string' && filters.cancellationDateFromFilter.trim() !== '') {
            return true;
        }
        if (filters.cancellationDateToFilter && typeof filters.cancellationDateToFilter === 'string' && filters.cancellationDateToFilter.trim() !== '') {
            return true;
        }

        // Check notice received date filters
        if (filters.noticeReceivedDateFromFilter && typeof filters.noticeReceivedDateFromFilter === 'string' && filters.noticeReceivedDateFromFilter.trim() !== '') {
            return true;
        }
        if (filters.noticeReceivedDateToFilter && typeof filters.noticeReceivedDateToFilter === 'string' && filters.noticeReceivedDateToFilter.trim() !== '') {
            return true;
        }
        
        // Check effective date filters - only return true if non-empty
        if (filters.effectiveDateFromFilter && typeof filters.effectiveDateFromFilter === 'string' && filters.effectiveDateFromFilter.trim() !== '') {
            return true;
        }
        if (filters.effectiveDateToFilter && typeof filters.effectiveDateToFilter === 'string' && filters.effectiveDateToFilter.trim() !== '') {
            return true;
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
     * @description Helper method to compare two arrays for equality
     * @param {Array} arr1 - First array
     * @param {Array} arr2 - Second array
     * @returns {boolean} True if arrays are equal
     */
    arraysEqual(arr1, arr2) {
        if (!arr1 || !arr2) return false;
        if (arr1.length !== arr2.length) return false;
        const sorted1 = [...arr1].sort();
        const sorted2 = [...arr2].sort();
        return sorted1.every((val, index) => val === sorted2[index]);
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

    /**
     * @description Loads and merges filters from multiple sources (URL, Platform Cache, localStorage, defaults)
     * Priority: URL > Platform Cache > localStorage > defaults
     */
    async loadPersistedFilters() {
        try {
            const userId = getCurrentUserId();

            // Load filters from different sources using cross-browser loading
            const crossBrowserFilters = await this.cacheUtils.loadFiltersCrossBrowser(userId);

            // Remove sort params from cached filters so default sort always applies on page load
            if (crossBrowserFilters) {
                delete crossBrowserFilters.sortBy;
                delete crossBrowserFilters.sortDirection;
            }

            // Merge filters with priority
            this.filters = this.cacheUtils.mergeFilters(DEFAULT_FILTERS, crossBrowserFilters);

            // Update active filter sections if we have filters
            if (this.hasActiveFilters) {
                this.activeFilterSections = this.getActiveFilterSections();
            }

        } catch (error) {
            console.error('Error loading persisted filters:', error);
            // Fallback to default filters
            this.filters = { ...DEFAULT_FILTERS };
        }
    }


    /**
     * @description Determines which filter sections should be open based on active filters
     * @returns {Array} Array of active section names
     */
    getActiveFilterSections() {
        const activeSections = [];

        if (this.filters.billingCompanyFilter?.length > 0) {
            activeSections.push('billingCompany');
        }
        if (this.filters.primaryProducerFilter?.length > 0) {
            activeSections.push('primaryProducer');
        }
        if (this.filters.accountManagerFilter?.length > 0) {
            activeSections.push('accountManager');
        }
        if (this.filters.houseFilter) {
            activeSections.push('house');
        }
        if (this.filters.expirationDateFromFilter || this.filters.expirationDateToFilter) {
            activeSections.push('expirationDate');
        }
        if (this.filters.lobFilter?.length > 0) {
            activeSections.push('lob');
        }

        return activeSections;
    }


    async fetchTotalCount() {
        try {
            const countParams = this.buildApexParams(this.filters);
            console.log('fetchTotalCount - params being sent to Apex:', JSON.stringify(countParams, null, 2));

            // Validate parameters before sending
            this.validateApexParams(countParams);

            const count = await getCancellationPipelineCount({
                params: countParams
            });
            this.totalRecords = count;
            console.log('fetchTotalCount - total records:', this.totalRecords);
            this.totalPages = Math.ceil(count / this.pageSize);
        } catch (err) {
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
            if (value && Array.isArray(value)) {
                // Ensure all array elements are strings
                formattedQuickFilters[key] = value.map(item => String(item));
            } else if (value) {
                formattedQuickFilters[key] = [String(value)];
            } else {
                formattedQuickFilters[key] = [];
            }
        }

        // If no quickFilters, ensure it's an empty object, not undefined
        if (Object.keys(formattedQuickFilters).length === 0) {
            formattedQuickFilters[''] = [];
        }

        // Convert branch filter from string array to BranchFilter objects if needed
        let branchFilter = filters?.branchFilter || [];
        if (Array.isArray(branchFilter) && branchFilter.length > 0) {
            if (typeof branchFilter[0] === 'string') {
                // Convert string array to BranchFilter objects
                branchFilter = branchFilter.map(branchValue => ({
                    value: branchValue,
                    label: branchValue
                }));
            } else if (typeof branchFilter[0] === 'object' && branchFilter[0] !== null) {
                // Ensure existing objects have correct structure
                branchFilter = branchFilter.map(item => {
                    if (item.value && item.label) {
                        return item; // Already correct structure
                    } else if (typeof item === 'string') {
                        return { value: item, label: item };
                    } else {
                        return { value: String(item), label: String(item) };
                    }
                });
            }
        }

        // Convert department filter from string array to DepartmentFilter objects if needed
        let departmentFilter = filters?.departmentFilter || [];
        if (Array.isArray(departmentFilter) && departmentFilter.length > 0) {
            if (typeof departmentFilter[0] === 'string') {
                // Convert string array to DepartmentFilter objects
                departmentFilter = departmentFilter.map(deptValue => ({
                    value: deptValue,
                    label: deptValue
                }));
            } else if (typeof departmentFilter[0] === 'object' && departmentFilter[0] !== null) {
                // Ensure existing objects have correct structure
                departmentFilter = departmentFilter.map(item => {
                    if (item.value && item.label) {
                        return item; // Already correct structure
                    } else if (typeof item === 'string') {
                        return { value: item, label: item };
                    } else {
                        return { value: String(item), label: String(item) };
                    }
                });
            }
        }

        const params = {
            limitSize: additionalParams?.limitSize || filters?.limitSize || null,
            offsetSize: additionalParams?.offsetSize || filters?.offsetSize || null,
            searchTerm: filters?.searchTerm || '',
            quickFilters: formattedQuickFilters,
            expirationDateFromFilter: filters?.expirationDateFromFilter || '',
            expirationDateToFilter: filters?.expirationDateToFilter || '',
            // Add sorting parameters
            sortBy: filters?.sortBy || 'Cancellation_Notice_Received_Date__c',
            sortDirection: filters?.sortDirection || 'ASC',
            cancellationDateFromFilter: filters?.cancellationDateFromFilter || '',
            cancellationDateToFilter: filters?.cancellationDateToFilter || '',
            noticeReceivedDateFromFilter: filters?.noticeReceivedDateFromFilter || '',
            noticeReceivedDateToFilter: filters?.noticeReceivedDateToFilter || '',
            billingCompanyFilter: filters?.billingCompanyFilter || [],
            houseFilter: filters?.houseFilter || false,
            lobFilter: filters?.lobFilter || [],
            primaryProducerFilter: filters?.primaryProducerFilter || [],
            accountManagerFilter: filters?.accountManagerFilter || [],
            branchFilter: branchFilter,
            departmentFilter: departmentFilter,
            csrFilter: filters?.csrFilter || [],
            ...additionalParams
        };

        return params;
    }

    /**
     * @description Validates Apex parameters before sending to identify potential issues
     * @param {Object} params - The parameters to validate
     */
    validateApexParams(params) {
        console.log('validateApexParams - Starting validation...');

        // Check for undefined or null values that might cause issues
        const problematicFields = [];

        Object.entries(params).forEach(([key, value]) => {
            if (value === undefined) {
                problematicFields.push(`${key}: undefined`);
            } else if (value === null && key !== 'limitSize' && key !== 'offsetSize') {
                problematicFields.push(`${key}: null`);
            } else if (Array.isArray(value)) {
                // Check for invalid array elements
                value.forEach((item, index) => {
                    if (item === undefined) {
                        problematicFields.push(`${key}[${index}]: undefined`);
                    } else if (typeof item === 'object' && item !== null) {
                        // Check object properties
                        Object.entries(item).forEach(([propKey, propValue]) => {
                            if (propValue === undefined) {
                                problematicFields.push(`${key}[${index}].${propKey}: undefined`);
                            }
                        });
                    }
                });
            } else if (typeof value === 'object' && value !== null) {
                // Check object properties
                Object.entries(value).forEach(([propKey, propValue]) => {
                    if (propValue === undefined) {
                        problematicFields.push(`${key}.${propKey}: undefined`);
                    }
                });
            }
        });

        if (problematicFields.length > 0) {
            console.error('validateApexParams - Found problematic fields:', problematicFields);
        } else {
            console.log('validateApexParams - All parameters look valid');
        }
    }

    async loadData() {
        try {
            const params = this.buildApexParams(this.filters, {
                limitSize: this.pageSize,
                offsetSize: (this.pageNumber - 1) * this.pageSize
            });
            console.log('loadData - params being sent to Apex:', JSON.stringify(params, null, 2));

            // Validate parameters before sending
            this.validateApexParams(params);

            const data = await getCancellationPipelineData({ params: params });
            this.policies = data.map(policy => {
                return {
                    ...policy,
                    policyLink: policy?.Id ? `/lightning/r/VRNA__Policy__c/${policy.Id}/view` : '',
                    accountLink: policy?.VRNA__Account__c ? `/lightning/r/Account/${policy.VRNA__Account__c}/view` : '',
                    accountName: policy?.VRNA__Account__r?.Name || '',
                    Superseded_By_Deep_Link__c: policy?.VRNA__Superseded_By__r &&
                        !policy?.VRNA__Superseded_By__r?.CCV_Policy__c ?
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
                        : "",
                    remarketEffectiveDate: policy?.VRNA__Superseded_By__r?.VRNA__Effective_Date__c || '',
                    // Ensure Pay_Mode__c and VRNA__Initial_Premium_Amount__c are properly included
                    Pay_Mode__c: policy?.Pay_Mode__c || '',
                    VRNA__Initial_Premium_Amount__c: policy?.VRNA__Initial_Premium_Amount__c || '0'
                };
            });
        } catch (err) {
            console.error('Error loading data:', err);
            throw err;
        }
    }

    /**
     * @description Loads the counter data for quick filters summary
     * Uses buildApexParams to ensure all filters (including quickFilters) are applied
     */
    async loadCounterData() {
        try {
            // Use buildApexParams to ensure consistency with other queries and include all filters
            const counterParams = this.buildApexParams(this.filters);
            console.log('loadCounterData - params being sent to Apex:', JSON.stringify(counterParams, null, 2));
            
            const counterData = await getCancellationPipelineCounterData({
                params: counterParams
            });
            this.counterData = counterData;
            console.log('loadCounterData - counterData received:', JSON.stringify(counterData, null, 2));
        } catch (err) {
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

        // Debounce persistFilters()
        clearTimeout(this.timeoutId);
        this.timeoutId = setTimeout(() => {
            this.persistFilters();
        }, 5000); // debounce delay (ms)
    }

    async handleFilterChange(event) {
        // Update filters object with new filter values from event
        const filterChanges = event.detail;

        // Create a new filters object to trigger reactivity
        this.filters = {
            ...this.filters,
            ...filterChanges
        };

        // Persist filters
        this.persistFilters();

        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init(); // Reload data with new filter
    }

    async handleResetFilters() {
        this.filters = { ...DEFAULT_FILTERS };

        // Clear persisted filters (await to ensure cache is cleared before reload)
        await this.clearPersistedFilters();

        // Reset table sort state and column widths
        const tableComponent = this.template.querySelector('c-ri-_custom-cancellation-table');
        if (tableComponent) {
            tableComponent.resetSortState();
            tableComponent.resetColumnWidths();
        }

        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init(); // Reload data with new filter
    }

    handleResetColumnWidths() {
        const tableComponent = this.template.querySelector('c-ri-_custom-cancellation-table');
        if (tableComponent) {
            tableComponent.resetColumnWidths();
        }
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

    handleRowSelection(event) {
        try {
            if (event.detail && event.detail.selectedRows) {
                this.selectedRows = event.detail.selectedRows;
            } else if (event.detail && event.detail.dispatchedRows) {
                // Legacy support for old table component
                this.selectedRows = event.detail.dispatchedRows;
            } else {
                console.error('Invalid row selection event structure in landing page:', event.detail);
            }
        } catch (error) {
            console.error('Error in landing page handleRowSelection:', error);
        }
    }

    handlePageNavigate(event) {
        const newPageNumber = event.detail.pageNumber;
        if (newPageNumber !== this.pageNumber) {
            this.pageNumber = newPageNumber;
            this.init();
        }
    }

    handleActionClick(event) {
        const policyId = event.detail.policyId;
        // Handle action click - you can open a modal or navigate here
        // For now, we'll keep the existing table's action handling logic
        console.log('Action clicked for policy:', policyId);
    }

    handleReinstate(event) {
        const policyId = event.detail.policyId;
        
        // Find the policy to get department information
        const policy = this.policies.find(p => p.Id === policyId);
        
        if (!policy) {
            console.error('Policy not found for Reinstate');
            return;
        }

        // Determine record type based on department
        const department = policy.VRNA__Department__c || '';
        
        // Check if department contains 'Personal' (handles 'Personal', 'Personal Lines', etc.)
        const isPersonal = department.toLowerCase().includes('personal');
        const recordTypeId = isPersonal
            ? this.changeRequestRecordTypeIds.pl
            : this.changeRequestRecordTypeIds.cl;

        if (!recordTypeId) {
            console.error('Unable to determine record type for Reinstate. Department:', department, 'Available RT IDs:', this.changeRequestRecordTypeIds);
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: `Unable to determine Change Request record type for department: ${department || 'Not specified'}. Please try again.`,
                    variant: 'error'
                })
            );
            return;
        }

        const defaultValues = encodeDefaultFieldValues({
            VRNA__Policy__c: policyId,
            VRNA__Type__c: 'Reinstatement',
            VRNA__Status__c: 'Finished'
        });

        // Navigate to new Change Request Endorsement page
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'VRNA__Change_Request_Endorsement__c',
                actionName: 'new'
            },
            state: {
                defaultFieldValues: defaultValues,
                recordTypeId: recordTypeId
            }
        });
    }

    handleRemarket(event) {
        const policyId = event.detail.policyId;
        
        // Navigate to Remarket quick action in the same tab
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/lightning/action/quick/VRNA__Policy__c.Remarket?objectApiName=VRNA__Policy__c&context=RECORD_DETAIL&recordId=${policyId}`
            }
        });
    }

    handleOpenBulkActionModal() {
        this.modals.bulkAction = true;
    }

    handleCloseBulkActionModal() {
        this.modals.bulkAction = false;
    }

    handleSendPortalLink() {
        this.handleCloseBulkActionModal();
        this.sendPortalLinks();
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
     * @description Handles sorting changes from the sorting component
     * @param {Event} event - The event object containing sort details
     */
    async handleSortChange(event) {        
        // Update filters with new sorting parameters
        this.filters = {
            ...this.filters,
            sortBy: event.detail.sortBy,
            sortDirection: event.detail.sortDirection
        };
        
        // Reset to first page when sorting changes
        this.pageNumber = 1;
        await this.init();
    }

    /**
     * @description Handles refresh button click
     */
    async handleRefresh() {
        await this.init();
    }

    /**
     * @description Handles refresh data event from table component
     */
    async handleRefreshData() {
        await this.init();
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
            this.bulkActionResult = result;
            this.showBulkResultModal = true;
            
            // Clear selection after successful operation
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
            const tableComponent = this.template.querySelector('c-ri-_custom-cancellation-table');
            if (tableComponent && typeof tableComponent.clearSelection === 'function') {
                tableComponent.clearSelection();
            }
            // Also try legacy table component for backward compatibility
            const legacyTableComponent = this.template.querySelector('c-cancellation-pipeline-table');
            if (legacyTableComponent && typeof legacyTableComponent.clearSelection === 'function') {
                legacyTableComponent.clearSelection();
            }
        } catch (error) {
            console.error('Error clearing table selection:', error);
        }
    }

    /**
     * @description Shows a toast message
     * @param {String} title - Toast title
     * @param {String} message - Toast message
     * @param {String} variant - Toast variant (success, error, warning, info)
     */
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            })
        );
    }

    handleBulkResultModalClose() {
        this.showBulkResultModal = false;
        this.bulkActionResult = null;
    }

}