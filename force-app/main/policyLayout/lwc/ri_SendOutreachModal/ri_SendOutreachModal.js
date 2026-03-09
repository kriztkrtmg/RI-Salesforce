import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import getContactsOnAccount from '@salesforce/apex/RI_LinkedContactsController.getContactsOnAccount';
import createOutreachWithContact from '@salesforce/apex/RI_OutreachFormService.createOutreachWithContact';

import ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';

const POLICY_FIELDS = [ACCOUNT_FIELD, DEPARTMENT_FIELD, POLICY_TYPE_FIELD];

const OUTREACH_OBJECT = 'Outreach__c';
const OUTREACH_INSURANCE_TYPE_FIELD = 'Outreach__c.Insurance_Type__c';
const OUTREACH_PRODUCT_TYPE_FIELD = 'Outreach__c.Product_Type__c';

/** Which Product_Type__c values are valid per Insurance_Type__c (matches Outreach__c dependent picklist). */
const DEPENDENT_LOBS_BY_COVERAGE = {
    Personal: ['HOME', 'AUTO'],
    Trucking: ['TRUCKING']
};

/** Policy type labels that belong to Trucking department; when department is Trucking and policy type is one of these, Insurance Type is Trucking. */
const TRUCKING_POLICY_TYPES = [
    'Truckers',
    'Business Automobile',
    'Motor Carrier',
    'Motor Truck Cargo'
];

/** Policy type (label) → Outreach Product_Type__c value; aligned with ri_OutreachInvite and RI_LOBHelper. */
const POLICY_TYPE_TO_PRODUCT_TYPE = {
    'Homeowners': 'HOME',
    'Personal Auto': 'AUTO',
    'Flood': 'FLOOD',
    'Wind Policies': 'WIND',
    'Personal Umbrella': 'UMBRELLA',
    'Motorcycle': 'MOTORCYCLE',
    'Renters': 'RENTER',
    'Pet Insurance': 'PET',
    'Condominium': 'CONDO',
    'Truckers': 'TRUCKING',
    'Motor Carrier': 'TRUCKING',
    'Motor Truck Cargo': 'TRUCKING',
    'Business Owners': 'BUSINESS_OWNERS_POLICY',
    'General Liability': 'GENERAL_LIABILITY',
    'Commercial Property': 'PROPERTY',
    'Errors And Omissions': 'ERRORS_AND_OMISSIONS',
    "Worker's Compensation": 'WORKERS_COMPENSATION',
    'Commercial Cyber And Privacy Liability': 'CYBER_LIABILITY',
    'Commercial Umbrella': 'COMMERCIAL_UMBRELLA',
    'Business Automobile': 'COMMERCIAL_AUTO'
};

export default class RiSendOutreachModal extends LightningElement {
    @api policyId;
    @api accountId;
    @api isOpen = false;

    policyRecord;
    department;
    policyType;
    contacts = [];
    allOutreachLobs = [];
    selectedLobValues = [];
    coverageTypeOptions = [];
    selectedCoverageType = '';
    selectedContactId = '';
    contactOptions = [];
    outreachDefaultRecordTypeId;
    isLoading = true;
    isSaving = false;
    errorCoverageType = '';
    errorLob = '';
    errorContact = '';
    _lobCodeFromPolicyType = null;
    _policyLoaded = false;
    _contactsLoaded = false;
    _coverageOptionsLoaded = false;
    _productTypeOptionsLoaded = false;

    _updateIsLoading() {
        this.isLoading = !(
            this._policyLoaded &&
            this._contactsLoaded &&
            this._coverageOptionsLoaded &&
            this._productTypeOptionsLoaded
        );
    }

    @wire(getObjectInfo, { objectApiName: OUTREACH_OBJECT })
    wiredOutreachObjectInfo({ error, data }) {
        if (data && data.defaultRecordTypeId) {
            this.outreachDefaultRecordTypeId = data.defaultRecordTypeId;
        } else if (error) {
            this.outreachDefaultRecordTypeId = undefined;
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$outreachDefaultRecordTypeId',
        fieldApiName: OUTREACH_INSURANCE_TYPE_FIELD
    })
    wiredCoverageTypeOptions({ error, data }) {
        if (data && data.values) {
            this.coverageTypeOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value
            }));
            if (this.policyRecord && this.department != null) {
                const valid = this.coverageTypeOptions.some((opt) => opt.value === this.department);
                if (!valid && this.coverageTypeOptions.length) {
                    this.selectedCoverageType = this.coverageTypeOptions[0].value;
                }
            }
        } else if (error) {
            this.coverageTypeOptions = [];
        }
        this._coverageOptionsLoaded = true;
        this._updateIsLoading();
    }

    @wire(getPicklistValues, {
        recordTypeId: '$outreachDefaultRecordTypeId',
        fieldApiName: OUTREACH_PRODUCT_TYPE_FIELD
    })
    wiredProductTypeOptions({ error, data }) {
        if (data && data.values) {
            this.allOutreachLobs = data.values.map((item) => ({
                label: item.label,
                value: item.value
            }));
        } else if (error) {
            this.allOutreachLobs = [];
        }
        this._productTypeOptionsLoaded = true;
        this._updateIsLoading();
    }

    get isPolicyTypeAndLobReadOnly() {
        return true;
    }

    get availableLobs() {
        const coverage = this.selectedCoverageType;
        const allowed = DEPENDENT_LOBS_BY_COVERAGE[coverage];
        if (!allowed || !this.allOutreachLobs.length) {
            return [];
        }
        return this.allOutreachLobs.filter((opt) => allowed.includes(opt.value));
    }

    @wire(getRecord, { recordId: '$policyId', fields: POLICY_FIELDS })
    wiredPolicy({ error, data }) {
        if (data) {
            this.policyRecord = data;
            this.accountId = this.accountId || getFieldValue(data, ACCOUNT_FIELD);
            this.department = getFieldValue(data, DEPARTMENT_FIELD) || 'Personal';
            this.policyType = getFieldValue(data, POLICY_TYPE_FIELD) || '';
            if (this.department === 'Trucking' && this.policyType && TRUCKING_POLICY_TYPES.includes(this.policyType)) {
                this.selectedCoverageType = 'Trucking';
            } else {
                this.selectedCoverageType = this.department;
            }
            this.prefillSelectedLobFromPolicyType();
            if (this.selectedCoverageType === 'Trucking' && this.selectedLobValues.length === 0) {
                this.selectedLobValues = ['TRUCKING'];
            }
        }
        if (error) {
            this.department = 'Personal';
            this.selectedCoverageType = 'Personal';
        }
        this._policyLoaded = true;
        this._updateIsLoading();
    }

    @wire(getContactsOnAccount, { accountId: '$accountId' })
    wiredContacts({ error, data }) {
        if (data && Array.isArray(data)) {
            this.contacts = data;
            this.contactOptions = data.map(c => ({
                value: c.Id,
                label: c.Name || c.Email || c.Id
            }));
            if (this.contactOptions.length > 0 && !this.selectedContactId) {
                this.selectedContactId = this.contactOptions[0].value;
            }
        } else if (error) {
            this.contacts = [];
            this.contactOptions = [];
        }
        this._contactsLoaded = true;
        this._updateIsLoading();
    }

    prefillSelectedLobFromPolicyType() {
        if (!this.policyType) return;
        const code = POLICY_TYPE_TO_PRODUCT_TYPE[this.policyType] || 'HOME';
        this._lobCodeFromPolicyType = code;
        const allowed = DEPENDENT_LOBS_BY_COVERAGE[this.selectedCoverageType];
        if (code && allowed && allowed.includes(code) && !this.selectedLobValues.includes(code)) {
            this.selectedLobValues = [code];
        }
    }

    get displayAvailableLobs() {
        return (this.availableLobs || []).filter(
            opt => !this.selectedLobValues.includes(opt.value)
        ).map(opt => ({ value: opt.value, label: opt.label }));
    }

    get displaySelectedLobs() {
        return (this.availableLobs || []).filter(
            opt => this.selectedLobValues.includes(opt.value)
        ).map(opt => ({ value: opt.value, label: opt.label }));
    }

    handleCoverageTypeChange(event) {
        this.selectedCoverageType = event.detail.value;
        this.selectedLobValues = [];
        this.errorCoverageType = '';
        if (this._lobCodeFromPolicyType && this.selectedCoverageType === this.department) {
            const allowed = DEPENDENT_LOBS_BY_COVERAGE[this.selectedCoverageType];
            if (allowed && allowed.includes(this._lobCodeFromPolicyType)) {
                this.selectedLobValues = [this._lobCodeFromPolicyType];
            }
        }
    }

    handleContactChange(event) {
        this.selectedContactId = event.detail.value;
        this.errorContact = '';
    }

    handleAddLobs() {
        const listbox = this.template.querySelector('.available-lobs-list');
        if (!listbox || !listbox.selectedOptions) return;
        const toAdd = Array.from(listbox.selectedOptions).map(o => o.value).filter(v => !this.selectedLobValues.includes(v));
        this.selectedLobValues = [...this.selectedLobValues, ...toAdd];
        this.errorLob = '';
    }

    handleRemoveLobs() {
        const listbox = this.template.querySelector('.selected-lobs-list');
        if (!listbox || !listbox.selectedOptions) return;
        const toRemove = new Set(Array.from(listbox.selectedOptions).map(o => o.value));
        this.selectedLobValues = this.selectedLobValues.filter(v => !toRemove.has(v));
        this.errorLob = '';
    }

    handleClose() {
        this.errorCoverageType = '';
        this.errorLob = '';
        this.errorContact = '';
        this.dispatchEvent(new CustomEvent('close'));
    }

    handleOverlayClick(event) {
        if (event.target === event.currentTarget) {
            this.handleClose();
        }
    }

    handleContainerClick(event) {
        event.stopPropagation();
    }

    get sendDisabled() {
        return this.isSaving;
    }

    _validate() {
        let valid = true;
        this.errorCoverageType = '';
        this.errorLob = '';
        this.errorContact = '';
        if (!this.selectedCoverageType || (typeof this.selectedCoverageType === 'string' && !this.selectedCoverageType.trim())) {
            this.errorCoverageType = 'Policy / Coverage Type is required.';
            valid = false;
        }
        if (!this.selectedLobValues || this.selectedLobValues.length === 0) {
            this.errorLob = 'Please select at least one Insurance Type (LOB).';
            valid = false;
        }
        if (!this.selectedContactId || (typeof this.selectedContactId === 'string' && !this.selectedContactId.trim())) {
            this.errorContact = 'Contact is required.';
            valid = false;
        }
        return valid;
    }

    get selectedContactDisplay() {
        const c = this.contacts.find(c => c.Id === this.selectedContactId);
        return c ? (c.Name || c.Email || '') : '';
    }

    async handleSend() {
        if (this.isSaving) return;
        if (!this._validate()) return;
        this.isSaving = true;
        const productType = this.selectedLobValues.join(';');
        const insuranceType = this.selectedCoverageType;
        try {
            await createOutreachWithContact({
                productType,
                insuranceType,
                policyId: this.policyId,
                contactId: this.selectedContactId || null
            });
            this.dispatchEvent(
                new CustomEvent('intakeformtoast', {
                    bubbles: true,
                    composed: true,
                    detail: {
                        variant: 'success',
                        title: 'Intake Form Sent!',
                        message: 'User has been notified via email.'
                    }
                })
            );
            window.postMessage({
                source: 'ri_sendoutreach',
                action: 'refreshOutreachInvite',
                recordId: this.policyId,
                timestamp: Date.now()
            }, '*');
            this.dispatchEvent(new CustomEvent('success'));
            this.handleClose();
        } catch (err) {
            this.dispatchEvent(
                new CustomEvent('intakeformtoast', {
                    bubbles: true,
                    composed: true,
                    detail: {
                        variant: 'error',
                        title: 'Failed',
                        message: err.body?.message || 'Failed to create outreach.'
                    }
                })
            );
        } finally {
            this.isSaving = false;
        }
    }
}
