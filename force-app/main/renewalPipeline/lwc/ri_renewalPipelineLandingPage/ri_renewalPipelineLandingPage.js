/**
 * @description       : Landing page for the Renewal Pipeline
 * @author            : Sumee
 * @group             :
 * @last modified on  : 10-27-2025
 * @last modified by  : Christopher
 **/
import { LightningElement, track } from 'lwc';
import getRenewalPipelineData from '@salesforce/apex/RI_RenewalPipelineExtractor.getRenewalPipelineData';
import getRenewalPipelineCount from '@salesforce/apex/RI_RenewalPipelineExtractor.getRenewalPipelineCount';
import getRenewalPipelineCounterData from '@salesforce/apex/RI_RenewalPipelineExtractor.getRenewalPipelineCounterData';
import getPicklistLabels from '@salesforce/apex/RI_Utils.getPicklistLabels';
import { createCacheUtils, getCurrentUserId } from 'c/genericCacheUtils';
import saveUserFilters from '@salesforce/apex/RI_PipelineCacheController.saveUserFilters';
import loadUserFilters from '@salesforce/apex/RI_PipelineCacheController.loadUserFilters';
import clearUserFilters from '@salesforce/apex/RI_PipelineCacheController.clearUserFilters';
import getCacheStats from '@salesforce/apex/RI_PipelineCacheController.getCacheStats';

// Constants
const DEFAULT_PAGE_SIZE = 25;

// Helper function to format date as YYYY-MM-DD
function formatDate(date) {
    const year = date.getFullYear();
    const month = String(date.getMonth() + 1).padStart(2, '0');
    const day = String(date.getDate()).padStart(2, '0');
    return `${year}-${month}-${day}`;
}

// Calculate default expiration date range: Last 60 Days to Today, Today to Next 90 Days
// This means: from 60 days ago to 90 days from today
function getDefaultExpirationDateRange() {
    const today = new Date();
    const fromDate = new Date(today);
    fromDate.setDate(fromDate.getDate() - 60);

    const toDate = new Date(today);
    toDate.setDate(toDate.getDate() + 90);

    return {
        expirationDateFromFilter: formatDate(fromDate),
        expirationDateToFilter: formatDate(toDate),
    };
}

const defaultExpirationDates = getDefaultExpirationDateRange();

const DEFAULT_FILTERS = {
    limitSize: null,
    offsetSize: null,
    searchTerm: '',
    quickFilters: {},
    sortBy: 'VRNA__Expiration_Date__c',
    sortDirection: 'ASC',
    expirationDateFromFilter: '',
    expirationDateToFilter: '',
};

export default class RI_RenewalPipelineLandingPage extends LightningElement {
    // Create cache utilities for this pipeline
    cacheUtils = createCacheUtils(
        {
            saveUserFilters,
            loadUserFilters,
            clearUserFilters,
            getCacheStats,
        },
        'RenewalPipeline'
    );

    @track allPolicies = [];
    error;
    loading = true;
    pageSize = DEFAULT_PAGE_SIZE;
    pageNumber = 1;
    _totalPolicyCount = undefined;
    picklistLabelMap = {};
    @track isSidebarVisible = true;

    get mainContentClass() {
        return this.isSidebarVisible
            ? 'main-content'
            : 'main-content main-content-full';
    }

    riskFlagFields = [
        'Carrier_Related_Risk__c',
        'Claims_Related_Risk__c',
        'Coverage_Related_Risk__c',
        'Documents_Related_Risk__c',
        'Engagement_Related_Risk__c',
        'Payment_Related_Risk__c',
        'People_Related_Risk__c',
        'Risk_Profile_Related_Risk__c',
    ];

    @track activeFilterSections = [];
    @track filters = { ...DEFAULT_FILTERS };
    @track counterData = {};
    @track hasFiltersFromMoreFilters = false;
    @track spotlightFilterKey = null;
    @track spotlightLabel = null;
    @track spotlightCopy = null;
    @track spotlightUrgency = null;
    @track spotlightLearnMoreUrl = null;

    // Lifecycle methods
    connectedCallback() {
        this.fetchPicklistLabels().then(async () => {
            await this.loadPersistedFilters();
            this.init();
        });
    }

    get moreFiltersStyle() {
        return this.hasFiltersFromMoreFilters
            ? 'filter-button active'
            : 'filter-button';
    }

    get hasActiveFilters() {
        return this.checkHasActiveFilters();
    }

    get totalPolicyCount() {
        return this._totalPolicyCount !== undefined
            ? this._totalPolicyCount
            : 0;
    }

    handleToggleFilters() {
        // Toggle sidebar visibility
        this.isSidebarVisible = !this.isSidebarVisible;
    }

    handleRowSelection() {
        // Row selection from custom table (reserved for future use)
    }

    handleActionClick() {
        // Actions button click from custom table (reserved for future use)
    }

    handleResetColumnWidths() {
        const tableComponent = this.template.querySelector(
            'c-ri-_custom-renewal-table'
        );
        if (
            tableComponent &&
            typeof tableComponent.resetColumnWidths === 'function'
        ) {
            tableComponent.resetColumnWidths();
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
            const crossBrowserFilters =
                await this.cacheUtils.loadFiltersCrossBrowser(userId);

            // Merge filters with priority
            this.filters = this.cacheUtils.mergeFilters(
                DEFAULT_FILTERS,
                crossBrowserFilters
            );

            // Update active filter sections if we have filters
            if (this.checkHasActiveFilters()) {
                this.activeFilterSections = this.getActiveFilterSections();
                this.hasFiltersFromMoreFilters =
                    this.activeFilterSections.length > 0;
            }
        } catch (error) {
            console.error('Error loading persisted filters:', error);
            const errorMessage = this.extractErrorMessage(error);
            console.error('Error loading persisted filters:', errorMessage);
            // Fallback to default filters
            this.filters = { ...DEFAULT_FILTERS };
        }
    }

    /**
     * @description Checks if there are any active filters
     * @returns {boolean} True if any filters are active (different from defaults)
     */
    checkHasActiveFilters() {
        if (!this.filters) {
            return false;
        }

        const filters = this.filters;

        // Check searchTerm
        if (
            filters.searchTerm &&
            typeof filters.searchTerm === 'string' &&
            filters.searchTerm.trim() !== ''
        ) {
            return true;
        }

        // Check quickFilters - must have at least one key with non-empty array
        if (
            filters.quickFilters &&
            typeof filters.quickFilters === 'object' &&
            !Array.isArray(filters.quickFilters)
        ) {
            const quickFilterEntries = Object.entries(filters.quickFilters);
            if (quickFilterEntries.length > 0) {
                for (const [, value] of quickFilterEntries) {
                    if (Array.isArray(value) && value.length > 0) {
                        return true;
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
            'departmentFilter',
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

        // Check expiration date filters - only return true if different from defaults
        if (
            filters.expirationDateFromFilter &&
            filters.expirationDateFromFilter !==
                DEFAULT_FILTERS.expirationDateFromFilter
        ) {
            return true;
        }
        if (
            filters.expirationDateToFilter &&
            filters.expirationDateToFilter !==
                DEFAULT_FILTERS.expirationDateToFilter
        ) {
            return true;
        }

        // Check follow-up date filters - only return true if non-empty
        if (
            filters.followUpDateFromFilter &&
            typeof filters.followUpDateFromFilter === 'string' &&
            filters.followUpDateFromFilter.trim() !== ''
        ) {
            return true;
        }
        if (
            filters.followUpDateToFilter &&
            typeof filters.followUpDateToFilter === 'string' &&
            filters.followUpDateToFilter.trim() !== ''
        ) {
            return true;
        }

        // Spotlight tile selection should also light up the filter icon
        if (this.spotlightFilterKey) {
            return true;
        }

        return false;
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
        if (
            this.filters.expirationDateFromFilter ||
            this.filters.expirationDateToFilter
        ) {
            activeSections.push('expirationDate');
        }
        if (
            this.filters.followUpDateFromFilter ||
            this.filters.followUpDateToFilter
        ) {
            activeSections.push('followUpDate');
        }
        if (this.filters.lobFilter?.length > 0) {
            activeSections.push('lob');
        }
        if (this.filters.branchFilter?.length > 0) {
            activeSections.push('branch');
        }
        if (this.filters.departmentFilter?.length > 0) {
            activeSections.push('department');
        }
        if (this.filters.csrFilter?.length > 0) {
            activeSections.push('csr');
        }

        return activeSections;
    }

    // Public methods
    /**
     * @description Handles the active sections change event
     * @param {Event} event - The event object
     */
    handleActiveSectionsChange(event) {
        this.activeFilterSections = event.detail.activeSections;
    }

    /**
     * @description Handles general filter changes from the sidebar quick filter
     * @param {Event} event - The event object containing filter changes
     */
    async handleFilterChange(event) {
        const filterChanges = event.detail;

        // Create a new filters object to trigger reactivity
        // Merge with existing filters but ensure quickFilters is properly set
        this.filters = {
            ...this.filters,
            ...filterChanges,
            // Ensure quickFilters is properly set (can be empty object)
            quickFilters:
                filterChanges.quickFilters !== undefined
                    ? filterChanges.quickFilters
                    : this.filters.quickFilters || {},
        };

        // Check if there are any active filters from More Filters section
        this.hasFiltersFromMoreFilters =
            this.getActiveFilterSections().length > 0;

        // Persist filters
        this.persistFilters();

        await this.resetToFirstPageAndRefresh();
    }

    /**
     * @description Handles search functionality
     * @param {Event} event - The event object containing search term
     */
    async handleSearch(event) {
        this.filters.searchTerm = event.detail.searchTerm;

        // Persist filters
        this.persistFilters();

        await this.resetToFirstPageAndRefresh();
    }

    /**
     * @description Refreshes the data while maintaining current filters and page
     */
    async handleRefresh() {
        await this.init();
    }

    /**
     * @description Handles renewal created event and shows refresh confirmation
     */
    handleRenewalCreated(event) {
        console.log('Renewal created event received:', event.detail);
        const message =
            event.detail.message ||
            'Renewal created successfully. Please refresh to see the changes.';

        // Show confirmation dialog
        if (confirm(message + '\n\nClick OK to refresh the page.')) {
            this.handleRefresh();
        }
    }

    // Private methods
    /**
     * @description Initializes the component by fetching data
     */
    async init() {
        await this.executeWithLoading(async () => {
            await Promise.all([
                this.fetchTotalCount(),
                this.loadData(),
                this.loadCounterData(),
            ]);
        });
    }

    /**
     * @description Fetches the total count of records
     */
    async fetchTotalCount() {
        try {
            const countParams = this.buildApexParams(this.filters);
            this._totalPolicyCount = await getRenewalPipelineCount({
                params: countParams,
                category: '',
            });
        } catch (err) {
            const errorMessage = this.extractErrorMessage(err);
            console.error('Error fetching count:', errorMessage);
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
        // Ensure filters is an object
        if (!filters || typeof filters !== 'object') {
            filters = {};
        }

        // Transform branchFilter and departmentFilter arrays to objects if needed
        // Apex expects List<BranchFilter> and List<DepartmentFilter> where each item has {value, label}
        let branchFilter = filters?.branchFilter || [];
        if (Array.isArray(branchFilter) && branchFilter.length > 0) {
            // If it's a string array, convert to object array
            if (typeof branchFilter[0] === 'string') {
                branchFilter = branchFilter.map((value) => ({
                    value,
                    label: value,
                }));
            } else if (typeof branchFilter[0] === 'object') {
                // If it's already an object array, ensure it has value and label properties
                branchFilter = branchFilter
                    .map((item) => {
                        if (item.value) {
                            return {
                                value: String(item.value),
                                label: item.label || String(item.value),
                            };
                        } else if (typeof item === 'string') {
                            return { value: String(item), label: String(item) };
                        }
                        return item;
                    })
                    .filter((item) => item && item.value); // Filter out invalid items
            }
        } else if (!Array.isArray(branchFilter)) {
            branchFilter = [];
        }

        let departmentFilter = filters?.departmentFilter || [];
        if (Array.isArray(departmentFilter) && departmentFilter.length > 0) {
            // If it's a string array, convert to object array
            if (typeof departmentFilter[0] === 'string') {
                departmentFilter = departmentFilter.map((value) => ({
                    value,
                    label: value,
                }));
            } else if (typeof departmentFilter[0] === 'object') {
                // If it's already an object array, ensure it has value and label properties
                departmentFilter = departmentFilter
                    .map((item) => {
                        if (item.value) {
                            return {
                                value: String(item.value),
                                label: item.label || String(item.value),
                            };
                        } else if (typeof item === 'string') {
                            return { value: String(item), label: String(item) };
                        }
                        return item;
                    })
                    .filter((item) => item && item.value); // Filter out invalid items
            }
        } else if (!Array.isArray(departmentFilter)) {
            departmentFilter = [];
        }

        // Ensure lobFilter is an array
        let lobFilter = filters?.lobFilter || [];
        if (!Array.isArray(lobFilter)) {
            lobFilter = [];
        }

        // Ensure quickFilters is an object (Map)
        let quickFilters = filters?.quickFilters;
        if (
            !quickFilters ||
            typeof quickFilters !== 'object' ||
            Array.isArray(quickFilters)
        ) {
            quickFilters = {};
        }

        // Ensure all filter arrays are properly initialized
        const billingCompanyFilter = Array.isArray(
            filters?.billingCompanyFilter
        )
            ? filters.billingCompanyFilter
            : [];
        const primaryProducerFilter = Array.isArray(
            filters?.primaryProducerFilter
        )
            ? filters.primaryProducerFilter
            : [];
        const accountManagerFilter = Array.isArray(
            filters?.accountManagerFilter
        )
            ? filters.accountManagerFilter
            : [];
        const csrFilter = Array.isArray(filters?.csrFilter)
            ? filters.csrFilter
            : [];

        // Build params object with only DTO-compatible properties
        // Match exact DTO property names and types - all properties must be present
        const params = {
            limitSize:
                additionalParams?.limitSize !== undefined
                    ? additionalParams.limitSize
                    : filters?.limitSize !== undefined &&
                        filters.limitSize !== null
                      ? filters.limitSize
                      : null,
            offsetSize:
                additionalParams?.offsetSize !== undefined
                    ? additionalParams.offsetSize
                    : filters?.offsetSize !== undefined &&
                        filters.offsetSize !== null
                      ? filters.offsetSize
                      : null,
            searchTerm:
                filters?.searchTerm !== undefined
                    ? filters.searchTerm || ''
                    : '',
            quickFilters: quickFilters || {},
            billingCompanyFilter: billingCompanyFilter || [],
            primaryProducerFilter: primaryProducerFilter || [],
            accountManagerFilter: accountManagerFilter || [],
            houseFilter:
                filters?.houseFilter === true
                    ? true
                    : filters?.houseFilter === false
                      ? false
                      : null,
            expirationDateFromFilter:
                filters?.expirationDateFromFilter !== undefined
                    ? filters.expirationDateFromFilter || ''
                    : '',
            expirationDateToFilter:
                filters?.expirationDateToFilter !== undefined
                    ? filters.expirationDateToFilter || ''
                    : '',
            followUpDateFromFilter:
                filters?.followUpDateFromFilter !== undefined
                    ? filters.followUpDateFromFilter || ''
                    : '',
            followUpDateToFilter:
                filters?.followUpDateToFilter !== undefined
                    ? filters.followUpDateToFilter || ''
                    : '',
            lobFilter: lobFilter || [],
            branchFilter: branchFilter || [],
            departmentFilter: departmentFilter || [],
            csrFilter: csrFilter || [],
            supportTypeFilter: Array.isArray(filters?.supportTypeFilter)
                ? filters.supportTypeFilter
                : [],
            sortBy: filters?.sortBy || 'VRNA__Expiration_Date__c',
            sortDirection: filters?.sortDirection || 'ASC',
            spotlightFilterKey: this.spotlightFilterKey || null,
        };

        return params;
    }

    handleSpotlightFilterChange(event) {
        const { filterKey, urgency, label, bannerCopy, learnMoreUrl } =
            event.detail;
        this.spotlightFilterKey = filterKey || null;
        this.spotlightLabel = label || null;
        this.spotlightCopy = bannerCopy || null;
        this.spotlightUrgency = urgency || null;
        this.spotlightLearnMoreUrl = learnMoreUrl || null;
        this.resetToFirstPageAndRefresh();
    }

    /**
     * @description Loads the policy data with current filters and pagination
     */
    async loadData() {
        try {
            const params = this.buildQueryParams();
            const rawPolicies = await getRenewalPipelineData({
                params,
                category: '',
            });
            this.allPolicies = this.transformPolicyData(rawPolicies);
        } catch (err) {
            console.error('Error loading data:', err);
            throw err;
        }
    }

    /**
     * @description Loads the counter data for quick filters summary
     */
    async loadCounterData() {
        try {
            const params = this.buildApexParams(this.filters);
            const data = await getRenewalPipelineCounterData({ params });
            this.counterData = data;
        } catch (err) {
            console.error('Error loading counter data:', err);
            this.counterData = this.getDefaultCounterData();
        }
    }

    getDefaultCounterData() {
        return {
            savedPercentage: 0,
            expiringLobs: 0,
            expiringPremium: 0,
            // needsAttention: 0,
            // late: 0,
            renewed: 0,
            lost: 0,
        };
    }

    /**
     * @description Builds query parameters for API calls
     * @returns {Object} The query parameters object
     */
    buildQueryParams() {
        const offset = (this.pageNumber - 1) * this.pageSize;
        // Use buildApexParams to ensure only DTO-compatible properties are sent
        const params = this.buildApexParams(this.filters, {
            limitSize: this.pageSize,
            offsetSize: offset,
        });
        return params;
    }

    /**
     * @description Fetches picklist labels for risk flag fields
     */
    async fetchPicklistLabels() {
        try {
            this.picklistLabelMap = await getPicklistLabels({
                sObjectName: 'VRNA__Policy__c',
                fieldApiNames: this.riskFlagFields,
            });
        } catch (e) {
            this.picklistLabelMap = {};
        }
    }

    /**
     * @description Formats effective date with "Effective In X days" or "Overdue" logic
     * @param {string} dateString - The date string to format
     * @param {string} status - The status to determine date display logic
     * @returns {string} Formatted date string
     */
    formatStatusDate(dateString, status) {
        if (!dateString) return '';

        const date = new Date(dateString + 'T00:00:00');
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        date.setHours(0, 0, 0, 0);

        const diffTime = date - today;
        const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));

        const formattedDate = this.formatDate(dateString);

        // For Lost status: show date if available
        if (
            status === 'Lost' ||
            status === 'Not Written (Not Sold)' ||
            status === 'Cancelled' ||
            status === 'Flat Cancelled' ||
            status === 'Expired'
        ) {
            return formattedDate;
        }

        // For renewed, new and other written policy: only show effective date
        if (
            status === 'Renewal' ||
            status === 'New' ||
            status === 'Rewritten' ||
            status === 'Non-Renewed' ||
            status === 'Pending Cancellation'
        ) {
            return formattedDate;
        }

        // For other statuses: show date with "Effective In X days" or "Overdue"
        if (diffDays > 0) {
            return `${formattedDate} | Effective In ${diffDays} D`;
        } else if (diffDays < 0) {
            return `${formattedDate} | Overdue`;
        } else {
            return `${formattedDate} | Today`;
        }
    }

    /**
     * @description Transforms raw policy data into component-friendly format
     * Field Mapping:
     * - Policy/Account Name: From Expiring Policy (current policy record - Name, VRNA__Account__r.Name)
     * - Policy Number/Carrier: From Expiring Policy (current policy record - VRNA__Policy_Number__c, VRNA__Billing_Company__r.Name)
     * - Renewal Status/Date: Status from Superseding Policy (VRNA__Superseded_By__r) if available, otherwise from current policy (Renewal_Stage__c or VRNA__Status__c), Date from VRNA__Effective_Date__c
     * - Renewal Premium: From Superseding Policy (VRNA__Initial_Premium_Amount__c on current policy)
     * - Payment Mode: From Expiring Policy (Pay_Mode__c on current policy record)
     * - Producer/AM: From Expiring Policy (VRNA__Primary_Producer__r.Name, VRNA__Account_Manager__r.Name on current policy record)
     * - Follow-Up Date/Reason: From Superseding Policy (Policy_Follow_Up_Date__c, Policy_Follow_Up_Reason__c on current policy)
     * @param {Array} data - Raw policy data from Apex
     * @returns {Array} Transformed policy data
     */
    transformPolicyData(data) {
        return data.map((policy) => {
            // Use current policy for expiring premium (going from current to superseded)
            const expiringPremium =
                policy?.VRNA__Initial_Premium_Amount__c || 0;
            const renewalPremium =
                policy?.VRNA__Superseded_By__r
                    ?.VRNA__Initial_Premium_Amount__c || 0;

            // Calculate percentage increase using formula: (RP-EP)/EP * 100
            let premiumIncrease = 0;
            if (expiringPremium > 0 && renewalPremium > 0) {
                premiumIncrease =
                    ((renewalPremium - expiringPremium) / expiringPremium) *
                    100;
            }

            // Collect all risk flag fields from current policy and map API values to labels
            const prior = policy || {};
            let allFlags = [];
            this.riskFlagFields.forEach((field) => {
                if (prior[field]) {
                    allFlags = allFlags.concat(
                        prior[field]
                            .split(';')
                            .map(
                                (f) =>
                                    this.picklistLabelMap[field]?.[f.trim()] ||
                                    f.trim()
                            )
                            .filter(Boolean)
                    );
                }
            });
            const priorRiskFlags = allFlags.join(', ');

            // Tag value and color
            const tagValue = policy.Renewal_Stage__c || '';
            const email = policy?.VRNA__Account__r?.VRNA__Email__c || '';
            const phone = policy?.VRNA__Account__r?.Phone || '';

            // Renewal Status: Check if superseded policy exists AND is not a CCV
            const isCCV =
                policy?.VRNA__Superseded_By__r?.CCV_Policy__c === true;
            const hasSupersededId = !!policy?.VRNA__Superseded_By__c;
            const hasValidSupersededPolicy = hasSupersededId && !isCCV;
            let displayStatus = hasValidSupersededPolicy
                ? policy?.VRNA__Superseded_By__r?.VRNA__Status__c
                : hasSupersededId && isCCV
                  ? 'CCV Renewal Shell'
                  : 'No Renewal Shell';

            // Date: Superseding Effective Date (VRNA__Superseded_By__r.VRNA__Effective_Date__c) with "Effective In" logic
            const effectiveDate = hasValidSupersededPolicy
                ? policy?.VRNA__Superseded_By__r?.VRNA__Effective_Date__c
                : null;
            const displayDate = effectiveDate
                ? this.formatStatusDate(effectiveDate, displayStatus)
                : '';
            const expirationDate = policy?.VRNA__Expiration_Date__c;
            const displayExpirationDate = expirationDate
                ? this.formatStatusDate(expirationDate, displayStatus)
                : '';

            // Policy/Account Name: From Expiring Policy details (current policy record)
            const expiringPolicyName = policy?.VRNA__Policy_Type__c || '';
            const expiringAccountName = policy?.VRNA__Account__r?.Name || '';
            const expiringPolicyExpirationDate =
                policy?.VRNA__Expiration_Date__c
                    ? this.formatDate(policy.VRNA__Expiration_Date__c)
                    : '';

            // Policy Number/Carrier: From Expiring Policy details (current policy record)
            const expiringPolicyNumber = policy?.VRNA__Policy_Number__c || '';
            const expiringBillingCarrierName =
                policy?.VRNA__Billing_Company__r?.Name || '';
            const carrierPortalUrl =
                policy?.VRNA__Billing_Company__r?.Carrier_Portal_URL__c || '';

            // Payment Mode: From Expiring Policy details (current policy record)
            const expiringPayMode = policy?.Pay_Mode__c || '';

            // Producer/Account Manager: From Expiring Policy details (current policy record)
            const expiringProducer =
                policy?.VRNA__Primary_Producer__r?.Name || '';
            const expiringAccountManager =
                policy?.VRNA__Account_Manager__r?.Name || '';

            const followUpDate = hasValidSupersededPolicy
                ? this.formatDate(
                      policy?.VRNA__Superseded_By__r?.Policy_Follow_Up_Date__c
                  )
                : '';
            const followUpReason = hasValidSupersededPolicy
                ? policy?.VRNA__Superseded_By__r?.Policy_Follow_Up_Reason__c ||
                  ''
                : '';

            return {
                ...policy,
                email,
                phone,
                name: `${expiringPolicyName} - ${expiringAccountName}`,
                accountLink: policy?.VRNA__Account__c
                    ? `/lightning/r/Account/${policy.VRNA__Account__c}/view`
                    : '',
                accountName: expiringAccountName,
                policyLink: policy?.Id
                    ? `/lightning/r/VRNA__Policy__c/${policy.Id}/view`
                    : '',
                policyType: expiringPolicyExpirationDate
                    ? `${expiringPolicyName} - ${expiringPolicyExpirationDate}`
                    : expiringPolicyName,
                policyStatus: displayStatus,
                carrierName: expiringBillingCarrierName,
                carrierLink: carrierPortalUrl,
                priorExpiredPolicyExpirationDate: displayDate,
                expirationDate: displayExpirationDate,
                followUpDate: followUpDate,
                followUpReason: followUpReason,
                // Renewal Premium: From Superseding Policy (the renewed policy)
                renewalPremium: renewalPremium,
                premiumIncrease: premiumIncrease.toFixed(2),
                priorRiskFlags,
                riskCategory: policy?.Risk_Category__c || '',
                tagValue,
                primaryProducer: expiringProducer,
                accountManager: expiringAccountManager,
                policySummary: policy?.Policy_Summary__c || '',
                comparisonSummary: policy?.Comparison_Summary__c || '',
                renewalSummaryReceived:
                    policy?.Renewal_Summary_Received__c || false,
                carrierDisplay:
                    expiringBillingCarrierName && expiringPolicyNumber
                        ? `${expiringBillingCarrierName} - ${expiringPolicyNumber}`
                        : '',
                carrierPortalUrl,
                policyNumber: expiringPolicyNumber,
                payMode: expiringPayMode,
            };
        });
    }

    /**
     * @description Formats a date string for display
     * @param {string} dateString - The date string to format
     * @returns {string} Formatted date or empty string
     */
    formatDate(dateString) {
        if (!dateString) return '';

        return new Date(dateString + 'T00:00:00').toLocaleDateString('en-US', {
            year: 'numeric',
            month: 'short',
            day: '2-digit',
        });
    }

    /**
     * @description Resets to first page and refreshes data
     */
    async resetToFirstPageAndRefresh() {
        this.pageNumber = 1;
        await this.init();
    }

    /**
     * @description Handles page navigation event from the custom renewal table
     * @param {Event} event - The event object containing page navigation details
     */
    handleFollowUpUpdated() {
        this.loadData();
    }

    /**
     * @description Reloads pipeline data when the superseded policy drawer is closed (same as refresh: count, grid, counters)
     */
    async handlePipelineDataReload() {
        await this.init();
    }

    async handlePageNavigate(event) {
        try {
            const { pageNumber } = event.detail;
            await this.executeWithLoading(async () => {
                this.pageNumber = pageNumber;
                await this.loadData();
            });
        } catch (error) {
            console.error('Error in handlePageNavigate:', error);
            throw error;
        }
    }

    /**
     * @description Executes a function with loading state management
     * @param {Function} asyncFunction - The async function to execute
     */
    async executeWithLoading(asyncFunction) {
        this.loading = true;
        this.error = null;

        try {
            await asyncFunction();
        } catch (err) {
            this.error = this.extractErrorMessage(err);
        } finally {
            this.loading = false;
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
            sortFields: event.detail.sortFields,
        };

        // Reset to first page when sorting changes
        this.pageNumber = 1;
        await this.init();
    }

    /**
     * @description Extracts error message from error object
     * @param {Error} err - The error object
     * @returns {string} The extracted error message
     */
    extractErrorMessage(err) {
        if (!err) return 'An unknown error occurred';
        if (err.body && err.body.message) return err.body.message;
        if (err.body && typeof err.body === 'string') return err.body;
        if (err.message) return err.message;
        if (typeof err === 'string') return err;
        return JSON.stringify(err) || 'An error occurred while loading data';
    }

    /**
     * @description Persists current filters to Platform Cache, localStorage
     * Sort state is excluded from persistence so the default sort is always
     * applied on fresh page loads.
     */
    async persistFilters() {
        try {
            const userId = getCurrentUserId();

            // Strip sort-related keys — sort state should not survive across sessions
            const { sortBy, sortDirection, sortFields, ...filtersToCache } =
                this.filters;

            // Use cross-browser persistence (Platform Cache + localStorage)
            await this.cacheUtils.persistFiltersCrossBrowser(
                filtersToCache,
                userId
            );
        } catch (error) {
            console.error('Error persisting filters:', error);
        }
    }
}
