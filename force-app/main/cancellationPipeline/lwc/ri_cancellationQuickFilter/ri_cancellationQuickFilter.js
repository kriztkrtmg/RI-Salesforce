/**
 * @description       : Quick Filter component for Cancellation Pipeline
 * @author            : Renegade
 * @group             : Cancellation Pipeline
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

export default class Ri_cancellationQuickFilter extends LightningElement {
    @track localFilters = {};

    // Controlled by landing page so the spotlight tile survives sidebar remounts
    @api spotlightFilterKey = null;

    _filters = {};
    _initialFilterState = null;

    @api
    get filters() {
        return this._filters;
    }
    set filters(value) {
        this._filters = value || {};
        if (value && Object.keys(value).length > 0) {
            this.resetLocalFilters();
            this.captureInitialState();
        }
    }

    @track statusOptions = [];
    @track cancellationReasonOptions = [];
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
    @track selectedCSRs = [];

    // Validation errors for date ranges
    @track cancellationDateFromError = '';
    @track cancellationDateToError = '';
    @track noticeReceivedDateFromError = '';
    @track noticeReceivedDateToError = '';
    @track followUpDateFromError = '';
    @track followUpDateToError = '';

    // Pending record IDs for wire service
    @track pendingRecordId = null;
    @track pendingUserRecordId = null;
    @track pendingUserType = null;
    @track pendingUserQueue = [];

    static MASTER_RECORD_TYPE_ID = '012000000000000AAA';

    connectedCallback() {
        this.initializeStatusOptions();
        this.initializeCancellationReasonOptions();
        if (this._filters && Object.keys(this._filters).length > 0) {
            this.resetLocalFilters();
            this.captureInitialState();
        } else {
            this.captureInitialState();
        }
    }

    initializeStatusOptions() {
        this.statusOptions = [
            { label: 'Cancelled', value: 'Cancelled' },
            { label: 'Flat Cancelled', value: 'Flat Cancelled' },
            { label: 'Pending Cancellation', value: 'Pending Cancellation' },
        ];
    }

    initializeCancellationReasonOptions() {
        // Based on RI_CancellationPipelineConstants
        this.cancellationReasonOptions = [
            {
                label: 'Broker of Record Change',
                value: 'Broker of Record Change',
            },
            { label: "Insured's Request", value: "Insured's Request" },
            { label: 'Underwriting Reasons', value: 'Underwriting Reasons' },
            { label: 'Non-Payment', value: 'Non-Payment' },
            { label: 'AOR', value: 'AOR' },
            { label: 'Other', value: 'Other' },
            { label: 'Rewritten', value: 'Rewritten' },
            { label: 'Not Taken', value: 'Not Taken' },
        ];
    }

    @wire(getPicklistValues, {
        recordTypeId: Ri_cancellationQuickFilter.MASTER_RECORD_TYPE_ID,
        fieldApiName: POLICY_TYPE_FIELD,
    })
    wiredLobPicklistValues({ error, data }) {
        if (data) {
            this.lobOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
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
        recordTypeId: Ri_cancellationQuickFilter.MASTER_RECORD_TYPE_ID,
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
        recordTypeId: Ri_cancellationQuickFilter.MASTER_RECORD_TYPE_ID,
        fieldApiName: DEPARTMENT_FIELD,
    })
    wiredDepartmentPicklistValues({ error, data }) {
        if (data) {
            this.departmentOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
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
        recordTypeId: Ri_cancellationQuickFilter.MASTER_RECORD_TYPE_ID,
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
        recordTypeId: Ri_cancellationQuickFilter.MASTER_RECORD_TYPE_ID,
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

    @wire(getRecord, { recordId: '$pendingRecordId', fields: [NAME_FIELD] })
    wiredAccount({ error, data }) {
        if (data) {
            const recordId = this.pendingRecordId;
            const recordName = getFieldValue(data, NAME_FIELD);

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

            // Status filters (checkboxes)
            const statusFilter =
                quickFilters['Status'] || this._filters.statusFilter || [];

            // Cancellation Reason filter
            const cancellationReasonFilter =
                quickFilters['Cancellation Reason'] ||
                this._filters.cancellationReasonFilter ||
                [];

            // Pay Mode - segmented control (All, Auto, Manual)
            const payMode =
                (quickFilters['Pay Mode'] && quickFilters['Pay Mode'][0]) ||
                this._filters.payMode ||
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

            // Term filters (checkboxes)
            const termFilter =
                quickFilters['Term'] || this._filters.termFilter || [];

            // House - segmented control (All, Yes, No)
            const house =
                (quickFilters['House'] && quickFilters['House'][0]) ||
                this._filters.house ||
                'All';

            // Cancellation Date
            const cancellationDateFromFilter =
                this._filters.cancellationDateFromFilter || '';
            const cancellationDateToFilter =
                this._filters.cancellationDateToFilter || '';

            // Notice Received Date
            const noticeReceivedDateFromFilter =
                this._filters.noticeReceivedDateFromFilter || '';
            const noticeReceivedDateToFilter =
                this._filters.noticeReceivedDateToFilter || '';

            // Department and LOB
            let departmentFilter = this._filters.departmentFilter || [];
            if (
                Array.isArray(departmentFilter) &&
                departmentFilter.length > 0
            ) {
                if (
                    typeof departmentFilter[0] === 'object' &&
                    departmentFilter[0].value
                ) {
                    departmentFilter = departmentFilter.map(
                        (item) => item.value
                    );
                }
            } else {
                departmentFilter = [];
            }

            let lobFilter = this._filters.lobFilter || [];
            if (Array.isArray(lobFilter) && lobFilter.length > 0) {
                if (typeof lobFilter[0] === 'object' && lobFilter[0].value) {
                    lobFilter = lobFilter.map((item) => item.value);
                }
            } else {
                lobFilter = [];
            }

            // Branch filter
            let branchFilter = this._filters.branchFilter || [];
            if (Array.isArray(branchFilter) && branchFilter.length > 0) {
                if (
                    typeof branchFilter[0] === 'object' &&
                    branchFilter[0].value
                ) {
                    branchFilter = branchFilter.map((item) => item.value);
                }
            } else {
                branchFilter = [];
            }

            this.localFilters = {
                statusFilter: Array.isArray(statusFilter)
                    ? statusFilter
                    : statusFilter
                      ? [statusFilter]
                      : [],
                cancellationReasonFilter: Array.isArray(
                    cancellationReasonFilter
                )
                    ? cancellationReasonFilter
                    : cancellationReasonFilter
                      ? [cancellationReasonFilter]
                      : [],
                payMode: payMode,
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
                termFilter: Array.isArray(termFilter)
                    ? termFilter
                    : termFilter
                      ? [termFilter]
                      : [],
                house: house,
                cancellationDateFromFilter: cancellationDateFromFilter,
                cancellationDateToFilter: cancellationDateToFilter,
                followUpDateFromFilter:
                    this._filters.followUpDateFromFilter || '',
                followUpDateToFilter: this._filters.followUpDateToFilter || '',
                noticeReceivedDateFromFilter: noticeReceivedDateFromFilter,
                noticeReceivedDateToFilter: noticeReceivedDateToFilter,
                billingCompanyFilter: this._filters.billingCompanyFilter || [],
                branchFilter: branchFilter,
                departmentFilter: departmentFilter,
                lobFilter: lobFilter,
                primaryProducerFilter:
                    this._filters.primaryProducerFilter || [],
                accountManagerFilter: this._filters.accountManagerFilter || [],
                csrFilter: this._filters.csrFilter || [],
                dueTodayFilter: false,
                overdueFilter: false,
                futureDueFilter: false,
                quoteAssistFilter: (
                    this._filters.supportTypeFilter || []
                ).includes('Quote Assist'),
                referralHandoffFilter: (
                    this._filters.supportTypeFilter || []
                ).includes('Referral Handoff'),
            };

            // Initialize selected arrays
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
                        .filter((item) => item.name);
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

            // Convert branch filter from objects to strings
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
            // Initialize with defaults
            this.localFilters = {
                statusFilter: [],
                cancellationReasonFilter: [],
                payMode: 'All',
                billingTypeFilter: [],
                customerTierFilter: [],
                termFilter: [],
                house: 'All',
                cancellationDateFromFilter: '',
                cancellationDateToFilter: '',
                followUpDateFromFilter: '',
                followUpDateToFilter: '',
                noticeReceivedDateFromFilter: '',
                noticeReceivedDateToFilter: '',
                billingCompanyFilter: [],
                branchFilter: [],
                departmentFilter: [],
                lobFilter: [],
                primaryProducerFilter: [],
                accountManagerFilter: [],
                csrFilter: [],
                dueTodayFilter: false,
                overdueFilter: false,
                futureDueFilter: false,
                quoteAssistFilter: false,
                referralHandoffFilter: false,
            };
        }
    }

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

    get hasFilterChanges() {
        if (!this._initialFilterState) {
            return false;
        }

        const currentLocalFilters = JSON.stringify(this.localFilters);
        const initialLocalFilters = JSON.stringify(
            this._initialFilterState.localFilters
        );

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

        return (
            currentLocalFilters !== initialLocalFilters ||
            currentSelected.billingCompanies !==
                initialSelected.billingCompanies ||
            currentSelected.producers !== initialSelected.producers ||
            currentSelected.accountManagers !==
                initialSelected.accountManagers ||
            currentSelected.csrs !== initialSelected.csrs
        );
    }

    get isApplyButtonDisabled() {
        return !this.hasFilterChanges;
    }

    get moreFiltersToggleIcon() {
        return this.moreFiltersExpanded
            ? 'utility:chevrondown'
            : 'utility:chevronright';
    }

    // Due Bucket getters
    get isDueTodayChecked() {
        return this.localFilters.dueTodayFilter === true;
    }

    get isOverdueChecked() {
        return this.localFilters.overdueFilter === true;
    }

    get isFutureDueChecked() {
        return this.localFilters.futureDueFilter === true;
    }

    // Support Type getters
    get isQuoteAssistChecked() {
        return this.localFilters.quoteAssistFilter === true;
    }

    get isReferralHandoffChecked() {
        return this.localFilters.referralHandoffFilter === true;
    }

    // Status checkbox getters
    get availableStatusOptions() {
        const selectedValues = this.localFilters.statusFilter || [];
        return this.statusOptions.filter(
            (option) => !selectedValues.includes(option.value)
        );
    }

    get selectedStatusPills() {
        if (!Array.isArray(this.localFilters.statusFilter)) {
            return [];
        }
        return this.localFilters.statusFilter.map((value) => {
            const option = this.statusOptions.find(
                (opt) => opt.value === value
            );
            return {
                label: option ? option.label : value,
                name: value,
            };
        });
    }

    // Pay Mode segmented control getters
    get isPayModeAll() {
        return this.localFilters.payMode === 'All';
    }

    get isPayModeAuto() {
        return this.localFilters.payMode === 'Autopay';
    }

    get isPayModeManual() {
        return this.localFilters.payMode === 'Manual';
    }

    // Pay Mode button class getters
    get payModeButtonClassAll() {
        return this.localFilters.payMode === 'All' ? 'button-active' : '';
    }

    get payModeButtonClassAuto() {
        return this.localFilters.payMode === 'Autopay' ? 'button-active' : '';
    }

    get payModeButtonClassManual() {
        return this.localFilters.payMode === 'Manual' ? 'button-active' : '';
    }

    // House segmented control getters
    get isHouseAll() {
        return this.localFilters.house === 'All';
    }

    get isHouseYes() {
        return this.localFilters.house === 'Yes';
    }

    get isHouseNo() {
        return this.localFilters.house === 'No';
    }

    // House button class getters
    get houseButtonClassAll() {
        return this.localFilters.house === 'All' ? 'button-active' : '';
    }

    get houseButtonClassYes() {
        return this.localFilters.house === 'Yes' ? 'button-active' : '';
    }

    get houseButtonClassNo() {
        return this.localFilters.house === 'No' ? 'button-active' : '';
    }

    // Term checkbox getters
    get isRenewalFirst90Checked() {
        return (
            this.localFilters.termFilter &&
            this.localFilters.termFilter.includes('Renewal First 90')
        );
    }

    get isNewBusinessFirst90Checked() {
        return (
            this.localFilters.termFilter &&
            this.localFilters.termFilter.includes('New Business First 90')
        );
    }

    // Getters for dropdown values
    get selectedCancellationReasonValue() {
        return '';
    }

    get selectedBillingTypeValue() {
        return '';
    }

    get selectedCustomerTierValue() {
        return '';
    }

    get selectedDepartmentValue() {
        return '';
    }

    get selectedLobValue() {
        return '';
    }

    get selectedBranchValue() {
        return '';
    }

    // Getters for filtered options (excluding selected values)
    get availableCancellationReasonOptions() {
        const selected = Array.isArray(
            this.localFilters.cancellationReasonFilter
        )
            ? this.localFilters.cancellationReasonFilter
            : [];
        return this.cancellationReasonOptions.filter(
            (option) => !selected.includes(option.value)
        );
    }

    get availableBillingTypeOptions() {
        const selected = Array.isArray(this.localFilters.billingTypeFilter)
            ? this.localFilters.billingTypeFilter
            : [];
        return this.billingTypeOptions.filter(
            (option) => !selected.includes(option.value)
        );
    }

    get availableCustomerTierOptions() {
        const selected = Array.isArray(this.localFilters.customerTierFilter)
            ? this.localFilters.customerTierFilter
            : [];
        return this.customerTierOptions.filter(
            (option) => !selected.includes(option.value)
        );
    }

    get availableBranchOptions() {
        const selected = Array.isArray(this.localFilters.branchFilter)
            ? this.localFilters.branchFilter
            : [];
        return this.branchOptions.filter(
            (option) => !selected.includes(option.value)
        );
    }

    get availableDepartmentOptions() {
        const selected = Array.isArray(this.localFilters.departmentFilter)
            ? this.localFilters.departmentFilter
            : [];
        return this.departmentOptions.filter(
            (option) => !selected.includes(option.value)
        );
    }

    get availableLobOptions() {
        const selected = Array.isArray(this.localFilters.lobFilter)
            ? this.localFilters.lobFilter
            : [];
        return this.lobOptions.filter(
            (option) => !selected.includes(option.value)
        );
    }

    // Getters for pills
    get selectedCancellationReasonPills() {
        if (!Array.isArray(this.localFilters.cancellationReasonFilter)) {
            return [];
        }
        return this.localFilters.cancellationReasonFilter.map((value) => {
            const option = this.cancellationReasonOptions.find(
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

    // Filter objects for lightning-record-picker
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

    // Event handlers
    handleStatusChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            // Initialize array if needed
            if (!Array.isArray(this.localFilters.statusFilter)) {
                this.localFilters.statusFilter = [];
            }
            // Add value if not already in array
            if (!this.localFilters.statusFilter.includes(value)) {
                this.localFilters.statusFilter = [
                    ...this.localFilters.statusFilter,
                    value,
                ];
            }
            // Clear the select field
            event.target.value = '';
        }
    }

    handleRemoveStatus(event) {
        const itemToRemove = event.detail.item.name;
        if (Array.isArray(this.localFilters.statusFilter)) {
            this.localFilters.statusFilter =
                this.localFilters.statusFilter.filter(
                    (item) => item !== itemToRemove
                );
        }
    }

    handleCancellationReasonChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            if (!Array.isArray(this.localFilters.cancellationReasonFilter)) {
                this.localFilters.cancellationReasonFilter = [];
            }
            if (!this.localFilters.cancellationReasonFilter.includes(value)) {
                this.localFilters.cancellationReasonFilter = [
                    ...this.localFilters.cancellationReasonFilter,
                    value,
                ];
            }
            event.target.value = '';
        }
    }

    handlePayModeChange(event) {
        const value = event.target.dataset.value;
        this.localFilters.payMode = value;
    }

    handleBillingTypeChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            if (!Array.isArray(this.localFilters.billingTypeFilter)) {
                this.localFilters.billingTypeFilter = [];
            }
            if (!this.localFilters.billingTypeFilter.includes(value)) {
                this.localFilters.billingTypeFilter = [
                    ...this.localFilters.billingTypeFilter,
                    value,
                ];
            }
            event.target.value = '';
        }
    }

    handleCustomerTierChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            if (!Array.isArray(this.localFilters.customerTierFilter)) {
                this.localFilters.customerTierFilter = [];
            }
            if (!this.localFilters.customerTierFilter.includes(value)) {
                this.localFilters.customerTierFilter = [
                    ...this.localFilters.customerTierFilter,
                    value,
                ];
            }
            event.target.value = '';
        }
    }

    handleTermChange(event) {
        const term = event.target.dataset.term;
        const checked = event.target.checked;

        if (!Array.isArray(this.localFilters.termFilter)) {
            this.localFilters.termFilter = [];
        }

        if (checked) {
            if (!this.localFilters.termFilter.includes(term)) {
                this.localFilters.termFilter = [
                    ...this.localFilters.termFilter,
                    term,
                ];
            }
        } else {
            this.localFilters.termFilter = this.localFilters.termFilter.filter(
                (t) => t !== term
            );
        }
    }

    handleHouseChange(event) {
        const value = event.target.dataset.value;
        this.localFilters.house = value;
    }

    handleCancellationDateFromChange(event) {
        const value = event.target.value;
        this.localFilters.cancellationDateFromFilter = value;

        // ISO string comparison (YYYY-MM-DD) is lexicographically correct and timezone-safe
        if (value && this.localFilters.cancellationDateToFilter) {
            if (value > this.localFilters.cancellationDateToFilter) {
                this.cancellationDateFromError =
                    'From date cannot be greater than To date';
                event.target.setCustomValidity(this.cancellationDateFromError);
            } else {
                this.cancellationDateFromError = '';
                this.cancellationDateToError = '';
                event.target.setCustomValidity('');
                const toDateInput = this.template.querySelector(
                    '[data-id="cancellationDateToFilter"]'
                );
                if (toDateInput) {
                    toDateInput.setCustomValidity('');
                    toDateInput.reportValidity();
                }
            }
        } else {
            this.cancellationDateFromError = '';
            event.target.setCustomValidity('');
        }

        event.target.reportValidity();

        if (value) {
            event.target.setAttribute('value', value);
        } else {
            event.target.removeAttribute('value');
        }
    }

    handleCancellationDateToChange(event) {
        const value = event.target.value;
        this.localFilters.cancellationDateToFilter = value;

        // ISO string comparison (YYYY-MM-DD) is lexicographically correct and timezone-safe
        if (value && this.localFilters.cancellationDateFromFilter) {
            if (value < this.localFilters.cancellationDateFromFilter) {
                this.cancellationDateToError =
                    'To date cannot be less than From date';
                event.target.setCustomValidity(this.cancellationDateToError);
            } else {
                this.cancellationDateFromError = '';
                this.cancellationDateToError = '';
                event.target.setCustomValidity('');
                const fromDateInput = this.template.querySelector(
                    '[data-id="cancellationDateFromFilter"]'
                );
                if (fromDateInput) {
                    fromDateInput.setCustomValidity('');
                    fromDateInput.reportValidity();
                }
            }
        } else {
            this.cancellationDateToError = '';
            event.target.setCustomValidity('');
        }

        event.target.reportValidity();

        if (value) {
            event.target.setAttribute('value', value);
        } else {
            event.target.removeAttribute('value');
        }
    }

    handleNoticeReceivedDateFromChange(event) {
        const value = event.target.value;
        this.localFilters.noticeReceivedDateFromFilter = value;

        // ISO string comparison (YYYY-MM-DD) is lexicographically correct and timezone-safe
        if (value && this.localFilters.noticeReceivedDateToFilter) {
            if (value > this.localFilters.noticeReceivedDateToFilter) {
                this.noticeReceivedDateFromError =
                    'From date cannot be greater than To date';
                event.target.setCustomValidity(
                    this.noticeReceivedDateFromError
                );
            } else {
                this.noticeReceivedDateFromError = '';
                this.noticeReceivedDateToError = '';
                event.target.setCustomValidity('');
                const toDateInput = this.template.querySelector(
                    '[data-id="noticeReceivedDateToFilter"]'
                );
                if (toDateInput) {
                    toDateInput.setCustomValidity('');
                    toDateInput.reportValidity();
                }
            }
        } else {
            this.noticeReceivedDateFromError = '';
            event.target.setCustomValidity('');
        }
        event.target.reportValidity();
        if (value) {
            event.target.setAttribute('value', value);
        } else {
            event.target.removeAttribute('value');
        }
    }

    handleNoticeReceivedDateToChange(event) {
        const value = event.target.value;
        this.localFilters.noticeReceivedDateToFilter = value;

        // ISO string comparison (YYYY-MM-DD) is lexicographically correct and timezone-safe
        if (value && this.localFilters.noticeReceivedDateFromFilter) {
            if (value < this.localFilters.noticeReceivedDateFromFilter) {
                this.noticeReceivedDateToError =
                    'To date cannot be less than From date';
                event.target.setCustomValidity(this.noticeReceivedDateToError);
            } else {
                this.noticeReceivedDateFromError = '';
                this.noticeReceivedDateToError = '';
                event.target.setCustomValidity('');
                const fromDateInput = this.template.querySelector(
                    '[data-id="noticeReceivedDateFromFilter"]'
                );
                if (fromDateInput) {
                    fromDateInput.setCustomValidity('');
                    fromDateInput.reportValidity();
                }
            }
        } else {
            this.noticeReceivedDateToError = '';
            event.target.setCustomValidity('');
        }
        event.target.reportValidity();
        if (value) {
            event.target.setAttribute('value', value);
        } else {
            event.target.removeAttribute('value');
        }
    }

    handleFollowUpDateFromChange(event) {
        const value = event.target.value;
        this.localFilters.followUpDateFromFilter = value;

        if (value && this.localFilters.followUpDateToFilter) {
            if (value > this.localFilters.followUpDateToFilter) {
                this.followUpDateFromError =
                    'From date cannot be greater than To date';
                event.target.setCustomValidity(this.followUpDateFromError);
            } else {
                this.followUpDateFromError = '';
                this.followUpDateToError = '';
                event.target.setCustomValidity('');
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
        if (value) {
            event.target.setAttribute('value', value);
        } else {
            event.target.removeAttribute('value');
        }
    }

    handleFollowUpDateToChange(event) {
        const value = event.target.value;
        this.localFilters.followUpDateToFilter = value;

        if (value && this.localFilters.followUpDateFromFilter) {
            if (value < this.localFilters.followUpDateFromFilter) {
                this.followUpDateToError =
                    'To date cannot be less than From date';
                event.target.setCustomValidity(this.followUpDateToError);
            } else {
                this.followUpDateFromError = '';
                this.followUpDateToError = '';
                event.target.setCustomValidity('');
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
        if (value) {
            event.target.setAttribute('value', value);
        } else {
            event.target.removeAttribute('value');
        }
    }

    handleBillingCompanyChange(event) {
        const recordId = event.detail.recordId;
        this.pendingRecordId = recordId;
        this.clearLookupFieldInput('billingCompanyPicker');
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

    handleBranchChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            if (!Array.isArray(this.localFilters.branchFilter)) {
                this.localFilters.branchFilter = [];
            }
            if (!this.localFilters.branchFilter.includes(value)) {
                this.localFilters.branchFilter = [
                    ...this.localFilters.branchFilter,
                    value,
                ];
            }
            event.target.value = '';
        }
    }

    handleRemoveBranch(event) {
        const branchValue = event.detail.item.name;
        this.localFilters.branchFilter = this.localFilters.branchFilter.filter(
            (b) => b !== branchValue
        );
    }

    handleDepartmentChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            if (!Array.isArray(this.localFilters.departmentFilter)) {
                this.localFilters.departmentFilter = [];
            }
            if (!this.localFilters.departmentFilter.includes(value)) {
                this.localFilters.departmentFilter = [
                    ...this.localFilters.departmentFilter,
                    value,
                ];
            }
            event.target.value = '';
        }
    }

    handleRemoveDepartment(event) {
        const deptValue = event.detail.item.name;
        this.localFilters.departmentFilter =
            this.localFilters.departmentFilter.filter((d) => d !== deptValue);
    }

    handleLobChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            if (!Array.isArray(this.localFilters.lobFilter)) {
                this.localFilters.lobFilter = [];
            }
            if (!this.localFilters.lobFilter.includes(value)) {
                this.localFilters.lobFilter = [
                    ...this.localFilters.lobFilter,
                    value,
                ];
            }
            event.target.value = '';
        }
    }

    handleRemoveLob(event) {
        const lobValue = event.detail.item.name;
        this.localFilters.lobFilter = this.localFilters.lobFilter.filter(
            (l) => l !== lobValue
        );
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

    clearLookupFieldInput(pickerId) {
        const picker = this.template.querySelector(`[data-id="${pickerId}"]`);
        if (picker) {
            picker.clearSelection();
        }
    }

    handleRemoveCancellationReason(event) {
        const value = event.detail.item.name;
        this.localFilters.cancellationReasonFilter =
            this.localFilters.cancellationReasonFilter.filter(
                (c) => c !== value
            );
    }

    handleRemoveBillingType(event) {
        const value = event.detail.item.name;
        this.localFilters.billingTypeFilter =
            this.localFilters.billingTypeFilter.filter((b) => b !== value);
    }

    handleRemoveCustomerTier(event) {
        const value = event.detail.item.name;
        this.localFilters.customerTierFilter =
            this.localFilters.customerTierFilter.filter((c) => c !== value);
    }

    handleDueTodayChange(event) {
        this.localFilters = {
            ...this.localFilters,
            dueTodayFilter: event.target.checked,
        };
    }

    handleOverdueChange(event) {
        this.localFilters = {
            ...this.localFilters,
            overdueFilter: event.target.checked,
        };
    }

    handleFutureDueChange(event) {
        this.localFilters = {
            ...this.localFilters,
            futureDueFilter: event.target.checked,
        };
    }

    handleQuoteAssistChange(event) {
        this.localFilters = {
            ...this.localFilters,
            quoteAssistFilter: event.target.checked,
        };
    }

    handleReferralHandoffChange(event) {
        this.localFilters = {
            ...this.localFilters,
            referralHandoffFilter: event.target.checked,
        };
    }

    handleApplyFilters() {
        // Validate date ranges before applying
        if (
            this.cancellationDateFromError ||
            this.cancellationDateToError ||
            this.noticeReceivedDateFromError ||
            this.noticeReceivedDateToError ||
            this.followUpDateFromError ||
            this.followUpDateToError
        ) {
            const fromInput = this.template.querySelector(
                '[data-id="cancellationDateFromFilter"]'
            );
            const toInput = this.template.querySelector(
                '[data-id="cancellationDateToFilter"]'
            );
            const noticeFromInput = this.template.querySelector(
                '[data-id="noticeReceivedDateFromFilter"]'
            );
            const noticeToInput = this.template.querySelector(
                '[data-id="noticeReceivedDateToFilter"]'
            );
            const followUpFromInput = this.template.querySelector(
                '[data-id="followUpDateFromFilter"]'
            );
            const followUpToInput = this.template.querySelector(
                '[data-id="followUpDateToFilter"]'
            );
            if (fromInput) fromInput.reportValidity();
            if (toInput) toInput.reportValidity();
            if (noticeFromInput) noticeFromInput.reportValidity();
            if (noticeToInput) noticeToInput.reportValidity();
            if (followUpFromInput) followUpFromInput.reportValidity();
            if (followUpToInput) followUpToInput.reportValidity();
            return;
        }

        // Build quickFilters object from localFilters
        const quickFilters = {};

        // Map Status filter
        if (
            this.localFilters.statusFilter &&
            this.localFilters.statusFilter.length > 0
        ) {
            quickFilters['Status'] = Array.isArray(
                this.localFilters.statusFilter
            )
                ? this.localFilters.statusFilter
                : [this.localFilters.statusFilter];
        }

        // Map Cancellation Reason filter
        if (
            this.localFilters.cancellationReasonFilter &&
            this.localFilters.cancellationReasonFilter.length > 0
        ) {
            quickFilters['Cancellation Reason'] = Array.isArray(
                this.localFilters.cancellationReasonFilter
            )
                ? this.localFilters.cancellationReasonFilter
                : [this.localFilters.cancellationReasonFilter];
        }

        // Map Pay Mode
        if (this.localFilters.payMode && this.localFilters.payMode !== 'All') {
            quickFilters['Pay Mode'] = [this.localFilters.payMode];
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

        // Map Term filter
        if (
            this.localFilters.termFilter &&
            this.localFilters.termFilter.length > 0
        ) {
            quickFilters['Term'] = Array.isArray(this.localFilters.termFilter)
                ? this.localFilters.termFilter
                : [this.localFilters.termFilter];
        }

        // Map House
        if (this.localFilters.house && this.localFilters.house !== 'All') {
            quickFilters['House'] = [this.localFilters.house];
        }

        // LOB filter
        let lobFilter = this.localFilters.lobFilter || [];
        if (!Array.isArray(lobFilter)) {
            lobFilter = lobFilter ? [lobFilter] : [];
        }
        lobFilter = lobFilter.map((item) => {
            if (typeof item === 'object' && item.value) {
                return String(item.value);
            }
            return String(item);
        });

        // Department filter
        let departmentFilter = this.localFilters.departmentFilter || [];
        if (!Array.isArray(departmentFilter)) {
            departmentFilter = departmentFilter ? [departmentFilter] : [];
        }
        departmentFilter = departmentFilter.map((item) => {
            if (typeof item === 'object' && item.value) {
                return {
                    value: String(item.value),
                    label: item.label || String(item.value),
                };
            }
            const strValue = String(item);
            return { value: strValue, label: strValue };
        });

        // Branch filter
        let branchFilter = this.localFilters.branchFilter || [];
        if (!Array.isArray(branchFilter)) {
            branchFilter = branchFilter ? [branchFilter] : [];
        }
        branchFilter = branchFilter.map((item) => {
            if (typeof item === 'object' && item.value) {
                return {
                    value: String(item.value),
                    label: item.label || String(item.value),
                };
            }
            const strValue = String(item);
            return { value: strValue, label: strValue };
        });

        // Lookup filters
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

        // Build due bucket filter array
        const dueBucketFilter = [];
        if (this.localFilters.dueTodayFilter) dueBucketFilter.push('today');
        if (this.localFilters.overdueFilter) dueBucketFilter.push('overdue');
        if (this.localFilters.futureDueFilter) dueBucketFilter.push('future');

        // Build support type filter array
        const supportTypeFilter = [];
        if (this.localFilters.quoteAssistFilter === true)
            supportTypeFilter.push('Quote Assist');
        if (this.localFilters.referralHandoffFilter === true)
            supportTypeFilter.push('Referral Handoff');

        // Build the filter object
        const filters = {
            quickFilters: quickFilters,
            supportTypeFilter: supportTypeFilter,
            billingCompanyFilter: billingCompanyFilter,
            primaryProducerFilter: primaryProducerFilter,
            accountManagerFilter: accountManagerFilter,
            houseFilter:
                this.localFilters.house === 'Yes'
                    ? true
                    : this.localFilters.house === 'No'
                      ? false
                      : null,
            cancellationDateFromFilter:
                this.localFilters.cancellationDateFromFilter || '',
            cancellationDateToFilter:
                this.localFilters.cancellationDateToFilter || '',
            followUpDateFromFilter:
                this.localFilters.followUpDateFromFilter || '',
            followUpDateToFilter: this.localFilters.followUpDateToFilter || '',
            noticeReceivedDateFromFilter:
                this.localFilters.noticeReceivedDateFromFilter || '',
            noticeReceivedDateToFilter:
                this.localFilters.noticeReceivedDateToFilter || '',
            lobFilter: lobFilter,
            branchFilter: branchFilter,
            departmentFilter: departmentFilter,
            csrFilter: csrFilter,
            dueBucketFilter: dueBucketFilter,
        };

        // Dispatch the filterchange event
        this.dispatchEvent(
            new CustomEvent('filterchange', {
                detail: filters,
            })
        );

        setTimeout(() => {
            this.captureInitialState();
        }, 100);
    }

    handleResetFilters() {
        // Clear Spotlight chip selection (deselects the active chip and fires
        // spotlightfilterchange with null so the landing page drops spotlightFilterKey).
        const spotlightSidebar = this.template.querySelector(
            'c-ri-_spotlight-sidebar'
        );
        if (spotlightSidebar) {
            spotlightSidebar.reset();
        }

        this.localFilters = {
            statusFilter: [],
            cancellationReasonFilter: [],
            payMode: 'All',
            billingTypeFilter: [],
            customerTierFilter: [],
            termFilter: [],
            house: 'All',
            cancellationDateFromFilter: '',
            cancellationDateToFilter: '',
            followUpDateFromFilter: '',
            followUpDateToFilter: '',
            noticeReceivedDateFromFilter: '',
            noticeReceivedDateToFilter: '',
            billingCompanyFilter: [],
            branchFilter: [],
            departmentFilter: [],
            lobFilter: [],
            primaryProducerFilter: [],
            accountManagerFilter: [],
            csrFilter: [],
            dueTodayFilter: false,
            overdueFilter: false,
            futureDueFilter: false,
            quoteAssistFilter: false,
            referralHandoffFilter: false,
        };

        // Clear validation errors
        this.cancellationDateFromError = '';
        this.cancellationDateToError = '';
        this.followUpDateFromError = '';
        this.followUpDateToError = '';
        this.noticeReceivedDateFromError = '';
        this.noticeReceivedDateToError = '';

        // Clear custom validity on date inputs and remove value attribute
        const fromInput = this.template.querySelector(
            '[data-id="cancellationDateFromFilter"]'
        );
        const toInput = this.template.querySelector(
            '[data-id="cancellationDateToFilter"]'
        );
        const followUpFromInput = this.template.querySelector(
            '[data-id="followUpDateFromFilter"]'
        );
        const followUpToInput = this.template.querySelector(
            '[data-id="followUpDateToFilter"]'
        );
        const noticeFromInput = this.template.querySelector(
            '[data-id="noticeReceivedDateFromFilter"]'
        );
        const noticeToInput = this.template.querySelector(
            '[data-id="noticeReceivedDateToFilter"]'
        );

        if (fromInput) {
            fromInput.setCustomValidity('');
            fromInput.reportValidity();
            fromInput.removeAttribute('value');
        }
        if (toInput) {
            toInput.setCustomValidity('');
            toInput.reportValidity();
            toInput.removeAttribute('value');
        }
        if (followUpFromInput) {
            followUpFromInput.setCustomValidity('');
            followUpFromInput.reportValidity();
            followUpFromInput.removeAttribute('value');
        }
        if (followUpToInput) {
            followUpToInput.setCustomValidity('');
            followUpToInput.reportValidity();
            followUpToInput.removeAttribute('value');
        }
        if (noticeFromInput) {
            noticeFromInput.setCustomValidity('');
            noticeFromInput.reportValidity();
            noticeFromInput.removeAttribute('value');
        }
        if (noticeToInput) {
            noticeToInput.setCustomValidity('');
            noticeToInput.reportValidity();
            noticeToInput.removeAttribute('value');
        }

        this.selectedBillingCompanies = [];
        this.selectedProducers = [];
        this.selectedAccountManagers = [];
        this.selectedCSRs = [];

        // Notify parent that filters were reset (distinct from a regular filter change)
        this.dispatchEvent(new CustomEvent('resetfilters'));
        this.handleApplyFilters();
    }
}
