/**
 * @description       : Landing page container/orchestrator for Quote Assist Pipeline
 * @author            : Renegade
 * @group             : Quote Assist Pipeline
 * @last modified on  : 03-26-2026
 * @last modified by  : Ranjan Koirala
 **/
import { LightningElement } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import currentUserId from '@salesforce/user/Id';
import getQuoteAssistPipelineData from '@salesforce/apex/RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData';
import getQuoteAssistPipelineCount from '@salesforce/apex/RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineCount';
import getQuoteAssistPipelineCounterData from '@salesforce/apex/RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineCounterData';
import claimQuoteAssist from '@salesforce/apex/RI_QuoteAssistPipelineExtractor.claimQuoteAssist';
import getIsAdmin from '@salesforce/apex/RI_QuoteAssistPipelineExtractor.getIsAdmin';
// Constants
const DEFAULT_PAGE_SIZE = 25;
const APPROXIMATE_COUNT_THRESHOLD = 50000;
const DEFAULT_FILTERS = {
    limitSize: null,
    offsetSize: null,
    searchTerm: '',
    quickFilters: {},
    sortBy: null,
    sortDirection: null,
    requestorFilter: [],
    assigneeFilter: [],
    riskStateFilter: [],
    neededByFromFilter: '',
    neededByToFilter: '',
    targetPremiumMinFilter: '',
    targetPremiumMaxFilter: '',
};

export default class Ri_quoteAssistPipelineLandingPage extends NavigationMixin(
    LightningElement
) {
    quoteAssists = [];
    error;
    loading = false;
    pageSize = DEFAULT_PAGE_SIZE;
    pageNumber = 1;
    totalRecords = 0;
    totalPages = 0;
    filters = { ...DEFAULT_FILTERS };
    counterData = {};
    serverCounterData = {};
    isSidebarVisible = true;
    drawerPolicyId = '';
    showClaimModal = false;
    claimRecord = null;
    isAdmin = false;

    connectedCallback() {
        this.checkAdmin();
        this.init();
    }

    async checkAdmin() {
        try {
            this.isAdmin = await getIsAdmin();
        } catch (err) {
            this.isAdmin = false;
        }
    }

    get mainContentClass() {
        return this.isSidebarVisible
            ? 'main-content'
            : 'main-content main-content-full';
    }

    get hasActiveFilters() {
        return this.checkHasActiveFilters();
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
        if (
            filters.searchTerm &&
            typeof filters.searchTerm === 'string' &&
            filters.searchTerm.trim() !== ''
        ) {
            return true;
        }

        // Check quickFilters
        if (
            filters.quickFilters &&
            typeof filters.quickFilters === 'object' &&
            !Array.isArray(filters.quickFilters)
        ) {
            const quickFilterEntries = Object.entries(filters.quickFilters);
            for (const [, value] of quickFilterEntries) {
                if (Array.isArray(value) && value.length > 0) {
                    return true;
                }
            }
        }

        // Check all array filters
        const arrayFilters = [
            'requestorFilter',
            'assigneeFilter',
            'riskStateFilter',
        ];

        for (const filterKey of arrayFilters) {
            const value = filters[filterKey];
            if (Array.isArray(value) && value.length > 0) {
                return true;
            }
        }

        // Check date filters
        if (
            filters.neededByFromFilter &&
            typeof filters.neededByFromFilter === 'string' &&
            filters.neededByFromFilter.trim() !== ''
        ) {
            return true;
        }
        if (
            filters.neededByToFilter &&
            typeof filters.neededByToFilter === 'string' &&
            filters.neededByToFilter.trim() !== ''
        ) {
            return true;
        }

        // Check premium filters
        if (
            filters.targetPremiumMinFilter &&
            typeof filters.targetPremiumMinFilter === 'string' &&
            filters.targetPremiumMinFilter.trim() !== ''
        ) {
            return true;
        }
        if (
            filters.targetPremiumMaxFilter &&
            typeof filters.targetPremiumMaxFilter === 'string' &&
            filters.targetPremiumMaxFilter.trim() !== ''
        ) {
            return true;
        }

        return false;
    }

    handleToggleFilters() {
        this.isSidebarVisible = !this.isSidebarVisible;
    }

    get isApproximateCount() {
        return this.totalRecords >= APPROXIMATE_COUNT_THRESHOLD;
    }

    get errorMessage() {
        if (!this.error) return '';
        return (
            this.error.body?.message ||
            this.error.message ||
            'An unexpected error occurred'
        );
    }

    /**
     * @description Initializes component by loading data, count, and counter data in parallel
     */
    async init() {
        this.loading = true;
        this.error = null;
        try {
            await Promise.all([
                this.loadData(),
                this.loadTotalCount(),
                this.loadCounterData(),
            ]);
        } catch (err) {
            this.error = err;
            this.quoteAssists = [];
        } finally {
            this.loading = false;
        }
    }

    /**
     * @description Constructs properly formatted parameters for Apex calls
     * @param {Object} filters - The filters object
     * @param {Object} additionalParams - Additional parameters to include
     * @returns {Object} Properly formatted parameters object
     */
    buildApexParams(filters = {}, additionalParams = {}) {
        const quickFilters = filters?.quickFilters || {};
        const formattedQuickFilters = {};

        for (const [key, value] of Object.entries(quickFilters)) {
            if (value && Array.isArray(value)) {
                formattedQuickFilters[key] = value.map((item) => String(item));
            } else if (value) {
                formattedQuickFilters[key] = [String(value)];
            } else {
                formattedQuickFilters[key] = [];
            }
        }

        const params = {
            limitSize:
                additionalParams?.limitSize || filters?.limitSize || null,
            offsetSize:
                additionalParams?.offsetSize || filters?.offsetSize || null,
            searchTerm: filters?.searchTerm || '',
            quickFilters: formattedQuickFilters,
            sortBy: filters?.sortBy || null,
            sortDirection: filters?.sortDirection || null,
            requestorFilter: filters?.requestorFilter || [],
            assigneeFilter: filters?.assigneeFilter || [],
            riskStateFilter: filters?.riskStateFilter || [],
            neededByFromFilter: filters?.neededByFromFilter || '',
            neededByToFilter: filters?.neededByToFilter || '',
            targetPremiumMinFilter: filters?.targetPremiumMinFilter || '',
            targetPremiumMaxFilter: filters?.targetPremiumMaxFilter || '',
            ...additionalParams,
        };

        return params;
    }

    /**
     * @description Loads quote assist pipeline data from Apex and maps display fields
     */
    mapRecord(record) {
        return {
            ...record,
            policyLink: record.Policy__c ? '/' + record.Policy__c : '',
            accountLink: record.Policy__r?.VRNA__Account__c
                ? '/' + record.Policy__r.VRNA__Account__c
                : '',
            displayPolicyType: record.Policy__r?.VRNA__Policy_Type__c || '',
            displayAccountName: record.Policy__r?.VRNA__Account__r?.Name || '',
            displayDepartment: record.Policy__r?.VRNA__Department__c || '',
            displayRiskState:
                record.Policy__r?.VRNA__Policy_Issuing_State_picklist__c || '',
            displayPolicyStatus: record.Policy__r?.VRNA__Status__c || '',
            displaySupportType: this.getSupportTypeAcronym(
                record.Quote_Assist_Type__c
            ),
            displayTargetPremium: this.formatCurrency(
                record.Policy__r?.VRNA__Target_Premium__c
            ),
            displayNeededBy: this.formatDate(record.Turnaround_Date__c),
            displayRequestor: record.Quote_Assist_Requested_By__r?.Name || '',
            displayCarriersRequested: record.Carriers_Requested__c || '',
            displayAssignee: this.determineAssignee(record),
            isClaimable: this.checkIsClaimable(record),
            quoteAssistId: record.Id,
        };
    }

    async loadData() {
        try {
            const params = this.buildApexParams(this.filters, {
                limitSize: this.pageSize,
                offsetSize: (this.pageNumber - 1) * this.pageSize,
            });

            const data = await getQuoteAssistPipelineData({ params: params });
            this.quoteAssists = data.map((record) => this.mapRecord(record));
            this.counterData = this.serverCounterData;
        } catch (err) {
            console.error('Error loading data:', err);
            throw err;
        }
    }

    /**
     * @description Fetches the total count for pagination
     */
    async loadTotalCount() {
        try {
            const countParams = this.buildApexParams(this.filters);
            const count = await getQuoteAssistPipelineCount({
                params: countParams,
            });
            this.totalRecords = count;
            this.totalPages = Math.ceil(count / this.pageSize);
        } catch (err) {
            console.error('Error fetching count:', err);
            throw err;
        }
    }

    /**
     * @description Loads the counter data for the counter bar summary
     */
    async loadCounterData() {
        try {
            const counterParams = this.buildApexParams(this.filters);
            const counterData = await getQuoteAssistPipelineCounterData({
                params: counterParams,
            });
            this.serverCounterData = counterData;
            this.counterData = counterData;
        } catch (err) {
            console.error('Error loading counter data:', err);
            this.serverCounterData = {};
            this.counterData = {};
        }
    }

    /**
     * @description Determines the display name for the assignee
     * @param {Object} record - The quote assist record
     * @returns {string} The assignee display name or 'Unassigned'
     */
    determineAssignee(record) {
        if (!record.OwnerId) {
            return 'Unassigned';
        }
        // Queue IDs start with '00G'
        if (record.OwnerId.startsWith('00G')) {
            return 'Unassigned';
        }
        return record.Owner?.Name || 'Unassigned';
    }

    /**
     * @description Checks if the record can be claimed by the current user
     * @param {Object} record - The quote assist record
     * @returns {boolean} True if the record is claimable
     */
    checkIsClaimable(record) {
        // Requestor cannot claim their own request
        if (record.Quote_Assist_Requested_By__c === currentUserId) {
            return false;
        }
        if (!record.OwnerId) {
            return true;
        }
        // Queue IDs start with '00G'
        return record.OwnerId.startsWith('00G');
    }

    /**
     * @description Formats a numeric value as USD currency
     * @param {number} value - The value to format
     * @returns {string} Formatted currency string
     */
    formatCurrency(value) {
        if (value === null || value === undefined) {
            return '';
        }
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            minimumFractionDigits: 2,
        }).format(value);
    }

    /**
     * @description Formats a date string for display
     * @param {string} dateStr - The date string to format
     * @returns {string} Formatted date string
     */
    formatDate(dateStr) {
        if (!dateStr) {
            return '';
        }
        return new Date(dateStr + 'T00:00:00').toLocaleDateString('en-US', {
            year: 'numeric',
            month: 'short',
            day: '2-digit',
        });
    }

    getSupportTypeAcronym(value) {
        const acronyms = {
            'Quote Assist': 'QA',
            'Referral Handoff': 'RH',
        };
        return acronyms[value] || value || '';
    }

    handleActions(event) {
        const quoteAssistId = event.detail.quoteAssistId;
        const record = this.quoteAssists.find(
            (qa) => qa.quoteAssistId === quoteAssistId
        );
        if (record && record.Policy__c) {
            this.drawerPolicyId = record.Policy__c;
        }
    }

    /**
     * @description Closes the policy drawer
     */
    handleCloseDrawer() {
        this.drawerPolicyId = '';
    }

    handleClaim(event) {
        const quoteAssistId = event.detail.quoteAssistId;
        const record = this.quoteAssists.find(
            (qa) => qa.quoteAssistId === quoteAssistId
        );
        if (record) {
            this.claimRecord = record;
            this.showClaimModal = true;
        }
    }

    handleClaimCancel() {
        this.showClaimModal = false;
        this.claimRecord = null;
    }

    async handleClaimConfirm(event) {
        const quoteAssistId = event.detail.quoteAssistId;
        const typeLabel =
            this.claimRecord?.Quote_Assist_Type__c || 'Quote Assist';
        try {
            const policyId = this.claimRecord?.Policy__c;
            await claimQuoteAssist({ quoteAssistId });
            this.showClaimModal = false;
            this.claimRecord = null;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: `${typeLabel} claimed successfully. Go to the policy page in the new tab to start working on it.`,
                    variant: 'success',
                })
            );
            if (policyId) {
                this[NavigationMixin.GenerateUrl]({
                    type: 'standard__recordPage',
                    attributes: {
                        recordId: policyId,
                        objectApiName: 'VRNA__Policy__c',
                        actionName: 'view',
                    },
                }).then((url) => {
                    window.open(url, '_blank');
                });
            }
            await this.init();
        } catch (err) {
            console.error('Error claiming quote assist:', err);
            const modal = this.template.querySelector(
                'c-ri_quote-assist-claim-modal'
            );
            if (modal) modal.reset();
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message:
                        err.body?.message ||
                        `An error occurred while claiming the ${typeLabel}.`,
                    variant: 'error',
                })
            );
        }
    }

    /**
     * @description Handles filter changes from the sidebar filter component
     * @param {Event} event - The event containing filter changes in detail
     */
    async handleFilterChange(event) {
        const filterChanges = event.detail;
        this.filters = {
            ...this.filters,
            ...filterChanges,
        };
        this.pageNumber = 1;
        await this.init();
    }

    /**
     * @description Resets all filters to defaults and reloads data
     */
    async handleResetFilters() {
        this.filters = { ...DEFAULT_FILTERS };
        this.pageNumber = 1;
        await this.init();
    }

    /**
     * @description Handles search input from the search bar
     * @param {Event} event - The event containing searchTerm in detail
     */
    async handleSearch(event) {
        this.filters = {
            ...this.filters,
            searchTerm: event.detail.searchTerm,
        };
        this.pageNumber = 1;
        await this.init();
    }

    /**
     * @description Handles sort changes from the table component
     * @param {Event} event - The event containing sortBy and sortDirection in detail
     */
    async handleSort(event) {
        this.filters = {
            ...this.filters,
            sortBy: event.detail.sortBy,
            sortDirection: event.detail.sortDirection,
        };
        this.pageNumber = 1;
        await this.init();
    }

    /**
     * @description Handles page navigation from the table component
     * @param {Event} event - The event containing pageNumber in detail
     */
    handlePageChange(event) {
        const newPageNumber = event.detail.pageNumber;
        if (newPageNumber !== this.pageNumber) {
            this.pageNumber = newPageNumber;
            this.loadData();
        }
    }

    /**
     * @description Handles refresh button click — resets sort to default and reloads data
     */
    async handleRefresh() {
        this.filters = {
            ...this.filters,
            sortBy: null,
            sortDirection: null,
        };
        this.pageNumber = 1;

        // Reset table sort state
        const table = this.template.querySelector(
            'c-ri_custom-quote-assist-table'
        );
        if (table) {
            table.resetSortState();
        }

        await this.init();
    }
}
