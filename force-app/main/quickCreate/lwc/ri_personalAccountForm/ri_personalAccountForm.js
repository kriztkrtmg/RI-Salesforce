/**
 * Personal Account Form Component
 *
 * Personal Lines account creation form with document upload placeholder,
 * account information fields (with Lead Source dependent fields),
 * billing address (lightning-input-address), and contact information.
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
    getPhoneCursorPosition,
    transformDuplicateAccount,
    scrollToFirstError,
    scrollToSuccessBanner,
    extractAuraError,
    getInputClass,
    parseDocument,
    normalizeCountry,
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
        riskStreetAddress: '',
        riskCity: '',
        riskState: '',
        riskZipCode: '',
        riskCountry: '',
        firstName: '',
        lastName: '',
        email: '',
        phone: '',
    };

    @track errors = {};
    @track isProcessing = false;
    @track riskAddressSameAsBilling = true;

    get showRiskAddress() {
        return !this.riskAddressSameAsBilling;
    }
    @track hasAttemptedSave = false;
    @track prefilledFields = new Set();
    @track isParsing = false;
    @track parsingError = null;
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

    get showUploadDropzone() {
        return !this.isParsing;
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
        return getInputClass(this.hasAttemptedSave, this.errors, 'insuredName', 'form-input', this.prefilledFields.has('insuredName'));
    }

    get firstNameInputClass() {
        return getInputClass(this.hasAttemptedSave, this.errors, 'firstName', 'form-input', this.prefilledFields.has('firstName'));
    }

    get lastNameInputClass() {
        return getInputClass(this.hasAttemptedSave, this.errors, 'lastName', 'form-input', this.prefilledFields.has('lastName'));
    }

    get emailInputClass() {
        return getInputClass(this.hasAttemptedSave, this.errors, 'email', 'form-input', this.prefilledFields.has('email'));
    }

    get phoneInputClass() {
        return getInputClass(this.hasAttemptedSave, this.errors, 'phone', 'form-input', this.prefilledFields.has('phone'));
    }

    get addressPrefilledClass() {
        return this.prefilledFields.has('address') ? 'prefilled' : '';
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
                this.parseAndPrefill(file);
            } else {
                this.showFileError(validation.message);
            }
        }
    }

    handleDragOver(event) {
        event.preventDefault();
        event.stopPropagation();
    }

    handleDragLeave(event) {
        event.preventDefault();
        event.stopPropagation();
    }

    handleFileDrop(event) {
        event.preventDefault();
        event.stopPropagation();
        const files = event.dataTransfer.files;
        if (files && files.length > 0) {
            const validation = validateFileFormat(files[0]);
            if (validation.isValid) {
                this.parseAndPrefill(files[0]);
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

    async parseAndPrefill(file) {
        this.parsingError = null;
        const result = await parseDocument(file, (state) => {
            this.isParsing = state.isParsing;
            this.parsingError = state.error;
        });
        if (result && result.personal) {
            this.handlePreFillData(result.personal);
        }
    }

    handlePreFillData(data) {
        if (data) {
            this.prefilledFields = new Set();
            if (data.insuredName) {
                this.formData.insuredName = data.insuredName;
                this.prefilledFields.add('insuredName');
            }
            if (data.firstName) {
                this.formData.firstName = data.firstName;
                this.prefilledFields.add('firstName');
            }
            if (data.lastName) {
                this.formData.lastName = data.lastName;
                this.prefilledFields.add('lastName');
            }
            if (data.email) {
                this.formData.email = data.email;
                this.prefilledFields.add('email');
            }
            if (data.phone) {
                this.formData.phone = data.phone;
                this.prefilledFields.add('phone');
            }
            if (data.address) {
                this.formData.streetAddress = data.address.street || '';
                this.formData.city = data.address.city || '';
                this.formData.state = data.address.state || '';
                this.formData.zipCode = data.address.zipCode || '';
                this.formData.country = normalizeCountry(data.address.country);
                if (data.address.street) this.prefilledFields.add('address');
            }
            this.formData = { ...this.formData };
        }
    }

    // =========================================================================
    // FORM FIELD HANDLERS
    // =========================================================================

    handleInputChange(event) {
        const field = event.target.dataset.field;
        const value = event.target.value;
        this.formData = { ...this.formData, [field]: value };
        this.prefilledFields.delete(field);
        if (this.errors[field]) {
            this.errors = { ...this.errors, [field]: '' };
        }
    }

    handlePhoneInput(event) {
        const input = event.target;
        const cursorPos = input.selectionStart;
        const prevValue = input.value;
        const formatted = formatPhone(prevValue);
        input.value = formatted;
        const newPos = getPhoneCursorPosition(prevValue, formatted, cursorPos);
        input.setSelectionRange(newPos, newPos);
        this.formData = { ...this.formData, phone: formatted };
        this.prefilledFields.delete('phone');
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
        this.prefilledFields.delete('address');
        const newErrors = { ...this.errors };
        ['streetAddress', 'city', 'state', 'zipCode', 'country'].forEach(
            (f) => delete newErrors[f]
        );
        this.errors = newErrors;
    }

    handleRiskAddressToggle(event) {
        this.riskAddressSameAsBilling = event.target.checked;
        if (this.riskAddressSameAsBilling) {
            this.formData = {
                ...this.formData,
                riskStreetAddress: '',
                riskCity: '',
                riskState: '',
                riskZipCode: '',
                riskCountry: '',
            };
            const newErrors = { ...this.errors };
            ['riskStreetAddress', 'riskCity', 'riskState', 'riskZipCode', 'riskCountry'].forEach(
                (f) => delete newErrors[f]
            );
            this.errors = newErrors;
        }
    }

    handleRiskAddressChange(event) {
        const { street, city, province, country, postalCode } = event.detail;
        this.formData = {
            ...this.formData,
            riskStreetAddress: street || '',
            riskCity: city || '',
            riskState: province || '',
            riskZipCode: postalCode || '',
            riskCountry: country || '',
        };
        const newErrors = { ...this.errors };
        ['riskStreetAddress', 'riskCity', 'riskState', 'riskZipCode', 'riskCountry'].forEach(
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

        const requiredFields = [
            { field: 'leadSource', message: 'Please select a lead source' },
            { field: 'insuredName', message: 'Insured name is required' },
            { field: 'streetAddress', message: 'Street address is required' },
            { field: 'city', message: 'City is required' },
            { field: 'state', message: 'State/province is required' },
            { field: 'zipCode', message: 'ZIP code is required' },
            { field: 'country', message: 'Country is required' },
            { field: 'email', message: 'Email address is required' },
            { field: 'phone', message: 'Phone number is required' },
            { field: 'firstName', message: 'First name is required' },
            { field: 'lastName', message: 'Last name is required' },
        ];
        if (!this.riskAddressSameAsBilling) {
            requiredFields.push(
                { field: 'riskStreetAddress', message: 'Risk street address is required' },
                { field: 'riskCity', message: 'Risk city is required' },
                { field: 'riskState', message: 'Risk state/province is required' },
                { field: 'riskZipCode', message: 'Risk ZIP code is required' },
                { field: 'riskCountry', message: 'Risk country is required' }
            );
        }
        const requiredResult = validateRequired(this.formData, requiredFields);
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

        const addressCmps = this.template.querySelectorAll(
            'lightning-input-address'
        );
        addressCmps.forEach((cmp) => {
            if (!cmp.checkValidity()) {
                cmp.reportValidity();
            }
        });
        return isValid;
    }

    // =========================================================================
    // DATA PREPARATION
    // =========================================================================

    preparePayload() {
        const payload = {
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
                riskAddressSameAsBilling: this.riskAddressSameAsBilling,
                firstName: this.formData.firstName,
                lastName: this.formData.lastName,
                email: this.formData.email,
                phone: this.formData.phone,
            },
        };
        if (!this.riskAddressSameAsBilling) {
            payload.accountDetails.riskAddress = {
                street: this.formData.riskStreetAddress,
                city: this.formData.riskCity,
                state: this.formData.riskState,
                postalCode: this.formData.riskZipCode,
                country: this.formData.riskCountry,
            };
        }
        return payload;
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
            riskStreetAddress: '',
            riskCity: '',
            riskState: '',
            riskZipCode: '',
            riskCountry: '',
            firstName: '',
            lastName: '',
            email: '',
            phone: '',
        };
        this.errors = {};
        this.hasAttemptedSave = false;
        this.prefilledFields = new Set();
        this.duplicateAccounts = [];
        this.showDuplicateWarning = false;
        this._skipDuplicateCheck = false;
        this._allowDuplicates = false;
        this.riskAddressSameAsBilling = true;
    }

    showFileError(message) {
        this.parsingError = message;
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
