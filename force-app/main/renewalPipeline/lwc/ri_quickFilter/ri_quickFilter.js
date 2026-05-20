/**
 * @description       : Quick Filter component for Renewal Pipeline
 * @author            : Renegade
 * @group             : Renewal Pipeline
 * @last modified on  : 01-09-2026
 * @last modified by  : Renegade
 **/
import { LightningElement, api, track, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import NAME_FIELD from '@salesforce/schema/Account.Name';
import USER_NAME_FIELD from '@salesforce/schema/User.Name';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import BRANCH_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Branch__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import CUSTOMER_TIER_FIELD from '@salesforce/schema/Account.Customer_Tier__c';

export default class Ri_quickFilter extends LightningElement {
    @track localFilters = {};

    // Controlled by landing page so the spotlight tile survives sidebar remounts
    @api spotlightFilterKey = null;

    _filters = {};
    _initialFilterState = null; // Store initial state to compare changes

    @api
    get filters() {
        return this._filters;
    }
    set filters(value) {
        this._filters = value || {};
        // When filters prop changes, update localFilters
        if (value && Object.keys(value).length > 0) {
            this.resetLocalFilters();
            // Capture initial state after reset
            this.captureInitialState();
        }
    }
    @track stageOptions = [];
    @track riskFlagOptions = [];
    @track billingTypeOptions = [];
    @track customerTierOptions = [];
    @track lobOptions = [];
    @track branchOptions = [];
    @track departmentOptions = [];
    @track moreFiltersExpanded = false;

    // Selected items for lookup fields
    @track selectedBillingCompanies = [];
    @track selectedProducers = [];
    @track selectedAccountManagers = [];

    // Validation errors
    @track expirationDateFromError = '';
    @track expirationDateToError = '';
    @track followUpDateFromError = '';
    @track followUpDateToError = '';
    @track selectedCSRs = [];

    // Pending record IDs for wire service
    @track pendingRecordId = null;
    @track pendingUserRecordId = null;
    @track pendingUserType = null; // 'producer', 'accountManager', or 'csr'
    @track pendingUserQueue = [];

    static MASTER_RECORD_TYPE_ID = '012000000000000AAA';

    connectedCallback() {
        this.initializeStageOptions();
        this.initializeRiskFlagOptions();
        // Only reset localFilters if filters are already available (setter will handle updates)
        if (this._filters && Object.keys(this._filters).length > 0) {
            this.resetLocalFilters();
            // Capture initial state after reset
            this.captureInitialState();
        } else {
            // If no filters provided, capture initial empty state
            this.captureInitialState();
        }
    }

    initializeStageOptions() {
        this.stageOptions = [
            { label: 'Renewal Prep', value: 'Renewal Prep' },
            { label: 'Policy Review', value: 'Policy Review' },
            { label: 'Quoting', value: 'Quoting' },
            {
                label: 'Submission to Carrier(s)',
                value: 'Submission to Carrier(s)',
            },
            { label: 'Proposal', value: 'Proposal' },
            { label: 'Pending', value: 'Pending' },
            {
                label: 'Not Written (Not Sold)',
                value: 'Not Written (Not Sold)',
            },
            { label: 'Renewal', value: 'Renewal' },
            { label: 'Non-Renewed', value: 'Non-Renewed' },
            { label: 'No Renewal Shell', value: 'No Renewal Shell' },
            { label: 'CCV Renewal Shell', value: 'CCV Renewal Shell' },
        ];
    }

    initializeRiskFlagOptions() {
        this.riskFlagOptions = [
            { label: 'Carrier Non Renewal', value: 'Carrier Non Renewal' },
            { label: 'Carrier De-Population', value: 'Carrier De-Population' },
            { label: 'Price Increase', value: 'Price Increase' },
            { label: 'Recent Claims', value: 'Recent_Claims_Filed' },
        ];
    }

    get availableStageOptions() {
        const selectedValues = this.localFilters.stageFilter || [];
        return this.stageOptions.filter(
            (option) => !selectedValues.includes(option.value)
        );
    }

    get availableRiskFlagOptions() {
        const selectedValues = this.localFilters.riskFlagFilter || [];
        return this.riskFlagOptions.filter(
            (option) => !selectedValues.includes(option.value)
        );
    }

    get isQuoteAssistChecked() {
        return this.localFilters.quoteAssistFilter === true;
    }

    get isReferralHandoffChecked() {
        return this.localFilters.referralHandoffFilter === true;
    }

    get availableBillingTypeOptions() {
        const selectedValues = this.localFilters.billingTypeFilter || [];
        return this.billingTypeOptions.filter(
            (option) => !selectedValues.includes(option.value)
        );
    }

    get availableCustomerTierOptions() {
        const selectedValues = this.localFilters.customerTierFilter || [];
        return this.customerTierOptions.filter(
            (option) => !selectedValues.includes(option.value)
        );
    }

    get availableLobOptions() {
        const selectedValues = this.localFilters.lobFilter || [];
        return this.lobOptions.filter(
            (option) => !selectedValues.includes(option.value)
        );
    }

    get availableBranchOptions() {
        const selectedValues = this.localFilters.branchFilter || [];
        return this.branchOptions.filter(
            (option) => !selectedValues.includes(option.value)
        );
    }

    get availableDepartmentOptions() {
        const selectedValues = this.localFilters.departmentFilter || [];
        return this.departmentOptions.filter(
            (option) => !selectedValues.includes(option.value)
        );
    }

    @wire(getPicklistValues, {
        recordTypeId: Ri_quickFilter.MASTER_RECORD_TYPE_ID,
        fieldApiName: POLICY_TYPE_FIELD,
    })
    wiredLobPicklistValues({ error, data }) {
        if (data) {
            this.lobOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
            // Re-run resetLocalFilters if filters are already set (to ensure selected values match options)
            if (this._filters && Object.keys(this._filters).length > 0) {
                this.resetLocalFilters();
            }
        } else if (error) {
            console.error(
                'Error getting picklist values for VRNA__Policy_Type__c:',
                error
            );
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: Ri_quickFilter.MASTER_RECORD_TYPE_ID,
        fieldApiName: BRANCH_FIELD,
    })
    wiredBranchPicklistValues({ error, data }) {
        if (data) {
            this.branchOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error(
                'Error getting picklist values for VRNA__Branch__c:',
                error
            );
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: Ri_quickFilter.MASTER_RECORD_TYPE_ID,
        fieldApiName: DEPARTMENT_FIELD,
    })
    wiredDepartmentPicklistValues({ error, data }) {
        if (data) {
            this.departmentOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
            // Re-run resetLocalFilters if filters are already set (to ensure selected values match options)
            if (this._filters && Object.keys(this._filters).length > 0) {
                this.resetLocalFilters();
            }
        } else if (error) {
            console.error(
                'Error getting picklist values for VRNA__Department__c:',
                error
            );
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: Ri_quickFilter.MASTER_RECORD_TYPE_ID,
        fieldApiName: BILLING_TYPE_FIELD,
    })
    wiredBillingTypePicklistValues({ error, data }) {
        if (data) {
            this.billingTypeOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error(
                'Error getting picklist values for VRNA__Billing_Type__c:',
                error
            );
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: Ri_quickFilter.MASTER_RECORD_TYPE_ID,
        fieldApiName: CUSTOMER_TIER_FIELD,
    })
    wiredCustomerTierPicklistValues({ error, data }) {
        if (data) {
            this.customerTierOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error(
                'Error getting picklist values for Customer_Tier__c:',
                error
            );
        }
    }

    // Wire methods for fetching Account and User records
    @wire(getRecord, { recordId: '$pendingRecordId', fields: [NAME_FIELD] })
    wiredAccount({ error, data }) {
        if (data) {
            const recordId = this.pendingRecordId;
            const recordName = getFieldValue(data, NAME_FIELD);

            // Check if the company is already selected
            const isAlreadySelected = this.selectedBillingCompanies.some(
                (company) => company.name === recordId
            );

            if (!isAlreadySelected) {
                this.selectedBillingCompanies = [
                    ...this.selectedBillingCompanies,
                    {
                        label: recordName,
                        name: recordId,
                    },
                ];
                this.localFilters.billingCompanyFilter =
                    this.selectedBillingCompanies.map((company) => ({
                        id: company.name,
                        name: company.label,
                    }));
            }

            // Reset pending record ID
            this.pendingRecordId = null;
        } else if (error) {
            console.error('Error fetching account:', error);
            this.pendingRecordId = null;
        }
    }

    @wire(getRecord, {
        recordId: '$pendingUserRecordId',
        fields: [USER_NAME_FIELD],
    })
    wiredUser({ error, data }) {
        if (data) {
            const recordId = this.pendingUserRecordId;
            const userName = getFieldValue(data, USER_NAME_FIELD);

            if (this.pendingUserType === 'producer') {
                const isAlreadySelected = this.selectedProducers.some(
                    (producer) => producer.name === recordId
                );
                if (!isAlreadySelected) {
                    this.selectedProducers = [
                        ...this.selectedProducers,
                        {
                            label: userName,
                            name: recordId,
                        },
                    ];
                    this.localFilters.primaryProducerFilter =
                        this.selectedProducers.map((producer) => ({
                            id: producer.name,
                            name: producer.label,
                        }));
                }
            } else if (this.pendingUserType === 'accountManager') {
                const isAlreadySelected = this.selectedAccountManagers.some(
                    (manager) => manager.name === recordId
                );
                if (!isAlreadySelected) {
                    this.selectedAccountManagers = [
                        ...this.selectedAccountManagers,
                        {
                            label: userName,
                            name: recordId,
                        },
                    ];
                    this.localFilters.accountManagerFilter =
                        this.selectedAccountManagers.map((manager) => ({
                            id: manager.name,
                            name: manager.label,
                        }));
                }
            } else if (this.pendingUserType === 'csr') {
                const isAlreadySelected = this.selectedCSRs.some(
                    (csr) => csr.name === recordId
                );
                if (!isAlreadySelected) {
                    this.selectedCSRs = [
                        ...this.selectedCSRs,
                        {
                            label: userName,
                            name: recordId,
                        },
                    ];
                    this.localFilters.csrFilter = this.selectedCSRs.map(
                        (csr) => ({
                            id: csr.name,
                            name: csr.label,
                        })
                    );
                }
            }

            // Process next item in queue
            this.processNextUserInQueue();
        } else if (error) {
            console.error('Error fetching user:', error);
            this.processNextUserInQueue();
        }
    }

    processNextUserInQueue() {
        if (this.pendingUserQueue.length > 0) {
            const nextUser = this.pendingUserQueue.shift();
            this.pendingUserRecordId = nextUser.recordId;
            this.pendingUserType = nextUser.type;
        } else {
            this.pendingUserRecordId = null;
            this.pendingUserType = null;
        }
    }

    addToUserQueue(recordId, type) {
        this.pendingUserQueue.push({ recordId, type });
        if (!this.pendingUserRecordId) {
            this.processNextUserInQueue();
        }
    }

    resetLocalFilters() {
        if (this._filters) {
            const quickFilters = this._filters.quickFilters || {};

            // Map from quickFilters structure to localFilters structure
            // Stage filter
            const stageFilter =
                quickFilters['Stage'] || this._filters.stageFilter || [];

            // Risk Flag filter
            const riskFlagFilter =
                quickFilters['Risk Flag'] || this._filters.riskFlagFilter || [];

            // Support Type filters - extract from supportTypeFilter array
            let quoteAssistFilter = false;
            let referralHandoffFilter = false;
            const supportTypeFilters = this._filters.supportTypeFilter || [];
            if (Array.isArray(supportTypeFilters)) {
                quoteAssistFilter = supportTypeFilters.includes('Quote Assist');
                referralHandoffFilter =
                    supportTypeFilters.includes('Referral Handoff');
            }

            // Due Bucket filters - extract from Due Bucket array
            let dueTodayFilter = false;
            let overdueFilter = false;
            let futureDueFilter = false;
            let renewedFilter = false;
            let pendingFilter = false;
            let lostFilter = false;
            const dueBucketFilters = quickFilters['Due Bucket'] || [];
            if (Array.isArray(dueBucketFilters)) {
                dueTodayFilter = dueBucketFilters.includes('Due Today');
                overdueFilter = dueBucketFilters.includes('Overdue');
                futureDueFilter = dueBucketFilters.includes('Future Due');
                renewedFilter = dueBucketFilters.includes('Renewed');
                pendingFilter = dueBucketFilters.includes('Pending');
                lostFilter = dueBucketFilters.includes('Lost');
            } else {
                // Fallback to flat structure if exists
                dueTodayFilter = this._filters.dueTodayFilter || false;
                overdueFilter = this._filters.overdueFilter || false;
                futureDueFilter = this._filters.futureDueFilter || false;
                renewedFilter = this._filters.renewedFilter || false;
                pendingFilter = this._filters.pendingFilter || false;
                lostFilter = this._filters.lostFilter || false;
            }

            // House filter - three-way selection (All, Yes, No)
            // Convert backend boolean to UI string value
            let houseFilter = 'All';
            if (this._filters.houseFilter === true) {
                houseFilter = 'Yes';
            } else if (this._filters.houseFilter === false) {
                houseFilter = 'No';
            } else if (
                this._filters.houseFilter === 'Yes' ||
                this._filters.houseFilter === 'No' ||
                this._filters.houseFilter === 'All'
            ) {
                houseFilter = this._filters.houseFilter;
            }

            // Payment Mode - check both 'Payment Mode' (old) and 'Pay Mode' (Apex key)
            // Don't use _filters.paymentMode as fallback since it causes cached value to override user selection
            const paymentMode =
                (quickFilters['Pay Mode'] && quickFilters['Pay Mode'][0]) ||
                (quickFilters['Payment Mode'] &&
                    quickFilters['Payment Mode'][0]) ||
                'All';

            // Billing Type filter
            const billingTypeFilter =
                quickFilters['Billing Type'] ||
                this._filters.billingTypeFilter ||
                [];

            // Customer Tier filter
            const customerTierFilter =
                quickFilters['Customer Tier'] ||
                this._filters.customerTierFilter ||
                [];

            // Downloadable Carrier
            const downloadableCarrier =
                (quickFilters['Downloadable Carrier'] &&
                    quickFilters['Downloadable Carrier'][0]) ||
                this._filters.downloadableCarrier ||
                'All';

            // Renewal Payment
            const renewalPayment =
                (quickFilters['Renewal Payment'] &&
                    quickFilters['Renewal Payment'][0]) ||
                this._filters.renewalPayment ||
                'All';

            // Expiration Date - use from and to separately
            const expirationDateFromFilter =
                this._filters.expirationDateFromFilter || '';
            const expirationDateToFilter =
                this._filters.expirationDateToFilter || '';

            // Follow-Up Date - use from and to separately
            const followUpDateFromFilter =
                this._filters.followUpDateFromFilter || '';
            const followUpDateToFilter =
                this._filters.followUpDateToFilter || '';

            // Department and LOB - handle both string arrays and object arrays
            let departmentFilter = this._filters.departmentFilter || [];
            if (
                Array.isArray(departmentFilter) &&
                departmentFilter.length > 0
            ) {
                // If it's an array of objects with value property, extract values
                if (
                    typeof departmentFilter[0] === 'object' &&
                    departmentFilter[0].value
                ) {
                    departmentFilter = departmentFilter.map(
                        (item) => item.value
                    );
                }
                // If it's already strings, keep as is
            } else {
                departmentFilter = [];
            }

            let lobFilter = this._filters.lobFilter || [];
            if (Array.isArray(lobFilter) && lobFilter.length > 0) {
                // If it's an array of objects with value property, extract values
                if (typeof lobFilter[0] === 'object' && lobFilter[0].value) {
                    lobFilter = lobFilter.map((item) => item.value);
                }
                // If it's already strings, keep as is
            } else {
                lobFilter = [];
            }

            // Branch filter - handle both string arrays and object arrays
            let branchFilter = this._filters.branchFilter || [];
            if (Array.isArray(branchFilter) && branchFilter.length > 0) {
                // If it's an array of objects with value property, extract values
                if (
                    typeof branchFilter[0] === 'object' &&
                    branchFilter[0].value
                ) {
                    branchFilter = branchFilter.map((item) => item.value);
                }
                // If it's already strings, keep as is
            } else {
                branchFilter = [];
            }

            this.localFilters = {
                stageFilter: Array.isArray(stageFilter)
                    ? stageFilter
                    : stageFilter
                      ? [stageFilter]
                      : [],
                riskFlagFilter: Array.isArray(riskFlagFilter)
                    ? riskFlagFilter
                    : riskFlagFilter
                      ? [riskFlagFilter]
                      : [],
                quoteAssistFilter: quoteAssistFilter,
                referralHandoffFilter: referralHandoffFilter,
                dueTodayFilter: dueTodayFilter,
                overdueFilter: overdueFilter,
                futureDueFilter: futureDueFilter,
                renewedFilter: renewedFilter,
                pendingFilter: pendingFilter,
                lostFilter: lostFilter,
                houseFilter: houseFilter,
                paymentMode: paymentMode,
                billingTypeFilter: Array.isArray(billingTypeFilter)
                    ? billingTypeFilter
                    : billingTypeFilter
                      ? [billingTypeFilter]
                      : [],
                customerTierFilter: Array.isArray(customerTierFilter)
                    ? customerTierFilter
                    : customerTierFilter
                      ? [customerTierFilter]
                      : [],
                downloadableCarrier: downloadableCarrier,
                renewalPayment: renewalPayment,
                expirationDateFromFilter: expirationDateFromFilter,
                expirationDateToFilter: expirationDateToFilter,
                followUpDateFromFilter: followUpDateFromFilter,
                followUpDateToFilter: followUpDateToFilter,
                billingCompanyFilter: this._filters.billingCompanyFilter || [],
                branchFilter: branchFilter,
                departmentFilter: departmentFilter,
                lobFilter: lobFilter,
                primaryProducerFilter:
                    this._filters.primaryProducerFilter || [],
                accountManagerFilter: this._filters.accountManagerFilter || [],
                csrFilter: this._filters.csrFilter || [],
            };

            // Initialize selected arrays from cached filters for display in UI
            if (
                this._filters.billingCompanyFilter &&
                Array.isArray(this._filters.billingCompanyFilter)
            ) {
                this.selectedBillingCompanies =
                    this._filters.billingCompanyFilter
                        .map((company) => ({
                            label: company.name || company.label || '',
                            name: company.id || company.name || '',
                        }))
                        .filter((item) => item.name); // Filter out invalid items
            }

            if (
                this._filters.primaryProducerFilter &&
                Array.isArray(this._filters.primaryProducerFilter)
            ) {
                this.selectedProducers = this._filters.primaryProducerFilter
                    .map((producer) =>
                        typeof producer === 'object'
                            ? {
                                  label: producer.name || producer.label || '',
                                  name: producer.id || producer.name || '',
                              }
                            : { label: producer, name: producer }
                    )
                    .filter((item) => item.name);
            }

            if (
                this._filters.accountManagerFilter &&
                Array.isArray(this._filters.accountManagerFilter)
            ) {
                this.selectedAccountManagers =
                    this._filters.accountManagerFilter
                        .map((manager) =>
                            typeof manager === 'object'
                                ? {
                                      label:
                                          manager.name || manager.label || '',
                                      name: manager.id || manager.name || '',
                                  }
                                : { label: manager, name: manager }
                        )
                        .filter((item) => item.name);
            }

            if (
                this._filters.csrFilter &&
                Array.isArray(this._filters.csrFilter)
            ) {
                this.selectedCSRs = this._filters.csrFilter
                    .map((csr) =>
                        typeof csr === 'object'
                            ? {
                                  label: csr.name || csr.label || '',
                                  name: csr.id || csr.name || '',
                              }
                            : { label: csr, name: csr }
                    )
                    .filter((item) => item.name);
            }

            // Convert branch filter from objects to strings for select dropdown
            if (
                this._filters.branchFilter &&
                Array.isArray(this._filters.branchFilter) &&
                this._filters.branchFilter.length > 0
            ) {
                if (
                    typeof this._filters.branchFilter[0] === 'object' &&
                    this._filters.branchFilter[0].value
                ) {
                    this.localFilters.branchFilter =
                        this._filters.branchFilter.map((item) => item.value);
                } else if (typeof this._filters.branchFilter[0] === 'string') {
                    this.localFilters.branchFilter = [
                        ...this._filters.branchFilter,
                    ];
                }
            }
        } else {
            // If no filters, initialize with defaults
            this.localFilters = {
                stageFilter: [],
                riskFlagFilter: [],
                dueTodayFilter: false,
                overdueFilter: false,
                futureDueFilter: false,
                renewedFilter: false,
                pendingFilter: false,
                lostFilter: false,
                houseFilter: 'All',
                paymentMode: 'All',
                billingTypeFilter: [],
                customerTierFilter: [],
                downloadableCarrier: 'All',
                expirationDateFilter: '',
                followUpDateFilter: '',
                billingCompanyFilter: [],
                branchFilter: [],
                departmentFilter: [],
                lobFilter: [],
                primaryProducerFilter: [],
                accountManagerFilter: [],
                csrFilter: [],
            };
        }
    }

    // Capture initial filter state for comparison
    captureInitialState() {
        this._initialFilterState = {
            localFilters: JSON.parse(JSON.stringify(this.localFilters)),
            selectedBillingCompanies: JSON.parse(
                JSON.stringify(this.selectedBillingCompanies)
            ),
            selectedProducers: JSON.parse(
                JSON.stringify(this.selectedProducers)
            ),
            selectedAccountManagers: JSON.parse(
                JSON.stringify(this.selectedAccountManagers)
            ),
            selectedCSRs: JSON.parse(JSON.stringify(this.selectedCSRs)),
        };
    }

    // Check if filters have changed from initial state
    get hasFilterChanges() {
        if (!this._initialFilterState) {
            // If no initial state captured yet, disable apply (filters are being loaded)
            return false;
        }

        // Compare localFilters
        const currentLocalFilters = JSON.stringify(this.localFilters);
        const initialLocalFilters = JSON.stringify(
            this._initialFilterState.localFilters
        );

        // Compare selected arrays for lookup fields
        const currentSelected = {
            billingCompanies: JSON.stringify(this.selectedBillingCompanies),
            producers: JSON.stringify(this.selectedProducers),
            accountManagers: JSON.stringify(this.selectedAccountManagers),
            csrs: JSON.stringify(this.selectedCSRs),
        };

        const initialSelected = {
            billingCompanies: JSON.stringify(
                this._initialFilterState.selectedBillingCompanies
            ),
            producers: JSON.stringify(
                this._initialFilterState.selectedProducers
            ),
            accountManagers: JSON.stringify(
                this._initialFilterState.selectedAccountManagers
            ),
            csrs: JSON.stringify(this._initialFilterState.selectedCSRs),
        };

        const hasChanges =
            currentLocalFilters !== initialLocalFilters ||
            currentSelected.billingCompanies !==
                initialSelected.billingCompanies ||
            currentSelected.producers !== initialSelected.producers ||
            currentSelected.accountManagers !==
                initialSelected.accountManagers ||
            currentSelected.csrs !== initialSelected.csrs;

        return hasChanges;
    }

    // Getter for Apply button disabled state
    get isApplyButtonDisabled() {
        return !this.hasFilterChanges;
    }

    // Getters for selected values (for display)
    get selectedStage() {
        return this.localFilters.stageFilter?.length > 0
            ? this.localFilters.stageFilter.join(';')
            : 'All Stages';
    }

    // Getters for select element values (for binding) - always return empty to allow clearing after selection
    get selectedStageValue() {
        return '';
    }

    get selectedRiskFlagValue() {
        return '';
    }

    get selectedBillingTypeValue() {
        return '';
    }

    get selectedCustomerTierValue() {
        return '';
    }

    // Getters for pill items
    get selectedStagePills() {
        if (!Array.isArray(this.localFilters.stageFilter)) {
            return [];
        }
        return this.localFilters.stageFilter.map((value) => {
            const option = this.stageOptions.find((opt) => opt.value === value);
            return {
                label: option ? option.label : value,
                name: value,
            };
        });
    }

    get selectedRiskFlagPills() {
        if (!Array.isArray(this.localFilters.riskFlagFilter)) {
            return [];
        }
        return this.localFilters.riskFlagFilter.map((value) => {
            const option = this.riskFlagOptions.find(
                (opt) => opt.value === value
            );
            return {
                label: option ? option.label : value,
                name: value,
            };
        });
    }

    get selectedBillingTypePills() {
        if (!Array.isArray(this.localFilters.billingTypeFilter)) {
            return [];
        }
        return this.localFilters.billingTypeFilter.map((value) => {
            const option = this.billingTypeOptions.find(
                (opt) => opt.value === value
            );
            return {
                label: option ? option.label : value,
                name: value,
            };
        });
    }

    get selectedCustomerTierPills() {
        if (!Array.isArray(this.localFilters.customerTierFilter)) {
            return [];
        }
        return this.localFilters.customerTierFilter.map((value) => {
            const option = this.customerTierOptions.find(
                (opt) => opt.value === value
            );
            return {
                label: option ? option.label : value,
                name: value,
            };
        });
    }

    get selectedDepartment() {
        return this.localFilters.departmentFilter?.length > 0
            ? this.localFilters.departmentFilter.join(';')
            : 'Select Department';
    }

    get selectedDepartmentValue() {
        return this.localFilters.departmentFilter?.length > 0
            ? this.localFilters.departmentFilter[0]
            : '';
    }

    get selectedLob() {
        return this.localFilters.lobFilter?.length > 0
            ? this.localFilters.lobFilter.join(';')
            : 'Select Line of Business';
    }

    get selectedLobValue() {
        return this.localFilters.lobFilter?.length > 0
            ? this.localFilters.lobFilter[0]
            : '';
    }

    get selectedBranchValue() {
        return '';
    }

    // Getters for pill items
    get selectedBranchPills() {
        if (!Array.isArray(this.localFilters.branchFilter)) {
            return [];
        }
        return this.localFilters.branchFilter.map((value) => {
            const option = this.branchOptions.find(
                (opt) => opt.value === value
            );
            return {
                label: option ? option.label : value,
                name: value,
            };
        });
    }

    get selectedDepartmentPills() {
        if (!Array.isArray(this.localFilters.departmentFilter)) {
            return [];
        }
        return this.localFilters.departmentFilter.map((value) => {
            const option = this.departmentOptions.find(
                (opt) => opt.value === value
            );
            return {
                label: option ? option.label : value,
                name: value,
            };
        });
    }

    get selectedLobPills() {
        if (!Array.isArray(this.localFilters.lobFilter)) {
            return [];
        }
        return this.localFilters.lobFilter.map((value) => {
            const option = this.lobOptions.find((opt) => opt.value === value);
            return {
                label: option ? option.label : value,
                name: value,
            };
        });
    }

    // Filter objects for lightning-record-picker (matching pattern from existing component)
    get billingCompanyFilter() {
        return {
            criteria: [
                {
                    fieldPath: 'RecordType.DeveloperName',
                    operator: 'eq',
                    value: 'Carrier_Broker_Billing_Company',
                },
                {
                    fieldPath: 'VRNA__Billing_Company__c',
                    operator: 'eq',
                    value: true,
                },
            ],
            filterLogic: '1 AND 2',
        };
    }

    get primaryProducerFilter() {
        return {
            criteria: [
                {
                    fieldPath: 'VRNA__Producer__c',
                    operator: 'eq',
                    value: true,
                },
            ],
        };
    }

    get accountManagerFilter() {
        return {
            criteria: [
                {
                    fieldPath: 'VRNA__Account_Manager__c',
                    operator: 'eq',
                    value: true,
                },
            ],
        };
    }

    get csrFilter() {
        return {
            criteria: [
                {
                    fieldPath: 'CSR__c',
                    operator: 'eq',
                    value: true,
                },
            ],
        };
    }

    // Checkbox getters
    get isDueTodayChecked() {
        return this.localFilters.dueTodayFilter === true;
    }

    get isOverdueChecked() {
        return this.localFilters.overdueFilter === true;
    }

    get isFutureDueChecked() {
        return this.localFilters.futureDueFilter === true;
    }

    get isRenewedChecked() {
        return this.localFilters.renewedFilter === true;
    }

    get isPendingChecked() {
        return this.localFilters.pendingFilter === true;
    }

    get isLostChecked() {
        return this.localFilters.lostFilter === true;
    }

    get houseButtonClassAll() {
        const baseClass = 'payment-mode-button';
        const houseFilter = this.localFilters?.houseFilter || 'All';
        return houseFilter === 'All' ? baseClass + ' selected' : baseClass;
    }

    get houseButtonClassYes() {
        const baseClass = 'payment-mode-button';
        const houseFilter = this.localFilters?.houseFilter || 'All';
        return houseFilter === 'Yes' ? baseClass + ' selected' : baseClass;
    }

    get houseButtonClassNo() {
        const baseClass = 'payment-mode-button';
        const houseFilter = this.localFilters?.houseFilter || 'All';
        return houseFilter === 'No' ? baseClass + ' selected' : baseClass;
    }

    get isAutopaySelected() {
        return this.localFilters.paymentMode === 'Autopay';
    }

    get isManualPaySelected() {
        return this.localFilters.paymentMode === 'Manual';
    }

    get isAllPayModeSelected() {
        return (
            !this.localFilters.paymentMode ||
            this.localFilters.paymentMode === 'All'
        );
    }

    get allPayModeButtonClass() {
        const baseClass = 'payment-mode-button';
        return this.isAllPayModeSelected ? baseClass + ' selected' : baseClass;
    }

    get autopayButtonClass() {
        const baseClass = 'payment-mode-button';
        return this.isAutopaySelected ? baseClass + ' selected' : baseClass;
    }

    get manualPayButtonClass() {
        const baseClass = 'payment-mode-button';
        return this.isManualPaySelected ? baseClass + ' selected' : baseClass;
    }

    // Button group getters
    get downloadableCarrierButtonClassAll() {
        return this.localFilters.downloadableCarrier === 'All'
            ? 'button-active'
            : '';
    }

    get downloadableCarrierButtonClassYes() {
        return this.localFilters.downloadableCarrier === 'Yes'
            ? 'button-active'
            : '';
    }

    get downloadableCarrierButtonClassNo() {
        return this.localFilters.downloadableCarrier === 'No'
            ? 'button-active'
            : '';
    }

    // Keep boolean getters for other uses if needed
    get isDownloadableCarrierAll() {
        return this.localFilters.downloadableCarrier === 'All';
    }

    get isDownloadableCarrierYes() {
        return this.localFilters.downloadableCarrier === 'Yes';
    }

    get isDownloadableCarrierNo() {
        return this.localFilters.downloadableCarrier === 'No';
    }

    get renewalPaymentButtonClassAll() {
        return this.localFilters.renewalPayment === 'All'
            ? 'button-active'
            : '';
    }

    get renewalPaymentButtonClassYes() {
        return this.localFilters.renewalPayment === 'Yes'
            ? 'button-active'
            : '';
    }

    get renewalPaymentButtonClassNo() {
        return this.localFilters.renewalPayment === 'No' ? 'button-active' : '';
    }

    get moreFiltersIcon() {
        return this.moreFiltersExpanded
            ? 'utility:chevrondown'
            : 'utility:chevronright';
    }

    // Event handlers
    handleStageChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            // Initialize array if needed
            if (!Array.isArray(this.localFilters.stageFilter)) {
                this.localFilters.stageFilter = [];
            }
            // Add value if not already in array
            if (!this.localFilters.stageFilter.includes(value)) {
                this.localFilters.stageFilter = [
                    ...this.localFilters.stageFilter,
                    value,
                ];
            }
            // Clear the select field
            event.target.value = '';
        }
    }

    handleRiskFlagChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            // Initialize array if needed
            if (!Array.isArray(this.localFilters.riskFlagFilter)) {
                this.localFilters.riskFlagFilter = [];
            }
            // Add value if not already in array
            if (!this.localFilters.riskFlagFilter.includes(value)) {
                this.localFilters.riskFlagFilter = [
                    ...this.localFilters.riskFlagFilter,
                    value,
                ];
            }
            // Clear the select field
            event.target.value = '';
        }
    }

    handleQuoteAssistChange(event) {
        this.localFilters.quoteAssistFilter = event.target.checked;
    }

    handleReferralHandoffChange(event) {
        this.localFilters.referralHandoffFilter = event.target.checked;
    }

    handleDueTodayChange(event) {
        this.localFilters.dueTodayFilter = event.target.checked;
    }

    handleOverdueChange(event) {
        this.localFilters.overdueFilter = event.target.checked;
    }

    handleFutureDueChange(event) {
        this.localFilters.futureDueFilter = event.target.checked;
    }

    handleRenewedChange(event) {
        this.localFilters.renewedFilter = event.target.checked;
    }

    handlePendingChange(event) {
        this.localFilters.pendingFilter = event.target.checked;
    }

    handleLostChange(event) {
        this.localFilters.lostFilter = event.target.checked;
    }

    handleHouseChange(event) {
        const value = event.currentTarget.dataset.value;
        // Create new object to trigger reactivity
        this.localFilters = {
            ...this.localFilters,
            houseFilter: value,
        };
    }

    handlePaymentModeChange(event) {
        this.localFilters.paymentMode = event.currentTarget.dataset.value;
    }

    handleBillingTypeChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            // Initialize array if needed
            if (!Array.isArray(this.localFilters.billingTypeFilter)) {
                this.localFilters.billingTypeFilter = [];
            }
            // Add value if not already in array
            if (!this.localFilters.billingTypeFilter.includes(value)) {
                this.localFilters.billingTypeFilter = [
                    ...this.localFilters.billingTypeFilter,
                    value,
                ];
            }
            // Clear the select field
            event.target.value = '';
        }
    }

    handleCustomerTierChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            // Initialize array if needed
            if (!Array.isArray(this.localFilters.customerTierFilter)) {
                this.localFilters.customerTierFilter = [];
            }
            // Add value if not already in array
            if (!this.localFilters.customerTierFilter.includes(value)) {
                this.localFilters.customerTierFilter = [
                    ...this.localFilters.customerTierFilter,
                    value,
                ];
            }
            // Clear the select field
            event.target.value = '';
        }
    }

    handleDownloadableCarrierChange(event) {
        if (!this.localFilters) {
            this.localFilters = {};
        }
        const value = event.currentTarget.dataset.value;
        this.localFilters = {
            ...this.localFilters,
            downloadableCarrier: value,
        };
    }

    handleRenewalPaymentChange(event) {
        if (!this.localFilters) {
            this.localFilters = {};
        }
        const value = event.currentTarget.dataset.value;
        this.localFilters = { ...this.localFilters, renewalPayment: value };
    }

    handleExpirationDateFromChange(event) {
        const value = event.target.value;
        this.localFilters.expirationDateFromFilter = value;

        // ISO string comparison (YYYY-MM-DD) is lexicographically correct and timezone-safe
        if (value && this.localFilters.expirationDateToFilter) {
            if (value > this.localFilters.expirationDateToFilter) {
                this.expirationDateFromError =
                    'From date cannot be greater than To date';
                event.target.setCustomValidity(this.expirationDateFromError);
            } else {
                this.expirationDateFromError = '';
                this.expirationDateToError = '';
                event.target.setCustomValidity('');
                // Clear To date error if it exists
                const toDateInput = this.template.querySelector(
                    '[data-id="expirationDateToFilter"]'
                );
                if (toDateInput) {
                    toDateInput.setCustomValidity('');
                    toDateInput.reportValidity();
                }
            }
        } else {
            this.expirationDateFromError = '';
            event.target.setCustomValidity('');
        }

        event.target.reportValidity();

        // Update value attribute for CSS styling
        if (value) {
            event.target.setAttribute('value', value);
        } else {
            event.target.removeAttribute('value');
        }
    }

    handleExpirationDateToChange(event) {
        const value = event.target.value;
        this.localFilters.expirationDateToFilter = value;

        // ISO string comparison (YYYY-MM-DD) is lexicographically correct and timezone-safe
        if (value && this.localFilters.expirationDateFromFilter) {
            if (value < this.localFilters.expirationDateFromFilter) {
                this.expirationDateToError =
                    'To date cannot be less than From date';
                event.target.setCustomValidity(this.expirationDateToError);
            } else {
                this.expirationDateFromError = '';
                this.expirationDateToError = '';
                event.target.setCustomValidity('');
                // Clear From date error if it exists
                const fromDateInput = this.template.querySelector(
                    '[data-id="expirationDateFromFilter"]'
                );
                if (fromDateInput) {
                    fromDateInput.setCustomValidity('');
                    fromDateInput.reportValidity();
                }
            }
        } else {
            this.expirationDateToError = '';
            event.target.setCustomValidity('');
        }

        event.target.reportValidity();

        // Update value attribute for CSS styling
        if (value) {
            event.target.setAttribute('value', value);
        } else {
            event.target.removeAttribute('value');
        }
    }

    handleFollowUpDateFromChange(event) {
        const value = event.target.value;
        this.localFilters.followUpDateFromFilter = value;

        // ISO string comparison (YYYY-MM-DD) is lexicographically correct and timezone-safe
        if (value && this.localFilters.followUpDateToFilter) {
            if (value > this.localFilters.followUpDateToFilter) {
                this.followUpDateFromError =
                    'From date cannot be greater than To date';
                event.target.setCustomValidity(this.followUpDateFromError);
            } else {
                this.followUpDateFromError = '';
                this.followUpDateToError = '';
                event.target.setCustomValidity('');
                // Clear To date error if it exists
                const toDateInput = this.template.querySelector(
                    '[data-id="followUpDateToFilter"]'
                );
                if (toDateInput) {
                    toDateInput.setCustomValidity('');
                    toDateInput.reportValidity();
                }
            }
        } else {
            this.followUpDateFromError = '';
            event.target.setCustomValidity('');
        }

        event.target.reportValidity();

        // Update value attribute for CSS styling
        if (value) {
            event.target.setAttribute('value', value);
        } else {
            event.target.removeAttribute('value');
        }
    }

    handleFollowUpDateToChange(event) {
        const value = event.target.value;
        this.localFilters.followUpDateToFilter = value;

        // ISO string comparison (YYYY-MM-DD) is lexicographically correct and timezone-safe
        if (value && this.localFilters.followUpDateFromFilter) {
            if (value < this.localFilters.followUpDateFromFilter) {
                this.followUpDateToError =
                    'To date cannot be less than From date';
                event.target.setCustomValidity(this.followUpDateToError);
            } else {
                this.followUpDateFromError = '';
                this.followUpDateToError = '';
                event.target.setCustomValidity('');
                // Clear From date error if it exists
                const fromDateInput = this.template.querySelector(
                    '[data-id="followUpDateFromFilter"]'
                );
                if (fromDateInput) {
                    fromDateInput.setCustomValidity('');
                    fromDateInput.reportValidity();
                }
            }
        } else {
            this.followUpDateToError = '';
            event.target.setCustomValidity('');
        }

        event.target.reportValidity();

        // Update value attribute for CSS styling
        if (value) {
            event.target.setAttribute('value', value);
        } else {
            event.target.removeAttribute('value');
        }
    }

    handleDepartmentChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            // Initialize array if needed
            if (!Array.isArray(this.localFilters.departmentFilter)) {
                this.localFilters.departmentFilter = [];
            }
            // Add value if not already in array
            if (!this.localFilters.departmentFilter.includes(value)) {
                this.localFilters.departmentFilter = [
                    ...this.localFilters.departmentFilter,
                    value,
                ];
            }
            // Clear the select field
            event.target.value = '';
        }
    }

    handleLobChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            // Initialize array if needed
            if (!Array.isArray(this.localFilters.lobFilter)) {
                this.localFilters.lobFilter = [];
            }
            // Add value if not already in array
            if (!this.localFilters.lobFilter.includes(value)) {
                this.localFilters.lobFilter = [
                    ...this.localFilters.lobFilter,
                    value,
                ];
            }
            // Clear the select field
            event.target.value = '';
        }
    }

    handleBranchChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            // Initialize array if needed
            if (!Array.isArray(this.localFilters.branchFilter)) {
                this.localFilters.branchFilter = [];
            }
            // Add value if not already in array
            if (!this.localFilters.branchFilter.includes(value)) {
                this.localFilters.branchFilter = [
                    ...this.localFilters.branchFilter,
                    value,
                ];
            }
            // Clear the select field
            event.target.value = '';
        }
    }

    // Remove handlers for pills
    handleRemoveDepartment(event) {
        const itemToRemove = event.detail.item.name;
        if (Array.isArray(this.localFilters.departmentFilter)) {
            this.localFilters.departmentFilter =
                this.localFilters.departmentFilter.filter(
                    (item) => item !== itemToRemove
                );
        }
    }

    handleRemoveLob(event) {
        const itemToRemove = event.detail.item.name;
        if (Array.isArray(this.localFilters.lobFilter)) {
            this.localFilters.lobFilter = this.localFilters.lobFilter.filter(
                (item) => item !== itemToRemove
            );
        }
    }

    handleRemoveBranch(event) {
        const itemToRemove = event.detail.item.name;
        if (Array.isArray(this.localFilters.branchFilter)) {
            this.localFilters.branchFilter =
                this.localFilters.branchFilter.filter(
                    (item) => item !== itemToRemove
                );
        }
    }

    handleRemoveStage(event) {
        const itemToRemove = event.detail.item.name;
        if (Array.isArray(this.localFilters.stageFilter)) {
            this.localFilters.stageFilter =
                this.localFilters.stageFilter.filter(
                    (item) => item !== itemToRemove
                );
        }
    }

    handleRemoveRiskFlag(event) {
        const itemToRemove = event.detail.item.name;
        if (Array.isArray(this.localFilters.riskFlagFilter)) {
            this.localFilters.riskFlagFilter =
                this.localFilters.riskFlagFilter.filter(
                    (item) => item !== itemToRemove
                );
        }
    }

    handleRemoveBillingType(event) {
        const itemToRemove = event.detail.item.name;
        if (Array.isArray(this.localFilters.billingTypeFilter)) {
            this.localFilters.billingTypeFilter =
                this.localFilters.billingTypeFilter.filter(
                    (item) => item !== itemToRemove
                );
        }
    }

    handleRemoveCustomerTier(event) {
        const itemToRemove = event.detail.item.name;
        if (Array.isArray(this.localFilters.customerTierFilter)) {
            this.localFilters.customerTierFilter =
                this.localFilters.customerTierFilter.filter(
                    (item) => item !== itemToRemove
                );
        }
    }

    // Helper method to clear lookup field input after selection
    clearLookupFieldInput(dataId) {
        // Use setTimeout to ensure the selection is processed first
        setTimeout(() => {
            // Try both data-id selector and name selector for reliability
            let recordPicker = this.template.querySelector(
                `lightning-record-picker[data-id="${dataId}"]`
            );
            if (!recordPicker) {
                // Fallback to name selector
                const nameMap = {
                    billingCompanyPicker: 'billingCompanyFilter',
                    primaryProducerPicker: 'primaryProducerFilter',
                    accountManagerPicker: 'accountManagerFilter',
                    csrPicker: 'csrFilter',
                };
                const name = nameMap[dataId];
                if (name) {
                    recordPicker = this.template.querySelector(
                        `lightning-record-picker[name="${name}"]`
                    );
                }
            }

            if (recordPicker) {
                try {
                    // For lightning-record-picker with multiple=true, clearSelection should clear the search input
                    // without clearing the selected records (which are shown in pills)
                    if (typeof recordPicker.clearSelection === 'function') {
                        recordPicker.clearSelection();
                    }
                } catch (error) {
                    // Silently handle clearing errors
                }
            }
        }, 300);
    }

    handleBillingCompanyChange(event) {
        const recordId = event.detail.recordId;
        if (recordId) {
            this.pendingRecordId = recordId; // This will trigger the wire service
            this.clearLookupFieldInput('billingCompanyPicker');
        }
    }

    handleRemoveBillingCompany(event) {
        const companyId = event.detail.item.name;
        this.selectedBillingCompanies = this.selectedBillingCompanies.filter(
            (company) => company.name !== companyId
        );
        this.localFilters.billingCompanyFilter =
            this.selectedBillingCompanies.map((company) => ({
                id: company.name,
                name: company.label,
            }));
    }

    handlePrimaryProducerChange(event) {
        const recordId = event.detail.recordId;
        if (recordId) {
            this.addToUserQueue(recordId, 'producer');
            this.clearLookupFieldInput('primaryProducerPicker');
        }
    }

    handleRemoveProducer(event) {
        const producerId = event.detail.item.name;
        this.selectedProducers = this.selectedProducers.filter(
            (producer) => producer.name !== producerId
        );
        this.localFilters.primaryProducerFilter = this.selectedProducers.map(
            (producer) => ({
                id: producer.name,
                name: producer.label,
            })
        );
    }

    handleAccountManagerChange(event) {
        const recordId = event.detail.recordId;
        if (recordId) {
            this.addToUserQueue(recordId, 'accountManager');
            this.clearLookupFieldInput('accountManagerPicker');
        }
    }

    handleRemoveAccountManager(event) {
        const managerId = event.detail.item.name;
        this.selectedAccountManagers = this.selectedAccountManagers.filter(
            (manager) => manager.name !== managerId
        );
        this.localFilters.accountManagerFilter =
            this.selectedAccountManagers.map((manager) => ({
                id: manager.name,
                name: manager.label,
            }));
    }

    handleCSRChange(event) {
        const recordId = event.detail.recordId;
        if (recordId) {
            this.addToUserQueue(recordId, 'csr');
            this.clearLookupFieldInput('csrPicker');
        }
    }

    handleRemoveCSR(event) {
        const csrId = event.detail.item.name;
        this.selectedCSRs = this.selectedCSRs.filter(
            (csr) => csr.name !== csrId
        );
        this.localFilters.csrFilter = this.selectedCSRs.map((csr) => ({
            id: csr.name,
            name: csr.label,
        }));
    }

    handleMoreFiltersToggle() {
        this.moreFiltersExpanded = !this.moreFiltersExpanded;

        // Auto-scroll to More Filters section when expanded
        if (this.moreFiltersExpanded) {
            // Use setTimeout to ensure DOM has updated after expansion
            setTimeout(() => {
                const moreFiltersHeader = this.template.querySelector(
                    '.more-filters-header'
                );
                if (moreFiltersHeader) {
                    moreFiltersHeader.scrollIntoView({
                        behavior: 'smooth',
                        block: 'start',
                    });
                }
            }, 100);
        }
    }

    handleApplyFilters() {
        // Validate date ranges before applying
        if (
            this.expirationDateFromError ||
            this.expirationDateToError ||
            this.followUpDateFromError ||
            this.followUpDateToError
        ) {
            // Show validation errors
            const expFromInput = this.template.querySelector(
                '[data-id="expirationDateFromFilter"]'
            );
            const expToInput = this.template.querySelector(
                '[data-id="expirationDateToFilter"]'
            );
            const followUpFromInput = this.template.querySelector(
                '[data-id="followUpDateFromFilter"]'
            );
            const followUpToInput = this.template.querySelector(
                '[data-id="followUpDateToFilter"]'
            );

            if (expFromInput) expFromInput.reportValidity();
            if (expToInput) expToInput.reportValidity();
            if (followUpFromInput) followUpFromInput.reportValidity();
            if (followUpToInput) followUpToInput.reportValidity();
            return; // Don't apply filters if there's a validation error
        }

        // Build quickFilters object from localFilters
        const quickFilters = {};

        // Map Stage filter
        if (
            this.localFilters.stageFilter &&
            this.localFilters.stageFilter.length > 0
        ) {
            quickFilters['Stage'] = Array.isArray(this.localFilters.stageFilter)
                ? this.localFilters.stageFilter
                : [this.localFilters.stageFilter];
        }

        // Map Risk Flag filter
        if (
            this.localFilters.riskFlagFilter &&
            this.localFilters.riskFlagFilter.length > 0
        ) {
            quickFilters['Risk Flag'] = Array.isArray(
                this.localFilters.riskFlagFilter
            )
                ? this.localFilters.riskFlagFilter
                : [this.localFilters.riskFlagFilter];
        }

        // Map Due Bucket filters
        const dueBucketFilters = [];
        if (this.localFilters.dueTodayFilter === true) {
            dueBucketFilters.push('Due Today');
        }
        if (this.localFilters.overdueFilter === true) {
            dueBucketFilters.push('Overdue');
        }
        if (this.localFilters.futureDueFilter === true) {
            dueBucketFilters.push('Future Due');
        }
        if (this.localFilters.renewedFilter === true) {
            dueBucketFilters.push('Renewed');
        }
        if (this.localFilters.pendingFilter === true) {
            dueBucketFilters.push('Pending');
        }
        if (this.localFilters.lostFilter === true) {
            dueBucketFilters.push('Lost');
        }
        if (dueBucketFilters.length > 0) {
            quickFilters['Due Bucket'] = dueBucketFilters;
        }

        // Map Payment Mode - Apex expects 'Pay Mode' not 'Payment Mode'
        // Only add filter if a specific mode is selected (not 'All' default)
        if (
            this.localFilters.paymentMode &&
            this.localFilters.paymentMode !== 'All'
        ) {
            quickFilters['Pay Mode'] = [this.localFilters.paymentMode];
        }

        // Map Billing Type filter
        if (
            this.localFilters.billingTypeFilter &&
            this.localFilters.billingTypeFilter.length > 0
        ) {
            quickFilters['Billing Type'] = Array.isArray(
                this.localFilters.billingTypeFilter
            )
                ? this.localFilters.billingTypeFilter
                : [this.localFilters.billingTypeFilter];
        }

        // Map Customer Tier filter
        if (
            this.localFilters.customerTierFilter &&
            this.localFilters.customerTierFilter.length > 0
        ) {
            quickFilters['Customer Tier'] = Array.isArray(
                this.localFilters.customerTierFilter
            )
                ? this.localFilters.customerTierFilter
                : [this.localFilters.customerTierFilter];
        }

        // Map Downloadable Carrier
        if (
            this.localFilters.downloadableCarrier &&
            this.localFilters.downloadableCarrier !== 'All'
        ) {
            quickFilters['Downloadable Carrier'] = [
                this.localFilters.downloadableCarrier,
            ];
        }

        // Map Renewal Payment
        if (
            this.localFilters.renewalPayment &&
            this.localFilters.renewalPayment !== 'All'
        ) {
            quickFilters['Renewal Payment'] = [
                this.localFilters.renewalPayment,
            ];
        }

        // LOB filter should be a string array (List<String> in Apex)
        let lobFilter = this.localFilters.lobFilter || [];
        if (!Array.isArray(lobFilter)) {
            lobFilter = lobFilter ? [lobFilter] : [];
        }
        // Ensure all values are strings (not objects)
        lobFilter = lobFilter.map((item) => {
            if (typeof item === 'object' && item.value) {
                return String(item.value);
            }
            return String(item);
        });

        // Department filter should be an object array (List<DepartmentFilter> in Apex) with {value, label}
        let departmentFilter = this.localFilters.departmentFilter || [];
        if (!Array.isArray(departmentFilter)) {
            departmentFilter = departmentFilter ? [departmentFilter] : [];
        }
        // Convert to object array format expected by Apex
        departmentFilter = departmentFilter.map((item) => {
            if (typeof item === 'object' && item.value) {
                return {
                    value: String(item.value),
                    label: item.label || String(item.value),
                };
            }
            // If it's a string, convert to object format
            const strValue = String(item);
            return { value: strValue, label: strValue };
        });

        // Branch filter should be an object array (List<BranchFilter> in Apex) with {value, label}
        let branchFilter = this.localFilters.branchFilter || [];
        if (!Array.isArray(branchFilter)) {
            branchFilter = branchFilter ? [branchFilter] : [];
        }
        // Convert to object array format expected by Apex
        branchFilter = branchFilter.map((item) => {
            if (typeof item === 'object' && item.value) {
                return {
                    value: String(item.value),
                    label: item.label || String(item.value),
                };
            }
            // If it's a string, convert to object format
            const strValue = String(item);
            return { value: strValue, label: strValue };
        });

        // Ensure lookup filters use selected arrays (they're kept in sync, but use selected arrays as source of truth)
        const billingCompanyFilter =
            this.selectedBillingCompanies.length > 0
                ? this.selectedBillingCompanies.map((company) => ({
                      id: company.name,
                      name: company.label,
                  }))
                : this.localFilters.billingCompanyFilter || [];

        const primaryProducerFilter =
            this.selectedProducers.length > 0
                ? this.selectedProducers.map((producer) => ({
                      id: producer.name,
                      name: producer.label,
                  }))
                : this.localFilters.primaryProducerFilter || [];

        const accountManagerFilter =
            this.selectedAccountManagers.length > 0
                ? this.selectedAccountManagers.map((manager) => ({
                      id: manager.name,
                      name: manager.label,
                  }))
                : this.localFilters.accountManagerFilter || [];

        const csrFilter =
            this.selectedCSRs.length > 0
                ? this.selectedCSRs.map((csr) => ({
                      id: csr.name,
                      name: csr.label,
                  }))
                : this.localFilters.csrFilter || [];

        // Build support type filter array from individual checkboxes
        const supportTypeFilter = [];
        if (this.localFilters.quoteAssistFilter === true)
            supportTypeFilter.push('Quote Assist');
        if (this.localFilters.referralHandoffFilter === true)
            supportTypeFilter.push('Referral Handoff');

        // Build the filter object in the format expected by the landing page
        const filters = {
            quickFilters: quickFilters,
            supportTypeFilter: supportTypeFilter,
            billingCompanyFilter: billingCompanyFilter,
            primaryProducerFilter: primaryProducerFilter,
            accountManagerFilter: accountManagerFilter,
            houseFilter:
                this.localFilters.houseFilter === 'Yes'
                    ? true
                    : this.localFilters.houseFilter === 'No'
                      ? false
                      : null,
            expirationDateFromFilter:
                this.localFilters.expirationDateFromFilter || '',
            expirationDateToFilter:
                this.localFilters.expirationDateToFilter || '',
            followUpDateFromFilter:
                this.localFilters.followUpDateFromFilter || '',
            followUpDateToFilter: this.localFilters.followUpDateToFilter || '',
            lobFilter: lobFilter,
            branchFilter: branchFilter,
            departmentFilter: departmentFilter,
            csrFilter: csrFilter,
        };

        // Dispatch the filterchange event with properly formatted filters
        this.dispatchEvent(
            new CustomEvent('filterchange', {
                detail: filters,
            })
        );

        // After applying filters, capture the new state as initial state
        // This ensures the Apply button is disabled until new changes are made
        setTimeout(() => {
            this.captureInitialState();
        }, 100);
    }

    handleResetFilters() {
        const spotlightSidebar = this.template.querySelector(
            'c-ri-_spotlight-sidebar'
        );
        if (spotlightSidebar) {
            spotlightSidebar.reset();
        }

        this.localFilters = {
            stageFilter: [],
            riskFlagFilter: [],
            quoteAssistFilter: false,
            referralHandoffFilter: false,
            dueTodayFilter: false,
            overdueFilter: false,
            futureDueFilter: false,
            renewedFilter: false,
            pendingFilter: false,
            lostFilter: false,
            houseFilter: 'All',
            paymentMode: 'All',
            billingTypeFilter: [],
            customerTierFilter: [],
            downloadableCarrier: 'All',
            renewalPayment: 'All',
            expirationDateFromFilter: '',
            expirationDateToFilter: '',
            followUpDateFromFilter: '',
            followUpDateToFilter: '',
            billingCompanyFilter: [],
            branchFilter: [],
            departmentFilter: [],
            lobFilter: [],
            primaryProducerFilter: [],
            accountManagerFilter: [],
            csrFilter: [],
        };

        // Clear validation errors
        this.expirationDateFromError = '';
        this.expirationDateToError = '';
        this.followUpDateFromError = '';
        this.followUpDateToError = '';

        // Clear custom validity on date inputs and remove value attribute for CSS styling
        const expFromInput = this.template.querySelector(
            '[data-id="expirationDateFromFilter"]'
        );
        const expToInput = this.template.querySelector(
            '[data-id="expirationDateToFilter"]'
        );
        const followUpFromInput = this.template.querySelector(
            '[data-id="followUpDateFromFilter"]'
        );
        const followUpToInput = this.template.querySelector(
            '[data-id="followUpDateToFilter"]'
        );

        if (expFromInput) {
            expFromInput.setCustomValidity('');
            expFromInput.reportValidity();
            expFromInput.removeAttribute('value'); // Remove value attribute to show light placeholder
        }
        if (expToInput) {
            expToInput.setCustomValidity('');
            expToInput.reportValidity();
            expToInput.removeAttribute('value'); // Remove value attribute to show light placeholder
        }
        if (followUpFromInput) {
            followUpFromInput.setCustomValidity('');
            followUpFromInput.reportValidity();
            followUpFromInput.removeAttribute('value'); // Remove value attribute to show light placeholder
        }
        if (followUpToInput) {
            followUpToInput.setCustomValidity('');
            followUpToInput.reportValidity();
            followUpToInput.removeAttribute('value'); // Remove value attribute to show light placeholder
        }

        // Clear selected arrays for UI components
        this.selectedBillingCompanies = [];
        this.selectedProducers = [];
        this.selectedAccountManagers = [];
        this.selectedCSRs = [];

        // Notify parent that filters were reset (distinct from a regular filter change)
        this.dispatchEvent(new CustomEvent('resetfilters'));
        this.handleApplyFilters();
    }
}
