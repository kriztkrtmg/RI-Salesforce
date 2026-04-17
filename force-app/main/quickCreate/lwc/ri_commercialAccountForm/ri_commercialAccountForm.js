/**
 * Commercial Account Form Component
 *
 * Commercial Lines account creation form with document upload placeholder,
 * business information fields (with Lead Source dependent fields),
 * physical address (lightning-input-address), and contact information.
 *
 * @module ri_commercialAccountForm
 */
import { LightningElement, api, track, wire } from 'lwc';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import ACCOUNT_OBJECT from '@salesforce/schema/Account';
import LEAD_SOURCE_FIELD from '@salesforce/schema/Account.VRNA__Referral_Source__c';
import createCommercialAccount from '@salesforce/apex/RI_QuickCreateController.createCommercialAccount';
import checkDuplicateAccount from '@salesforce/apex/RI_QuickCreateController.checkDuplicateAccount';
import updateAccountNaics from '@salesforce/apex/RI_NaicsLookupController.updateAccountNaics';

import {
    CUSTOMER_ACCOUNT_FILTER,
    PARTNER_ACCOUNT_FILTER,
    isValidEmail,
    isValidPhone,
    isValidFein,
    validateRequired,
    validateConditionalFields,
    formatPhone,
    getPhoneCursorPosition,
    formatFein,
    transformDuplicateAccount,
    scrollToFirstError,
    scrollToSuccessBanner,
    extractAuraError,
    getInputClass,
    normalizeCountry,
} from 'c/ri_quickCreateUtils';

export default class Ri_commercialAccountForm extends LightningElement {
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

    @api
    get documentPrefillData() {
        return this._documentPrefillData;
    }
    set documentPrefillData(value) {
        this._documentPrefillData = value;
        if (value && value._prefillId !== this._lastPrefillId) {
            this._lastPrefillId = value._prefillId;
            this.handlePreFillData(value);
        }
    }

    // =========================================================================
    // TRACKED STATE PROPERTIES
    // =========================================================================

    @track formData = {
        leadSource: '',
        customerAccountId: '',
        partnerAccountId: '',
        businessName: '',
        dateBusinessStarted: '',
        businessPhone: '',
        naicsCode: '',
        naicsDescription: '',
        naicsSicCode: '',
        naicsIndustryTitle: '',
        fein: '',
        descriptionOfOperations: '',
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
    @track searchPrefilledFields = new Set();
    @track duplicateAccounts = [];
    @track showDuplicateWarning = false;
    @track submitError = '';
    @track submitSuccess = '';

    // =========================================================================
    // PREFILL HELPERS
    // =========================================================================

    _isFieldPrefilled(field) {
        return (
            this.prefilledFields.has(field) ||
            this.searchPrefilledFields.has(field)
        );
    }

    _getHelperText(field) {
        if (this.searchPrefilledFields.has(field)) {
            return '\u26A1 Prefilled from the search text';
        }
        return '\u26A1 Pre-filled from parsed document';
    }

    _clearPrefillIfChanged(field, newValue) {
        const oldValue = this.formData[field] || '';
        if (newValue !== oldValue) {
            this.prefilledFields.delete(field);
            this.searchPrefilledFields.delete(field);
        }
    }

    // =========================================================================
    // PRIVATE PROPERTIES
    // =========================================================================

    _initialData = null;
    _documentPrefillData = null;
    _lastPrefillId = null;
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
            const rtName = 'Business Account - Suspect / Prospect';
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
        let cls = getInputClass(
            this.hasAttemptedSave,
            this.errors,
            'leadSource',
            'form-select'
        );
        if (this.formData.leadSource) {
            cls += ' has-value';
        }
        return cls;
    }

    get businessNameInputClass() {
        return getInputClass(
            this.hasAttemptedSave,
            this.errors,
            'businessName',
            'form-input'
        );
    }

    get businessPhoneInputClass() {
        return getInputClass(
            this.hasAttemptedSave,
            this.errors,
            'businessPhone',
            'form-input'
        );
    }

    get naicsInitialValue() {
        if (this.formData.naicsCode) {
            return {
                naicsCode: this.formData.naicsCode,
                description: this.formData.naicsDescription || '',
                sicCode: this.formData.naicsSicCode || '',
                nationalIndustryTitle: this.formData.naicsIndustryTitle || '',
            };
        }
        return null;
    }

    get feinInputClass() {
        return getInputClass(
            this.hasAttemptedSave,
            this.errors,
            'fein',
            'form-input'
        );
    }

    get descriptionOfOperationsInputClass() {
        return getInputClass(
            this.hasAttemptedSave,
            this.errors,
            'descriptionOfOperations',
            'form-input'
        );
    }

    get firstNameInputClass() {
        return getInputClass(
            this.hasAttemptedSave,
            this.errors,
            'firstName',
            'form-input'
        );
    }

    get lastNameInputClass() {
        return getInputClass(
            this.hasAttemptedSave,
            this.errors,
            'lastName',
            'form-input'
        );
    }

    get emailInputClass() {
        return getInputClass(
            this.hasAttemptedSave,
            this.errors,
            'email',
            'form-input'
        );
    }

    get phoneInputClass() {
        return getInputClass(
            this.hasAttemptedSave,
            this.errors,
            'phone',
            'form-input'
        );
    }

    // =========================================================================
    // COMPUTED PROPERTIES - HAS-VALUE CLASSES (Lightning components)
    // =========================================================================

    get customerPickerFieldClass() {
        return 'form-field record-picker-field';
    }

    get customerPickerInputClass() {
        return this.formData.customerAccountId
            ? 'picker-input-wrapper has-value'
            : 'picker-input-wrapper';
    }

    get partnerPickerFieldClass() {
        return 'form-field record-picker-field';
    }

    get partnerPickerInputClass() {
        return this.formData.partnerAccountId
            ? 'picker-input-wrapper has-value'
            : 'picker-input-wrapper';
    }

    get datePickerFieldClass() {
        const prefill = this._isFieldPrefilled('dateBusinessStarted')
            ? ' prefilled-field'
            : '';
        const hasVal = this.formData.dateBusinessStarted ? ' has-value' : '';
        return 'form-field date-picker-field' + prefill + hasVal;
    }

    get naicsWrapperClass() {
        const prefill = this._isFieldPrefilled('naicsCode')
            ? ' prefilled-field'
            : '';
        const hasVal = this.formData.naicsCode ? ' has-value' : '';
        return 'form-field naics-field' + prefill + hasVal;
    }

    get addressWrapperClass() {
        const prefill = this._isFieldPrefilled('address')
            ? ' prefilled-field'
            : '';
        const hasVal = this.formData.streetAddress ? ' has-value' : '';
        return 'address-container' + prefill + hasVal;
    }

    // =========================================================================
    // COMPUTED PROPERTIES - PREFILLED FIELD WRAPPER CLASSES
    // =========================================================================

    get businessNameFieldClass() {
        return this._isFieldPrefilled('businessName')
            ? 'form-field prefilled-field'
            : 'form-field';
    }
    get businessPhoneFieldClass() {
        return this._isFieldPrefilled('businessPhone')
            ? 'form-field prefilled-field'
            : 'form-field';
    }
    get feinFieldClass() {
        return this._isFieldPrefilled('fein')
            ? 'form-field prefilled-field'
            : 'form-field';
    }
    get descriptionOfOperationsFieldClass() {
        return this._isFieldPrefilled('descriptionOfOperations')
            ? 'form-field prefilled-field'
            : 'form-field';
    }
    get firstNameFieldClass() {
        return this._isFieldPrefilled('firstName')
            ? 'form-field prefilled-field'
            : 'form-field';
    }
    get lastNameFieldClass() {
        return this._isFieldPrefilled('lastName')
            ? 'form-field prefilled-field'
            : 'form-field';
    }
    get emailFieldClass() {
        return this._isFieldPrefilled('email')
            ? 'form-field prefilled-field'
            : 'form-field';
    }
    get phoneFieldClass() {
        return this._isFieldPrefilled('phone')
            ? 'form-field prefilled-field'
            : 'form-field';
    }

    // =========================================================================
    // COMPUTED PROPERTIES - PREFILLED BOOLEAN & HELPER TEXT GETTERS
    // =========================================================================

    get isBusinessNamePrefilled() {
        return this._isFieldPrefilled('businessName');
    }
    get isDateBusinessStartedPrefilled() {
        return this._isFieldPrefilled('dateBusinessStarted');
    }
    get isBusinessPhonePrefilled() {
        return this._isFieldPrefilled('businessPhone');
    }
    get isNaicsCodePrefilled() {
        return this._isFieldPrefilled('naicsCode');
    }
    get isFeinPrefilled() {
        return this._isFieldPrefilled('fein');
    }
    get isDescriptionOfOperationsPrefilled() {
        return this._isFieldPrefilled('descriptionOfOperations');
    }
    get isFirstNamePrefilled() {
        return this._isFieldPrefilled('firstName');
    }
    get isLastNamePrefilled() {
        return this._isFieldPrefilled('lastName');
    }
    get isEmailPrefilled() {
        return this._isFieldPrefilled('email');
    }
    get isPhonePrefilled() {
        return this._isFieldPrefilled('phone');
    }
    get isAddressPrefilled() {
        return this._isFieldPrefilled('address');
    }

    get businessNameHelperText() {
        return this._getHelperText('businessName');
    }
    get dateBusinessStartedHelperText() {
        return this._getHelperText('dateBusinessStarted');
    }
    get businessPhoneHelperText() {
        return this._getHelperText('businessPhone');
    }
    get naicsCodeHelperText() {
        return this._getHelperText('naicsCode');
    }
    get feinHelperText() {
        return this._getHelperText('fein');
    }
    get descriptionOfOperationsHelperText() {
        return this._getHelperText('descriptionOfOperations');
    }
    get firstNameHelperText() {
        return this._getHelperText('firstName');
    }
    get lastNameHelperText() {
        return this._getHelperText('lastName');
    }
    get emailHelperText() {
        return this._getHelperText('email');
    }
    get phoneHelperText() {
        return this._getHelperText('phone');
    }
    get addressHelperText() {
        return this._getHelperText('address');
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
        return {
            ...this.formData,
            _prefilledFields: [...this.prefilledFields],
            _searchPrefilledFields: [...this.searchPrefilledFields],
            _lastPrefillId: this._lastPrefillId,
        };
    }

    @api
    reset() {
        this.resetForm();
    }

    // =========================================================================
    // PREFILL HANDLERS
    // =========================================================================

    handleUndoPrefill(event) {
        const field = event.currentTarget.dataset.field;
        if (field) {
            if (field === 'address') {
                this.formData = {
                    ...this.formData,
                    streetAddress: '',
                    city: '',
                    state: '',
                    zipCode: '',
                    country: '',
                };
            } else if (field === 'naicsCode') {
                this.formData = {
                    ...this.formData,
                    naicsCode: '',
                    naicsDescription: '',
                    naicsSicCode: '',
                    naicsIndustryTitle: '',
                };
            } else {
                this.formData = { ...this.formData, [field]: '' };
            }
            this.prefilledFields.delete(field);
            this.searchPrefilledFields.delete(field);
            // Force reactivity on prefilledFields
            this.prefilledFields = new Set(this.prefilledFields);
        }
    }

    handlePreFillData(data) {
        if (data) {
            this.prefilledFields = new Set();
            if (data.businessName) {
                this.formData.businessName = data.businessName;
                this.prefilledFields.add('businessName');
                this.searchPrefilledFields.delete('businessName');
            }
            if (data.dateBusinessStarted) {
                this.formData.dateBusinessStarted = data.dateBusinessStarted;
                this.prefilledFields.add('dateBusinessStarted');
            }
            if (data.firstName) {
                this.formData.firstName = data.firstName;
                this.prefilledFields.add('firstName');
                this.searchPrefilledFields.delete('firstName');
            }
            if (data.lastName) {
                this.formData.lastName = data.lastName;
                this.prefilledFields.add('lastName');
                this.searchPrefilledFields.delete('lastName');
            }
            if (data.email) {
                this.formData.email = data.email;
                this.prefilledFields.add('email');
            }
            if (data.phone) {
                this.formData.phone = data.phone;
                this.prefilledFields.add('phone');
            }
            if (data.businessPhone) {
                this.formData.businessPhone = data.businessPhone;
                this.prefilledFields.add('businessPhone');
            }
            if (data.naicsCode) {
                this.formData.naicsCode = data.naicsCode;
                this.prefilledFields.add('naicsCode');
            }
            if (data.fein) {
                this.formData.fein = data.fein;
                this.prefilledFields.add('fein');
            }
            if (data.descriptionOfOperations) {
                this.formData.descriptionOfOperations =
                    data.descriptionOfOperations;
                this.prefilledFields.add('descriptionOfOperations');
            }
            if (data.address) {
                this.formData.streetAddress = data.address.street || '';
                this.formData.city = data.address.city || '';
                this.formData.state = data.address.state || '';
                this.formData.zipCode = data.address.zipCode || '';
                this.formData.country = normalizeCountry(data.address.country);
                if (data.address.street) this.prefilledFields.add('address');
            }
            this.searchPrefilledFields = new Set(this.searchPrefilledFields);
            this.formData = { ...this.formData };
        }
    }

    // =========================================================================
    // FORM FIELD HANDLERS
    // =========================================================================

    handleInputChange(event) {
        const field = event.target.dataset.field;
        const value = event.target.value;
        this._clearPrefillIfChanged(field, value);
        this.formData = { ...this.formData, [field]: value };
        if (this.errors[field]) {
            this.errors = { ...this.errors, [field]: '' };
        }
    }

    handleDateBusinessStartedChange(event) {
        const value = event.detail.value || '';
        this._clearPrefillIfChanged('dateBusinessStarted', value);
        this.formData = { ...this.formData, dateBusinessStarted: value };
        if (this.errors.dateBusinessStarted) {
            this.errors = { ...this.errors, dateBusinessStarted: '' };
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
        this._clearPrefillIfChanged('phone', formatted);
        this.formData = { ...this.formData, phone: formatted };
        if (this.errors.phone) {
            this.errors = { ...this.errors, phone: '' };
        }
    }

    handleBusinessPhoneInput(event) {
        const input = event.target;
        const cursorPos = input.selectionStart;
        const prevValue = input.value;
        const formatted = formatPhone(prevValue);
        input.value = formatted;
        const newPos = getPhoneCursorPosition(prevValue, formatted, cursorPos);
        input.setSelectionRange(newPos, newPos);
        this._clearPrefillIfChanged('businessPhone', formatted);
        this.formData = { ...this.formData, businessPhone: formatted };
        if (this.errors.businessPhone) {
            this.errors = { ...this.errors, businessPhone: '' };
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

    handleFEINChange(event) {
        const input = event.target;
        const cursorPos = input.selectionStart;
        const prevValue = input.value;
        const formatted = formatFein(prevValue);
        input.value = formatted;
        const newPos = getPhoneCursorPosition(prevValue, formatted, cursorPos);
        input.setSelectionRange(newPos, newPos);
        this._clearPrefillIfChanged('fein', formatted);
        this.formData = { ...this.formData, fein: formatted };
        if (this.errors.fein) {
            this.errors = { ...this.errors, fein: '' };
        }
    }

    handleNaicsSelected(event) {
        const { naicsCode, description, sicCode, nationalIndustryTitle } =
            event.detail;
        this.formData = {
            ...this.formData,
            naicsCode: naicsCode || '',
            naicsDescription: description || '',
            naicsSicCode: sicCode || '',
            naicsIndustryTitle: nationalIndustryTitle || '',
        };
        if (this.errors.naicsCode) {
            this.errors = { ...this.errors, naicsCode: '' };
        }
    }

    handleNaicsCleared() {
        this.formData = {
            ...this.formData,
            naicsCode: '',
            naicsDescription: '',
            naicsSicCode: '',
            naicsIndustryTitle: '',
        };
    }

    handleAddressChange(event) {
        const { street, city, province, country, postalCode } = event.detail;
        const newStreet = street || '';
        const newCity = city || '';
        const newState = province || '';
        const newZip = postalCode || '';
        const newCountry = country || '';
        const addressChanged =
            newStreet !== this.formData.streetAddress ||
            newCity !== this.formData.city ||
            newState !== this.formData.state ||
            newZip !== this.formData.zipCode ||
            newCountry !== this.formData.country;
        if (addressChanged) {
            this.prefilledFields.delete('address');
            this.searchPrefilledFields.delete('address');
        }
        this.formData = {
            ...this.formData,
            streetAddress: newStreet,
            city: newCity,
            state: newState,
            zipCode: newZip,
            country: newCountry,
        };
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
                    companyName: this.formData.businessName,
                    email: this.formData.email,
                    phone: this.formData.businessPhone,
                    department: 'Commercial',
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
            const result = await createCommercialAccount({ payload });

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

            if (this.formData.naicsCode) {
                await this.updateAccountNaicsData(result.accountId);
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
                            accountType: 'Commercial',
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
                        accountType: 'Commercial',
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
            { field: 'businessName', message: 'Business name is required' },
            {
                field: 'dateBusinessStarted',
                message: 'Please enter the date the business started',
            },
            {
                field: 'businessPhone',
                message: 'Business phone number is required',
            },
            { field: 'naicsCode', message: 'Please select a NAICS code' },
            {
                field: 'descriptionOfOperations',
                message: 'Description of operations is required',
            },
            { field: 'email', message: 'Email address is required' },
            { field: 'phone', message: 'Phone number is required' },
        ];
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

        // FEIN format validation
        if (this.formData.fein && !isValidFein(this.formData.fein)) {
            this.errors.fein =
                'Enter a valid FEIN in XX-XXXXXXX format (e.g., 12-3456789)';
            isValid = false;
        }

        // Email format validation
        if (
            this.formData.email &&
            this.formData.email.trim() &&
            !isValidEmail(this.formData.email)
        ) {
            this.errors.email =
                'Enter a valid email address (e.g., name@example.com)';
            isValid = false;
        }

        // Phone format validation
        if (
            this.formData.phone &&
            this.formData.phone.trim() &&
            !isValidPhone(this.formData.phone)
        ) {
            this.errors.phone =
                'Enter a valid 10-digit phone number (e.g., 212-555-1234)';
            isValid = false;
        }

        // Business phone format validation
        if (
            this.formData.businessPhone &&
            !isValidPhone(this.formData.businessPhone)
        ) {
            this.errors.businessPhone =
                'Enter a valid 10-digit phone number (e.g., 212-555-1234)';
            isValid = false;
        }

        // Validate address via lightning-input-address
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
            department: 'Commercial',
            allowDuplicates: this._allowDuplicates || false,
            accountDetails: {
                businessName: this.formData.businessName,
                leadSource: this.formData.leadSource,
                selectedCustomerId: this.formData.customerAccountId || null,
                selectedPartnerId: this.formData.partnerAccountId || null,
                dateBusinessStarted: this.formData.dateBusinessStarted,
                businessPhone: this.formData.businessPhone,
                naicsCode: this.formData.naicsCode,
                fein: this.formData.fein,
                descriptionOfOperations: this.formData.descriptionOfOperations,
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
            const sanitizedData = { ...data };
            const isFromSearch = sanitizedData._isFromSearch;
            const savedPrefilled = sanitizedData._prefilledFields;
            const savedSearchPrefilled = sanitizedData._searchPrefilledFields;
            const savedPrefillId = sanitizedData._lastPrefillId;
            delete sanitizedData._isFromSearch;
            delete sanitizedData._prefilledFields;
            delete sanitizedData._searchPrefilledFields;
            delete sanitizedData._lastPrefillId;

            // Restore prefill ID so documentPrefillData setter won't re-apply
            if (savedPrefillId) {
                this._lastPrefillId = savedPrefillId;
            }

            // Restore persisted prefill state from tab switch
            if (savedPrefilled && savedPrefilled.length > 0) {
                this.prefilledFields = new Set(savedPrefilled);
            }
            if (savedSearchPrefilled && savedSearchPrefilled.length > 0) {
                this.searchPrefilledFields = new Set(savedSearchPrefilled);
            } else if (isFromSearch) {
                const searchFields = new Set();
                if (sanitizedData.businessName)
                    searchFields.add('businessName');
                if (sanitizedData.firstName) searchFields.add('firstName');
                if (sanitizedData.lastName) searchFields.add('lastName');
                this.searchPrefilledFields = searchFields;
            }

            this.formData = { ...this.formData, ...sanitizedData };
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
            businessName: '',
            dateBusinessStarted: '',
            businessPhone: '',
            naicsCode: '',
            naicsDescription: '',
            naicsSicCode: '',
            naicsIndustryTitle: '',
            fein: '',
            descriptionOfOperations: '',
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
        this.searchPrefilledFields = new Set();
        this.duplicateAccounts = [];
        this.showDuplicateWarning = false;
        this._skipDuplicateCheck = false;
        this._allowDuplicates = false;
        this.riskAddressSameAsBilling = true;
    }

    handleError(error, contextMessage) {
        const errorMessage = extractAuraError(error);
        // eslint-disable-next-line no-console
        console.error(contextMessage, errorMessage);
        this.submitError = errorMessage;
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => scrollToFirstError(this.template), 0);
    }

    async updateAccountNaicsData(accountId) {
        try {
            const request = {
                recordId: accountId,
                naicsCode: this.formData.naicsCode,
                naicsDescription: this.formData.naicsDescription || null,
                sicCode: this.formData.naicsSicCode || null,
                nationalIndustryTitle: this.formData.naicsIndustryTitle || null,
            };
            await updateAccountNaics({ request });
        } catch (error) {
            // Keep account creation flow consistent with Quick Submission:
            // proceed, but notify that NAICS sync failed.
            const errorMessage = extractAuraError(error);
            this.submitError =
                'Account created, but NAICS update failed: ' + errorMessage;
        }
    }
}
