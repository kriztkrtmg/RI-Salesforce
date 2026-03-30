/**
 * @description       : Filters panel component for Quote Assist Pipeline
 * @author            : Renegade
 * @group             : Quote Assist Pipeline
 * @last modified on  : 03-24-2026
 * @last modified by  : Ranjan Koirala
 **/
import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import USER_NAME_FIELD from '@salesforce/schema/User.Name';

const US_STATE_OPTIONS = [
    { label: 'Alabama - AL', value: 'AL' },
    { label: 'Alaska - AK', value: 'AK' },
    { label: 'Arizona - AZ', value: 'AZ' },
    { label: 'Arkansas - AR', value: 'AR' },
    { label: 'California - CA', value: 'CA' },
    { label: 'Colorado - CO', value: 'CO' },
    { label: 'Connecticut - CT', value: 'CT' },
    { label: 'Delaware - DE', value: 'DE' },
    { label: 'Florida - FL', value: 'FL' },
    { label: 'Georgia - GA', value: 'GA' },
    { label: 'Hawaii - HI', value: 'HI' },
    { label: 'Idaho - ID', value: 'ID' },
    { label: 'Illinois - IL', value: 'IL' },
    { label: 'Indiana - IN', value: 'IN' },
    { label: 'Iowa - IA', value: 'IA' },
    { label: 'Kansas - KS', value: 'KS' },
    { label: 'Kentucky - KY', value: 'KY' },
    { label: 'Louisiana - LA', value: 'LA' },
    { label: 'Maine - ME', value: 'ME' },
    { label: 'Maryland - MD', value: 'MD' },
    { label: 'Massachusetts - MA', value: 'MA' },
    { label: 'Michigan - MI', value: 'MI' },
    { label: 'Minnesota - MN', value: 'MN' },
    { label: 'Mississippi - MS', value: 'MS' },
    { label: 'Missouri - MO', value: 'MO' },
    { label: 'Montana - MT', value: 'MT' },
    { label: 'Nebraska - NE', value: 'NE' },
    { label: 'Nevada - NV', value: 'NV' },
    { label: 'New Hampshire - NH', value: 'NH' },
    { label: 'New Jersey - NJ', value: 'NJ' },
    { label: 'New Mexico - NM', value: 'NM' },
    { label: 'New York - NY', value: 'NY' },
    { label: 'North Carolina - NC', value: 'NC' },
    { label: 'North Dakota - ND', value: 'ND' },
    { label: 'Ohio - OH', value: 'OH' },
    { label: 'Oklahoma - OK', value: 'OK' },
    { label: 'Oregon - OR', value: 'OR' },
    { label: 'Pennsylvania - PA', value: 'PA' },
    { label: 'Rhode Island - RI', value: 'RI' },
    { label: 'South Carolina - SC', value: 'SC' },
    { label: 'South Dakota - SD', value: 'SD' },
    { label: 'Tennessee - TN', value: 'TN' },
    { label: 'Texas - TX', value: 'TX' },
    { label: 'Utah - UT', value: 'UT' },
    { label: 'Vermont - VT', value: 'VT' },
    { label: 'Virginia - VA', value: 'VA' },
    { label: 'Washington - WA', value: 'WA' },
    { label: 'West Virginia - WV', value: 'WV' },
    { label: 'Wisconsin - WI', value: 'WI' },
    { label: 'Wyoming - WY', value: 'WY' },
    { label: 'District of Columbia - DC', value: 'DC' },
];

const POLICY_STATUS_OPTIONS = [
    { label: 'Pre-Qualification', value: 'Pre-Qualification' },
    { label: 'Quoting', value: 'Quoting' },
    { label: 'Submission to Carrier(s)', value: 'Submission to Carrier(s)' },
    { label: 'Proposal', value: 'Proposal' },
    { label: 'Pending', value: 'Pending' },
    { label: 'New', value: 'New' },
    { label: 'Not Written (Not Sold)', value: 'Not Written (Not Sold)' },
];

const CLAIM_STATUS_OPTIONS = [
    { label: 'Claimed', value: 'Claimed' },
    { label: 'Unclaimed', value: 'Unclaimed' },
];

export default class Ri_quoteAssistPipelineFilters extends LightningElement {
    localFilters = {};
    premiumMinError = '';
    premiumMaxError = '';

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

    riskStateOptions = [...US_STATE_OPTIONS];
    claimStatusOptions = [...CLAIM_STATUS_OPTIONS];
    policyStatusOptions = [...POLICY_STATUS_OPTIONS];
    moreFiltersExpanded = false;

    userDisplayInfo = {
        additionalFields: ['Email', 'Title'],
    };

    userMatchingInfo = {
        additionalFields: [{ fieldPath: 'Email' }],
    };

    activeUserFilter = {
        criteria: [
            {
                fieldPath: 'IsActive',
                operator: 'eq',
                value: true,
            },
        ],
    };

    // Selected items for lookup fields
    selectedRequestors = [];
    selectedAssignees = [];

    // Pending record IDs for wire service
    pendingUserRecordId = null;
    pendingUserType = null;
    pendingUserQueue = [];

    connectedCallback() {
        this.resetLocalFilters();
        this.captureInitialState();
    }

    @wire(getRecord, {
        recordId: '$pendingUserRecordId',
        fields: [USER_NAME_FIELD],
    })
    wiredUser({ error, data }) {
        if (data) {
            const recordId = this.pendingUserRecordId;
            const userName = getFieldValue(data, USER_NAME_FIELD);

            if (this.pendingUserType === 'requestor') {
                const isAlreadySelected = this.selectedRequestors.some(
                    (r) => r.name === recordId
                );
                if (!isAlreadySelected) {
                    this.selectedRequestors = [
                        ...this.selectedRequestors,
                        { label: userName, name: recordId },
                    ];
                    this.localFilters.requestorFilter =
                        this.selectedRequestors.map((r) => ({
                            id: r.name,
                            name: r.label,
                        }));
                }
            } else if (this.pendingUserType === 'assignee') {
                const isAlreadySelected = this.selectedAssignees.some(
                    (a) => a.name === recordId
                );
                if (!isAlreadySelected) {
                    this.selectedAssignees = [
                        ...this.selectedAssignees,
                        { label: userName, name: recordId },
                    ];
                    this.localFilters.assigneeFilter =
                        this.selectedAssignees.map((a) => ({
                            id: a.name,
                            name: a.label,
                        }));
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

            const claimStatusFilter =
                quickFilters['Claim Status'] ||
                this._filters.claimStatusFilter ||
                [];
            const riskStateFilter =
                quickFilters['Risk State'] ||
                this._filters.riskStateFilter ||
                [];
            const departmentFilter =
                quickFilters['Department'] ||
                this._filters.departmentFilter ||
                [];
            const policyStatusFilter =
                quickFilters['Policy Status'] ||
                this._filters.policyStatusFilter ||
                [];
            const supportTypeFilter =
                quickFilters['Support Types'] ||
                this._filters.supportTypeFilter ||
                [];
            const neededByFromFilter = this._filters.neededByFromFilter || '';
            const neededByToFilter = this._filters.neededByToFilter || '';
            const targetPremiumMinFilter =
                this._filters.targetPremiumMinFilter || '';
            const targetPremiumMaxFilter =
                this._filters.targetPremiumMaxFilter || '';

            this.localFilters = {
                claimStatusFilter: Array.isArray(claimStatusFilter)
                    ? claimStatusFilter
                    : claimStatusFilter
                      ? [claimStatusFilter]
                      : [],
                riskStateFilter: Array.isArray(riskStateFilter)
                    ? riskStateFilter
                    : riskStateFilter
                      ? [riskStateFilter]
                      : [],
                departmentFilter: Array.isArray(departmentFilter)
                    ? departmentFilter
                    : departmentFilter
                      ? [departmentFilter]
                      : [],
                policyStatusFilter: Array.isArray(policyStatusFilter)
                    ? policyStatusFilter
                    : policyStatusFilter
                      ? [policyStatusFilter]
                      : [],
                supportTypeFilter: Array.isArray(supportTypeFilter)
                    ? supportTypeFilter
                    : supportTypeFilter
                      ? [supportTypeFilter]
                      : [],
                requestorFilter: this._filters.requestorFilter || [],
                assigneeFilter: this._filters.assigneeFilter || [],
                neededByFromFilter: neededByFromFilter,
                neededByToFilter: neededByToFilter,
                targetPremiumMinFilter: targetPremiumMinFilter,
                targetPremiumMaxFilter: targetPremiumMaxFilter,
            };

            // Initialize selected arrays for lookup fields
            if (
                this._filters.requestorFilter &&
                Array.isArray(this._filters.requestorFilter)
            ) {
                this.selectedRequestors = this._filters.requestorFilter
                    .map((r) =>
                        typeof r === 'object'
                            ? {
                                  label: r.name || r.label || '',
                                  name: r.id || r.name || '',
                              }
                            : { label: r, name: r }
                    )
                    .filter((item) => item.name);
            }

            if (
                this._filters.assigneeFilter &&
                Array.isArray(this._filters.assigneeFilter)
            ) {
                this.selectedAssignees = this._filters.assigneeFilter
                    .map((a) =>
                        typeof a === 'object'
                            ? {
                                  label: a.name || a.label || '',
                                  name: a.id || a.name || '',
                              }
                            : { label: a, name: a }
                    )
                    .filter((item) => item.name);
            }
        } else {
            this.localFilters = {
                claimStatusFilter: [],
                riskStateFilter: [],
                departmentFilter: [],
                policyStatusFilter: [],
                supportTypeFilter: [],
                requestorFilter: [],
                assigneeFilter: [],
                neededByFromFilter: '',
                neededByToFilter: '',
                targetPremiumMinFilter: '',
                targetPremiumMaxFilter: '',
            };
        }
    }

    captureInitialState() {
        this._initialFilterState = {
            localFilters: JSON.parse(JSON.stringify(this.localFilters)),
            selectedRequestors: JSON.parse(
                JSON.stringify(this.selectedRequestors)
            ),
            selectedAssignees: JSON.parse(
                JSON.stringify(this.selectedAssignees)
            ),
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
            requestors: JSON.stringify(this.selectedRequestors),
            assignees: JSON.stringify(this.selectedAssignees),
        };
        const initialSelected = {
            requestors: JSON.stringify(
                this._initialFilterState.selectedRequestors
            ),
            assignees: JSON.stringify(
                this._initialFilterState.selectedAssignees
            ),
        };

        return (
            currentLocalFilters !== initialLocalFilters ||
            currentSelected.requestors !== initialSelected.requestors ||
            currentSelected.assignees !== initialSelected.assignees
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

    // -- Claim Status dropdown getters --

    get availableClaimStatusOptions() {
        const selectedValues = this.localFilters.claimStatusFilter || [];
        return this.claimStatusOptions.filter(
            (option) => !selectedValues.includes(option.value)
        );
    }

    get selectedClaimStatusPills() {
        if (!Array.isArray(this.localFilters.claimStatusFilter)) {
            return [];
        }
        return this.localFilters.claimStatusFilter.map((value) => {
            const option = this.claimStatusOptions.find(
                (opt) => opt.value === value
            );
            return { label: option ? option.label : value, name: value };
        });
    }

    // -- Risk State dropdown getters --

    get availableRiskStateOptions() {
        const selectedValues = this.localFilters.riskStateFilter || [];
        return this.riskStateOptions.filter(
            (option) => !selectedValues.includes(option.value)
        );
    }

    get selectedRiskStatePills() {
        if (!Array.isArray(this.localFilters.riskStateFilter)) {
            return [];
        }
        return this.localFilters.riskStateFilter.map((value) => {
            const option = this.riskStateOptions.find(
                (opt) => opt.value === value
            );
            return { label: option ? option.label : value, name: value };
        });
    }

    // -- Department checkbox getters --

    get isDepartmentPersonalChecked() {
        return (
            this.localFilters.departmentFilter &&
            this.localFilters.departmentFilter.includes('Personal')
        );
    }

    get isDepartmentCommercialChecked() {
        return (
            this.localFilters.departmentFilter &&
            this.localFilters.departmentFilter.includes('Commercial')
        );
    }

    get isDepartmentTruckingChecked() {
        return (
            this.localFilters.departmentFilter &&
            this.localFilters.departmentFilter.includes('Trucking')
        );
    }

    // -- Policy Status dropdown getters --

    get availablePolicyStatusOptions() {
        const selectedValues = this.localFilters.policyStatusFilter || [];
        return this.policyStatusOptions.filter(
            (option) => !selectedValues.includes(option.value)
        );
    }

    get selectedPolicyStatusPills() {
        if (!Array.isArray(this.localFilters.policyStatusFilter)) {
            return [];
        }
        return this.localFilters.policyStatusFilter.map((value) => {
            const option = this.policyStatusOptions.find(
                (opt) => opt.value === value
            );
            return { label: option ? option.label : value, name: value };
        });
    }

    // -- Support Types checkbox getters --

    get isSupportTypeQuoteAssistChecked() {
        return (
            this.localFilters.supportTypeFilter &&
            this.localFilters.supportTypeFilter.includes('Quote Assist')
        );
    }

    get isSupportTypeReferralHandoffChecked() {
        return (
            this.localFilters.supportTypeFilter &&
            this.localFilters.supportTypeFilter.includes('Referral Handoff')
        );
    }

    // -- Event handlers --

    handleClaimStatusChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            const current = Array.isArray(this.localFilters.claimStatusFilter)
                ? this.localFilters.claimStatusFilter
                : [];
            if (!current.includes(value)) {
                this.localFilters = {
                    ...this.localFilters,
                    claimStatusFilter: [...current, value],
                };
            }
            event.target.value = '';
        }
    }

    handleRemoveClaimStatus(event) {
        const itemToRemove = event.detail.item.name;
        if (Array.isArray(this.localFilters.claimStatusFilter)) {
            this.localFilters = {
                ...this.localFilters,
                claimStatusFilter: this.localFilters.claimStatusFilter.filter(
                    (item) => item !== itemToRemove
                ),
            };
        }
    }

    handleRiskStateAutoCompleteSelect(event) {
        const selected = event.detail;
        if (selected && selected.value) {
            const current = Array.isArray(this.localFilters.riskStateFilter)
                ? this.localFilters.riskStateFilter
                : [];
            if (!current.includes(selected.value)) {
                this.localFilters = {
                    ...this.localFilters,
                    riskStateFilter: [...current, selected.value],
                };
            }
        }
    }

    handleRemoveRiskState(event) {
        const itemToRemove = event.detail.item.name;
        if (Array.isArray(this.localFilters.riskStateFilter)) {
            this.localFilters = {
                ...this.localFilters,
                riskStateFilter: this.localFilters.riskStateFilter.filter(
                    (item) => item !== itemToRemove
                ),
            };
        }
    }

    handleDepartmentChange(event) {
        const department = event.target.dataset.department;
        const checked = event.target.checked;
        const current = Array.isArray(this.localFilters.departmentFilter)
            ? this.localFilters.departmentFilter
            : [];

        if (checked) {
            if (!current.includes(department)) {
                this.localFilters = {
                    ...this.localFilters,
                    departmentFilter: [...current, department],
                };
            }
        } else {
            this.localFilters = {
                ...this.localFilters,
                departmentFilter: current.filter((d) => d !== department),
            };
        }
    }

    handlePolicyStatusChange(event) {
        const value = event.target.value;
        if (value && value !== '') {
            const current = Array.isArray(this.localFilters.policyStatusFilter)
                ? this.localFilters.policyStatusFilter
                : [];
            if (!current.includes(value)) {
                this.localFilters = {
                    ...this.localFilters,
                    policyStatusFilter: [...current, value],
                };
            }
            event.target.value = '';
        }
    }

    handleRemovePolicyStatus(event) {
        const itemToRemove = event.detail.item.name;
        if (Array.isArray(this.localFilters.policyStatusFilter)) {
            this.localFilters = {
                ...this.localFilters,
                policyStatusFilter: this.localFilters.policyStatusFilter.filter(
                    (item) => item !== itemToRemove
                ),
            };
        }
    }

    handleSupportTypeChange(event) {
        const supportType = event.target.dataset.supporttype;
        const checked = event.target.checked;
        const current = Array.isArray(this.localFilters.supportTypeFilter)
            ? this.localFilters.supportTypeFilter
            : [];

        if (checked) {
            if (!current.includes(supportType)) {
                this.localFilters = {
                    ...this.localFilters,
                    supportTypeFilter: [...current, supportType],
                };
            }
        } else {
            this.localFilters = {
                ...this.localFilters,
                supportTypeFilter: current.filter((t) => t !== supportType),
            };
        }
    }

    handleRequestorChange(event) {
        const recordId = event.detail.recordId;
        if (recordId) {
            this.addToUserQueue(recordId, 'requestor');
            this.clearLookupFieldInput('requestorPicker');
        }
    }

    handleRemoveRequestor(event) {
        const requestorId = event.detail.item.name;
        this.selectedRequestors = this.selectedRequestors.filter(
            (r) => r.name !== requestorId
        );
        this.localFilters.requestorFilter = this.selectedRequestors.map(
            (r) => ({
                id: r.name,
                name: r.label,
            })
        );
    }

    handleAssigneeChange(event) {
        const recordId = event.detail.recordId;
        if (recordId) {
            this.addToUserQueue(recordId, 'assignee');
            this.clearLookupFieldInput('assigneePicker');
        }
    }

    handleRemoveAssignee(event) {
        const assigneeId = event.detail.item.name;
        this.selectedAssignees = this.selectedAssignees.filter(
            (a) => a.name !== assigneeId
        );
        this.localFilters.assigneeFilter = this.selectedAssignees.map((a) => ({
            id: a.name,
            name: a.label,
        }));
    }

    handleNeededByFromChange(event) {
        this.localFilters = {
            ...this.localFilters,
            neededByFromFilter: event.target.value,
        };
    }

    handleNeededByToChange(event) {
        this.localFilters = {
            ...this.localFilters,
            neededByToFilter: event.target.value,
        };
    }

    handleDateKeydown(event) {
        if (event.key !== 'Tab') {
            event.preventDefault();
        }
    }

    handleDateFocus(event) {
        if (typeof event.target.showPicker === 'function') {
            event.target.showPicker();
        }
    }

    get neededByFromInputClass() {
        return this.localFilters.neededByFromFilter
            ? 'date-input date-has-value'
            : 'date-input';
    }

    get neededByToInputClass() {
        return this.localFilters.neededByToFilter
            ? 'date-input date-has-value'
            : 'date-input';
    }

    get premiumMinInputClass() {
        return this.localFilters.targetPremiumMinFilter
            ? 'premium-input premium-has-value'
            : 'premium-input';
    }

    get premiumMaxInputClass() {
        return this.localFilters.targetPremiumMaxFilter
            ? 'premium-input premium-has-value'
            : 'premium-input';
    }

    validatePremiumMin(value, targetElement) {
        this.premiumMinError = '';
        targetElement.setCustomValidity('');

        if (
            value !== '' &&
            value !== null &&
            this.localFilters.targetPremiumMaxFilter !== '' &&
            this.localFilters.targetPremiumMaxFilter !== null
        ) {
            const minValue = parseFloat(value);
            const maxValue = parseFloat(
                this.localFilters.targetPremiumMaxFilter
            );

            if (!isNaN(minValue) && !isNaN(maxValue) && minValue > maxValue) {
                this.premiumMinError = 'Minimum cannot be greater than Maximum';
                targetElement.setCustomValidity(this.premiumMinError);
                targetElement.reportValidity();
            } else {
                this.premiumMaxError = '';
                const maxInput = this.template.querySelector(
                    '[data-id="targetPremiumMaxFilter"]'
                );
                if (maxInput) {
                    maxInput.setCustomValidity('');
                    maxInput.reportValidity();
                }
            }
        }
    }

    validatePremiumMax(value, targetElement) {
        this.premiumMaxError = '';
        targetElement.setCustomValidity('');

        if (
            value !== '' &&
            value !== null &&
            this.localFilters.targetPremiumMinFilter !== '' &&
            this.localFilters.targetPremiumMinFilter !== null
        ) {
            const minValue = parseFloat(
                this.localFilters.targetPremiumMinFilter
            );
            const maxValue = parseFloat(value);

            if (!isNaN(minValue) && !isNaN(maxValue) && maxValue < minValue) {
                this.premiumMaxError = 'Maximum cannot be less than Minimum';
                targetElement.setCustomValidity(this.premiumMaxError);
                targetElement.reportValidity();
            } else {
                this.premiumMinError = '';
                const minInput = this.template.querySelector(
                    '[data-id="targetPremiumMinFilter"]'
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
        this.localFilters = {
            ...this.localFilters,
            targetPremiumMinFilter: value,
        };
        this.validatePremiumMin(value, event.target);
    }

    handlePremiumMinKeyUp(event) {
        const value = event.target.value;
        this.localFilters = {
            ...this.localFilters,
            targetPremiumMinFilter: value,
        };
        this.validatePremiumMin(value, event.target);
    }

    handlePremiumMaxChange(event) {
        const value = event.target.value;
        this.localFilters = {
            ...this.localFilters,
            targetPremiumMaxFilter: value,
        };
        this.validatePremiumMax(value, event.target);
    }

    handlePremiumMaxKeyUp(event) {
        const value = event.target.value;
        this.localFilters = {
            ...this.localFilters,
            targetPremiumMaxFilter: value,
        };
        this.validatePremiumMax(value, event.target);
    }

    handleMoreFiltersKeydown(event) {
        if (event.key === 'Enter' || event.key === ' ') {
            event.preventDefault();
            this.handleMoreFiltersToggle();
        }
    }

    handleMoreFiltersToggle() {
        this.moreFiltersExpanded = !this.moreFiltersExpanded;

        // Auto-scroll to More Filters section when expanded
        if (this.moreFiltersExpanded) {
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

    handleApplyFilters() {
        if (this.premiumMinError || this.premiumMaxError) {
            return;
        }

        // Build quickFilters object from localFilters
        const quickFilters = {};

        // Map Claim Status filter
        if (
            this.localFilters.claimStatusFilter &&
            this.localFilters.claimStatusFilter.length > 0
        ) {
            quickFilters['Claim Status'] = Array.isArray(
                this.localFilters.claimStatusFilter
            )
                ? this.localFilters.claimStatusFilter
                : [this.localFilters.claimStatusFilter];
        }

        // Map Risk State filter
        if (
            this.localFilters.riskStateFilter &&
            this.localFilters.riskStateFilter.length > 0
        ) {
            quickFilters['Risk State'] = Array.isArray(
                this.localFilters.riskStateFilter
            )
                ? this.localFilters.riskStateFilter
                : [this.localFilters.riskStateFilter];
        }

        // Map Department filter
        if (
            this.localFilters.departmentFilter &&
            this.localFilters.departmentFilter.length > 0
        ) {
            quickFilters['Department'] = Array.isArray(
                this.localFilters.departmentFilter
            )
                ? this.localFilters.departmentFilter
                : [this.localFilters.departmentFilter];
        }

        // Map Policy Status filter
        if (
            this.localFilters.policyStatusFilter &&
            this.localFilters.policyStatusFilter.length > 0
        ) {
            quickFilters['Policy Status'] = Array.isArray(
                this.localFilters.policyStatusFilter
            )
                ? this.localFilters.policyStatusFilter
                : [this.localFilters.policyStatusFilter];
        }

        // Map Support Types filter
        if (
            this.localFilters.supportTypeFilter &&
            this.localFilters.supportTypeFilter.length > 0
        ) {
            quickFilters['Support Types'] = Array.isArray(
                this.localFilters.supportTypeFilter
            )
                ? this.localFilters.supportTypeFilter
                : [this.localFilters.supportTypeFilter];
        }

        // Lookup filters
        const requestorFilter =
            this.selectedRequestors.length > 0
                ? this.selectedRequestors.map((r) => ({
                      id: r.name,
                      name: r.label,
                  }))
                : this.localFilters.requestorFilter || [];

        const assigneeFilter =
            this.selectedAssignees.length > 0
                ? this.selectedAssignees.map((a) => ({
                      id: a.name,
                      name: a.label,
                  }))
                : this.localFilters.assigneeFilter || [];

        // Build the filter object
        const filters = {
            quickFilters: quickFilters,
            requestorFilter: requestorFilter,
            assigneeFilter: assigneeFilter,
            neededByFromFilter: this.localFilters.neededByFromFilter || '',
            neededByToFilter: this.localFilters.neededByToFilter || '',
            targetPremiumMinFilter:
                this.localFilters.targetPremiumMinFilter || '',
            targetPremiumMaxFilter:
                this.localFilters.targetPremiumMaxFilter || '',
        };

        // Dispatch the filterchange event
        this.dispatchEvent(
            new CustomEvent('filterchange', { detail: filters })
        );

        setTimeout(() => {
            this.captureInitialState();
        }, 100);
    }

    handleResetFilters() {
        this.localFilters = {
            claimStatusFilter: [],
            riskStateFilter: [],
            departmentFilter: [],
            policyStatusFilter: [],
            supportTypeFilter: [],
            requestorFilter: [],
            assigneeFilter: [],
            neededByFromFilter: '',
            neededByToFilter: '',
            targetPremiumMinFilter: '',
            targetPremiumMaxFilter: '',
        };

        // Clear date input value attributes
        const neededByFromInput = this.template.querySelector(
            '[data-id="neededByFromFilter"]'
        );
        if (neededByFromInput) {
            neededByFromInput.removeAttribute('value');
        }
        const neededByToInput = this.template.querySelector(
            '[data-id="neededByToFilter"]'
        );
        if (neededByToInput) {
            neededByToInput.removeAttribute('value');
        }

        // Clear premium validation errors
        this.premiumMinError = '';
        this.premiumMaxError = '';
        const premiumMinInput = this.template.querySelector(
            '[data-id="targetPremiumMinFilter"]'
        );
        if (premiumMinInput) {
            premiumMinInput.setCustomValidity('');
            premiumMinInput.reportValidity();
        }
        const premiumMaxInput = this.template.querySelector(
            '[data-id="targetPremiumMaxFilter"]'
        );
        if (premiumMaxInput) {
            premiumMaxInput.setCustomValidity('');
            premiumMaxInput.reportValidity();
        }

        this.selectedRequestors = [];
        this.selectedAssignees = [];

        // Notify parent that filters were reset (distinct from a regular filter change)
        this.dispatchEvent(new CustomEvent('resetfilters'));
        this.handleApplyFilters();
    }
}
