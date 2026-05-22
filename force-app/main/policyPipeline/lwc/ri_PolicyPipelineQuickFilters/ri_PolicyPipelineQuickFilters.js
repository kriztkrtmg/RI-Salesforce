import { LightningElement, api, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import USER_NAME_FIELD from '@salesforce/schema/User.Name';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import ACCOUNT_OBJECT from '@salesforce/schema/Account';
import BRANCH_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Branch__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import { tagColors, statusColors } from 'c/ri_PolicyPipelineUtils';
import AGENCY_BUSINESS_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency_Business_Type__c';
import POLICY_IDENTIFIER_TAG_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Identifier_Tag__c';
import LEAD_SOURCE_FIELD from '@salesforce/schema/Account.VRNA__Referral_Source__c';
import PARTNER_NAME_FIELD from '@salesforce/schema/Partner__c.Name';
import ACCOUNT_NAME_FIELD from '@salesforce/schema/Account.Name';

export default class Ri_PolicyPipelineQuickFilters extends LightningElement {
    @api totalOpportunities = {};
    @api activeFilterSections = [];
    // Controlled by landing page so the spotlight tile survives sidebar remounts
    @api spotlightFilterKey = null;

    @track localFilters = {};
    @track _initialFilterState = null;

    @track selectedProducers = [];
    @track selectedAccountManagers = [];
    @track selectedCSRs = [];
    @track pendingUserRecordId = null;
    @track pendingUserType = null;
    @track pendingUserQueue = [];
    @track pendingPartnerRecordId = null;
    @track selectedSubProducers = [];
    @track pendingSubProducerRecordId = null;

    // Validation errors for date ranges
    @track effectiveDateFromError = '';
    @track effectiveDateToError = '';
    @track expirationDateFromError = '';
    @track expirationDateToError = '';
    @track addedDateFromError = '';
    @track addedDateToError = '';
    @track followUpDateFromError = '';
    @track followUpDateToError = '';

    // Validation errors for premium min/max
    @track premiumMinError = '';
    @track premiumMaxError = '';

    @track branchOptions = [];
    @track departmentOptions = [];
    @track lobOptions = [];
    @track agencyBusinessTypeOptions = [];
    @track sourceOfLeadOptions = [];
    @track selectedReferralPartners = [];
    allAgencyBusinessTypeOptions = [];
    allSourceOfLeadOptions = [];
    allBranchOptions = [];
    allDepartmentOptions = [];
    allLobOptions = [];

    statusOptions = [];
    allStatusOptions = [];

    @track selectedBranchPills = [];
    @track selectedDepartmentPills = [];
    @track policyIdentifierTagOptions = [];
    allPolicyIdentifierTagOptions = [];
    @track selectedPolicyIdentifierTagPills = [];

    @track isMoreFiltersOpen = false;

    static MASTER_RECORD_TYPE_ID = '012000000000000AAA';
    @track accountRecordTypeId;

    @wire(getObjectInfo, { objectApiName: ACCOUNT_OBJECT })
    wiredAccountObjectInfo({ error, data }) {
        if (data) {
            this.accountRecordTypeId = data.defaultRecordTypeId;
        }
    }

    _filters = {};

    // Watch for filters prop changes
    @api
    get filters() {
        return this._filters || {};
    }
    set filters(value) {
        this._filters = value || {};
        if (value && Object.keys(value).length > 0) {
            this.resetLocalFilters();
            this.captureInitialState();
        }
    }

    connectedCallback() {
        // Initialize status options
        this.allStatusOptions = this.statusOptions = [
            { label: 'Pre-Qualification', value: 'Pre-Qualification' },
            { label: 'Quoting', value: 'Quoting' },
            {
                label: 'Submission to Carriers',
                value: 'Submission to Carrier(s)',
            },
            { label: 'Proposal', value: 'Proposal' },
            { label: 'Pending', value: 'Pending' },
            {
                label: 'Not Written (Not Sold)',
                value: 'Not Written (Not Sold)',
            },
            { label: 'New', value: 'New' },
        ];

        this.resetLocalFilters();
        this.captureInitialState();
    }

    renderedCallback() {
        // Update date input attributes after render to ensure persisted values are readable
        if (this.localFilters && Object.keys(this.localFilters).length > 0) {
            this.updateDateInputAttributes();
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: Ri_PolicyPipelineQuickFilters.MASTER_RECORD_TYPE_ID,
        fieldApiName: BRANCH_FIELD,
    })
    wiredBranchPicklistValues({ error, data }) {
        if (data) {
            this.allBranchOptions = this.branchOptions = data.values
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
        recordTypeId: Ri_PolicyPipelineQuickFilters.MASTER_RECORD_TYPE_ID,
        fieldApiName: DEPARTMENT_FIELD,
    })
    wiredDepartmentPicklistValues({ error, data }) {
        if (data) {
            this.allDepartmentOptions = this.departmentOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error(
                'Error getting picklist values for VRNA__Department__c:',
                error
            );
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: Ri_PolicyPipelineQuickFilters.MASTER_RECORD_TYPE_ID,
        fieldApiName: POLICY_TYPE_FIELD,
    })
    wiredLobPicklistValues({ error, data }) {
        if (data) {
            this.allLobOptions = this.lobOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error(
                'Error getting picklist values for VRNA__Policy_Type__c:',
                error
            );
        }
    }

    static ALLOWED_AGENCY_BUSINESS_TYPES = new Set(['New Business', 'Rewrite']);

    @wire(getPicklistValues, {
        recordTypeId: Ri_PolicyPipelineQuickFilters.MASTER_RECORD_TYPE_ID,
        fieldApiName: AGENCY_BUSINESS_TYPE_FIELD,
    })
    wiredAgencyBusinessTypePicklistValues({ error, data }) {
        if (data) {
            const filtered = data.values
                .filter(({ value }) =>
                    Ri_PolicyPipelineQuickFilters.ALLOWED_AGENCY_BUSINESS_TYPES.has(
                        value
                    )
                )
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
            this.allAgencyBusinessTypeOptions = this.agencyBusinessTypeOptions =
                filtered;
        } else if (error) {
            console.error(
                'Error getting picklist values for VRNA__Agency_Business_Type__c:',
                error
            );
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: Ri_PolicyPipelineQuickFilters.MASTER_RECORD_TYPE_ID,
        fieldApiName: POLICY_IDENTIFIER_TAG_FIELD,
    })
    wiredPolicyIdentifierTagPicklistValues({ error, data }) {
        if (data) {
            this.allPolicyIdentifierTagOptions =
                this.policyIdentifierTagOptions = data.values
                    .filter(({ value }) => value === 'Winback')
                    .map(({ label, value }) => ({ label, value }))
                    .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error(
                'Error getting picklist values for Policy_Identifier_Tag__c:',
                error
            );
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$accountRecordTypeId',
        fieldApiName: LEAD_SOURCE_FIELD,
    })
    wiredLeadSourcePicklistValues({ error, data }) {
        if (data) {
            this.allSourceOfLeadOptions = this.sourceOfLeadOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error(
                'Error getting picklist values for VRNA__Referral_Source__c:',
                error
            );
        }
    }

    // Filter for primary producers
    get primaryProducerFilter() {
        return {
            criteria: [
                { fieldPath: 'VRNA__Producer__c', operator: 'eq', value: true },
            ],
        };
    }

    // Filter for account managers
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

    // Filter for CSRs
    get csrFilter() {
        return {
            criteria: [{ fieldPath: 'CSR__c', operator: 'eq', value: true }],
        };
    }

    // Filter for sub-producers
    get subProducerPickerFilter() {
        return {
            criteria: [
                {
                    fieldPath: 'VRNA__Vendor_Type__c',
                    operator: 'eq',
                    value: 'Sub-Producer',
                },
                {
                    fieldPath: 'Type',
                    operator: 'eq',
                    value: 'Employee',
                },
            ],
        };
    }

    @wire(getRecord, {
        recordId: '$pendingUserRecordId',
        fields: [USER_NAME_FIELD],
    })
    wiredUser({ error, data }) {
        if (data) {
            const recordId = this.pendingUserRecordId;
            const userName = data.fields.Name.value;

            if (this.pendingUserType === 'producer') {
                const isAlreadySelected = this.selectedProducers.some(
                    (producer) => producer.name === recordId
                );
                if (!isAlreadySelected) {
                    this.selectedProducers = [
                        ...this.selectedProducers,
                        { label: userName, name: recordId },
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
                        { label: userName, name: recordId },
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
                        { label: userName, name: recordId },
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

    @wire(getRecord, {
        recordId: '$pendingPartnerRecordId',
        fields: [PARTNER_NAME_FIELD],
    })
    wiredPartner({ error, data }) {
        if (data) {
            const recordId = this.pendingPartnerRecordId;
            const partnerName = data.fields.Name.value;
            const isAlreadySelected = this.selectedReferralPartners.some(
                (p) => p.name === recordId
            );
            if (!isAlreadySelected) {
                this.selectedReferralPartners = [
                    ...this.selectedReferralPartners,
                    { label: partnerName, name: recordId },
                ];
                this.localFilters.referralPartnerFilter =
                    this.selectedReferralPartners.map((p) => ({
                        id: p.name,
                        name: p.label,
                    }));
            }
            this.pendingPartnerRecordId = null;
        } else if (error) {
            console.error('Error fetching partner:', error);
            this.pendingPartnerRecordId = null;
        }
    }

    @wire(getRecord, {
        recordId: '$pendingSubProducerRecordId',
        fields: [ACCOUNT_NAME_FIELD],
    })
    wiredSubProducerRecord({ error, data }) {
        if (data) {
            const name = data.fields.Name.value;
            const recordId = this.pendingSubProducerRecordId;
            const isAlreadySelected = this.selectedSubProducers.some(
                (sp) => sp.name === recordId
            );
            if (!isAlreadySelected) {
                this.selectedSubProducers = [
                    ...this.selectedSubProducers,
                    { label: name, name: recordId },
                ];
                this.localFilters.subProducerFilter =
                    this.selectedSubProducers.map((sp) => ({
                        id: sp.name,
                        name: sp.label,
                    }));
            }
            this.pendingSubProducerRecordId = null;
        } else if (error) {
            console.error('Error fetching sub-producer record:', error);
            this.pendingSubProducerRecordId = null;
        }
    }

    // Tag Filters
    get tagFilters() {
        const tagCounts = this.totalOpportunities?.tagCounts || {};
        const selectedTags = this.localFilters.tagFilter || [];

        return [
            {
                label: 'Fresh',
                value: 'Fresh',
                color: tagColors['Fresh'],
                count: tagCounts['Fresh'] || 0,
            },
            {
                label: 'Cross-sell',
                value: 'Cross-sell',
                color: tagColors['Cross-sell'],
                count: tagCounts['Cross-sell'] || 0,
            },
            {
                label: 'Follow-up',
                value: 'Follow-up',
                color: tagColors['Follow-up'],
                count: tagCounts['Follow-up'] || 0,
            },
            {
                label: 'Win-back',
                value: 'Win-back',
                color: tagColors['Win-back'],
                count: tagCounts['Win-back'] || 0,
            },
            {
                label: 'Late',
                value: 'Late',
                color: tagColors['Late'],
                count: tagCounts['Late'] || 0,
            },
            {
                label: 'New',
                value: 'New',
                color: tagColors['New'],
                count: tagCounts['New'] || 0,
            },
        ].map((filter) => ({
            ...filter,
            buttonStyle: selectedTags.includes(filter.value)
                ? `background-color: ${filter.color.bg}; color: ${filter.color.text};`
                : '',
        }));
    }

    // Status Filters
    // Filtered options to exclude already selected items
    get availableStatusOptions() {
        const selectedValues = this.localFilters.statusFilter || [];
        // Extract string values if they're objects
        const selectedStringValues = selectedValues.map((val) =>
            typeof val === 'object' && val !== null && val.value !== undefined
                ? val.value
                : val
        );
        return this.statusOptions.filter(
            (option) => !selectedStringValues.includes(option.value)
        );
    }

    // Getters for pill items
    get selectedStatusPills() {
        if (!Array.isArray(this.localFilters.statusFilter)) {
            return [];
        }
        return this.localFilters.statusFilter.map((item) => {
            // Extract string value if it's an object
            const value =
                typeof item === 'object' &&
                item !== null &&
                item.value !== undefined
                    ? item.value
                    : item;
            const option = this.allStatusOptions.find(
                (opt) => opt.value === value
            );
            return {
                label: option ? option.label : value,
                name: value,
            };
        });
    }

    get isHouseChecked() {
        return this.localFilters.houseFilter === true;
    }

    get moreFiltersIconName() {
        return this.isMoreFiltersOpen
            ? 'utility:chevrondown'
            : 'utility:chevronright';
    }

    get houseAllButtonClass() {
        const isSelected =
            this.localFilters.houseFilter === null ||
            this.localFilters.houseFilter === undefined ||
            this.localFilters.houseFilter === '';
        return isSelected
            ? 'house-segment-button house-segment-active'
            : 'house-segment-button';
    }

    get houseYesButtonClass() {
        return this.localFilters.houseFilter === true
            ? 'house-segment-button house-segment-active'
            : 'house-segment-button';
    }

    get houseNoButtonClass() {
        return this.localFilters.houseFilter === false
            ? 'house-segment-button house-segment-active'
            : 'house-segment-button';
    }

    // Identifier Tag filter temporarily disabled — template binding commented out
    // get availablePolicyIdentifierTagOptions() {
    //     const selectedValues =
    //         this.localFilters.policyIdentifierTagFilter || [];
    //     const selectedStringValues = selectedValues.map((val) =>
    //         typeof val === 'object' && val !== null && val.value !== undefined
    //             ? val.value
    //             : val
    //     );
    //     return this.policyIdentifierTagOptions.filter(
    //         (option) => !selectedStringValues.includes(option.value)
    //     );
    // }

    get isQuoteAssistChecked() {
        return this.localFilters.quoteAssistFilter === true;
    }

    get isReferralHandoffChecked() {
        return this.localFilters.referralHandoffFilter === true;
    }

    get isApplyButtonDisabled() {
        // Compare current state with initial state
        return (
            JSON.stringify(this.localFilters) ===
            JSON.stringify(this._initialFilterState)
        );
    }

    get isDueTodayChecked() {
        return this.localFilters.dueTodayFilter === true;
    }

    get isOverdueChecked() {
        return this.localFilters.overdueFilter === true;
    }

    get isFutureDueChecked() {
        return this.localFilters.futureDueFilter === true;
    }

    resetLocalFilters() {
        const filters = this._filters || {};

        // Normalize filter arrays - convert objects to strings
        const normalizeFilterArray = (filterArray) => {
            if (!Array.isArray(filterArray) || filterArray.length === 0) {
                return [];
            }
            // If first item is an object, extract value property
            if (
                typeof filterArray[0] === 'object' &&
                filterArray[0] !== null &&
                filterArray[0].value !== undefined
            ) {
                return filterArray.map((item) => item.value || item);
            }
            // Otherwise return as is (should be strings)
            return filterArray;
        };

        const dueBucketFilters = filters.dueBucketFilter || [];
        this.localFilters = {
            tagFilter: [...(filters.tagFilter || [])],
            statusFilter: normalizeFilterArray(filters.statusFilter),
            dueTodayFilter: dueBucketFilters.includes('Due Today'),
            overdueFilter: dueBucketFilters.includes('Overdue'),
            futureDueFilter: dueBucketFilters.includes('Future Due'),
            addedDateFromFilter: filters.addedDateFromFilter || '',
            addedDateToFilter: filters.addedDateToFilter || '',
            expirationDateFromFilter: filters.expirationDateFromFilter || '',
            expirationDateToFilter: filters.expirationDateToFilter || '',
            effectiveDateFromFilter: filters.effectiveDateFromFilter || '',
            effectiveDateToFilter: filters.effectiveDateToFilter || '',
            followUpDateFromFilter: filters.followUpDateFromFilter || '',
            followUpDateToFilter: filters.followUpDateToFilter || '',
            initialPremiumMinimumFilter:
                filters.initialPremiumMinimumFilter || '',
            initialPremiumMaximumFilter:
                filters.initialPremiumMaximumFilter || '',
            primaryProducerFilter: filters.primaryProducerFilter || [],
            accountManagerFilter: filters.accountManagerFilter || [],
            csrFilter: filters.csrFilter || [],
            subProducerFilter: filters.subProducerFilter || [],
            houseFilter:
                filters.houseFilter !== undefined &&
                filters.houseFilter !== null
                    ? filters.houseFilter
                    : null,
            policyIdentifierTagFilter: normalizeFilterArray(
                filters.policyIdentifierTagFilter
            ),
            quoteAssistFilter: (filters.supportTypeFilter || []).includes(
                'Quote Assist'
            ),
            referralHandoffFilter: (filters.supportTypeFilter || []).includes(
                'Referral Handoff'
            ),
            branchFilter: normalizeFilterArray(filters.branchFilter),
            departmentFilter: normalizeFilterArray(filters.departmentFilter),
            lobFilter: normalizeFilterArray(filters.lobFilter),
            agencyBusinessTypeFilter: normalizeFilterArray(
                filters.agencyBusinessTypeFilter
            ),
            leadSourceFilter: normalizeFilterArray(filters.leadSourceFilter),
            referralPartnerFilter: filters.referralPartnerFilter || [],
        };

        // Initialize selected arrays
        if (filters.primaryProducerFilter) {
            this.selectedProducers = filters.primaryProducerFilter.map(
                (producer) =>
                    typeof producer === 'object'
                        ? { label: producer.name, name: producer.id }
                        : { label: producer, name: producer }
            );
        }

        if (filters.accountManagerFilter) {
            this.selectedAccountManagers = filters.accountManagerFilter.map(
                (manager) =>
                    typeof manager === 'object'
                        ? { label: manager.name, name: manager.id }
                        : { label: manager, name: manager }
            );
        }

        if (filters.csrFilter) {
            this.selectedCSRs = filters.csrFilter.map((csr) =>
                typeof csr === 'object'
                    ? { label: csr.name, name: csr.id }
                    : { label: csr, name: csr }
            );
        }

        if (filters.referralPartnerFilter) {
            this.selectedReferralPartners = filters.referralPartnerFilter.map(
                (partner) =>
                    typeof partner === 'object'
                        ? { label: partner.name, name: partner.id }
                        : { label: partner, name: partner }
            );
        }

        if (filters.subProducerFilter) {
            this.selectedSubProducers = filters.subProducerFilter.map((sp) =>
                typeof sp === 'object'
                    ? { label: sp.name, name: sp.id }
                    : { label: sp, name: sp }
            );
        }

        // Initialize branch, department, policy identifier tag pills
        this.updateBranchPills();
        this.updateDepartmentPills();
        this.updatePolicyIdentifierTagPills();
    }

    // Update value attributes on date inputs based on localFilters
    updateDateInputAttributes() {
        const dateInputs = {
            effectiveDateFromFilter: this.localFilters.effectiveDateFromFilter,
            effectiveDateToFilter: this.localFilters.effectiveDateToFilter,
            expirationDateFromFilter:
                this.localFilters.expirationDateFromFilter,
            expirationDateToFilter: this.localFilters.expirationDateToFilter,
            addedDateFromFilter: this.localFilters.addedDateFromFilter,
            addedDateToFilter: this.localFilters.addedDateToFilter,
            followUpDateFromFilter: this.localFilters.followUpDateFromFilter,
            followUpDateToFilter: this.localFilters.followUpDateToFilter,
        };

        Object.keys(dateInputs).forEach((name) => {
            const input = this.template.querySelector(`input[name="${name}"]`);
            if (input) {
                const value = dateInputs[name];
                if (value) {
                    input.setAttribute('value', value);
                } else {
                    input.removeAttribute('value');
                }
            }
        });
    }

    captureInitialState() {
        this._initialFilterState = JSON.parse(
            JSON.stringify(this.localFilters)
        );
    }

    updateBranchPills() {
        const branchFilter = this.localFilters.branchFilter || [];
        this.selectedBranchPills = branchFilter.map((item) => {
            // Extract string value if it's an object
            const value =
                typeof item === 'object' &&
                item !== null &&
                item.value !== undefined
                    ? item.value
                    : item;
            const option = this.allBranchOptions.find(
                (opt) => opt.value === value
            );
            return { label: option ? option.label : value, name: value };
        });
    }

    updateDepartmentPills() {
        const departmentFilter = this.localFilters.departmentFilter || [];
        this.selectedDepartmentPills = departmentFilter.map((item) => {
            // Extract string value if it's an object
            const value =
                typeof item === 'object' &&
                item !== null &&
                item.value !== undefined
                    ? item.value
                    : item;
            const option = this.allDepartmentOptions.find(
                (opt) => opt.value === value
            );
            return { label: option ? option.label : value, name: value };
        });
    }

    updatePolicyIdentifierTagPills() {
        const tagFilter = this.localFilters.policyIdentifierTagFilter || [];
        this.selectedPolicyIdentifierTagPills = tagFilter.map((item) => {
            const value =
                typeof item === 'object' &&
                item !== null &&
                item.value !== undefined
                    ? item.value
                    : item;
            const option = this.allPolicyIdentifierTagOptions.find(
                (opt) => opt.value === value
            );
            return { label: option ? option.label : value, name: value };
        });
    }

    // Getters for pill items
    get selectedLobPills() {
        if (!Array.isArray(this.localFilters.lobFilter)) {
            return [];
        }
        return this.localFilters.lobFilter.map((item) => {
            // Extract string value if it's an object
            const value =
                typeof item === 'object' &&
                item !== null &&
                item.value !== undefined
                    ? item.value
                    : item;
            const option = this.allLobOptions.find(
                (opt) => opt.value === value
            );
            return {
                label: option ? option.label : value,
                name: value,
            };
        });
    }

    // Filtered options to exclude already selected items
    get availableBranchOptions() {
        const selectedValues = this.localFilters.branchFilter || [];
        // Extract string values if they're objects
        const selectedStringValues = selectedValues.map((val) =>
            typeof val === 'object' && val !== null && val.value !== undefined
                ? val.value
                : val
        );
        return this.branchOptions.filter(
            (option) => !selectedStringValues.includes(option.value)
        );
    }

    get availableDepartmentOptions() {
        const selectedValues = this.localFilters.departmentFilter || [];
        // Extract string values if they're objects
        const selectedStringValues = selectedValues.map((val) =>
            typeof val === 'object' && val !== null && val.value !== undefined
                ? val.value
                : val
        );
        return this.departmentOptions.filter(
            (option) => !selectedStringValues.includes(option.value)
        );
    }

    get availableLobOptions() {
        const selectedValues = this.localFilters.lobFilter || [];
        // Extract string values if they're objects
        const selectedStringValues = selectedValues.map((val) =>
            typeof val === 'object' && val !== null && val.value !== undefined
                ? val.value
                : val
        );
        return this.lobOptions.filter(
            (option) => !selectedStringValues.includes(option.value)
        );
    }

    get availableAgencyBusinessTypeOptions() {
        const selectedValues = this.localFilters.agencyBusinessTypeFilter || [];
        const selectedStringValues = selectedValues.map((val) =>
            typeof val === 'object' && val !== null && val.value !== undefined
                ? val.value
                : val
        );
        return this.agencyBusinessTypeOptions.filter(
            (option) => !selectedStringValues.includes(option.value)
        );
    }

    get availableSourceOfLeadOptions() {
        const selectedValues = this.localFilters.leadSourceFilter || [];
        const selectedStringValues = selectedValues.map((val) =>
            typeof val === 'object' && val !== null && val.value !== undefined
                ? val.value
                : val
        );
        return this.sourceOfLeadOptions.filter(
            (option) => !selectedStringValues.includes(option.value)
        );
    }

    get selectedAgencyBusinessTypePills() {
        if (!Array.isArray(this.localFilters.agencyBusinessTypeFilter)) {
            return [];
        }
        return this.localFilters.agencyBusinessTypeFilter.map((item) => {
            const value =
                typeof item === 'object' &&
                item !== null &&
                item.value !== undefined
                    ? item.value
                    : item;
            const option = this.allAgencyBusinessTypeOptions.find(
                (opt) => opt.value === value
            );
            return { label: option ? option.label : value, name: value };
        });
    }

    get selectedSourceOfLeadPills() {
        if (!Array.isArray(this.localFilters.leadSourceFilter)) {
            return [];
        }
        return this.localFilters.leadSourceFilter.map((item) => {
            const value =
                typeof item === 'object' &&
                item !== null &&
                item.value !== undefined
                    ? item.value
                    : item;
            const option = this.allSourceOfLeadOptions.find(
                (opt) => opt.value === value
            );
            return { label: option ? option.label : value, name: value };
        });
    }

    get referralPartnerRecordPickerFilter() {
        return {
            criteria: [
                {
                    fieldPath: 'Claim_Status__c',
                    operator: 'eq',
                    value: 'Claimed',
                },
            ],
        };
    }

    // Tag Filter Handlers
    handleTagFilterClick(event) {
        const selectedValue = event.currentTarget.dataset.value;
        let tagFilters = [...(this.localFilters.tagFilter || [])];

        if (tagFilters.includes(selectedValue)) {
            tagFilters = tagFilters.filter((tag) => tag !== selectedValue);
        } else {
            tagFilters.push(selectedValue);
        }

        this.localFilters.tagFilter = tagFilters;
    }

    // Status Handlers
    handleStatusChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            // Initialize array if needed
            if (!Array.isArray(this.localFilters.statusFilter)) {
                this.localFilters.statusFilter = [];
            }
            // Check if value already exists (handle both string and object formats)
            const exists = this.localFilters.statusFilter.some((item) => {
                const itemValue =
                    typeof item === 'object' &&
                    item !== null &&
                    item.value !== undefined
                        ? item.value
                        : item;
                return itemValue === value;
            });
            if (!exists) {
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
                this.localFilters.statusFilter.filter((item) => {
                    const value =
                        typeof item === 'object' &&
                        item !== null &&
                        item.value !== undefined
                            ? item.value
                            : item;
                    return value !== itemToRemove;
                });
        }
    }

    // Date Input Handlers
    handleAddedDateFromChange(event) {
        const value = event.target.value;
        this.localFilters.addedDateFromFilter = value;

        // ISO string comparison (YYYY-MM-DD) is lexicographically correct and timezone-safe
        if (value && this.localFilters.addedDateToFilter) {
            if (value > this.localFilters.addedDateToFilter) {
                this.addedDateFromError =
                    'From date cannot be greater than To date';
                event.target.setCustomValidity(this.addedDateFromError);
            } else {
                this.addedDateFromError = '';
                this.addedDateToError = '';
                event.target.setCustomValidity('');
                const toDateInput = this.template.querySelector(
                    '[data-id="addedDateToFilter"]'
                );
                if (toDateInput) {
                    toDateInput.setCustomValidity('');
                    toDateInput.reportValidity();
                }
            }
        } else {
            this.addedDateFromError = '';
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

    handleAddedDateToChange(event) {
        const value = event.target.value;
        this.localFilters.addedDateToFilter = value;

        // ISO string comparison (YYYY-MM-DD) is lexicographically correct and timezone-safe
        if (value && this.localFilters.addedDateFromFilter) {
            if (value < this.localFilters.addedDateFromFilter) {
                this.addedDateToError = 'To date cannot be less than From date';
                event.target.setCustomValidity(this.addedDateToError);
            } else {
                this.addedDateFromError = '';
                this.addedDateToError = '';
                event.target.setCustomValidity('');
                const fromDateInput = this.template.querySelector(
                    '[data-id="addedDateFromFilter"]'
                );
                if (fromDateInput) {
                    fromDateInput.setCustomValidity('');
                    fromDateInput.reportValidity();
                }
            }
        } else {
            this.addedDateToError = '';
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

    handleEffectiveDateFromChange(event) {
        const value = event.target.value;
        this.localFilters.effectiveDateFromFilter = value;

        // ISO string comparison (YYYY-MM-DD) is lexicographically correct and timezone-safe
        if (value && this.localFilters.effectiveDateToFilter) {
            if (value > this.localFilters.effectiveDateToFilter) {
                this.effectiveDateFromError =
                    'From date cannot be greater than To date';
                event.target.setCustomValidity(this.effectiveDateFromError);
            } else {
                this.effectiveDateFromError = '';
                this.effectiveDateToError = '';
                event.target.setCustomValidity('');
                const toDateInput = this.template.querySelector(
                    '[data-id="effectiveDateToFilter"]'
                );
                if (toDateInput) {
                    toDateInput.setCustomValidity('');
                    toDateInput.reportValidity();
                }
            }
        } else {
            this.effectiveDateFromError = '';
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

    handleEffectiveDateToChange(event) {
        const value = event.target.value;
        this.localFilters.effectiveDateToFilter = value;

        // ISO string comparison (YYYY-MM-DD) is lexicographically correct and timezone-safe
        if (value && this.localFilters.effectiveDateFromFilter) {
            if (value < this.localFilters.effectiveDateFromFilter) {
                this.effectiveDateToError =
                    'To date cannot be less than From date';
                event.target.setCustomValidity(this.effectiveDateToError);
            } else {
                this.effectiveDateFromError = '';
                this.effectiveDateToError = '';
                event.target.setCustomValidity('');
                const fromDateInput = this.template.querySelector(
                    '[data-id="effectiveDateFromFilter"]'
                );
                if (fromDateInput) {
                    fromDateInput.setCustomValidity('');
                    fromDateInput.reportValidity();
                }
            }
        } else {
            this.effectiveDateToError = '';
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

    // Premium Handlers
    validatePremiumMin(value, targetElement) {
        // Clear error first
        this.premiumMinError = '';
        targetElement.setCustomValidity('');

        // Validate: Min should not be greater than Max
        if (
            value !== '' &&
            value !== null &&
            this.localFilters.initialPremiumMaximumFilter !== '' &&
            this.localFilters.initialPremiumMaximumFilter !== null
        ) {
            const minValue = parseFloat(value);
            const maxValue = parseFloat(
                this.localFilters.initialPremiumMaximumFilter
            );

            if (!isNaN(minValue) && !isNaN(maxValue) && minValue > maxValue) {
                this.premiumMinError = 'Minimum cannot be greater than Maximum';
                targetElement.setCustomValidity(this.premiumMinError);
                targetElement.reportValidity();
            } else {
                // Clear both errors if valid
                this.premiumMaxError = '';
                const maxInput = this.template.querySelector(
                    '[data-id="initialPremiumMaximumFilter"]'
                );
                if (maxInput) {
                    maxInput.setCustomValidity('');
                    maxInput.reportValidity();
                }
            }
        }
    }

    validatePremiumMax(value, targetElement) {
        // Clear error first
        this.premiumMaxError = '';
        targetElement.setCustomValidity('');

        // Validate: Max should not be less than Min
        if (
            value !== '' &&
            value !== null &&
            this.localFilters.initialPremiumMinimumFilter !== '' &&
            this.localFilters.initialPremiumMinimumFilter !== null
        ) {
            const minValue = parseFloat(
                this.localFilters.initialPremiumMinimumFilter
            );
            const maxValue = parseFloat(value);

            if (!isNaN(minValue) && !isNaN(maxValue) && maxValue < minValue) {
                this.premiumMaxError = 'Maximum cannot be less than Minimum';
                targetElement.setCustomValidity(this.premiumMaxError);
                targetElement.reportValidity();
            } else {
                // Clear both errors if valid
                this.premiumMinError = '';
                const minInput = this.template.querySelector(
                    '[data-id="initialPremiumMinimumFilter"]'
                );
                if (minInput) {
                    minInput.setCustomValidity('');
                    minInput.reportValidity();
                }
            }
        }
    }

    handlePremiumMinChange(event) {
        const value = event.target.value;
        this.localFilters.initialPremiumMinimumFilter = value;
        this.validatePremiumMin(value, event.target);
    }

    handlePremiumMinKeyUp(event) {
        const value = event.target.value;
        this.localFilters.initialPremiumMinimumFilter = value;
        this.validatePremiumMin(value, event.target);
    }

    handlePremiumMaxChange(event) {
        const value = event.target.value;
        this.localFilters.initialPremiumMaximumFilter = value;
        this.validatePremiumMax(value, event.target);
    }

    handlePremiumMaxKeyUp(event) {
        const value = event.target.value;
        this.localFilters.initialPremiumMaximumFilter = value;
        this.validatePremiumMax(value, event.target);
    }

    // Branch Handlers
    handleBranchChange(event) {
        const selectedValue = event.target.value;
        if (selectedValue) {
            let branchFilter = [...(this.localFilters.branchFilter || [])];
            // Check if value already exists (handle both string and object formats)
            const exists = branchFilter.some((item) => {
                const value =
                    typeof item === 'object' &&
                    item !== null &&
                    item.value !== undefined
                        ? item.value
                        : item;
                return value === selectedValue;
            });
            if (!exists) {
                branchFilter.push(selectedValue);
                this.localFilters.branchFilter = branchFilter;
                this.updateBranchPills();
            }
            event.target.value = '';
        }
    }

    handleRemoveBranch(event) {
        const removedValue = event.detail.item.name;
        this.localFilters.branchFilter = (
            this.localFilters.branchFilter || []
        ).filter((item) => {
            const value =
                typeof item === 'object' &&
                item !== null &&
                item.value !== undefined
                    ? item.value
                    : item;
            return value !== removedValue;
        });
        this.updateBranchPills();
    }

    // Department Handlers
    handleDepartmentChange(event) {
        const selectedValue = event.target.value;
        if (selectedValue) {
            let departmentFilter = [
                ...(this.localFilters.departmentFilter || []),
            ];
            // Check if value already exists (handle both string and object formats)
            const exists = departmentFilter.some((item) => {
                const value =
                    typeof item === 'object' &&
                    item !== null &&
                    item.value !== undefined
                        ? item.value
                        : item;
                return value === selectedValue;
            });
            if (!exists) {
                departmentFilter.push(selectedValue);
                this.localFilters.departmentFilter = departmentFilter;
                this.updateDepartmentPills();
            }
            event.target.value = '';
        }
    }

    handleRemoveDepartment(event) {
        const removedValue = event.detail.item.name;
        this.localFilters.departmentFilter = (
            this.localFilters.departmentFilter || []
        ).filter((item) => {
            const value =
                typeof item === 'object' &&
                item !== null &&
                item.value !== undefined
                    ? item.value
                    : item;
            return value !== removedValue;
        });
        this.updateDepartmentPills();
    }

    // LOB Handlers
    handleLobChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            // Initialize array if needed
            if (!Array.isArray(this.localFilters.lobFilter)) {
                this.localFilters.lobFilter = [];
            }
            // Check if value already exists (handle both string and object formats)
            const exists = this.localFilters.lobFilter.some((item) => {
                const itemValue =
                    typeof item === 'object' &&
                    item !== null &&
                    item.value !== undefined
                        ? item.value
                        : item;
                return itemValue === value;
            });
            if (!exists) {
                this.localFilters.lobFilter = [
                    ...this.localFilters.lobFilter,
                    value,
                ];
            }
            // Clear the select field
            event.target.value = '';
        }
    }

    handleRemoveLob(event) {
        const itemToRemove = event.detail.item.name;
        if (Array.isArray(this.localFilters.lobFilter)) {
            this.localFilters.lobFilter = this.localFilters.lobFilter.filter(
                (item) => {
                    const value =
                        typeof item === 'object' &&
                        item !== null &&
                        item.value !== undefined
                            ? item.value
                            : item;
                    return value !== itemToRemove;
                }
            );
        }
    }

    // Agency Business Type Handlers
    handleAgencyBusinessTypeChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            if (!Array.isArray(this.localFilters.agencyBusinessTypeFilter)) {
                this.localFilters.agencyBusinessTypeFilter = [];
            }
            const exists = this.localFilters.agencyBusinessTypeFilter.some(
                (item) => {
                    const itemValue =
                        typeof item === 'object' &&
                        item !== null &&
                        item.value !== undefined
                            ? item.value
                            : item;
                    return itemValue === value;
                }
            );
            if (!exists) {
                this.localFilters.agencyBusinessTypeFilter = [
                    ...this.localFilters.agencyBusinessTypeFilter,
                    value,
                ];
            }
            event.target.value = '';
        }
    }

    handleRemoveAgencyBusinessType(event) {
        const itemToRemove = event.detail.item.name;
        if (Array.isArray(this.localFilters.agencyBusinessTypeFilter)) {
            this.localFilters.agencyBusinessTypeFilter =
                this.localFilters.agencyBusinessTypeFilter.filter((item) => {
                    const value =
                        typeof item === 'object' &&
                        item !== null &&
                        item.value !== undefined
                            ? item.value
                            : item;
                    return value !== itemToRemove;
                });
        }
    }

    // Source of Lead Handlers
    handleSourceOfLeadChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            if (!Array.isArray(this.localFilters.leadSourceFilter)) {
                this.localFilters.leadSourceFilter = [];
            }
            const exists = this.localFilters.leadSourceFilter.some((item) => {
                const itemValue =
                    typeof item === 'object' &&
                    item !== null &&
                    item.value !== undefined
                        ? item.value
                        : item;
                return itemValue === value;
            });
            if (!exists) {
                this.localFilters.leadSourceFilter = [
                    ...this.localFilters.leadSourceFilter,
                    value,
                ];
            }
            event.target.value = '';
        }
    }

    handleRemoveSourceOfLead(event) {
        const itemToRemove = event.detail.item.name;
        if (Array.isArray(this.localFilters.leadSourceFilter)) {
            this.localFilters.leadSourceFilter =
                this.localFilters.leadSourceFilter.filter((item) => {
                    const value =
                        typeof item === 'object' &&
                        item !== null &&
                        item.value !== undefined
                            ? item.value
                            : item;
                    return value !== itemToRemove;
                });
        }
    }

    // Referral Partner Handlers
    handleReferralPartnerChange(event) {
        const recordId = event.detail.recordId;
        if (recordId) {
            const isAlreadySelected = this.selectedReferralPartners.some(
                (p) => p.name === recordId
            );
            if (!isAlreadySelected) {
                this.pendingPartnerRecordId = recordId;
            }
        }
        const recordPicker = this.template.querySelector(
            '[data-id="referralPartnerPicker"]'
        );
        if (recordPicker) {
            recordPicker.clearSelection();
        }
    }

    handleRemoveReferralPartner(event) {
        const partnerId = event.detail.item.name;
        this.selectedReferralPartners = this.selectedReferralPartners.filter(
            (p) => p.name !== partnerId
        );
        this.localFilters.referralPartnerFilter =
            this.selectedReferralPartners.map((p) => ({
                id: p.name,
                name: p.label,
            }));
    }

    // Sub-Producer Handlers
    handleSubProducerChange(event) {
        const recordId = event.detail.recordId;
        if (recordId) {
            const isAlreadySelected = this.selectedSubProducers.some(
                (sp) => sp.name === recordId
            );
            if (!isAlreadySelected) {
                this.pendingSubProducerRecordId = recordId;
            }
        }
        const recordPicker = this.template.querySelector(
            '[data-id="subProducerPicker"]'
        );
        if (recordPicker) {
            recordPicker.clearSelection();
        }
    }

    handleRemoveSubProducer(event) {
        const subProducerId = event.detail.item.name;
        this.selectedSubProducers = this.selectedSubProducers.filter(
            (sp) => sp.name !== subProducerId
        );
        this.localFilters.subProducerFilter = this.selectedSubProducers.map(
            (sp) => ({
                id: sp.name,
                name: sp.label,
            })
        );
    }

    // User Lookup Handlers
    handlePrimaryProducerChange(event) {
        const recordId = event.detail.recordId;
        if (recordId) {
            const isAlreadySelected = this.selectedProducers.some(
                (producer) => producer.name === recordId
            );
            if (!isAlreadySelected) {
                this.addToUserQueue(recordId, 'producer');
            }
        }
        const recordPicker = this.template.querySelector(
            '[data-id="primaryProducerPicker"]'
        );
        if (recordPicker) {
            recordPicker.clearSelection();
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
            const isAlreadySelected = this.selectedAccountManagers.some(
                (manager) => manager.name === recordId
            );
            if (!isAlreadySelected) {
                this.addToUserQueue(recordId, 'accountManager');
            }
        }
        const recordPicker = this.template.querySelector(
            '[data-id="accountManagerPicker"]'
        );
        if (recordPicker) {
            recordPicker.clearSelection();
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
            const isAlreadySelected = this.selectedCSRs.some(
                (csr) => csr.name === recordId
            );
            if (!isAlreadySelected) {
                this.addToUserQueue(recordId, 'csr');
            }
        }
        const recordPicker = this.template.querySelector(
            '[data-id="csrPicker"]'
        );
        if (recordPicker) {
            recordPicker.clearSelection();
        }
    }

    handleRemoveCSR(event) {
        const removedCSR = event.detail.item;
        this.selectedCSRs = this.selectedCSRs.filter(
            (csr) => csr.name !== removedCSR.name
        );
        this.localFilters.csrFilter = this.selectedCSRs.map((csr) => ({
            id: csr.name,
            name: csr.label,
        }));
    }

    // House Filter Handler
    handleToggleMoreFilters() {
        this.isMoreFiltersOpen = !this.isMoreFiltersOpen;

        // Auto-scroll to More Filters section when expanded
        if (this.isMoreFiltersOpen) {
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

    handleDueTodayChange(event) {
        this.localFilters.dueTodayFilter = event.target.checked;
    }

    handleOverdueChange(event) {
        this.localFilters.overdueFilter = event.target.checked;
    }

    handleFutureDueChange(event) {
        this.localFilters.futureDueFilter = event.target.checked;
    }

    handleHouseChange(event) {
        const value = event.currentTarget.dataset.value;
        if (value === 'all') {
            this.localFilters.houseFilter = null;
        } else if (value === 'yes') {
            this.localFilters.houseFilter = true;
        } else if (value === 'no') {
            this.localFilters.houseFilter = false;
        }
    }

    // Identifier Tag filter temporarily disabled — template binding commented out
    // handlePolicyIdentifierTagChange(event) {
    //     const selectedValue = event.target.value;
    //     if (selectedValue) {
    //         let tagFilter = [
    //             ...(this.localFilters.policyIdentifierTagFilter || []),
    //         ];
    //         const exists = tagFilter.some((item) => {
    //             const value =
    //                 typeof item === 'object' &&
    //                 item !== null &&
    //                 item.value !== undefined
    //                     ? item.value
    //                     : item;
    //             return value === selectedValue;
    //         });
    //         if (!exists) {
    //             tagFilter.push(selectedValue);
    //             this.localFilters.policyIdentifierTagFilter = tagFilter;
    //             this.updatePolicyIdentifierTagPills();
    //         }
    //         event.target.value = '';
    //     }
    // }

    // handleRemovePolicyIdentifierTag(event) {
    //     const removedValue = event.detail.item.name;
    //     this.localFilters.policyIdentifierTagFilter = (
    //         this.localFilters.policyIdentifierTagFilter || []
    //     ).filter((item) => {
    //         const value =
    //             typeof item === 'object' &&
    //             item !== null &&
    //             item.value !== undefined
    //                 ? item.value
    //                 : item;
    //         return value !== removedValue;
    //     });
    //     this.updatePolicyIdentifierTagPills();
    // }

    handleQuoteAssistChange(event) {
        this.localFilters.quoteAssistFilter = event.target.checked;
    }

    handleReferralHandoffChange(event) {
        this.localFilters.referralHandoffFilter = event.target.checked;
    }

    // Apply and Reset Handlers
    handleApplyFilters() {
        // Validate date ranges and premium min/max before applying
        if (
            this.effectiveDateFromError ||
            this.effectiveDateToError ||
            this.expirationDateFromError ||
            this.expirationDateToError ||
            this.addedDateFromError ||
            this.addedDateToError ||
            this.followUpDateFromError ||
            this.followUpDateToError ||
            this.premiumMinError ||
            this.premiumMaxError
        ) {
            // Show validation errors
            const effFromInput = this.template.querySelector(
                '[data-id="effectiveDateFromFilter"]'
            );
            const effToInput = this.template.querySelector(
                '[data-id="effectiveDateToFilter"]'
            );
            const expFromInput = this.template.querySelector(
                '[data-id="expirationDateFromFilter"]'
            );
            const expToInput = this.template.querySelector(
                '[data-id="expirationDateToFilter"]'
            );
            const addFromInput = this.template.querySelector(
                '[data-id="addedDateFromFilter"]'
            );
            const addToInput = this.template.querySelector(
                '[data-id="addedDateToFilter"]'
            );
            const followUpFromInput = this.template.querySelector(
                '[data-id="followUpDateFromFilter"]'
            );
            const followUpToInput = this.template.querySelector(
                '[data-id="followUpDateToFilter"]'
            );
            const premiumMinInput = this.template.querySelector(
                '[data-id="initialPremiumMinimumFilter"]'
            );
            const premiumMaxInput = this.template.querySelector(
                '[data-id="initialPremiumMaximumFilter"]'
            );

            if (effFromInput) effFromInput.reportValidity();
            if (effToInput) effToInput.reportValidity();
            if (expFromInput) expFromInput.reportValidity();
            if (expToInput) expToInput.reportValidity();
            if (addFromInput) addFromInput.reportValidity();
            if (addToInput) addToInput.reportValidity();
            if (followUpFromInput) followUpFromInput.reportValidity();
            if (followUpToInput) followUpToInput.reportValidity();
            if (premiumMinInput) premiumMinInput.reportValidity();
            if (premiumMaxInput) premiumMaxInput.reportValidity();
            return; // Don't apply filters if there's a validation error
        }

        // Ensure correct structure for all user filters
        this.localFilters.primaryProducerFilter = this.selectedProducers.map(
            (producer) => ({
                id: producer.name,
                name: producer.label,
            })
        );
        this.localFilters.accountManagerFilter =
            this.selectedAccountManagers.map((manager) => ({
                id: manager.name,
                name: manager.label,
            }));
        this.localFilters.csrFilter = this.selectedCSRs.map((csr) => ({
            id: csr.name,
            name: csr.label,
        }));
        this.localFilters.referralPartnerFilter =
            this.selectedReferralPartners.map((partner) => ({
                id: partner.name,
                name: partner.label,
            }));
        this.localFilters.subProducerFilter = this.selectedSubProducers.map(
            (sp) => ({
                id: sp.name,
                name: sp.label,
            })
        );

        // Convert branch and department filters to objects - ensure ALL items are objects
        if (
            this.localFilters.branchFilter &&
            Array.isArray(this.localFilters.branchFilter)
        ) {
            this.localFilters.branchFilter = this.localFilters.branchFilter.map(
                (item) => {
                    // If already an object with value/label, return as is
                    if (
                        typeof item === 'object' &&
                        item !== null &&
                        item.value !== undefined
                    ) {
                        return item;
                    }
                    // Otherwise convert string to object
                    const value =
                        typeof item === 'string' ? item : item?.value || item;
                    return {
                        value: value,
                        label: value,
                    };
                }
            );
        }

        if (
            this.localFilters.departmentFilter &&
            Array.isArray(this.localFilters.departmentFilter)
        ) {
            this.localFilters.departmentFilter =
                this.localFilters.departmentFilter.map((item) => {
                    // If already an object with value/label, return as is
                    if (
                        typeof item === 'object' &&
                        item !== null &&
                        item.value !== undefined
                    ) {
                        return item;
                    }
                    // Otherwise convert string to object
                    const value =
                        typeof item === 'string' ? item : item?.value || item;
                    return {
                        value: value,
                        label: value,
                    };
                });
        }

        // Build due bucket filter array from individual checkboxes
        const dueBucketFilter = [];
        if (this.localFilters.dueTodayFilter === true)
            dueBucketFilter.push('Due Today');
        if (this.localFilters.overdueFilter === true)
            dueBucketFilter.push('Overdue');
        if (this.localFilters.futureDueFilter === true)
            dueBucketFilter.push('Future Due');

        // Build support type filter array from individual checkboxes
        const supportTypeFilter = [];
        if (this.localFilters.quoteAssistFilter === true)
            supportTypeFilter.push('Quote Assist');
        if (this.localFilters.referralHandoffFilter === true)
            supportTypeFilter.push('Referral Handoff');

        // Dispatch quickfilterchange for tag/status filters
        this.dispatchEvent(
            new CustomEvent('quickfilterchange', {
                detail: {
                    tagFilter: this.localFilters.tagFilter || [],
                    statusFilter: this.localFilters.statusFilter || [],
                },
            })
        );

        // Dispatch filterchange for all other filters
        const {
            tagFilter,
            statusFilter,
            dueTodayFilter,
            overdueFilter,
            futureDueFilter,
            quoteAssistFilter,
            referralHandoffFilter,
            ...otherFilters
        } = this.localFilters;
        otherFilters.dueBucketFilter = dueBucketFilter;
        otherFilters.supportTypeFilter = supportTypeFilter;

        this.dispatchEvent(
            new CustomEvent('filterchange', {
                detail: otherFilters,
            })
        );

        this.captureInitialState();
    }

    handleResetFilters() {
        const spotlightSidebar = this.template.querySelector(
            'c-ri-_spotlight-sidebar'
        );
        if (spotlightSidebar) {
            spotlightSidebar.reset();
        }

        this.localFilters = {
            tagFilter: [],
            statusFilter: [],
            dueTodayFilter: false,
            overdueFilter: false,
            futureDueFilter: false,
            addedDateFromFilter: '',
            addedDateToFilter: '',
            expirationDateFromFilter: '',
            expirationDateToFilter: '',
            effectiveDateFromFilter: '',
            effectiveDateToFilter: '',
            followUpDateFromFilter: '',
            followUpDateToFilter: '',
            initialPremiumMinimumFilter: '',
            initialPremiumMaximumFilter: '',
            primaryProducerFilter: [],
            accountManagerFilter: [],
            csrFilter: [],
            subProducerFilter: [],
            houseFilter: null,
            policyIdentifierTagFilter: [],
            quoteAssistFilter: false,
            referralHandoffFilter: false,
            branchFilter: [],
            departmentFilter: [],
            lobFilter: [],
            agencyBusinessTypeFilter: [],
            leadSourceFilter: [],
            referralPartnerFilter: [],
        };

        // Clear validation errors
        this.effectiveDateFromError = '';
        this.effectiveDateToError = '';
        this.expirationDateFromError = '';
        this.expirationDateToError = '';
        this.addedDateFromError = '';
        this.addedDateToError = '';
        this.followUpDateFromError = '';
        this.followUpDateToError = '';
        this.premiumMinError = '';
        this.premiumMaxError = '';

        // Clear custom validity on date inputs and remove value attribute
        const effFromInput = this.template.querySelector(
            '[data-id="effectiveDateFromFilter"]'
        );
        const effToInput = this.template.querySelector(
            '[data-id="effectiveDateToFilter"]'
        );
        const expFromInput = this.template.querySelector(
            '[data-id="expirationDateFromFilter"]'
        );
        const expToInput = this.template.querySelector(
            '[data-id="expirationDateToFilter"]'
        );
        const addFromInput = this.template.querySelector(
            '[data-id="addedDateFromFilter"]'
        );
        const addToInput = this.template.querySelector(
            '[data-id="addedDateToFilter"]'
        );
        const followUpFromInput = this.template.querySelector(
            '[data-id="followUpDateFromFilter"]'
        );
        const followUpToInput = this.template.querySelector(
            '[data-id="followUpDateToFilter"]'
        );
        const premiumMinInput = this.template.querySelector(
            '[data-id="initialPremiumMinimumFilter"]'
        );
        const premiumMaxInput = this.template.querySelector(
            '[data-id="initialPremiumMaximumFilter"]'
        );

        if (effFromInput) {
            effFromInput.setCustomValidity('');
            effFromInput.reportValidity();
            effFromInput.removeAttribute('value');
        }
        if (effToInput) {
            effToInput.setCustomValidity('');
            effToInput.reportValidity();
            effToInput.removeAttribute('value');
        }
        if (expFromInput) {
            expFromInput.setCustomValidity('');
            expFromInput.reportValidity();
            expFromInput.removeAttribute('value');
        }
        if (expToInput) {
            expToInput.setCustomValidity('');
            expToInput.reportValidity();
            expToInput.removeAttribute('value');
        }
        if (addFromInput) {
            addFromInput.setCustomValidity('');
            addFromInput.reportValidity();
            addFromInput.removeAttribute('value');
        }
        if (addToInput) {
            addToInput.setCustomValidity('');
            addToInput.reportValidity();
            addToInput.removeAttribute('value');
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
        if (premiumMinInput) {
            premiumMinInput.setCustomValidity('');
            premiumMinInput.reportValidity();
        }
        if (premiumMaxInput) {
            premiumMaxInput.setCustomValidity('');
            premiumMaxInput.reportValidity();
        }
        // Remove value attributes from all date inputs to show faded placeholder
        const dateInputs = this.template.querySelectorAll('.date-input');
        dateInputs.forEach((input) => {
            input.removeAttribute('value');
        });
        this.selectedProducers = [];
        this.selectedAccountManagers = [];
        this.selectedCSRs = [];
        this.selectedBranchPills = [];
        this.selectedDepartmentPills = [];
        this.selectedPolicyIdentifierTagPills = [];
        this.selectedReferralPartners = [];
        this.selectedSubProducers = [];

        // Notify parent that filters were reset (distinct from a regular filter change)
        this.dispatchEvent(new CustomEvent('resetfilters'));

        this.handleApplyFilters();
    }
}
