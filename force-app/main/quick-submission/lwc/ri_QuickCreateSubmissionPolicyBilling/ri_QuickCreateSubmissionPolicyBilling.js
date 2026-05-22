import { LightningElement, api, track, wire } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import { updateRecord, getRecord } from 'lightning/uiRecordApi';

import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import BILLING_FREQUENCY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Frequency__c';
import PAYMENT_METHOD_FIELD from '@salesforce/schema/VRNA__Policy__c.Payment_Type__c';
import PAY_MODE_FIELD from '@salesforce/schema/VRNA__Policy__c.Pay_Mode__c';
import VRNA__AGENCY_CODE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency_Code__c';
import UW_CONTACT_FIELD from '@salesforce/schema/VRNA__Policy__c.UW_Contact__c';
import UW_CONTACT_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.UW_Contact__r.Name';
import DETAILED_OPERATION_DESCRIPTIONS_FIELD from '@salesforce/schema/VRNA__Policy__c.Detailed_Operation_Descriptions__c';

import getAgencyCodesForCarrier from '@salesforce/apex/RI_AgencyCodeLookupController.getAgencyCodesForCarrier';
import getUWContacts from '@salesforce/apex/RI_UWContactLookupController.getUWContacts';
import createUWContact from '@salesforce/apex/RI_UWContactLookupController.createUWContact';
import updateAccountNaics from '@salesforce/apex/RI_NaicsLookupController.updateAccountNaics';
import getChildPolicies from '@salesforce/apex/RI_QuickCreateController.getChildPolicies';
import createChildPolicies from '@salesforce/apex/RI_QuickCreateController.createChildPolicies';
import updateChildPolicyPremiums from '@salesforce/apex/RI_QuickCreateController.updateChildPolicyPremiums';

const BLUR_DELAY = 300;
const PACKAGE_TYPE_LABELS = new Set([
    'Personal Package',
    'Commercial Package',
    'Agriculture Package',
    'Business Owners',
]);
const MAX_STATE_DISPLAY = 10;

export default class Ri_QuickCreateSubmissionPolicyBilling extends LightningElement {
    @api account;
    @api policy;

    @track policyFormData = {};
    @track billingFormData = {};
    @track isLoading = false;

    @track policyTypeOptions = [];
    @track billingTypeOptions = [];
    @track billingFrequencyOptions = [];
    @track paymentMethodOptions = [];
    @track payModeOptions = [];
    @track allPayModeValues = [];
    @track payModeControllerValues = {};

    @track initialPremiumOptions = [];
    @track billingCompanyErrorMessage = '';

    // Agency Code lookup
    @track agencyCodeOptions = [];
    @track filteredAgencyCodeOptions = [];
    @track agencyCodeSearchKey = '';
    @track showAgencyCodeDropdown = false;

    // UW Contact lookup
    @track uwContactOptions = [];
    @track filteredUWContactOptions = [];
    @track uwContactSearchKey = '';
    @track showUWContactDropdown = false;
    @track selectedUWContact = null;

    // Create new UW Contact form
    @track showCreateUWContactForm = false;
    @track isCreatingUWContact = false;
    @track newUWContact = { firstName: '', lastName: '', email: '', phone: '' };

    // NAICS Code
    @track naicsData = null;

    // Child Policy section
    @track childPoliciesExpanded = true;
    @track existingChildPolicies = [];
    @track newChildPolicies = [];
    _childIdCounter = 0;
    _childrenLoaded = false;

    @track recordTypeId;
    @track department;
    @track riskState;

    _agencyCodeBlurTimeout;
    _uwContactBlurTimeout;

    get policyRecordId() {
        return this.policy?.Id;
    }

    @wire(getRecord, {
        recordId: '$policyRecordId',
        fields: [
            VRNA__AGENCY_CODE_FIELD,
            UW_CONTACT_FIELD,
            UW_CONTACT_NAME_FIELD,
        ],
    })
    wiredPolicy({ error, data }) {
        if (data) {
            const agencyCode = data.fields.VRNA__Agency_Code__c?.value || '';
            if (
                this.billingFormData &&
                this.billingFormData.agencyCode !== agencyCode
            ) {
                this.billingFormData.agencyCode = agencyCode;
            }

            const uwContactField = data.fields.UW_Contact__c;
            const uwContactId = uwContactField?.value || null;
            let uwContactName = uwContactField?.displayValue || '';

            if (!uwContactName && uwContactId) {
                const uwContactRelationship = data.fields.UW_Contact__r;
                if (uwContactRelationship?.value?.fields?.Name?.value) {
                    uwContactName =
                        uwContactRelationship.value.fields.Name.value;
                }
            }

            if (this.billingFormData) {
                this.billingFormData.uwContactId = uwContactId;
                this.billingFormData.uwContactName = uwContactName;
            }
        }
    }

    @wire(getObjectInfo, { objectApiName: POLICY_OBJECT })
    policyObjectInfo({ data }) {
        if (data) {
            this.recordTypeId = data.defaultRecordTypeId;
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: POLICY_TYPE_FIELD,
    })
    policyTypePicklist({ data }) {
        if (data) {
            this.policyTypeOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value,
            }));
            if (
                this.policy &&
                !this._childrenLoaded &&
                this._isPackagePolicyType(
                    this.policyFormData.policyCoverageType
                )
            ) {
                this.loadChildPolicies();
            }
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: BILLING_TYPE_FIELD,
    })
    billingTypePicklist({ data }) {
        if (data) {
            this.billingTypeOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value,
            }));
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: BILLING_FREQUENCY_FIELD,
    })
    billingFrequencyPicklist({ data }) {
        if (data) {
            this.billingFrequencyOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value,
            }));
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: PAYMENT_METHOD_FIELD,
    })
    paymentMethodPicklist({ data }) {
        if (data) {
            this.paymentMethodOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value,
            }));
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: PAY_MODE_FIELD,
    })
    payModePicklist({ data }) {
        if (data) {
            this.allPayModeValues = data.values;
            this.payModeControllerValues = data.controllerValues || {};
            this.filterPayModeOptions();
        }
    }

    connectedCallback() {
        if (this.policy) {
            this.initializeFormData();
        }
    }

    disconnectedCallback() {
        clearTimeout(this._agencyCodeBlurTimeout);
        clearTimeout(this._uwContactBlurTimeout);
    }

    initializeFormData() {
        this.department = this.policy.VRNA__Department__c;
        this.riskState =
            this.policy.VRNA__Policy_Issuing_State_picklist__c ||
            this.account?.ShippingStateCode;
        this.recordTypeId = this.policy.RecordTypeId;

        this.policyFormData = {
            policyCoverageType: this.policy.VRNA__Policy_Type__c || '',
            carrier: this.policy.VRNA__Issuing_Carrier__c || '',
            effectiveDate: this.policy.VRNA__Effective_Date__c || '',
            expirationDate: this.policy.VRNA__Expiration_Date__c || '',
            policyBoundDate: this.policy.Date_Bound__c || '',
            policyNumber: this.policy.VRNA__Policy_Number__c || '',
            // premium: this.policy.VRNA__Initial_Premium_Amount__c || ''
        };

        this.billingFormData = {
            billingType: this.policy.VRNA__Billing_Type__c || '',
            billingFrequency: this.policy.VRNA__Billing_Frequency__c || '',
            paymentMethod: this.policy.Payment_Type__c || '',
            payMode: this.policy.Pay_Mode__c || '',
            initialAmountCollected:
                this.policy.Initial_Amount_Collected__c || '',
            billedViaBroker: this.policy.Billed_Via_Broker__c || false,
            billingCompanyId: this.policy.VRNA__Billing_Company__c || '',
            initialPremiumAmount:
                this.policy.VRNA__Initial_Premium_Amount__c || '',
            agencyCode: this.policy.VRNA__Agency_Code__c || '',
            uwContactId: this.policy.UW_Contact__c || null,
            uwContactName: this.policy.UW_Contact__r?.Name || '',
            postBindInspectionRequired:
                this.policy.Post_Bind_Inspection_Required__c === 'Yes',
            detailedOperationsDescription:
                this.policy.Detailed_Operation_Descriptions__c || '',
        };

        this.agencyCodeSearchKey = this.billingFormData.agencyCode || '';

        if (this.billingFormData.uwContactId) {
            this.selectedUWContact = {
                id: this.billingFormData.uwContactId,
                name: this.billingFormData.uwContactName || '',
            };
        }

        if (this.billingFormData.billingCompanyId) {
            this.loadAgencyCodesForBillingCompany(
                this.billingFormData.billingCompanyId
            );
            this.loadUWContactsForBillingCompany(
                this.billingFormData.billingCompanyId
            );
        }

        if (
            !this._childrenLoaded &&
            this._isPackagePolicyType(this.policyFormData.policyCoverageType)
        ) {
            this.loadChildPolicies();
        }
    }

    // ── Billing Company Record Picker Config ────────────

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
                {
                    fieldPath: 'VRNA__MGA_Broker_Checkbox__c',
                    operator: 'eq',
                    value: true,
                },
            ],
            filterLogic: '1 AND (2 OR 3)',
        };
    }

    get billingCompanyDisplayInfo() {
        return { primaryField: 'Name' };
    }

    get billingCompanyMatchingInfo() {
        return { primaryField: { fieldPath: 'Name' } };
    }

    handleBillingCompanyChange(event) {
        const recordId = event.detail.recordId || '';
        this.billingFormData = {
            ...this.billingFormData,
            billingCompanyId: recordId,
        };
        this.billingCompanyErrorMessage = '';
        this.clearFieldError('billingCompany');
        this.onBillingCompanyChanged(recordId);
    }

    // ── Carrier Record Picker Config ────────────────────

    get carrierFilter() {
        return {
            criteria: [
                {
                    fieldPath: 'VRNA__Issuing_Carrier__c',
                    operator: 'eq',
                    value: true,
                },
            ],
        };
    }

    get carrierDisplayInfo() {
        return { primaryField: 'Name' };
    }

    get carrierMatchingInfo() {
        return { primaryField: { fieldPath: 'Name' } };
    }

    handleCarrierChange(event) {
        const recordId = event.detail.recordId;
        this.policyFormData = {
            ...this.policyFormData,
            carrier: recordId || '',
        };
        this.clearFieldError('carrier');
    }

    // ── Field Change Handlers ──────────────────────────

    handlePolicyFieldChange(event) {
        const { name, value } = event.target;
        this.policyFormData = { ...this.policyFormData, [name]: value };
        this.clearFieldError(name);

        // Real-time date validation - show errors immediately when invalid values are entered
        if (
            name === 'effectiveDate' ||
            name === 'expirationDate' ||
            name === 'policyBoundDate'
        ) {
            this.validateDateField(name, true);

            // When effective date changes, re-validate dependent fields
            if (name === 'effectiveDate') {
                if (this.policyFormData.expirationDate) {
                    this.validateDateField('expirationDate', true);
                }
                if (this.policyFormData.policyBoundDate) {
                    this.validateDateField('policyBoundDate', true);
                }
            }
        }
    }

    handleBillingFieldChange(event) {
        const { name, value } = event.target;
        this.billingFormData = { ...this.billingFormData, [name]: value };
        this.clearFieldError(name);

        if (name === 'billingType' && value !== 'Agency') {
            this.clearAgencyCodeSelection();
            this.clearUWContactSelection();
        }

        if (name === 'paymentMethod') {
            this.filterPayModeOptions();
            if (this.payModeOptions.length === 1) {
                this.billingFormData = {
                    ...this.billingFormData,
                    payMode: this.payModeOptions[0].value,
                };
            } else if (
                !this.payModeOptions.some(
                    (opt) => opt.value === this.billingFormData.payMode
                )
            ) {
                this.billingFormData = { ...this.billingFormData, payMode: '' };
            }
        }
    }

    filterPayModeOptions() {
        const selectedMethod = this.billingFormData.paymentMethod;
        if (!selectedMethod || !this.allPayModeValues.length) {
            this.payModeOptions = this.allPayModeValues.map((item) => ({
                label: item.label,
                value: item.value,
            }));
            return;
        }
        const controllerIndex = this.payModeControllerValues[selectedMethod];
        if (controllerIndex === undefined) {
            this.payModeOptions = this.allPayModeValues.map((item) => ({
                label: item.label,
                value: item.value,
            }));
            return;
        }
        this.payModeOptions = this.allPayModeValues
            .filter((item) => item.validFor.includes(controllerIndex))
            .map((item) => ({ label: item.label, value: item.value }));
    }

    onBillingCompanyChanged(billingCompanyId) {
        this.clearAgencyCodeSelection();
        this.clearUWContactSelection();

        if (billingCompanyId) {
            this.loadAgencyCodesForBillingCompany(billingCompanyId);
            this.loadUWContactsForBillingCompany(billingCompanyId);
        } else {
            this.agencyCodeOptions = [];
            this.filteredAgencyCodeOptions = [];
            this.uwContactOptions = [];
            this.filteredUWContactOptions = [];
        }
    }

    handleBilledViaBrokerChange(event) {
        this.billingFormData = {
            ...this.billingFormData,
            billedViaBroker: event.target.checked,
        };

        if (!this.isAgencyCodeRequired) {
            this.clearFieldError('agencyCodeSearch');
        }
        if (!this.isUWContactRequired) {
            this.clearFieldError('uwContactSearch');
        }
        this.billingCompanyErrorMessage = '';
    }

    handlePostBindInspectionChange(event) {
        this.billingFormData = {
            ...this.billingFormData,
            postBindInspectionRequired: event.target.checked,
        };
    }

    get postBindBannerClass() {
        return this.billingFormData?.postBindInspectionRequired
            ? 'inspection-banner visible'
            : 'inspection-banner';
    }

    // ── Agency Code Lookup ─────────────────────────────

    loadAgencyCodesForBillingCompany(billingCompanyId) {
        if (!billingCompanyId || !this.policy?.Id) return;

        getAgencyCodesForCarrier({ policyId: this.policy.Id, billingCompanyId })
            .then((data) => {
                this.agencyCodeOptions = (data || []).map((opt) => ({
                    ...opt,
                    formattedState: this.formatState(opt.state),
                }));
                this.filteredAgencyCodeOptions = [...this.agencyCodeOptions];

                if (
                    this.agencyCodeOptions.length === 1 &&
                    !this.agencyCodeSearchKey
                ) {
                    this.agencyCodeSearchKey = this.agencyCodeOptions[0].code;
                    this.billingFormData = {
                        ...this.billingFormData,
                        agencyCode: this.agencyCodeOptions[0].code,
                    };
                }
            })
            .catch(() => {
                this.agencyCodeOptions = [];
                this.filteredAgencyCodeOptions = [];
            });
    }

    handleAgencyCodeSearch(event) {
        this.agencyCodeSearchKey = event.target.value;
        this.billingFormData = {
            ...this.billingFormData,
            agencyCode: event.target.value,
        };
        this.filterAgencyCodeOptions();
        this.showAgencyCodeDropdown = this.filteredAgencyCodeOptions.length > 0;
    }

    filterAgencyCodeOptions() {
        if (!this.agencyCodeSearchKey) {
            this.filteredAgencyCodeOptions = [...this.agencyCodeOptions];
            return;
        }
        const key = this.agencyCodeSearchKey.toLowerCase();
        this.filteredAgencyCodeOptions = this.agencyCodeOptions.filter(
            (o) =>
                o.code?.toLowerCase().includes(key) ||
                o.label?.toLowerCase().includes(key) ||
                o.carrierName?.toLowerCase().includes(key)
        );
    }

    handleAgencyCodeFocus() {
        if (this.agencyCodeOptions.length > 0) {
            if (!this.agencyCodeSearchKey) {
                this.filteredAgencyCodeOptions = [...this.agencyCodeOptions];
            }
            this.showAgencyCodeDropdown =
                this.filteredAgencyCodeOptions.length > 0;
        }
    }

    handleAgencyCodeBlur() {
        this._agencyCodeBlurTimeout = setTimeout(() => {
            this.showAgencyCodeDropdown = false;
        }, BLUR_DELAY);
    }

    handleAgencyCodeSelect(event) {
        clearTimeout(this._agencyCodeBlurTimeout);
        const option = this.agencyCodeOptions.find(
            (o) => o.id === event.currentTarget.dataset.id
        );
        if (option) {
            this.agencyCodeSearchKey = option.code;
            this.billingFormData = {
                ...this.billingFormData,
                agencyCode: option.code,
            };
            this.showAgencyCodeDropdown = false;
        }
    }

    clearAgencyCodeSelection() {
        this.agencyCodeSearchKey = '';
        this.showAgencyCodeDropdown = false;
        this.billingFormData = { ...this.billingFormData, agencyCode: '' };
    }

    // ── UW Contact Lookup ──────────────────────────────

    loadUWContactsForBillingCompany(billingCompanyId) {
        if (!billingCompanyId) return;

        getUWContacts({ billingCompanyId })
            .then((data) => {
                this.uwContactOptions = data || [];
                this.filteredUWContactOptions = [...this.uwContactOptions];

                if (
                    this.billingFormData.uwContactId &&
                    !this.selectedUWContact?.name
                ) {
                    const match = this.uwContactOptions.find(
                        (o) => o.id === this.billingFormData.uwContactId
                    );
                    if (match) {
                        this.selectedUWContact = match;
                    }
                }
            })
            .catch(() => {
                this.uwContactOptions = [];
                this.filteredUWContactOptions = [];
            });
    }

    handleUWContactSearch(event) {
        this.uwContactSearchKey = event.target.value;
        if (!this.billingFormData.billingCompanyId) {
            this.showUWContactDropdown = false;
            return;
        }
        this.filterUWContactOptions();
        this.showUWContactDropdown = true;
    }

    filterUWContactOptions() {
        if (!this.uwContactSearchKey) {
            this.filteredUWContactOptions = [...this.uwContactOptions];
            return;
        }
        const key = this.uwContactSearchKey.toLowerCase();
        this.filteredUWContactOptions = this.uwContactOptions.filter(
            (o) =>
                o.name?.toLowerCase().includes(key) ||
                o.email?.toLowerCase().includes(key)
        );
    }

    handleUWContactFocus() {
        if (!this.billingFormData.billingCompanyId) {
            return;
        }
        if (!this.uwContactSearchKey) {
            this.filteredUWContactOptions = [...this.uwContactOptions];
        }
        this.showUWContactDropdown = true;
    }

    handleUWContactBlur() {
        this._uwContactBlurTimeout = setTimeout(() => {
            this.showUWContactDropdown = false;
        }, BLUR_DELAY);
    }

    handleUWContactSelect(event) {
        clearTimeout(this._uwContactBlurTimeout);
        const contact = this.uwContactOptions.find(
            (o) => o.id === event.currentTarget.dataset.id
        );
        if (contact) {
            this.selectedUWContact = contact;
            this.billingFormData = {
                ...this.billingFormData,
                uwContactId: contact.id,
                uwContactName: contact.name,
            };
            this.uwContactSearchKey = '';
            this.showUWContactDropdown = false;
        }
    }

    clearUWContactSelection() {
        this.selectedUWContact = null;
        this.uwContactSearchKey = '';
        this.showUWContactDropdown = false;
        this.showCreateUWContactForm = false;
        this.billingFormData = {
            ...this.billingFormData,
            uwContactId: null,
            uwContactName: '',
        };
    }

    // ── Create New UW Contact ─────────────────────────

    handleToggleCreateUWContactForm() {
        clearTimeout(this._uwContactBlurTimeout);
        this.showUWContactDropdown = false;
        this.showCreateUWContactForm = true;
        this.newUWContact = {
            firstName: '',
            lastName: '',
            email: '',
            phone: '',
        };
    }

    handleNewUWContactFieldChange(event) {
        const field = event.target.dataset.field;
        this.newUWContact = {
            ...this.newUWContact,
            [field]: event.target.value,
        };
    }

    handleCancelCreateUWContact() {
        this.showCreateUWContactForm = false;
        this.newUWContact = {
            firstName: '',
            lastName: '',
            email: '',
            phone: '',
        };
    }

    get isCreateUWContactSaveDisabled() {
        return (
            !this.newUWContact.firstName ||
            !this.newUWContact.lastName ||
            !this.newUWContact.email ||
            this.isCreatingUWContact
        );
    }

    async handleSaveNewUWContact() {
        this.isCreatingUWContact = true;
        try {
            const contactId = await createUWContact({
                policyId: this.policy.Id,
                billingCompanyId: this.billingFormData.billingCompanyId || null,
                firstName: this.newUWContact.firstName,
                lastName: this.newUWContact.lastName,
                email: this.newUWContact.email,
                phone: this.newUWContact.phone || null,
            });

            const contactName = `${this.newUWContact.firstName} ${this.newUWContact.lastName}`;
            this.selectedUWContact = { id: contactId, name: contactName };
            this.billingFormData = {
                ...this.billingFormData,
                uwContactId: contactId,
                uwContactName: contactName,
            };
            this.showCreateUWContactForm = false;
            this.newUWContact = {
                firstName: '',
                lastName: '',
                email: '',
                phone: '',
            };

            // Refresh the contacts list
            if (this.billingFormData.billingCompanyId) {
                this.loadUWContactsForBillingCompany(
                    this.billingFormData.billingCompanyId
                );
            }
        } catch (error) {
            this.dispatchEvent(
                new CustomEvent('showerror', {
                    detail: {
                        title: 'Error',
                        message:
                            'Failed to create contact: ' +
                            this.extractErrorMessage(error),
                    },
                })
            );
        } finally {
            this.isCreatingUWContact = false;
        }
    }

    // ── Utility ────────────────────────────────────────

    formatState(state) {
        if (!state) return 'All States';
        const states = state.split(';');
        if (states.length > MAX_STATE_DISPLAY) {
            return `${states.slice(0, MAX_STATE_DISPLAY).join(', ')}... (+${states.length - MAX_STATE_DISPLAY} more)`;
        }
        return states.join(', ');
    }

    // ── Computed Properties ────────────────────────────

    get showAgencyCodeFields() {
        return this.billingFormData.billingType === 'Agency';
    }

    get isAgencyCodeRequired() {
        return !this.billingFormData.billedViaBroker;
    }

    get isUWContactRequired() {
        return (
            this.department === 'Commercial' &&
            this.billingFormData.billedViaBroker === true
        );
    }

    get isCommercialOrTrucking() {
        return (
            this.department === 'Commercial' || this.department === 'Trucking'
        );
    }

    get showNaicsField() {
        if (!this.isCommercialOrTrucking) return false;
        const naicsRef = this.account?.Business_NAICS_Code__r;
        return !naicsRef || !naicsRef.NAICS_Code__c;
    }

    handleNaicsSelected(event) {
        const { naicsCode, description, sicCode, nationalIndustryTitle } =
            event.detail;
        this.naicsData = {
            naicsCode: naicsCode || '',
            naicsDescription: description || '',
            sicCode: sicCode || '',
            nationalIndustryTitle: nationalIndustryTitle || '',
        };
    }

    handleNaicsCleared() {
        this.naicsData = null;
    }

    get agencyCodeInputClass() {
        return this.agencyCodeSearchKey
            ? 'lookup-input lookup-input-filled'
            : 'lookup-input';
    }

    get showUWContactSearchInput() {
        return !this.selectedUWContact;
    }

    get policyCoverageTypeClass() {
        return this.policyFormData.policyCoverageType ? 'prefilled' : '';
    }

    get expirationDateClass() {
        return this.policyFormData.expirationDate ? 'prefilled' : '';
    }

    get carrierClass() {
        return this.policyFormData.carrier ? 'prefilled' : '';
    }

    get effectiveDateClass() {
        return this.policyFormData.effectiveDate ? 'prefilled' : '';
    }

    get policyBoundDateClass() {
        return this.policyFormData.policyBoundDate ? 'prefilled' : '';
    }

    get policyNumberClass() {
        return this.policyFormData.policyNumber ? 'prefilled' : '';
    }

    // ── Inline Error Helpers ──────────────────────────────

    showErrorMessage(fieldName, message) {
        const field = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (field) {
            field.setCustomValidity(message);
            field.reportValidity();
        }
    }

    clearFieldError(fieldName) {
        const field = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (field) {
            field.setCustomValidity('');
            field.reportValidity();
        }

        if (fieldName === 'billingCompany') {
            this.billingCompanyErrorMessage = '';
        }
    }

    validateDateField(fieldName, showError) {
        const { effectiveDate, expirationDate, policyBoundDate } =
            this.policyFormData;

        if (fieldName === 'effectiveDate' && effectiveDate && expirationDate) {
            if (new Date(effectiveDate) >= new Date(expirationDate)) {
                if (showError) {
                    this.showErrorMessage(
                        'effectiveDate',
                        'Effective Date must be before Expiration Date'
                    );
                }
                return false;
            }
            this.clearFieldError('effectiveDate');
        }

        if (fieldName === 'expirationDate' && effectiveDate && expirationDate) {
            if (new Date(effectiveDate) >= new Date(expirationDate)) {
                if (showError) {
                    this.showErrorMessage(
                        'expirationDate',
                        'Expiration Date must be after Effective Date'
                    );
                }
                return false;
            }
            this.clearFieldError('expirationDate');
        }

        if (
            fieldName === 'policyBoundDate' &&
            policyBoundDate &&
            effectiveDate
        ) {
            if (new Date(policyBoundDate) > new Date(effectiveDate)) {
                if (showError) {
                    this.showErrorMessage(
                        'policyBoundDate',
                        'Policy Bound Date cannot be after Effective Date'
                    );
                }
                return false;
            }
            this.clearFieldError('policyBoundDate');
        }

        return true;
    }

    resetFieldErrors() {
        const allFields = this.template.querySelectorAll('[data-id]');
        allFields.forEach((field) => {
            if (field.setCustomValidity) {
                field.setCustomValidity('');
                field.reportValidity();
            }
        });
        this.billingCompanyErrorMessage = '';
    }

    scrollToFirstError() {
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            const firstErrorField = this.template.querySelector(
                '[data-id].slds-has-error, [data-id][aria-invalid="true"]'
            );
            if (firstErrorField) {
                firstErrorField.scrollIntoView({
                    behavior: 'smooth',
                    block: 'center',
                });
                firstErrorField.focus();
            }
        }, 100);
    }

    // ── Validation ─────────────────────────────────────

    validatePolicyFields(missingFields) {
        let isValid = true;

        if (!this.policyFormData.policyCoverageType) {
            isValid = false;
            missingFields.push('Policy/Coverage Type');
            this.showErrorMessage(
                'policyCoverageType',
                'Policy/Coverage Type is required'
            );
        }

        if (!this.policyFormData.carrier) {
            isValid = false;
            missingFields.push('Issuing Carrier');
            this.showErrorMessage('carrier', 'Issuing Carrier is required');
        }

        if (!this.policyFormData.effectiveDate) {
            isValid = false;
            missingFields.push('Effective Date');
            this.showErrorMessage(
                'effectiveDate',
                'Effective Date is required'
            );
        }

        if (!this.policyFormData.expirationDate) {
            isValid = false;
            missingFields.push('Expiration Date');
            this.showErrorMessage(
                'expirationDate',
                'Expiration Date is required'
            );
        }

        if (!this.policyFormData.policyBoundDate) {
            isValid = false;
            missingFields.push('Policy Bound Date');
            this.showErrorMessage(
                'policyBoundDate',
                'Policy Bound Date is required'
            );
        }

        if (!this.policyFormData.policyNumber) {
            isValid = false;
            missingFields.push('Policy Number');
            this.showErrorMessage('policyNumber', 'Policy Number is required');
        }

        // Cross-field date validations
        if (
            this.policyFormData.effectiveDate &&
            this.policyFormData.expirationDate
        ) {
            if (
                new Date(this.policyFormData.effectiveDate) >=
                new Date(this.policyFormData.expirationDate)
            ) {
                isValid = false;
                this.showErrorMessage(
                    'effectiveDate',
                    'Effective Date must be before Expiration Date'
                );
                this.showErrorMessage(
                    'expirationDate',
                    'Expiration Date must be after Effective Date'
                );
            }
        }

        if (
            this.policyFormData.policyBoundDate &&
            this.policyFormData.effectiveDate
        ) {
            if (
                new Date(this.policyFormData.policyBoundDate) >
                new Date(this.policyFormData.effectiveDate)
            ) {
                isValid = false;
                this.showErrorMessage(
                    'policyBoundDate',
                    'Policy Bound Date cannot be after Effective Date'
                );
            }
        }

        return isValid;
    }

    validateBillingFields(missingFields) {
        let isValid = true;

        if (!this.billingFormData.billingType) {
            isValid = false;
            missingFields.push('Billing Type');
            this.showErrorMessage('billingType', 'Billing Type is required');
        }

        if (!this.billingFormData.billingFrequency) {
            isValid = false;
            missingFields.push('Billing Frequency');
            this.showErrorMessage(
                'billingFrequency',
                'Billing Frequency is required'
            );
        }

        if (!this.billingFormData.paymentMethod) {
            isValid = false;
            missingFields.push('Payment Method');
            this.showErrorMessage(
                'paymentMethod',
                'Payment Method is required'
            );
        }

        if (!this.billingFormData.payMode) {
            isValid = false;
            missingFields.push('Pay Mode');
            this.showErrorMessage('payMode', 'Pay Mode is required');
        }

        if (
            this.billingFormData.initialPremiumAmount === '' ||
            this.billingFormData.initialPremiumAmount === undefined
        ) {
            isValid = false;
            missingFields.push('Initial Premium Amount');
            this.showErrorMessage(
                'initialPremiumAmount',
                'Initial Premium Amount is required'
            );
        }

        if (
            this.billingFormData.initialAmountCollected === '' ||
            this.billingFormData.initialAmountCollected === undefined
        ) {
            isValid = false;
            missingFields.push('Initial Amount Collected');
            this.showErrorMessage(
                'initialAmountCollected',
                'Initial Amount Collected is required'
            );
        }

        if (!this.billingFormData.billingCompanyId) {
            isValid = false;
            missingFields.push('Billing Company');
            this.billingCompanyErrorMessage = 'Billing Company is required';
        }

        if (this.isAgencyCodeRequired && !this.billingFormData.agencyCode) {
            isValid = false;
            missingFields.push('Agency Code');
            this.showErrorMessage(
                'agencyCodeSearch',
                'Agency Code is required for Agency billing'
            );
        }

        if (this.isUWContactRequired && !this.billingFormData.uwContactId) {
            isValid = false;
            missingFields.push('Underwriting Contact');
            this.showErrorMessage(
                'uwContactSearch',
                'Underwriting Contact is required for Commercial policies when "Billed via Broker" is checked'
            );
        }

        if (
            this.isCommercialOrTrucking &&
            !this.billingFormData.detailedOperationsDescription
        ) {
            isValid = false;
            missingFields.push('Description of Operations');
            this.showErrorMessage(
                'detailedOperationsDescription',
                'Description of Operations is required'
            );
        }

        // Validate min length for detailed operations description
        if (this.isCommercialOrTrucking) {
            const descValue =
                this.billingFormData.detailedOperationsDescription || '';
            if (descValue.length > 0 && descValue.length <= 30) {
                isValid = false;
                this.showErrorMessage(
                    'detailedOperationsDescription',
                    'Description of Operations must be more than 30 characters for Commercial or Trucking policies.'
                );
            }
        }

        if (this.showNaicsField && !this.naicsData?.naicsCode) {
            isValid = false;
            missingFields.push('NAICS Code');
        }

        // Premium amount cross-validation
        if (isValid) {
            const premiumValid = this.validatePremiumAmounts();
            if (!premiumValid) {
                isValid = false;
            }
        }

        // Child policy validation for package types
        if (this.isPackagePolicy) {
            for (const child of this.newChildPolicies) {
                if (!child.policyCoverageType) {
                    isValid = false;
                    missingFields.push('Child Policy Type');
                    break;
                }
            }
        }

        return isValid;
    }

    validatePremiumAmounts() {
        const initialPremium =
            parseFloat(this.billingFormData.initialPremiumAmount) || 0;
        const initialCollected =
            parseFloat(this.billingFormData.initialAmountCollected) || 0;
        const billingFreq = this.billingFormData.billingFrequency;

        if (this.billingFormData.initialPremiumAmount && initialPremium === 0) {
            this.showErrorMessage(
                'initialPremiumAmount',
                'Initial Premium Amount cannot be 0. Please enter a value greater than 0.'
            );
            return false;
        }

        if (
            this.billingFormData.initialAmountCollected &&
            initialCollected === 0
        ) {
            this.showErrorMessage(
                'initialAmountCollected',
                'Initial Amount Collected cannot be 0. Please enter a value greater than 0.'
            );
            return false;
        }

        if (billingFreq && billingFreq !== 'Full Payment') {
            if (initialPremium === initialCollected && initialPremium !== 0) {
                const errorMessage =
                    'When the Initial Amount Collected equals the Initial Premium Amount, the Billing Frequency should be set to Full Payment.';
                this.showErrorMessage('initialPremiumAmount', errorMessage);
                this.showErrorMessage('initialAmountCollected', errorMessage);
                return false;
            }
        }

        return true;
    }

    validateFields() {
        this.resetFieldErrors();
        const missingFields = [];

        const policyValid = this.validatePolicyFields(missingFields);
        const billingValid = this.validateBillingFields(missingFields);

        if (!policyValid || !billingValid) {
            if (missingFields.length > 0) {
                this.dispatchEvent(
                    new CustomEvent('showerror', {
                        detail: {
                            title: 'Validation Error',
                            message: `Please fill in the following required fields: ${missingFields.join(', ')}`,
                        },
                    })
                );
            } else {
                this.dispatchEvent(
                    new CustomEvent('showerror', {
                        detail: {
                            title: 'Validation Error',
                            message:
                                'Please correct the errors in the form before continuing.',
                        },
                    })
                );
            }
            this.scrollToFirstError();
            return false;
        }

        return true;
    }

    // ── Child Policy Section ──────────────────────────────

    _isPackagePolicyType(typeValue) {
        if (!typeValue || this.policyTypeOptions.length === 0) return false;
        const opt = this.policyTypeOptions.find((o) => o.value === typeValue);
        return opt ? PACKAGE_TYPE_LABELS.has(opt.label) : false;
    }

    get isPackagePolicy() {
        return this._isPackagePolicyType(
            this.policyFormData.policyCoverageType
        );
    }

    get allChildPolicies() {
        return [
            ...this.existingChildPolicies.map((c, i) => ({
                ...c,
                key: c.id,
                index: i,
                isExisting: true,
                policyCoverageTypeLabel: this._getPolicyTypeLabel(
                    c.policyCoverageType
                ),
            })),
            ...this.newChildPolicies.map((c, i) => ({
                ...c,
                key: c.tempId,
                index: this.existingChildPolicies.length + i,
                isExisting: false,
                typeOptions: this.getChildPolicyTypeOptionsFor(
                    c.policyCoverageType
                ),
            })),
        ];
    }

    get hasChildPolicies() {
        return this.allChildPolicies.length > 0;
    }

    getChildPolicyTypeOptionsFor(currentValue) {
        const usedTypes = new Set([
            ...this.existingChildPolicies.map((c) => c.policyCoverageType),
            ...this.newChildPolicies
                .map((c) => c.policyCoverageType)
                .filter(Boolean),
        ]);
        return this.policyTypeOptions.filter(
            (opt) =>
                opt.value !== '' &&
                !PACKAGE_TYPE_LABELS.has(opt.label) &&
                (!usedTypes.has(opt.value) || opt.value === currentValue)
        );
    }

    get childPolicyTypeOptions() {
        return this.getChildPolicyTypeOptionsFor('');
    }

    get isInitialPremiumReadOnly() {
        return false;
    }

    get initialPremiumLabel() {
        return 'Initial Premium Amount';
    }

    get initialPremiumFieldClass() {
        return this.billingFormData.initialPremiumAmount ? 'prefilled' : '';
    }

    get childPoliciesChevronClass() {
        return this.childPoliciesExpanded
            ? 'section-chevron'
            : 'section-chevron section-chevron-collapsed';
    }

    _getPolicyTypeLabel(value) {
        const opt = this.policyTypeOptions.find((o) => o.value === value);
        return opt ? opt.label : value;
    }

    async loadChildPolicies() {
        if (!this.policy?.Id || this._childrenLoaded) return;
        this._childrenLoaded = true;
        try {
            const children = await getChildPolicies({
                parentPolicyId: this.policy.Id,
            });
            this.existingChildPolicies = (children || []).map((c) => ({
                id: c.id,
                policyCoverageType: c.policyCoverageType,
                premiumAmount: c.premiumAmount || 0,
            }));
        } catch (error) {
            console.error('Failed to load child policies:', error);
        }
    }

    toggleChildPoliciesSection() {
        this.childPoliciesExpanded = !this.childPoliciesExpanded;
    }

    handleAddChildPolicy() {
        this._childIdCounter++;
        this.newChildPolicies = [
            ...this.newChildPolicies,
            {
                tempId: 'new_' + this._childIdCounter,
                policyCoverageType: '',
                premiumAmount: 0,
            },
        ];
    }

    handleChildPolicyTypeChange(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        const newIndex = index - this.existingChildPolicies.length;
        const value = event.detail.value;
        this.newChildPolicies = this.newChildPolicies.map((c, i) =>
            i === newIndex ? { ...c, policyCoverageType: value } : c
        );
    }

    handleChildPremiumChange(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        const value = event.target.value;

        if (index < this.existingChildPolicies.length) {
            this.existingChildPolicies = this.existingChildPolicies.map(
                (c, i) => (i === index ? { ...c, premiumAmount: value } : c)
            );
        } else {
            const newIndex = index - this.existingChildPolicies.length;
            this.newChildPolicies = this.newChildPolicies.map((c, i) =>
                i === newIndex ? { ...c, premiumAmount: value } : c
            );
        }
    }

    handleRemoveChildPolicy(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        const newIndex = index - this.existingChildPolicies.length;
        this.newChildPolicies = this.newChildPolicies.filter(
            (_, i) => i !== newIndex
        );
    }

    async saveChildPolicyChanges() {
        if (!this.isPackagePolicy) return;

        const premiumUpdates = this.existingChildPolicies.map((c) => ({
            id: c.id,
            premiumAmount: parseFloat(c.premiumAmount) || 0,
        }));
        if (premiumUpdates.length > 0) {
            await updateChildPolicyPremiums({
                childPremiumsJson: JSON.stringify(premiumUpdates),
            });
        }

        const newChildren = this.newChildPolicies
            .filter((c) => c.policyCoverageType)
            .map((c) => ({
                policyCoverageType: c.policyCoverageType,
                targetPremium: null,
                premiumAmount: parseFloat(c.premiumAmount) || 0,
            }));
        if (newChildren.length > 0) {
            await createChildPolicies({
                parentPolicyId: this.policy.Id,
                childrenJson: JSON.stringify(newChildren),
            });
        }
    }

    // ── Save & Navigation ──────────────────────────────

    async handleSaveAndContinue() {
        if (!this.policy || !this.policy.Id) {
            this.dispatchEvent(
                new CustomEvent('showerror', {
                    detail: {
                        title: 'Error',
                        message: 'Policy information is not available',
                    },
                })
            );
            return false;
        }

        if (!this.validateFields()) {
            return false;
        }

        this.isLoading = true;

        try {
            const fields = {
                Id: this.policy.Id,
                VRNA__Policy_Type__c: this.policyFormData.policyCoverageType,
                VRNA__Issuing_Carrier__c: this.policyFormData.carrier,
                VRNA__Effective_Date__c: this.policyFormData.effectiveDate,
                VRNA__Expiration_Date__c: this.policyFormData.expirationDate,
                Date_Bound__c: this.policyFormData.policyBoundDate,
                VRNA__Policy_Number__c: this.policyFormData.policyNumber,
                VRNA__Initial_Premium_Amount__c:
                    this.billingFormData.initialPremiumAmount,
                VRNA__Billing_Type__c: this.billingFormData.billingType,
                VRNA__Billing_Frequency__c:
                    this.billingFormData.billingFrequency,
                Payment_Type__c: this.billingFormData.paymentMethod,
                Pay_Mode__c: this.billingFormData.payMode,
                Initial_Amount_Collected__c:
                    this.billingFormData.initialAmountCollected,
                VRNA__Policy_Issuing_State_picklist__c: this.riskState || null,
                Billed_Via_Broker__c: this.billingFormData.billedViaBroker,
                Post_Bind_Inspection_Required__c: this.billingFormData
                    .postBindInspectionRequired
                    ? 'Yes'
                    : 'No',
                VRNA__Agency_Code__c: this.billingFormData.agencyCode || null,
                UW_Contact__c:
                    this.selectedUWContact?.id ||
                    this.billingFormData.uwContactId ||
                    null,
                VRNA__Billing_Company__c:
                    this.billingFormData.billingCompanyId || null,
                [DETAILED_OPERATION_DESCRIPTIONS_FIELD.fieldApiName]:
                    this.billingFormData.detailedOperationsDescription || null,
            };

            await updateRecord({ fields });

            try {
                await this.saveChildPolicyChanges();
            } catch (childError) {
                console.error('Child policy save failed:', childError);
                this.dispatchEvent(
                    new CustomEvent('showerror', {
                        detail: {
                            title: 'Error',
                            message:
                                'Failed to save child policies: ' +
                                this.extractErrorMessage(childError),
                        },
                    })
                );
                return false;
            }

            let updatedAccount = this.account;

            if (this.showNaicsField && this.naicsData?.naicsCode) {
                try {
                    await updateAccountNaics({
                        request: {
                            recordId: this.account.Id,
                            naicsCode: this.naicsData.naicsCode,
                            naicsDescription:
                                this.naicsData.naicsDescription || null,
                            sicCode: this.naicsData.sicCode || null,
                            nationalIndustryTitle:
                                this.naicsData.nationalIndustryTitle || null,
                        },
                    });
                    updatedAccount = {
                        ...this.account,
                        Business_NAICS_Code__r: {
                            NAICS_Code__c: this.naicsData.naicsCode,
                            NAICS_Description__c:
                                this.naicsData.naicsDescription || '',
                            Industry_Title__c:
                                this.naicsData.nationalIndustryTitle || '',
                        },
                    };
                } catch (naicsError) {
                    // Log but don't block save — NAICS update is supplementary
                    console.error('NAICS update failed:', naicsError);
                }
            }

            this.policy = { ...this.policy, ...fields };

            this.dispatchEvent(
                new CustomEvent('policybillingcomplete', {
                    detail: { account: updatedAccount, policy: this.policy },
                })
            );
            return true;
        } catch (error) {
            this.dispatchEvent(
                new CustomEvent('showerror', {
                    detail: {
                        title: 'Error',
                        message:
                            'Failed to save: ' +
                            this.extractErrorMessage(error),
                    },
                })
            );
            return false;
        } finally {
            this.isLoading = false;
        }
    }

    async handleSaveAndExit() {
        if (this.isLoading) return;

        if (!this.policy || !this.policy.Id) {
            this.dispatchEvent(new CustomEvent('saveandexit'));
            return;
        }

        this.isLoading = true;

        try {
            const fields = {
                Id: this.policy.Id,
                VRNA__Policy_Type__c:
                    this.policyFormData.policyCoverageType || null,
                VRNA__Issuing_Carrier__c: this.policyFormData.carrier || null,
                VRNA__Effective_Date__c:
                    this.policyFormData.effectiveDate || null,
                VRNA__Expiration_Date__c:
                    this.policyFormData.expirationDate || null,
                Date_Bound__c: this.policyFormData.policyBoundDate || null,
                VRNA__Policy_Number__c:
                    this.policyFormData.policyNumber || null,
                VRNA__Initial_Premium_Amount__c:
                    this.billingFormData.initialPremiumAmount || null,
                VRNA__Billing_Type__c: this.billingFormData.billingType || null,
                VRNA__Billing_Frequency__c:
                    this.billingFormData.billingFrequency || null,
                Payment_Type__c: this.billingFormData.paymentMethod || null,
                Pay_Mode__c: this.billingFormData.payMode || null,
                Initial_Amount_Collected__c:
                    this.billingFormData.initialAmountCollected || null,
                VRNA__Policy_Issuing_State_picklist__c: this.riskState || null,
                Billed_Via_Broker__c: this.billingFormData.billedViaBroker,
                Post_Bind_Inspection_Required__c: this.billingFormData
                    .postBindInspectionRequired
                    ? 'Yes'
                    : 'No',
                VRNA__Agency_Code__c: this.billingFormData.agencyCode || null,
                UW_Contact__c:
                    this.selectedUWContact?.id ||
                    this.billingFormData.uwContactId ||
                    null,
                VRNA__Billing_Company__c:
                    this.billingFormData.billingCompanyId || null,
                [DETAILED_OPERATION_DESCRIPTIONS_FIELD.fieldApiName]:
                    this.billingFormData.detailedOperationsDescription || null,
            };

            await updateRecord({ fields });

            try {
                await this.saveChildPolicyChanges();
            } catch (childError) {
                console.error('Child policy save failed on exit:', childError);
            }

            this.dispatchEvent(new CustomEvent('saveandexit'));
        } catch (error) {
            this.dispatchEvent(
                new CustomEvent('showerror', {
                    detail: {
                        title: 'Error',
                        message:
                            'Failed to save: ' +
                            this.extractErrorMessage(error),
                    },
                })
            );
        } finally {
            this.isLoading = false;
        }
    }

    handleBackClick() {
        this.dispatchEvent(new CustomEvent('backclick'));
    }

    extractErrorMessage(error) {
        if (!error) return 'An unknown error occurred';
        if (typeof error === 'string') return error;
        if (error.body?.pageErrors?.length > 0) {
            return error.body.pageErrors.map((e) => e.message).join(' ');
        }
        if (error.body?.output?.errors?.length > 0) {
            return error.body.output.errors.map((e) => e.message).join(' ');
        }
        if (error.body?.output?.fieldErrors) {
            const fieldErrorMessages = [];
            Object.values(error.body.output.fieldErrors).forEach(
                (fieldErrors) => {
                    fieldErrors.forEach((err) =>
                        fieldErrorMessages.push(err.message)
                    );
                }
            );
            if (fieldErrorMessages.length > 0) {
                return fieldErrorMessages.join(' ');
            }
        }
        if (error.body?.message) return error.body.message;
        if (error.message) return error.message;
        return 'An unknown error occurred';
    }
}
