/**
 * Commercial Account Create LWC
 * 
 * JIRA: VRNA-9784
 * Author: Renegade Engineering
 * Date: 2026-01-29
 * 
 * @description Modal component for creating Commercial Accounts with primary contacts
 *              in the Quick Create flow. Features single-page form with business info,
 *              address lookup, and contact information per new design.
 */
import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';

// Apex methods
import createCommercialAccount from '@salesforce/apex/RI_CommercialAccountCreationController.createCommercialAccount';
import getLeadSourceOptions from '@salesforce/apex/RI_CommercialAccountCreationController.getLeadSourceOptions';
import getAddressesForTerm from '@salesforce/apex/RI_QuotingPicklistController.getAddressesForTerm';
import getPlaceDetails from '@salesforce/apex/RI_QuotingQuestionHelper.getPlaceDetails';

// FEIN formatting pattern
const FEIN_PATTERN = /^(\d{2})-?(\d{7})$/;
const ADDRESS_SEARCH_DELAY = 500;

export default class CommercialAccountCreate extends NavigationMixin(LightningElement) {
    // ============================================================================
    // Public API Properties
    // ============================================================================
    
    @api showModal = false;
    @api prefillBusinessName = '';
    @api prefillFirstName = '';
    @api prefillLastName = '';
    
    // ============================================================================
    // Tracked Properties
    // ============================================================================
    
    @track formData = {
        // Lead Information
        leadSource: '',
        partnerName: '',
        
        // Business Information
        businessName: '',
        dateBusinessStarted: null,
        businessPhone: '',
        naicsCode: '',
        naicsDescription: '',
        sicCode: '',
        nationalIndustryTitle: '',
        fein: '',
        
        // Address Information
        billingStreet: '',
        billingCity: '',
        billingState: '',
        billingPostalCode: '',
        billingCountry: 'US',
        
        // Contact Information
        contactFirstName: '',
        contactLastName: '',
        contactEmail: '',
        contactPhone: ''
    };
    
    @track duplicateWarning = false;
    @track duplicateAccounts = [];
    @track isLoading = false;
    @track validationErrors = {};
    
    // Picklist options
    leadSourceOptions = [];
    streetAddressOptions = [];
    
    // Address lookup state
    @track addressSearchKey = '';
    @track addressResults = [];
    @track showAddressResults = false;
    @track isAddressSearchLoading = false;
    addressSearchTimeout;
    addressBlurTimeout;
    
    // ============================================================================
    // Wire Adapters
    // ============================================================================
    
    @wire(getLeadSourceOptions)
    wiredLeadSources({ error, data }) {
        if (data) {
            this.leadSourceOptions = data;
            // Set default to "Referral Partner" equivalent
            const referralPartner = data.find(opt => 
                opt.value === 'Partner Referral' || opt.value === 'Referral'
            );
            if (referralPartner && !this.formData.leadSource) {
                this.formData = { ...this.formData, leadSource: referralPartner.value };
            }
        } else if (error) {
            this.handleError('Error loading lead sources', error);
        }
    }
    
    // ============================================================================
    // Lifecycle Hooks
    // ============================================================================
    
    connectedCallback() {
        // Apply prefill values if provided
        if (this.prefillBusinessName) {
            this.formData.businessName = this.prefillBusinessName;
        }
        if (this.prefillFirstName) {
            this.formData.contactFirstName = this.prefillFirstName;
        }
        if (this.prefillLastName) {
            this.formData.contactLastName = this.prefillLastName;
        }
    }

    disconnectedCallback() {
        if (this.addressSearchTimeout) {
            clearTimeout(this.addressSearchTimeout);
        }
        if (this.addressBlurTimeout) {
            clearTimeout(this.addressBlurTimeout);
        }
    }
    
    // ============================================================================
    // Computed Properties
    // ============================================================================
    
    get modalClass() {
        return this.showModal ? 'slds-modal slds-fade-in-open slds-modal_large' : 'slds-modal';
    }
    
    get backdropClass() {
        return this.showModal ? 'slds-backdrop slds-backdrop_open' : 'slds-backdrop';
    }
    
    get isSaveDisabled() {
        return this.isLoading;
    }
    
    get hasDuplicates() {
        return this.duplicateAccounts && this.duplicateAccounts.length > 0;
    }
    
    get showForm() {
        return !this.duplicateWarning;
    }
    
    get addressLookupContainerClass() {
        return this.showAddressResults ? 'lookup-input-container slds-is-open' : 'lookup-input-container';
    }
    
    // ============================================================================
    // Event Handlers - Tabs
    // ============================================================================
    
    handleTabClick(event) {
        const tabName = event.currentTarget.dataset.tab;
        if (tabName === 'personal') {
            // Dispatch event to switch to Personal Account Create
            this.dispatchEvent(new CustomEvent('switchtab', {
                detail: { tab: 'personal' }
            }));
        }
    }
    
    handleClose() {
        this.resetForm();
        this.dispatchEvent(new CustomEvent('cancel'));
    }
    
    // ============================================================================
    // Event Handlers - File Upload (UI Only for now)
    // ============================================================================
    
    handleDragOver(event) {
        event.preventDefault();
        event.currentTarget.classList.add('drag-over');
    }
    
    handleDragLeave(event) {
        event.currentTarget.classList.remove('drag-over');
    }
    
    handleFileDrop(event) {
        event.preventDefault();
        event.currentTarget.classList.remove('drag-over');
        // File handling to be implemented in future iteration
        this.showInfoToast('Info', 'Document pre-fill feature coming soon.');
    }
    
    handleBrowseFiles() {
        const fileInput = this.template.querySelector('.file-input');
        if (fileInput) {
            fileInput.click();
        }
    }
    
    handleFileChange(event) {
        // File handling to be implemented in future iteration
        if (event.target.files && event.target.files.length > 0) {
            this.showInfoToast('Info', 'Document pre-fill feature coming soon.');
        }
    }
    
    // ============================================================================
    // Event Handlers - Form Fields
    // ============================================================================
    
    handleFieldChange(event) {
        const field = event.target.dataset.field;
        let value = event.target.value;
        
        // Handle number fields
        if (event.target.type === 'number') {
            value = value ? parseInt(value, 10) : null;
        }
        
        this.formData = { ...this.formData, [field]: value };
        
        // Clear validation error for this field
        if (this.validationErrors[field]) {
            this.validationErrors = { ...this.validationErrors, [field]: null };
        }
    }
    
    handleFEINChange(event) {
        let value = event.target.value;
        
        // Remove non-digits
        const digitsOnly = value.replace(/\D/g, '');
        
        // Format as XX-XXXXXXX
        if (digitsOnly.length >= 2) {
            value = digitsOnly.substring(0, 2) + '-' + digitsOnly.substring(2, 9);
        } else {
            value = digitsOnly;
        }
        
        this.formData = { ...this.formData, fein: value };
        event.target.value = value;
        
        // Clear validation error
        if (this.validationErrors.fein) {
            this.validationErrors = { ...this.validationErrors, fein: null };
        }
    }
    
    // ============================================================================
    // Event Handlers - NAICS Code
    // ============================================================================
    
    handleNaicsSelected(event) {
        const naicsData = event.detail;
        this.formData = {
            ...this.formData,
            naicsCode: naicsData.naicsCode,
            naicsDescription: naicsData.description,
            sicCode: naicsData.sicCode,
            nationalIndustryTitle: naicsData.nationalIndustryTitle
        };
    }
    
    handleNaicsClear() {
        this.formData = {
            ...this.formData,
            naicsCode: '',
            naicsDescription: '',
            sicCode: '',
            nationalIndustryTitle: ''
        };
    }
    
    // ============================================================================
    // Event Handlers - Address Lookup
    // ============================================================================
    
    handleAddressSearch(event) {
        const searchKey = event.target.value;
        this.addressSearchKey = searchKey;
        
        // Clear previous timeout
        if (this.addressSearchTimeout) {
            clearTimeout(this.addressSearchTimeout);
        }
        
        // If empty search, clear results
        if (!searchKey || searchKey.length < 4) {
            this.addressResults = [];
            this.showAddressResults = false;
            return;
        }
        
        // Debounce search
        this.addressSearchTimeout = setTimeout(() => {
            this.performAddressSearch(searchKey);
        }, ADDRESS_SEARCH_DELAY);
    }
    
    async performAddressSearch(searchKey) {
        this.isAddressSearchLoading = true;
        
        try {
            const results = await getAddressesForTerm({ searchTerm: searchKey });
            this.addressResults = results || [];
            this.showAddressResults = this.addressResults.length > 0;
        } catch (error) {
            this.handleError('Error searching addresses', error);
            this.addressResults = [];
            this.showAddressResults = false;
        } finally {
            this.isAddressSearchLoading = false;
        }
    }
    
    handleAddressFocus() {
        if (this.addressResults && this.addressResults.length > 0) {
            this.showAddressResults = true;
        }
        if (this.addressBlurTimeout) {
            clearTimeout(this.addressBlurTimeout);
        }
    }
    
    handleAddressBlur() {
        // Delay hiding to allow click event
        this.addressBlurTimeout = setTimeout(() => {
            this.showAddressResults = false;
        }, 300);
    }
    
    async handleAddressSelect(event) {
        const placeId = event.currentTarget.dataset.id;
        const selectedAddress = this.addressResults.find(addr => addr.value === placeId);
        
        if (selectedAddress) {
            this.addressSearchKey = selectedAddress.label;
        }
        
        this.showAddressResults = false;
        this.isAddressSearchLoading = true;
        
        try {
            const details = await getPlaceDetails({ placeId: placeId });
            
            // Update form with address details
            // Map country name to ISO code if needed
            let countryCode = details.country || 'US';
            if (countryCode === 'United States' || countryCode === 'USA') {
                countryCode = 'US';
            }
            
            this.formData = {
                ...this.formData,
                billingStreet: details.street || '',
                billingCity: details.city || '',
                billingState: details.stateCode || '',
                billingPostalCode: details.postalCode || '',
                billingCountry: countryCode
            };
            
            // Update street address options for the dropdown
            this.streetAddressOptions = [
                { label: details.street, value: details.street }
            ];
            
        } catch (error) {
            this.handleError('Error getting address details', error);
        } finally {
            this.isAddressSearchLoading = false;
        }
    }
    
    // ============================================================================
    // Event Handlers - Actions
    // ============================================================================
    
    handleSave() {
        // Clear previous duplicate warning
        this.duplicateWarning = false;
        this.duplicateAccounts = [];
        
        // Validate form
        if (!this.validateForm()) {
            this.showErrorToast('Validation Error', 'Please correct the errors before saving.');
            return;
        }
        
        this.saveAccount(false);
    }
    
    handleForceSave() {
        // User confirmed to save despite duplicates
        this.duplicateWarning = false;
        this.saveAccount(true);
    }
    
    handleSelectDuplicate(event) {
        const accountId = event.currentTarget.dataset.id;
        this.duplicateWarning = false;
        this.resetForm();
        
        // Dispatch event to navigate to selected account
        this.dispatchEvent(new CustomEvent('selectduplicate', {
            detail: { accountId }
        }));
        
        // Navigate to account record
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: accountId,
                objectApiName: 'Account',
                actionName: 'view'
            }
        });
    }
    
    handleCancelDuplicateWarning() {
        this.duplicateWarning = false;
        this.duplicateAccounts = [];
    }
    
    // ============================================================================
    // Save Logic
    // ============================================================================
    
    async saveAccount(forceSave) {
        this.isLoading = true;
        
        try {
            const request = this.buildRequest(forceSave);
            const result = await createCommercialAccount({ request });
            
            if (result.success) {
                this.showSuccessToast('Success', 'Commercial account created successfully.');

                // Dispatch success event with account and contact IDs
                // The parent (Aura quick action wrapper) handles navigation and modal close
                this.dispatchEvent(new CustomEvent('accountcreated', {
                    detail: {
                        accountId: result.accountId,
                        contactId: result.contactId
                    }
                }));

                this.resetForm();
            } else if (result.duplicates && result.duplicates.length > 0) {
                // Show duplicate warning
                this.duplicateWarning = true;
                this.duplicateAccounts = result.duplicates.map(acc => ({
                    ...acc,
                    displayInfo: this.formatDuplicateInfo(acc)
                }));
            } else {
                this.showErrorToast('Error', result.message || 'An error occurred.');
            }
        } catch (error) {
            this.handleError('Error creating account', error);
        } finally {
            this.isLoading = false;
        }
    }
    
    buildRequest(forceSave) {
        return {
            // Lead Information
            leadSource: this.formData.leadSource,
            partnerName: this.formData.partnerName,
            
            // Business Information
            businessName: this.formData.businessName,
            dateBusinessStarted: this.formData.dateBusinessStarted,
            businessPhone: this.formData.businessPhone,
            naicsCode: this.formData.naicsCode,
            naicsDescription: this.formData.naicsDescription,
            sicCode: this.formData.sicCode,
            nationalIndustryTitle: this.formData.nationalIndustryTitle,
            fein: this.formData.fein,
            
            // Address
            billingStreet: this.formData.billingStreet,
            billingCity: this.formData.billingCity,
            billingState: this.formData.billingState,
            billingPostalCode: this.formData.billingPostalCode,
            billingCountry: this.formData.billingCountry || 'US',
            
            // Contact
            contactFirstName: this.formData.contactFirstName,
            contactLastName: this.formData.contactLastName,
            contactEmail: this.formData.contactEmail,
            contactPhone: this.formData.contactPhone,
            
            // Control flags
            forceSave: forceSave
        };
    }
    
    // ============================================================================
    // Validation
    // ============================================================================
    
    validateForm() {
        const errors = {};
        let isValid = true;
        
        // Lead Source (required)
        if (!this.formData.leadSource || this.formData.leadSource.trim() === '') {
            errors.leadSource = 'Lead Source is required.';
            isValid = false;
        }
        
        // Partner Name (required)
        if (!this.formData.partnerName || this.formData.partnerName.trim() === '') {
            errors.partnerName = 'Partner Name is required.';
            isValid = false;
        }
        
        // Business Name (required)
        if (!this.formData.businessName || this.formData.businessName.trim() === '') {
            errors.businessName = 'Business Name is required.';
            isValid = false;
        }
        
        // Date Business Started (required)
        if (!this.formData.dateBusinessStarted) {
            errors.dateBusinessStarted = 'Date Business Started is required.';
            isValid = false;
        }
        
        // Business Phone (required)
        if (!this.formData.businessPhone || this.formData.businessPhone.trim() === '') {
            errors.businessPhone = 'Business Phone is required.';
            isValid = false;
        }
        
        // NAICS Code (required)
        if (!this.formData.naicsCode || this.formData.naicsCode.trim() === '') {
            errors.naicsCode = 'NAICS Code is required.';
            isValid = false;
        }
        
        // Address fields (required)
        if (!this.formData.billingStreet || this.formData.billingStreet.trim() === '') {
            errors.billingStreet = 'Street Address is required.';
            isValid = false;
        }
        if (!this.formData.billingCity || this.formData.billingCity.trim() === '') {
            errors.billingCity = 'City is required.';
            isValid = false;
        }
        if (!this.formData.billingState || this.formData.billingState.trim() === '') {
            errors.billingState = 'State is required.';
            isValid = false;
        }
        if (!this.formData.billingPostalCode || this.formData.billingPostalCode.trim() === '') {
            errors.billingPostalCode = 'Zip Code is required.';
            isValid = false;
        }
        if (!this.formData.billingCountry || this.formData.billingCountry.trim() === '') {
            errors.billingCountry = 'Country is required.';
            isValid = false;
        }
        
        // Contact Email (required)
        if (!this.formData.contactEmail || this.formData.contactEmail.trim() === '') {
            errors.contactEmail = 'Email is required.';
            isValid = false;
        } else if (!this.isValidEmail(this.formData.contactEmail)) {
            errors.contactEmail = 'Please enter a valid email address.';
            isValid = false;
        }
        
        // Contact Phone (required)
        if (!this.formData.contactPhone || this.formData.contactPhone.trim() === '') {
            errors.contactPhone = 'Phone Number is required.';
            isValid = false;
        }
        
        // FEIN format validation (optional but must be valid if provided)
        if (this.formData.fein && this.formData.fein.trim() !== '') {
            if (!FEIN_PATTERN.test(this.formData.fein)) {
                errors.fein = 'FEIN must be in format XX-XXXXXXX.';
                isValid = false;
            }
        }
        
        this.validationErrors = errors;
        
        // Also run Lightning input validation
        const allValid = [...this.template.querySelectorAll('lightning-input, lightning-combobox')]
            .reduce((valid, input) => {
                input.reportValidity();
                return valid && input.checkValidity();
            }, true);
        
        return isValid && allValid;
    }
    
    isValidEmail(email) {
        const emailPattern = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$/;
        return emailPattern.test(email);
    }
    
    // ============================================================================
    // Helper Methods
    // ============================================================================
    
    formatDuplicateInfo(account) {
        const parts = [];
        if (account.Phone) {
            parts.push(`Phone: ${account.Phone}`);
        }
        if (account.BillingCity || account.BillingState) {
            const location = [account.BillingCity, account.BillingState].filter(Boolean).join(', ');
            parts.push(location);
        }
        if (account.RecordTypeName) {
            parts.push(account.RecordTypeName);
        }
        return parts.join(' | ');
    }
    
    resetForm() {
        this.formData = {
            leadSource: '',
            partnerName: '',
            businessName: '',
            dateBusinessStarted: null,
            businessPhone: '',
            naicsCode: '',
            naicsDescription: '',
            sicCode: '',
            nationalIndustryTitle: '',
            fein: '',
            billingStreet: '',
            billingCity: '',
            billingState: '',
            billingPostalCode: '',
            billingCountry: 'US',
            contactFirstName: '',
            contactLastName: '',
            contactEmail: '',
            contactPhone: ''
        };
        
        this.duplicateWarning = false;
        this.duplicateAccounts = [];
        this.validationErrors = {};
        this.addressSearchKey = '';
        this.addressResults = [];
        this.showAddressResults = false;
        this.streetAddressOptions = [];
    }
    
    // ============================================================================
    // Toast Notifications
    // ============================================================================
    
    showSuccessToast(title, message) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant: 'success'
        }));
    }
    
    showErrorToast(title, message) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant: 'error'
        }));
    }
    
    showInfoToast(title, message) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant: 'info'
        }));
    }
    
    handleError(title, error) {
        let message = 'An unexpected error occurred.';
        if (error?.body?.message) {
            message = error.body.message;
        } else if (error?.message) {
            message = error.message;
        }
        this.showErrorToast(title, message);
    }
}
