import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getAvailableLobsForDepartment from '@salesforce/apex/RI_SendOutreachController.getAvailableLobsForDepartment';
import getLobCodeFromPolicyType from '@salesforce/apex/RI_SendOutreachController.getLobCodeFromPolicyType';
import getContactsOnAccount from '@salesforce/apex/RI_LinkedContactsController.getContactsOnAccount';
import createOutreachWithContact from '@salesforce/apex/RI_OutreachFormService.createOutreachWithContact';

import ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';

const POLICY_FIELDS = [ACCOUNT_FIELD, DEPARTMENT_FIELD, POLICY_TYPE_FIELD];

const COVERAGE_TYPE_OPTIONS = [
    { value: 'Personal', label: 'Personal' },
    { value: 'Commercial', label: 'Commercial' },
    { value: 'Trucking', label: 'Trucking' }
];

export default class RiSendOutreachModal extends LightningElement {
    @api policyId;
    @api accountId;
    @api isOpen = false;

    policyRecord;
    department;
    policyType;
    contacts = [];
    availableLobs = [];
    selectedLobValues = [];
    coverageTypeOptions = COVERAGE_TYPE_OPTIONS;
    selectedCoverageType = '';
    selectedContactId = '';
    contactOptions = [];
    availableLobOptions = [];
    selectedLobOptions = [];
    isLoading = true;
    isSaving = false;
    _lobCodeFromPolicyType = null;

    @wire(getRecord, { recordId: '$policyId', fields: POLICY_FIELDS })
    wiredPolicy({ error, data }) {
        if (data) {
            this.policyRecord = data;
            this.accountId = this.accountId || getFieldValue(data, ACCOUNT_FIELD);
            this.department = getFieldValue(data, DEPARTMENT_FIELD) || 'Personal';
            this.policyType = getFieldValue(data, POLICY_TYPE_FIELD) || '';
            this.selectedCoverageType = this.department;
            this.loadLobsForDepartment(this.department);
            this.prefillSelectedLobFromPolicyType();
        }
        if (error) {
            this.department = 'Personal';
            this.selectedCoverageType = 'Personal';
            this.loadLobsForDepartment('Personal');
        }
        this.isLoading = false;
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
    }

    loadLobsForDepartment(department) {
        if (!department) return;
        getAvailableLobsForDepartment({ department })
            .then(result => {
                this.availableLobs = result || [];
            })
            .catch(err => {
                console.error('Error loading LOBs:', err);
                this.availableLobs = [];
            });
    }

    prefillSelectedLobFromPolicyType() {
        if (!this.policyType) return;
        getLobCodeFromPolicyType({ policyType: this.policyType })
            .then(code => {
                this._lobCodeFromPolicyType = code;
                if (code && !this.selectedLobValues.includes(code)) {
                    this.selectedLobValues = [code];
                }
            })
            .catch(() => {});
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
        this.loadLobsForDepartment(this.selectedCoverageType);
        this.selectedLobValues = [];
        if (this._lobCodeFromPolicyType && this.selectedCoverageType === this.department) {
            this.selectedLobValues = [this._lobCodeFromPolicyType];
        }
    }

    handleContactChange(event) {
        this.selectedContactId = event.detail.value;
    }

    handleAddLobs() {
        const listbox = this.template.querySelector('.available-lobs-list');
        if (!listbox || !listbox.selectedOptions) return;
        const toAdd = Array.from(listbox.selectedOptions).map(o => o.value).filter(v => !this.selectedLobValues.includes(v));
        this.selectedLobValues = [...this.selectedLobValues, ...toAdd];
    }

    handleRemoveLobs() {
        const listbox = this.template.querySelector('.selected-lobs-list');
        if (!listbox || !listbox.selectedOptions) return;
        const toRemove = new Set(Array.from(listbox.selectedOptions).map(o => o.value));
        this.selectedLobValues = this.selectedLobValues.filter(v => !toRemove.has(v));
    }

    handleClose() {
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
        return this.isSaving || !this.selectedCoverageType || this.selectedLobValues.length === 0;
    }

    get selectedContactDisplay() {
        const c = this.contacts.find(c => c.Id === this.selectedContactId);
        return c ? (c.Name || c.Email || '') : '';
    }

    async handleSend() {
        if (this.sendDisabled) return;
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
            this.dispatchEvent(new ShowToastEvent({
                title: 'Success',
                message: 'Outreach created successfully.',
                variant: 'success'
            }));
            this.dispatchEvent(new CustomEvent('success'));
            this.handleClose();
        } catch (err) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: err.body?.message || 'Failed to create outreach.',
                variant: 'error'
            }));
        } finally {
            this.isSaving = false;
        }
    }
}
