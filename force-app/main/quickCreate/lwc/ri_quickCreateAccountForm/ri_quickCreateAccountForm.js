/**
 * Quick Create Account Form Component
 *
 * Handles account creation with Personal and Commercial tabs.
 *
 * @module ri_quickCreateAccountForm
 */

import { LightningElement, api, track } from 'lwc';
import getSourceOptions from '@salesforce/apex/RI_QuickCreateAccountFormController.getSourceOptions';
import getIndustryOptions from '@salesforce/apex/RI_QuickCreateAccountFormController.getIndustryOptions';
import searchUsers from '@salesforce/apex/RI_QuickCreateAccountFormController.searchUsers';
import validateEmail from '@salesforce/apex/RI_QuickCreateAccountFormController.validateEmail';
import createAccount from '@salesforce/apex/RI_QuickCreateAccountFormController.createAccount';

const ACCOUNT_TYPE_PERSONAL = 'Personal';
const ACCOUNT_TYPE_COMMERCIAL = 'Commercial';
const DEBOUNCE_DELAY_MS = 500;

export default class Ri_quickCreateAccountForm extends LightningElement {

    @api accountType = ACCOUNT_TYPE_PERSONAL;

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

    @track sourceOptions = [];
    @track industryOptions = [];
    @track userSearchResults = [];

    @track formData = {
        source: '',
        firstName: '',
        lastName: '',
        email: '',
        phone: '',
        industry: '',
        assignedTo: '',
        assignedToName: '',
        street: '',
        city: '',
        state: '',
        postalCode: '',
        copyAddress: false
    };

    @track errors = {};
    @track emailValidation = {
        isValid: true,
        message: ''
    };

    @track isSearchingUsers = false;
    @track showUserDropdown = false;
    @track isProcessing = false;
    @track hasAttemptedSave = false;

    _initialData = null;
    _emailDebounceTimer = null;
    _userSearchDebounceTimer = null;

    connectedCallback() {
        this.loadPicklistOptions();
    }

    disconnectedCallback() {
        this.clearAllTimers();
    }

    get isPersonal() {
        return this.accountType === ACCOUNT_TYPE_PERSONAL;
    }

    get isCommercial() {
        return this.accountType === ACCOUNT_TYPE_COMMERCIAL;
    }

    get emailInputClass() {
        return this.emailValidation.isValid ? 'form-input' : 'form-input error';
    }

    get showEmailWarning() {
        return !this.emailValidation.isValid && this.emailValidation.message;
    }

    get isSaveDisabled() {
        return this.isProcessing;
    }

    get personalTabClass() {
        return this.accountType === ACCOUNT_TYPE_PERSONAL ? 'active' : '';
    }

    get commercialTabClass() {
        return this.accountType === ACCOUNT_TYPE_COMMERCIAL ? 'active' : '';
    }

    get showNoUsersMessage() {
        return this.userSearchResults.length === 0 &&
               this.formData.assignedToName &&
               this.formData.assignedToName.length >= 2;
    }

    get showUserResults() {
        return !this.isSearchingUsers;
    }

    get addressLabel() {
        return this.isPersonal ? 'Mailing Address' : 'Physical Address';
    }

    // Error display getters - only show after save attempt
    get showSourceError() {
        return this.hasAttemptedSave && this.errors.source;
    }

    get showFirstNameError() {
        return this.hasAttemptedSave && this.errors.firstName;
    }

    get showLastNameError() {
        return this.hasAttemptedSave && this.errors.lastName;
    }

    get showEmailError() {
        return this.hasAttemptedSave && this.errors.email;
    }

    get showPhoneError() {
        return this.hasAttemptedSave && this.errors.phone;
    }

    get showIndustryError() {
        return this.hasAttemptedSave && this.errors.industry;
    }

    get showAssignedToError() {
        return this.hasAttemptedSave && this.errors.assignedTo;
    }

    get showStreetError() {
        return this.hasAttemptedSave && this.errors.street;
    }

    get showCityError() {
        return this.hasAttemptedSave && this.errors.city;
    }

    get showStateError() {
        return this.hasAttemptedSave && this.errors.state;
    }

    get showPostalCodeError() {
        return this.hasAttemptedSave && this.errors.postalCode;
    }

    async loadPicklistOptions() {
        try {
            this.sourceOptions = await getSourceOptions();
            if (this.isCommercial) {
                this.industryOptions = await getIndustryOptions();
            }
        } catch (error) {
            this.handleError(error, 'Error loading options');
        }
    }

    handleTabChange(event) {
        const selectedType = event.currentTarget.dataset.type;
        if (selectedType !== this.accountType) {
            const preservedFirstName = this.formData.firstName;
            const preservedLastName = this.formData.lastName;

            this.accountType = selectedType;
            this.loadPicklistOptions();
            this.resetForm();

            this.formData.firstName = preservedFirstName;
            this.formData.lastName = preservedLastName;
        }
    }

    handleInputChange(event) {
        const field = event.target.dataset.field;
        const value = event.target.type === 'checkbox'
            ? event.target.checked
            : event.target.value;

        this.formData[field] = value;

        // Clear error when user starts typing
        if (this.errors[field]) {
            this.errors[field] = '';
        }

        if (field === 'email') {
            this.validateEmailDebounced(value);
        }
    }

    validateEmailDebounced(email) {
        this.clearEmailDebounceTimer();

        if (!email || email.length < 3) {
            this.emailValidation = { isValid: true, message: '' };
            return;
        }

        this._emailDebounceTimer = setTimeout(() => {
            this.performEmailValidation(email);
        }, DEBOUNCE_DELAY_MS);
    }

    async performEmailValidation(email) {
        try {
            const result = await validateEmail({ email });
            this.emailValidation = {
                isValid: result.isValid,
                message: result.messages && result.messages.length > 0 ? result.messages[0] : ''
            };
        } catch (error) {
            // Silently handle validation errors
        }
    }

    handleUserSearch(event) {
        const searchTerm = event.target.value;
        this.formData.assignedToName = searchTerm;
        this.formData.assignedTo = '';
        this.showUserDropdown = false;

        if (this.errors.assignedTo) {
            this.errors.assignedTo = '';
        }

        if (!searchTerm || searchTerm.length < 2) {
            this.userSearchResults = [];
            return;
        }

        this.clearUserSearchDebounceTimer();
        this.isSearchingUsers = true;
        this.showUserDropdown = true;

        this._userSearchDebounceTimer = setTimeout(() => {
            this.performUserSearch(searchTerm);
        }, DEBOUNCE_DELAY_MS);
    }

    async performUserSearch(searchTerm) {
        try {
            const results = await searchUsers({ searchTerm });
            this.userSearchResults = results;
        } catch (error) {
            this.userSearchResults = [];
            this.handleError(error, 'Error searching users');
        } finally {
            this.isSearchingUsers = false;
        }
    }

    handleUserSelect(event) {
        const userId = event.currentTarget.dataset.id;
        const user = this.userSearchResults.find(u => u.id === userId);

        if (user) {
            this.formData.assignedTo = user.id;
            this.formData.assignedToName = user.name;
            this.showUserDropdown = false;
            this.userSearchResults = [];
            this.errors.assignedTo = '';
        }
    }

    handleUserInputBlur() {
        setTimeout(() => {
            this.showUserDropdown = false;
        }, 200);
    }

    handleContentScroll(event) {
        event.stopPropagation();
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    async handleSave() {
        this.hasAttemptedSave = true;

        if (!this.validateForm()) {
            return;
        }

        this.isProcessing = true;

        try {
            const accountData = {
                firstName: this.formData.firstName,
                lastName: this.formData.lastName,
                phone: this.formData.phone,
                email: this.formData.email,
                source: this.formData.source,
                assignedTo: this.formData.assignedTo,
                street: this.formData.street,
                city: this.formData.city,
                state: this.formData.state,
                postalCode: this.formData.postalCode,
                copyAddress: this.formData.copyAddress
            };

            if (this.isCommercial && this.formData.industry) {
                accountData.industry = this.formData.industry;
            }

            const result = await createAccount({
                accountData: accountData,
                accountType: this.accountType
            });

            this.dispatchEvent(new CustomEvent('accountcreated', {
                detail: {
                    accountId: result.accountId,
                    accountName: result.accountName
                }
            }));
        } catch (error) {
            this.handleError(error, 'Error creating account');
        } finally {
            this.isProcessing = false;
        }
    }

    validateForm() {
        this.errors = {};
        let isValid = true;

        if (!this.formData.source) {
            this.errors.source = 'Source is required';
            isValid = false;
        }

        if (!this.formData.firstName) {
            this.errors.firstName = 'First Name is required';
            isValid = false;
        }

        if (!this.formData.lastName) {
            this.errors.lastName = 'Last Name is required';
            isValid = false;
        }

        if (!this.formData.email) {
            this.errors.email = 'Email is required';
            isValid = false;
        }

        if (!this.formData.phone) {
            this.errors.phone = 'Phone Number is required';
            isValid = false;
        }

        if (!this.formData.assignedTo) {
            this.errors.assignedTo = 'Assigned To is required';
            isValid = false;
        }

        if (!this.formData.street) {
            this.errors.street = 'Street is required';
            isValid = false;
        }

        if (!this.formData.city) {
            this.errors.city = 'City is required';
            isValid = false;
        }

        if (!this.formData.state) {
            this.errors.state = 'State is required';
            isValid = false;
        }

        if (!this.formData.postalCode) {
            this.errors.postalCode = 'Zip Code is required';
            isValid = false;
        }

        if (this.isCommercial && !this.formData.industry) {
            this.errors.industry = 'Industry Type is required';
            isValid = false;
        }

        return isValid;
    }

    prefillFormData(data) {
        if (data.firstName) {
            this.formData.firstName = data.firstName;
        }
        if (data.lastName) {
            this.formData.lastName = data.lastName;
        }
        if (data.accountName && !this.formData.firstName && !this.formData.lastName) {
            const nameParts = data.accountName.split(' ');
            if (nameParts.length > 0) {
                this.formData.firstName = nameParts[0];
            }
            if (nameParts.length > 1) {
                this.formData.lastName = nameParts.slice(1).join(' ');
            }
        }
    }

    resetForm() {
        this.formData = {
            source: '',
            firstName: '',
            lastName: '',
            email: '',
            phone: '',
            industry: '',
            assignedTo: '',
            assignedToName: '',
            street: '',
            city: '',
            state: '',
            postalCode: '',
            copyAddress: false
        };
        this.errors = {};
        this.emailValidation = { isValid: true, message: '' };
        this.userSearchResults = [];
        this.showUserDropdown = false;
        this.hasAttemptedSave = false;
    }

    handleError(error, contextMessage) {
        const errorMessage = error?.body?.message || error?.message || 'Unknown error';
        // eslint-disable-next-line no-console
        console.error(contextMessage, errorMessage);
    }

    clearEmailDebounceTimer() {
        if (this._emailDebounceTimer) {
            clearTimeout(this._emailDebounceTimer);
            this._emailDebounceTimer = null;
        }
    }

    clearUserSearchDebounceTimer() {
        if (this._userSearchDebounceTimer) {
            clearTimeout(this._userSearchDebounceTimer);
            this._userSearchDebounceTimer = null;
        }
    }

    clearAllTimers() {
        this.clearEmailDebounceTimer();
        this.clearUserSearchDebounceTimer();
    }
}
