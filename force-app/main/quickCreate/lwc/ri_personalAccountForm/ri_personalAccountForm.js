/**
 * Personal Account Form Component
 *
 * Personal Lines account creation form with document upload placeholder,
 * account information fields (with Lead Source dependent fields),
 * mailing address (lightning-input-address), and contact information.
 *
 * @module ri_personalAccountForm
 */
import { LightningElement, api, track, wire } from 'lwc';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import ACCOUNT_OBJECT from '@salesforce/schema/Account';
import LEAD_SOURCE_FIELD from '@salesforce/schema/Account.VRNA__Referral_Source__c';
import createPersonalAccount from '@salesforce/apex/RI_QuickCreateController.createPersonalAccount';
import checkDuplicateAccount from '@salesforce/apex/RI_QuickCreateController.checkDuplicateAccount';

import {
    CUSTOMER_ACCOUNT_FILTER,
    PARTNER_ACCOUNT_FILTER,
    isValidEmail,
    isValidPhone,
    validateRequired,
    validateConditionalFields,
    validateFileFormat,
    formatPhone,
    transformDuplicateAccount,
    scrollToFirstError,
    scrollToSuccessBanner,
    extractAuraError,
    getInputClass,
} from 'c/ri_quickCreateUtils';

export default class Ri_personalAccountForm extends LightningElement {
    // =========================================================================
    // PUBLIC API PROPERTIES
    // =========================================================================

    @api
    get initialData() {
        return this._initialData;
    }
    set initialData(value) {
        this._initialData = value;
        if (value) {
            this.prefillFormData(value);
        }
    }

    // =========================================================================
    // TRACKED STATE PROPERTIES
    // =========================================================================

    @track formData = {
        leadSource: '',
        customerAccountId: '',
        partnerAccountId: '',
        insuredName: '',
        streetAddress: '',
        city: '',
        state: '',
        zipCode: '',
        country: '',
        firstName: '',
        lastName: '',
        email: '',
        phone: '',
    };

    @track errors = {};
    @track isProcessing = false;
    @track hasAttemptedSave = false;
    @track isDragOver = false;
    @track uploadedFile = null;
    @track duplicateAccounts = [];
    @track showDuplicateWarning = false;
    @track submitError = '';
    @track submitSuccess = '';

    // =========================================================================
    // PRIVATE PROPERTIES
    // =========================================================================

    _initialData = null;
    _skipDuplicateCheck = false;
    _allowDuplicates = false;

    // =========================================================================
    // WIRED PICKLIST OPTIONS
    // =========================================================================

    @track recordTypeId;
    @track leadSourceOptions = [];

    @wire(getObjectInfo, { objectApiName: ACCOUNT_OBJECT })
    objectInfo({ data, error }) {
        if (data) {
            const rtName = 'Individual Account - Suspect / Prospect';
            const rtInfo = Object.values(data.recordTypeInfos).find(
                (rt) => rt.name === rtName
            );
            this.recordTypeId = rtInfo ? rtInfo.recordTypeId : null;
        }
        if (error) {
            // eslint-disable-next-line no-console
            console.error('Error getting object info:', error);
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: LEAD_SOURCE_FIELD,
    })
    wiredLeadSourceOptions({ data, error }) {
        if (data) {
            this.leadSourceOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value,
            }));
        }
        if (error) {
            // eslint-disable-next-line no-console
            console.error('Error getting lead source options:', error);
        }
    }

    // =========================================================================
    // LIFECYCLE HOOKS
    // =========================================================================

    renderedCallback() {
        this.syncSelectValue();
    }

    // =========================================================================
    // RECORD PICKER FILTERS (from shared utils)
    // =========================================================================

    customerAccountFilter = CUSTOMER_ACCOUNT_FILTER;
    partnerAccountFilter = PARTNER_ACCOUNT_FILTER;

    // =========================================================================
    // COMPUTED PROPERTIES - CONDITIONAL RENDERING
    // =========================================================================

    get showPartnerLookup() {
        return this.formData.leadSource === 'Referral Partner';
    }

    get showCustomerLookup() {
        return this.formData.leadSource === 'Customer Referral';
    }

    get showDependentField() {
        return this.showPartnerLookup || this.showCustomerLookup;
    }

    get leadSourceRowClass() {
        return this.showDependentField
            ? 'form-row two-columns'
            : 'form-row full-width';
    }

    get showFooter() {
        return !this.showDuplicateWarning;
    }

    // =========================================================================
    // COMPUTED PROPERTIES - INPUT CLASSES
    // =========================================================================

    get leadSourceInputClass() {
        return getInputClass(
            this.hasAttemptedSave,
            this.errors,
            'leadSource',
            'form-select'
        );
    }

    get insuredNameInputClass() {
        return getInputClass(this.hasAttemptedSave, this.errors, 'insuredName');
    }

    get emailInputClass() {
        return getInputClass(this.hasAttemptedSave, this.errors, 'email');
    }

    get phoneInputClass() {
        return getInputClass(this.hasAttemptedSave, this.errors, 'phone');
    }

    get dropzoneClass() {
        return this.isDragOver
            ? 'upload-dropzone drag-over'
            : 'upload-dropzone';
    }

    // =========================================================================
    // PUBLIC API METHODS
    // =========================================================================

    @api
    validate() {
        const isValid = this.validateForm();
        return { isValid, errors: { ...this.errors } };
    }

    @api
    getFormData() {
        return { ...this.formData };
    }

    @api
    reset() {
        this.resetForm();
    }

    // =========================================================================
    // FILE UPLOAD HANDLERS
    // =========================================================================

    handleFileUpload(event) {
        const file = event.target.files[0];
        if (file) {
            const validation = validateFileFormat(file);
            if (validation.isValid) {
                this.uploadedFile = file;
                this.handlePreFillData(null);
            } else {
                this.showFileError(validation.message);
            }
        }
    }

    handleDragOver(event) {
        event.preventDefault();
        event.stopPropagation();
        this.isDragOver = true;
    }

    handleDragLeave(event) {
        event.preventDefault();
        event.stopPropagation();
        this.isDragOver = false;
    }

    handleFileDrop(event) {
        event.preventDefault();
        event.stopPropagation();
        this.isDragOver = false;
        const files = event.dataTransfer.files;
        if (files && files.length > 0) {
            const validation = validateFileFormat(files[0]);
            if (validation.isValid) {
                this.uploadedFile = files[0];
                this.handlePreFillData(null);
            } else {
                this.showFileError(validation.message);
            }
        }
    }

    handleBrowseClick() {
        const fileInput = this.template.querySelector('.file-input');
        if (fileInput) {
            fileInput.click();
        }
    }

    handlePreFillData(data) {
        if (data) {
            if (data.insuredName) {
                this.formData.insuredName = data.insuredName;
            }
            if (data.address) {
                this.formData.streetAddress = data.address.street || '';
                this.formData.city = data.address.city || '';
                this.formData.state = data.address.state || '';
                this.formData.zipCode = data.address.zipCode || '';
                this.formData.country = data.address.country || '';
            }
            if (data.contact) {
                this.formData.firstName = data.contact.firstName || '';
                this.formData.lastName = data.contact.lastName || '';
                this.formData.email = data.contact.email || '';
                this.formData.phone = data.contact.phone || '';
            }
        }
    }

    // =========================================================================
    // FORM FIELD HANDLERS
    // =========================================================================

    handleInputChange(event) {
        const field = event.target.dataset.field;
        const value = event.target.value;
        this.formData = { ...this.formData, [field]: value };
        if (this.errors[field]) {
            this.errors = { ...this.errors, [field]: '' };
        }
    }

    handlePhoneInput(event) {
        const formatted = formatPhone(event.target.value);
        event.target.value = formatted;
        this.formData = { ...this.formData, phone: formatted };
        if (this.errors.phone) {
            this.errors = { ...this.errors, phone: '' };
        }
    }

    handleLeadSourceChange(event) {
        const value = event.target.value;
        this.formData = {
            ...this.formData,
            leadSource: value,
            customerAccountId: '',
            partnerAccountId: '',
        };
        const newErrors = { ...this.errors };
        delete newErrors.leadSource;
        delete newErrors.customerAccountId;
        delete newErrors.partnerAccountId;
        this.errors = newErrors;
    }

    handleCustomerSelected(event) {
        const customerId = event.detail.recordId;
        if (customerId) {
            this.formData = {
                ...this.formData,
                customerAccountId: customerId,
            };
        } else {
            this.formData = { ...this.formData, customerAccountId: '' };
            setTimeout(() => {
                const picker = this.template.querySelector(
                    "lightning-record-picker[data-id='customerAccountId']"
                );
                if (picker) {
                    picker.clearSelection();
                    picker.value = null;
                }
            }, 0);
        }
        if (this.errors.customerAccountId) {
            this.errors = { ...this.errors, customerAccountId: '' };
        }
    }

    handlePartnerSelected(event) {
        const partnerId = event.detail.recordId;
        if (partnerId) {
            this.formData = {
                ...this.formData,
                partnerAccountId: partnerId,
            };
        } else {
            this.formData = { ...this.formData, partnerAccountId: '' };
            setTimeout(() => {
                const picker = this.template.querySelector(
                    "lightning-record-picker[data-id='partnerAccountId']"
                );
                if (picker) {
                    picker.clearSelection();
                    picker.value = null;
                }
            }, 0);
        }
        if (this.errors.partnerAccountId) {
            this.errors = { ...this.errors, partnerAccountId: '' };
        }
    }

    handleAddressChange(event) {
        const { street, city, province, country, postalCode } = event.detail;
        this.formData = {
            ...this.formData,
            streetAddress: street || '',
            city: city || '',
            state: province || '',
            zipCode: postalCode || '',
            country: country || '',
        };
        const newErrors = { ...this.errors };
        ['streetAddress', 'city', 'state', 'zipCode', 'country'].forEach(
            (f) => delete newErrors[f]
        );
        this.errors = newErrors;
    }

    // =========================================================================
    // BUTTON HANDLERS
    // =========================================================================

    handleCancel() {
        this.resetForm();
        this.dispatchEvent(
            new CustomEvent('formcancelled', {
                bubbles: true,
                composed: true,
            })
        );
    }

    async handleAddAccount() {
        this.hasAttemptedSave = true;
        this.submitError = '';
        this.submitSuccess = '';
        if (!this.validateForm()) {
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            setTimeout(() => scrollToFirstError(this.template), 0);
            return;
        }
        this.isProcessing = true;
        try {
            if (!this._skipDuplicateCheck) {
                const dupResult = await checkDuplicateAccount({
                    firstName: this.formData.firstName,
                    lastName: this.formData.lastName,
                    companyName: '',
                    email: this.formData.email,
                    phone: this.formData.phone,
                    department: 'Personal',
                });
                if (dupResult && dupResult.hasDuplicate) {
                    this.duplicateAccounts = dupResult.duplicateAccount
                        ? [transformDuplicateAccount(dupResult)]
                        : [];
                    this.showDuplicateWarning =
                        this.duplicateAccounts.length > 0;
                    if (this.showDuplicateWarning) {
                        this.isProcessing = false;
                        return;
                    }
                }
            }
            const payload = this.preparePayload();
            const result = await createPersonalAccount({ payload });

            // Platform duplicate rule detected a match
            if (result.hasDuplicate && result.duplicateAccount) {
                this.duplicateAccounts = [
                    transformDuplicateAccount({
                        duplicateAccount: result.duplicateAccount,
                    }),
                ];
                this.showDuplicateWarning = true;
                this.isProcessing = false;
                return;
            }

            this._skipDuplicateCheck = false;
            this._allowDuplicates = false;
            this.submitSuccess = `Account "${result.accountName}" created successfully.`;
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            setTimeout(() => scrollToSuccessBanner(this.template), 0);
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            setTimeout(() => {
                this.dispatchEvent(
                    new CustomEvent('accountcreated', {
                        detail: {
                            accountId: result.accountId,
                            contactId: result.contactId,
                            accountName: result.accountName,
                        },
                        bubbles: true,
                        composed: true,
                    })
                );
            }, 1500);
        } catch (error) {
            this.handleError(error, 'Error creating account');
        } finally {
            this.isProcessing = false;
        }
    }

    // =========================================================================
    // DUPLICATE MODAL HANDLERS
    // =========================================================================

    handleConfirmCreateDespiteDuplicates() {
        this.showDuplicateWarning = false;
        this.duplicateAccounts = [];
        this._skipDuplicateCheck = true;
        this._allowDuplicates = true;
        this.handleAddAccount();
    }

    handleDuplicateModalClose() {
        this.showDuplicateWarning = false;
        this.duplicateAccounts = [];
        this._skipDuplicateCheck = false;
        this._allowDuplicates = false;
    }

    handleDuplicateSelected(event) {
        const { accountId, accountName } = event.detail;
        this.showDuplicateWarning = false;
        this.duplicateAccounts = [];
        this._skipDuplicateCheck = false;
        if (accountId) {
            this.dispatchEvent(
                new CustomEvent('accountcreated', {
                    detail: {
                        accountId,
                        accountName,
                        isDuplicate: true,
                    },
                    bubbles: true,
                    composed: true,
                })
            );
        }
    }

    // =========================================================================
    // VALIDATION METHODS
    // =========================================================================

    validateForm() {
        this.errors = {};
        let isValid = true;

        const requiredResult = validateRequired(this.formData, [
            { field: 'leadSource', message: 'Please select a lead source' },
            { field: 'insuredName', message: 'Insured name is required' },
            { field: 'streetAddress', message: 'Street address is required' },
            { field: 'city', message: 'City is required' },
            { field: 'state', message: 'State/province is required' },
            { field: 'zipCode', message: 'ZIP code is required' },
            { field: 'country', message: 'Country is required' },
            { field: 'email', message: 'Email address is required' },
            { field: 'phone', message: 'Phone number is required' },
        ]);
        if (!requiredResult.isValid) {
            Object.assign(this.errors, requiredResult.errors);
            isValid = false;
        }

        const conditionalResult = validateConditionalFields(this.formData);
        if (!conditionalResult.isValid) {
            Object.assign(this.errors, conditionalResult.errors);
            isValid = false;
        }

        if (
            this.formData.email &&
            this.formData.email.trim() &&
            !isValidEmail(this.formData.email)
        ) {
            this.errors.email =
                'Enter a valid email address (e.g., name@example.com)';
            isValid = false;
        }

        if (
            this.formData.phone &&
            this.formData.phone.trim() &&
            !isValidPhone(this.formData.phone)
        ) {
            this.errors.phone =
                'Enter a valid 10-digit phone number (e.g., 212-555-1234)';
            isValid = false;
        }

        const addressCmp = this.template.querySelector(
            'lightning-input-address'
        );
        if (addressCmp && !addressCmp.checkValidity()) {
            addressCmp.reportValidity();
        }
        return isValid;
    }

    // =========================================================================
    // DATA PREPARATION
    // =========================================================================

    preparePayload() {
        return {
            department: 'Personal',
            allowDuplicates: this._allowDuplicates || false,
            accountDetails: {
                insuredName: this.formData.insuredName,
                leadSource: this.formData.leadSource,
                selectedCustomerId: this.formData.customerAccountId || null,
                selectedPartnerId: this.formData.partnerAccountId || null,
                address: {
                    street: this.formData.streetAddress,
                    city: this.formData.city,
                    state: this.formData.state,
                    postalCode: this.formData.zipCode,
                    country: this.formData.country,
                },
                firstName: this.formData.firstName,
                lastName: this.formData.lastName,
                email: this.formData.email,
                phone: this.formData.phone,
            },
        };
    }

    // =========================================================================
    // UTILITY METHODS
    // =========================================================================

    prefillFormData(data) {
        if (data) {
            this.formData = { ...this.formData, ...data };
        }
    }

    syncSelectValue() {
        const selectEl = this.template.querySelector(
            'select[data-field="leadSource"]'
        );
        if (
            selectEl &&
            this.formData.leadSource &&
            selectEl.value !== this.formData.leadSource
        ) {
            selectEl.value = this.formData.leadSource;
        }
    }

    resetForm() {
        this.formData = {
            leadSource: '',
            customerAccountId: '',
            partnerAccountId: '',
            insuredName: '',
            streetAddress: '',
            city: '',
            state: '',
            zipCode: '',
            country: '',
            firstName: '',
            lastName: '',
            email: '',
            phone: '',
        };
        this.errors = {};
        this.hasAttemptedSave = false;
        this.uploadedFile = null;
        this.duplicateAccounts = [];
        this.showDuplicateWarning = false;
        this._skipDuplicateCheck = false;
        this._allowDuplicates = false;
    }

    showFileError(message) {
        // eslint-disable-next-line no-console
        console.error('File error:', message);
    }

    handleError(error, contextMessage) {
        const errorMessage = extractAuraError(error);
        // eslint-disable-next-line no-console
        console.error(contextMessage, errorMessage);
        this.submitError = errorMessage;
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => scrollToFirstError(this.template), 0);
    }
}
