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

import getAgencyCodesForCarrier from '@salesforce/apex/RI_AgencyCodeLookupController.getAgencyCodesForCarrier';
import getUWContacts from '@salesforce/apex/RI_UWContactLookupController.getUWContacts';
import createUWContact from '@salesforce/apex/RI_UWContactLookupController.createUWContact';

const BLUR_DELAY = 300;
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
        fields: [VRNA__AGENCY_CODE_FIELD, UW_CONTACT_FIELD, UW_CONTACT_NAME_FIELD]
    })
    wiredPolicy({ error, data }) {
        if (data) {
            const agencyCode = data.fields.VRNA__Agency_Code__c?.value || '';
            if (this.billingFormData && this.billingFormData.agencyCode !== agencyCode) {
                this.billingFormData.agencyCode = agencyCode;
            }

            const uwContactField = data.fields.UW_Contact__c;
            const uwContactId = uwContactField?.value || null;
            let uwContactName = uwContactField?.displayValue || '';

            if (!uwContactName && uwContactId) {
                const uwContactRelationship = data.fields.UW_Contact__r;
                if (uwContactRelationship?.value?.fields?.Name?.value) {
                    uwContactName = uwContactRelationship.value.fields.Name.value;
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

    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: POLICY_TYPE_FIELD })
    policyTypePicklist({ data }) {
        if (data) {
            this.policyTypeOptions = data.values.map(item => ({ label: item.label, value: item.value }));
        }
    }

    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: BILLING_TYPE_FIELD })
    billingTypePicklist({ data }) {
        if (data) {
            this.billingTypeOptions = data.values.map(item => ({ label: item.label, value: item.value }));
        }
    }

    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: BILLING_FREQUENCY_FIELD })
    billingFrequencyPicklist({ data }) {
        if (data) {
            this.billingFrequencyOptions = data.values.map(item => ({ label: item.label, value: item.value }));
        }
    }

    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: PAYMENT_METHOD_FIELD })
    paymentMethodPicklist({ data }) {
        if (data) {
            this.paymentMethodOptions = data.values.map(item => ({ label: item.label, value: item.value }));
        }
    }

    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: PAY_MODE_FIELD })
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
        this.riskState = this.policy.VRNA__Policy_Issuing_State_picklist__c || this.account?.ShippingStateCode;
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
            initialAmountCollected: this.policy.Initial_Amount_Collected__c || '',
            billedViaBroker: this.policy.Billed_Via_Broker__c || false,
            billingCompanyId: this.policy.VRNA__Billing_Company__c || '',
            initialPremiumAmount: this.policy.VRNA__Initial_Premium_Amount__c || '',
            agencyCode: this.policy.VRNA__Agency_Code__c || '',
            uwContactId: this.policy.UW_Contact__c || null,
            uwContactName: this.policy.UW_Contact__r?.Name || '',
            postBindInspectionRequired: this.policy.Post_Bind_Inspection_Required__c === 'Yes'
        };

        this.agencyCodeSearchKey = this.billingFormData.agencyCode || '';

        if (this.billingFormData.uwContactId) {
            this.selectedUWContact = {
                id: this.billingFormData.uwContactId,
                name: this.billingFormData.uwContactName || ''
            };
        }

        if (this.billingFormData.billingCompanyId) {
            this.loadAgencyCodesForBillingCompany(this.billingFormData.billingCompanyId);
            this.loadUWContactsForBillingCompany(this.billingFormData.billingCompanyId);
        }
    }

    // ── Billing Company Record Picker Config ────────────

    get billingCompanyFilter() {
        return {
            criteria: [
                { fieldPath: 'RecordType.DeveloperName', operator: 'eq', value: 'Carrier_Broker_Billing_Company' },
                { fieldPath: 'VRNA__Billing_Company__c', operator: 'eq', value: true },
                { fieldPath: 'VRNA__MGA_Broker_Checkbox__c', operator: 'eq', value: true }
            ],
            filterLogic: '1 AND (2 OR 3)'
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
        this.billingFormData = { ...this.billingFormData, billingCompanyId: recordId };
        this.onBillingCompanyChanged(recordId);
    }

    // ── Carrier Record Picker Config ────────────────────

    get carrierFilter() {
        return {
            criteria: [
                { fieldPath: 'VRNA__Issuing_Carrier__c', operator: 'eq', value: true }
            ]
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
        this.policyFormData = { ...this.policyFormData, carrier: recordId || '' };
    }

    // ── Field Change Handlers ──────────────────────────

    handlePolicyFieldChange(event) {
        const { name, value } = event.target;
        this.policyFormData = { ...this.policyFormData, [name]: value };
    }

    handleBillingFieldChange(event) {
        const { name, value } = event.target;
        this.billingFormData = { ...this.billingFormData, [name]: value };

        if (name === 'billingType' && value !== 'Agency') {
            this.clearAgencyCodeSelection();
            this.clearUWContactSelection();
        }

        if (name === 'paymentMethod') {
            this.filterPayModeOptions();
            if (this.payModeOptions.length === 1) {
                this.billingFormData = { ...this.billingFormData, payMode: this.payModeOptions[0].value };
            } else if (!this.payModeOptions.some(opt => opt.value === this.billingFormData.payMode)) {
                this.billingFormData = { ...this.billingFormData, payMode: '' };
            }
        }
    }

    filterPayModeOptions() {
        const selectedMethod = this.billingFormData.paymentMethod;
        if (!selectedMethod || !this.allPayModeValues.length) {
            this.payModeOptions = this.allPayModeValues.map(item => ({ label: item.label, value: item.value }));
            return;
        }
        const controllerIndex = this.payModeControllerValues[selectedMethod];
        if (controllerIndex === undefined) {
            this.payModeOptions = this.allPayModeValues.map(item => ({ label: item.label, value: item.value }));
            return;
        }
        this.payModeOptions = this.allPayModeValues
            .filter(item => item.validFor.includes(controllerIndex))
            .map(item => ({ label: item.label, value: item.value }));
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
        this.billingFormData = { ...this.billingFormData, billedViaBroker: event.target.checked };
    }

    handlePostBindInspectionChange(event) {
        this.billingFormData = { ...this.billingFormData, postBindInspectionRequired: event.target.checked };
    }

    // ── Agency Code Lookup ─────────────────────────────

    loadAgencyCodesForBillingCompany(billingCompanyId) {
        if (!billingCompanyId || !this.policy?.Id) return;

        getAgencyCodesForCarrier({ policyId: this.policy.Id, billingCompanyId })
            .then(data => {
                this.agencyCodeOptions = (data || []).map(opt => ({
                    ...opt,
                    formattedState: this.formatState(opt.state)
                }));
                this.filteredAgencyCodeOptions = [...this.agencyCodeOptions];

                if (this.agencyCodeOptions.length === 1 && !this.agencyCodeSearchKey) {
                    this.agencyCodeSearchKey = this.agencyCodeOptions[0].code;
                    this.billingFormData = { ...this.billingFormData, agencyCode: this.agencyCodeOptions[0].code };
                }
            })
            .catch(() => {
                this.agencyCodeOptions = [];
                this.filteredAgencyCodeOptions = [];
            });
    }

    handleAgencyCodeSearch(event) {
        this.agencyCodeSearchKey = event.target.value;
        this.billingFormData = { ...this.billingFormData, agencyCode: event.target.value };
        this.filterAgencyCodeOptions();
        this.showAgencyCodeDropdown = this.filteredAgencyCodeOptions.length > 0;
    }

    filterAgencyCodeOptions() {
        if (!this.agencyCodeSearchKey) {
            this.filteredAgencyCodeOptions = [...this.agencyCodeOptions];
            return;
        }
        const key = this.agencyCodeSearchKey.toLowerCase();
        this.filteredAgencyCodeOptions = this.agencyCodeOptions.filter(o =>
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
            this.showAgencyCodeDropdown = this.filteredAgencyCodeOptions.length > 0;
        }
    }

    handleAgencyCodeBlur() {
        this._agencyCodeBlurTimeout = setTimeout(() => {
            this.showAgencyCodeDropdown = false;
        }, BLUR_DELAY);
    }

    handleAgencyCodeSelect(event) {
        clearTimeout(this._agencyCodeBlurTimeout);
        const option = this.agencyCodeOptions.find(o => o.id === event.currentTarget.dataset.id);
        if (option) {
            this.agencyCodeSearchKey = option.code;
            this.billingFormData = { ...this.billingFormData, agencyCode: option.code };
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
            .then(data => {
                this.uwContactOptions = data || [];
                this.filteredUWContactOptions = [...this.uwContactOptions];

                if (this.billingFormData.uwContactId && !this.selectedUWContact?.name) {
                    const match = this.uwContactOptions.find(o => o.id === this.billingFormData.uwContactId);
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
        this.filterUWContactOptions();
        this.showUWContactDropdown = this.filteredUWContactOptions.length > 0;
    }

    filterUWContactOptions() {
        if (!this.uwContactSearchKey) {
            this.filteredUWContactOptions = [...this.uwContactOptions];
            return;
        }
        const key = this.uwContactSearchKey.toLowerCase();
        this.filteredUWContactOptions = this.uwContactOptions.filter(o =>
            o.name?.toLowerCase().includes(key) ||
            o.email?.toLowerCase().includes(key)
        );
    }

    handleUWContactFocus() {
        if (this.uwContactOptions.length > 0) {
            if (!this.uwContactSearchKey) {
                this.filteredUWContactOptions = [...this.uwContactOptions];
            }
            this.showUWContactDropdown = this.filteredUWContactOptions.length > 0;
        }
    }

    handleUWContactBlur() {
        this._uwContactBlurTimeout = setTimeout(() => {
            this.showUWContactDropdown = false;
        }, BLUR_DELAY);
    }

    handleUWContactSelect(event) {
        clearTimeout(this._uwContactBlurTimeout);
        const contact = this.uwContactOptions.find(o => o.id === event.currentTarget.dataset.id);
        if (contact) {
            this.selectedUWContact = contact;
            this.billingFormData = {
                ...this.billingFormData,
                uwContactId: contact.id,
                uwContactName: contact.name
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
        this.billingFormData = { ...this.billingFormData, uwContactId: null, uwContactName: '' };
    }

    // ── Create New UW Contact ─────────────────────────

    handleToggleCreateUWContactForm() {
        clearTimeout(this._uwContactBlurTimeout);
        this.showUWContactDropdown = false;
        this.showCreateUWContactForm = true;
        this.newUWContact = { firstName: '', lastName: '', email: '', phone: '' };
    }

    handleNewUWContactFieldChange(event) {
        const field = event.target.dataset.field;
        this.newUWContact = { ...this.newUWContact, [field]: event.target.value };
    }

    handleCancelCreateUWContact() {
        this.showCreateUWContactForm = false;
        this.newUWContact = { firstName: '', lastName: '', email: '', phone: '' };
    }

    get isCreateUWContactSaveDisabled() {
        return !this.newUWContact.firstName || !this.newUWContact.lastName || !this.newUWContact.email || this.isCreatingUWContact;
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
                phone: this.newUWContact.phone || null
            });

            const contactName = `${this.newUWContact.firstName} ${this.newUWContact.lastName}`;
            this.selectedUWContact = { id: contactId, name: contactName };
            this.billingFormData = {
                ...this.billingFormData,
                uwContactId: contactId,
                uwContactName: contactName
            };
            this.showCreateUWContactForm = false;
            this.newUWContact = { firstName: '', lastName: '', email: '', phone: '' };

            // Refresh the contacts list
            if (this.billingFormData.billingCompanyId) {
                this.loadUWContactsForBillingCompany(this.billingFormData.billingCompanyId);
            }
        } catch (error) {
            this.dispatchEvent(new CustomEvent('showerror', {
                detail: { title: 'Error', message: 'Failed to create contact: ' + this.extractErrorMessage(error) }
            }));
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
        return this.department === 'Commercial' && this.billingFormData.billedViaBroker === true;
    }

    get agencyCodeInputClass() {
        return this.agencyCodeSearchKey ? 'lookup-input lookup-input-filled' : 'lookup-input';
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

    // ── Validation ─────────────────────────────────────

    validatePolicyFields() {
        let isValid = true;
        const policyFields = this.template.querySelectorAll(
            '[data-section="policy"] lightning-input, [data-section="policy"] lightning-combobox'
        );

        policyFields.forEach(field => {
            if (field.reportValidity && !field.reportValidity()) {
                isValid = false;
            }
        });

        if (this.policyFormData.effectiveDate && this.policyFormData.expirationDate) {
            if (new Date(this.policyFormData.effectiveDate) >= new Date(this.policyFormData.expirationDate)) {
                this.dispatchEvent(new CustomEvent('showerror', {
                    detail: { title: 'Validation Error', message: 'Effective Date must be before Expiration Date' }
                }));
                isValid = false;
            }
        }

        if (this.policyFormData.policyBoundDate && this.policyFormData.effectiveDate) {
            if (new Date(this.policyFormData.policyBoundDate) > new Date(this.policyFormData.effectiveDate)) {
                this.dispatchEvent(new CustomEvent('showerror', {
                    detail: { title: 'Validation Error', message: 'Policy Bound Date cannot be after Effective Date' }
                }));
                isValid = false;
            }
        }

        return isValid;
    }

    validateBillingFields() {
        let isValid = true;

        const billingFields = this.template.querySelectorAll(
            '.billing-card lightning-input:not([type="toggle"]), .billing-card lightning-combobox'
        );
        billingFields.forEach(field => {
            if (field.reportValidity && !field.reportValidity()) {
                isValid = false;
            }
        });

        if (this.isAgencyCodeRequired && !this.billingFormData.agencyCode) {
            this.dispatchEvent(new CustomEvent('showerror', {
                detail: { title: 'Validation Error', message: 'Agency Code is required for Agency billing' }
            }));
            isValid = false;
        }

        if (this.isUWContactRequired && !this.billingFormData.uwContactId) {
            this.dispatchEvent(new CustomEvent('showerror', {
                detail: { title: 'Validation Error', message: 'Underwriting Contact is required for Agency-billed Commercial policies' }
            }));
            isValid = false;
        }

        return isValid;
    }

    // ── Save & Navigation ──────────────────────────────

    async handleSaveAndContinue() {
        if (!this.validatePolicyFields() || !this.validateBillingFields()) {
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
                VRNA__Initial_Premium_Amount__c: this.billingFormData.initialPremiumAmount,
                VRNA__Billing_Type__c: this.billingFormData.billingType,
                VRNA__Billing_Frequency__c: this.billingFormData.billingFrequency,
                Payment_Type__c: this.billingFormData.paymentMethod,
                Pay_Mode__c: this.billingFormData.payMode,
                Initial_Amount_Collected__c: this.billingFormData.initialAmountCollected,
                VRNA__Policy_Issuing_State_picklist__c: this.riskState || null,
                Billed_Via_Broker__c: this.billingFormData.billedViaBroker,
                Post_Bind_Inspection_Required__c: this.billingFormData.postBindInspectionRequired ? 'Yes' : 'No',
                VRNA__Agency_Code__c: this.billingFormData.agencyCode || null,
                UW_Contact__c: this.selectedUWContact?.id || this.billingFormData.uwContactId || null,
                VRNA__Billing_Company__c: this.billingFormData.billingCompanyId || null
            };

            await updateRecord({ fields });

            this.policy = { ...this.policy, ...fields };

            this.dispatchEvent(new CustomEvent('policybillingcomplete', {
                detail: { account: this.account, policy: this.policy }
            }));
            return true;
        } catch (error) {
            this.dispatchEvent(new CustomEvent('showerror', {
                detail: { title: 'Error', message: 'Failed to save: ' + this.extractErrorMessage(error) }
            }));
            return false;
        } finally {
            this.isLoading = false;
        }
    }

    handleSaveAndExit() {
        if (this.isLoading) return;
        this.handleSaveAndContinue().then((saved) => {
            if (saved) {
                this.dispatchEvent(new CustomEvent('saveandexit'));
            }
        });
    }

    handleBackClick() {
        this.dispatchEvent(new CustomEvent('backclick'));
    }

    extractErrorMessage(error) {
        if (!error) return 'An unknown error occurred';
        if (typeof error === 'string') return error;
        if (error.body?.pageErrors?.length > 0) {
            return error.body.pageErrors.map(e => e.message).join(' ');
        }
        if (error.body?.output?.errors?.length > 0) {
            return error.body.output.errors.map(e => e.message).join(' ');
        }
        if (error.body?.message) return error.body.message;
        if (error.message) return error.message;
        return 'An unknown error occurred';
    }
}
