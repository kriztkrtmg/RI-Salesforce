/**
 * Commercial Account Form Component
 * 
 * Complete Commercial Lines account creation form with document upload placeholder,
 * business information fields, physical address, and contact information.
 * 
 * @module ri_commercialAccountForm
 * @author Renegade Insurance
 */

import { LightningElement, api, track } from 'lwc';

// Constants
const MAX_FILE_SIZE_MB = 50;
const MAX_FILE_SIZE_BYTES = MAX_FILE_SIZE_MB * 1024 * 1024;
const ALLOWED_FILE_TYPES = ['application/pdf', 'image/jpeg', 'image/jpg'];
const ALLOWED_EXTENSIONS = ['.pdf', '.jpeg', '.jpg'];
const FEIN_REGEX = /^\d{2}-\d{7}$/;
const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

export default class Ri_commercialAccountForm extends LightningElement {
    
    // =========================================================================
    // PUBLIC API PROPERTIES
    // =========================================================================
    
    /**
     * Pre-filled form data passed from parent component
     * @type {Object}
     */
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
        // Business Account Information
        leadSource: '',
        partnerName: '',
        businessName: '',
        dateBusinessStarted: '',
        businessPhone: '',
        naicsCode: '',
        fein: '',
        // Business Physical Address
        searchAddress: '',
        streetAddress: '',
        city: '',
        state: '',
        zipCode: '',
        country: '',
        // Contact Information
        firstName: '',
        lastName: '',
        email: '',
        phone: ''
    };

    @track errors = {};
    @track isProcessing = false;
    @track hasAttemptedSave = false;
    @track isDragOver = false;
    @track uploadedFile = null;

    // =========================================================================
    // PRIVATE PROPERTIES
    // =========================================================================
    
    _initialData = null;

    // =========================================================================
    // COMPUTED PROPERTIES - CONDITIONAL RENDERING
    // =========================================================================

    /**
     * Returns true if Partner Name lookup should be shown
     * @returns {boolean}
     */
    get showPartnerLookup() {
        return this.formData.leadSource === 'referral_partner';
    }

    /**
     * Returns true if Customer lookup should be shown
     * @returns {boolean}
     */
    get showCustomerLookup() {
        return this.formData.leadSource === 'referral_customer';
    }

    /**
     * Returns today's date in YYYY-MM-DD format for date input max attribute
     * @returns {string}
     */
    get todayDate() {
        return new Date().toISOString().split('T')[0];
    }

    /**
     * Returns CSS class for dropzone based on drag state
     * @returns {string}
     */
    get dropzoneClass() {
        return this.isDragOver 
            ? 'upload-dropzone drag-over' 
            : 'upload-dropzone';
    }

    // =========================================================================
    // PICKLIST OPTIONS
    // =========================================================================
    
    /**
     * Lead Source picklist options
     * TODO: Fetch from Salesforce picklist values
     */
    get leadSourceOptions() {
        return [
            { value: 'referral_partner', label: 'Referral Partner' },
            { value: 'referral_customer', label: 'Referral Customer' },
            { value: 'website', label: 'Website' },
            { value: 'phone_inquiry', label: 'Phone Inquiry' },
            { value: 'email_campaign', label: 'Email Campaign' },
            { value: 'social_media', label: 'Social Media' },
            { value: 'trade_show', label: 'Trade Show' },
            { value: 'cold_call', label: 'Cold Call' },
            { value: 'other', label: 'Other' }
        ];
    }

    /**
     * State/Province picklist options
     * TODO: Fetch from Salesforce or integration
     */
    get stateOptions() {
        return [
            { value: 'AL', label: 'Alabama' },
            { value: 'AK', label: 'Alaska' },
            { value: 'AZ', label: 'Arizona' },
            { value: 'AR', label: 'Arkansas' },
            { value: 'CA', label: 'California' },
            { value: 'CO', label: 'Colorado' },
            { value: 'CT', label: 'Connecticut' },
            { value: 'DE', label: 'Delaware' },
            { value: 'FL', label: 'Florida' },
            { value: 'GA', label: 'Georgia' },
            { value: 'HI', label: 'Hawaii' },
            { value: 'ID', label: 'Idaho' },
            { value: 'IL', label: 'Illinois' },
            { value: 'IN', label: 'Indiana' },
            { value: 'IA', label: 'Iowa' },
            { value: 'KS', label: 'Kansas' },
            { value: 'KY', label: 'Kentucky' },
            { value: 'LA', label: 'Louisiana' },
            { value: 'ME', label: 'Maine' },
            { value: 'MD', label: 'Maryland' },
            { value: 'MA', label: 'Massachusetts' },
            { value: 'MI', label: 'Michigan' },
            { value: 'MN', label: 'Minnesota' },
            { value: 'MS', label: 'Mississippi' },
            { value: 'MO', label: 'Missouri' },
            { value: 'MT', label: 'Montana' },
            { value: 'NE', label: 'Nebraska' },
            { value: 'NV', label: 'Nevada' },
            { value: 'NH', label: 'New Hampshire' },
            { value: 'NJ', label: 'New Jersey' },
            { value: 'NM', label: 'New Mexico' },
            { value: 'NY', label: 'New York' },
            { value: 'NC', label: 'North Carolina' },
            { value: 'ND', label: 'North Dakota' },
            { value: 'OH', label: 'Ohio' },
            { value: 'OK', label: 'Oklahoma' },
            { value: 'OR', label: 'Oregon' },
            { value: 'PA', label: 'Pennsylvania' },
            { value: 'RI', label: 'Rhode Island' },
            { value: 'SC', label: 'South Carolina' },
            { value: 'SD', label: 'South Dakota' },
            { value: 'TN', label: 'Tennessee' },
            { value: 'TX', label: 'Texas' },
            { value: 'UT', label: 'Utah' },
            { value: 'VT', label: 'Vermont' },
            { value: 'VA', label: 'Virginia' },
            { value: 'WA', label: 'Washington' },
            { value: 'WV', label: 'West Virginia' },
            { value: 'WI', label: 'Wisconsin' },
            { value: 'WY', label: 'Wyoming' }
        ];
    }

    /**
     * Country picklist options
     * TODO: Fetch from Salesforce or integration
     */
    get countryOptions() {
        return [
            { value: 'US', label: 'United States' },
            { value: 'CA', label: 'Canada' },
            { value: 'MX', label: 'Mexico' }
        ];
    }

    // =========================================================================
    // COMPUTED PROPERTIES - INPUT CLASSES
    // =========================================================================
    
    get leadSourceInputClass() {
        return this.hasAttemptedSave && this.errors.leadSource 
            ? 'form-select error' 
            : 'form-select';
    }

    get partnerNameInputClass() {
        return this.hasAttemptedSave && this.errors.partnerName 
            ? 'form-input error' 
            : 'form-input';
    }

    get businessNameInputClass() {
        return this.hasAttemptedSave && this.errors.businessName 
            ? 'form-input error' 
            : 'form-input';
    }

    get dateBusinessStartedInputClass() {
        return this.hasAttemptedSave && this.errors.dateBusinessStarted 
            ? 'form-input with-icon error' 
            : 'form-input with-icon';
    }

    get businessPhoneInputClass() {
        return this.hasAttemptedSave && this.errors.businessPhone 
            ? 'form-input error' 
            : 'form-input';
    }

    get naicsCodeInputClass() {
        return this.hasAttemptedSave && this.errors.naicsCode 
            ? 'form-input with-icon error' 
            : 'form-input with-icon';
    }

    get feinInputClass() {
        return this.hasAttemptedSave && this.errors.fein 
            ? 'form-input error' 
            : 'form-input';
    }

    get searchAddressInputClass() {
        return this.hasAttemptedSave && this.errors.searchAddress 
            ? 'form-input with-icon error' 
            : 'form-input with-icon';
    }

    get streetAddressInputClass() {
        return this.hasAttemptedSave && this.errors.streetAddress 
            ? 'form-input error' 
            : 'form-input';
    }

    get cityInputClass() {
        return this.hasAttemptedSave && this.errors.city 
            ? 'form-input error' 
            : 'form-input';
    }

    get stateInputClass() {
        return this.hasAttemptedSave && this.errors.state 
            ? 'form-select error' 
            : 'form-select';
    }

    get zipCodeInputClass() {
        return this.hasAttemptedSave && this.errors.zipCode 
            ? 'form-input error' 
            : 'form-input';
    }

    get countryInputClass() {
        return this.hasAttemptedSave && this.errors.country 
            ? 'form-select error' 
            : 'form-select';
    }

    get emailInputClass() {
        return this.hasAttemptedSave && this.errors.email 
            ? 'form-input error' 
            : 'form-input';
    }

    get phoneInputClass() {
        return this.hasAttemptedSave && this.errors.phone 
            ? 'form-input error' 
            : 'form-input';
    }

    // =========================================================================
    // PUBLIC API METHODS
    // =========================================================================
    
    /**
     * Validates the form and returns validation result
     * @returns {Object} - { isValid: boolean, errors: Object }
     */
    @api
    validate() {
        const isValid = this.validateForm();
        return {
            isValid,
            errors: { ...this.errors }
        };
    }

    /**
     * Returns the current form data
     * @returns {Object}
     */
    @api
    getFormData() {
        return { ...this.formData };
    }

    /**
     * Resets the form to initial state
     */
    @api
    reset() {
        this.resetForm();
    }

    // =========================================================================
    // FILE UPLOAD HANDLERS (PLACEHOLDER IMPLEMENTATIONS)
    // =========================================================================
    
    /**
     * Handles file selection via browse button
     * TODO: Implement actual file upload functionality
     * @param {Event} event - Change event from file input
     */
    handleFileUpload(event) {
        const file = event.target.files[0];
        if (file) {
            const validation = this.validateFileFormat(file);
            if (validation.isValid) {
                this.uploadedFile = file;
                // TODO: Implement file upload to Salesforce
                // TODO: Call OCR service for pre-fill
                this.handlePreFillData(null);
            } else {
                this.showFileError(validation.message);
            }
        }
    }

    /**
     * Handles drag over event for file drop zone
     * @param {DragEvent} event
     */
    handleDragOver(event) {
        event.preventDefault();
        event.stopPropagation();
        this.isDragOver = true;
    }

    /**
     * Handles drag leave event for file drop zone
     * @param {DragEvent} event
     */
    handleDragLeave(event) {
        event.preventDefault();
        event.stopPropagation();
        this.isDragOver = false;
    }

    /**
     * Handles file drop event
     * TODO: Implement actual file drop handling
     * @param {DragEvent} event
     */
    handleFileDrop(event) {
        event.preventDefault();
        event.stopPropagation();
        this.isDragOver = false;

        const files = event.dataTransfer.files;
        if (files && files.length > 0) {
            const file = files[0];
            const validation = this.validateFileFormat(file);
            if (validation.isValid) {
                this.uploadedFile = file;
                // TODO: Implement file upload to Salesforce
                // TODO: Call OCR service for pre-fill
                this.handlePreFillData(null);
            } else {
                this.showFileError(validation.message);
            }
        }
    }

    /**
     * Opens the file browser dialog
     */
    handleBrowseClick() {
        const fileInput = this.template.querySelector('.file-input');
        if (fileInput) {
            fileInput.click();
        }
    }

    /**
     * Pre-fills form data from OCR or external source
     * TODO: Integrate with OCR service
     * @param {Object} data - Extracted data from document
     */
    handlePreFillData(data) {
        if (data) {
            // TODO: Map OCR data to form fields
            if (data.businessName) {
                this.formData.businessName = data.businessName;
            }
            if (data.fein) {
                this.formData.fein = data.fein;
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

    /**
     * Validates file format and size
     * @param {File} file - File to validate
     * @returns {Object} - { isValid: boolean, message: string }
     */
    validateFileFormat(file) {
        // Check file type
        const fileType = file.type.toLowerCase();
        const fileName = file.name.toLowerCase();
        const extension = '.' + fileName.split('.').pop();

        const isValidType = ALLOWED_FILE_TYPES.includes(fileType) || 
                           ALLOWED_EXTENSIONS.includes(extension);
        
        if (!isValidType) {
            return {
                isValid: false,
                message: `Invalid file type. Allowed formats: ${ALLOWED_EXTENSIONS.join(', ')}`
            };
        }

        // Check file size
        if (file.size > MAX_FILE_SIZE_BYTES) {
            return {
                isValid: false,
                message: `File size exceeds ${MAX_FILE_SIZE_MB}MB limit`
            };
        }

        return { isValid: true, message: '' };
    }

    // =========================================================================
    // FORM FIELD HANDLERS
    // =========================================================================
    
    /**
     * Handles generic input field changes
     * @param {Event} event - Input change event
     */
    handleInputChange(event) {
        const field = event.target.dataset.field;
        const value = event.target.value;
        
        this.formData = {
            ...this.formData,
            [field]: value
        };

        // Clear error when user starts typing
        if (this.errors[field]) {
            this.errors = {
                ...this.errors,
                [field]: ''
            };
        }
    }

    /**
     * Handles Lead Source field change
     * TODO: Implement dependent field logic (show/hide Partner Name based on selection)
     * @param {Event} event - Select change event
     */
    handleLeadSourceChange(event) {
        const value = event.target.value;
        
        this.formData = {
            ...this.formData,
            leadSource: value
        };

        // Clear error
        if (this.errors.leadSource) {
            this.errors = {
                ...this.errors,
                leadSource: ''
            };
        }

        // TODO: Implement dependent field logic
        // If leadSource is 'referral_partner', show Partner Name lookup
        // If leadSource is 'referral_customer', show Customer lookup
    }

    /**
     * Handles Partner lookup field
     * TODO: Implement lookup functionality
     * @param {Event} event - Input change event
     */
    handlePartnerLookup(event) {
        const value = event.target.value;
        
        this.formData = {
            ...this.formData,
            partnerName: value
        };

        // Clear error
        if (this.errors.partnerName) {
            this.errors = {
                ...this.errors,
                partnerName: ''
            };
        }

        // TODO: Implement partner lookup search
        // Call Apex to search for partners
        // Display lookup results
    }

    /**
     * Handles FEIN field change with auto-formatting
     * @param {Event} event - Input change event
     */
    handleFEINChange(event) {
        let value = event.target.value;
        
        // Remove non-digits
        const digitsOnly = value.replace(/\D/g, '');
        
        // Auto-format: XX-XXXXXXX
        if (digitsOnly.length >= 2) {
            value = digitsOnly.slice(0, 2) + '-' + digitsOnly.slice(2, 9);
        } else {
            value = digitsOnly;
        }
        
        this.formData = {
            ...this.formData,
            fein: value
        };

        // Clear error
        if (this.errors.fein) {
            this.errors = {
                ...this.errors,
                fein: ''
            };
        }
    }

    /**
     * Handles NAICS Code search
     * TODO: Implement NAICS code lookup service
     * @param {Event} event - Input change event
     */
    handleNAICSSearch(event) {
        const value = event.target.value;
        
        this.formData = {
            ...this.formData,
            naicsCode: value
        };

        // Clear error
        if (this.errors.naicsCode) {
            this.errors = {
                ...this.errors,
                naicsCode: ''
            };
        }

        // TODO: Implement NAICS code lookup
        // Call Apex or external service to search NAICS codes
        // Display autocomplete results
    }

    /**
     * Handles address search field
     * TODO: Integrate with address lookup service (Google Places, SmartyStreets, etc.)
     * @param {Event} event - Input change event
     */
    handleAddressSearch(event) {
        const value = event.target.value;
        
        this.formData = {
            ...this.formData,
            searchAddress: value
        };

        // Clear error
        if (this.errors.searchAddress) {
            this.errors = {
                ...this.errors,
                searchAddress: ''
            };
        }

        // TODO: Implement address search integration
        // Call address validation service
        // Auto-populate address fields when user selects from dropdown
    }

    // =========================================================================
    // BUTTON HANDLERS
    // =========================================================================
    
    /**
     * Handles Cancel button click
     */
    handleCancel() {
        this.dispatchEvent(new CustomEvent('formcancelled', {
            bubbles: true,
            composed: true
        }));
    }

    /**
     * Handles Add Account button click
     */
    async handleAddAccount() {
        this.hasAttemptedSave = true;

        if (!this.validateForm()) {
            return;
        }

        // Check for duplicates before creating
        const duplicateCheck = await this.checkDuplicateAccount();
        if (duplicateCheck.hasDuplicate) {
            // TODO: Show duplicate warning modal
            // eslint-disable-next-line no-console
            console.warn('Potential duplicate found:', duplicateCheck.matches);
        }

        this.isProcessing = true;

        try {
            // Prepare account data for creation
            const accountData = this.prepareAccountData();
            
            // TODO: Call Apex to create account
            await this.createCommercialAccount(accountData);

        } catch (error) {
            this.handleError(error, 'Error creating account');
        } finally {
            this.isProcessing = false;
        }
    }

    // =========================================================================
    // VALIDATION METHODS
    // =========================================================================
    
    /**
     * Validates all required form fields
     * @returns {boolean} - True if form is valid
     */
    validateForm() {
        this.errors = {};
        let isValid = true;

        // Required field validation
        const requiredFields = [
            { field: 'leadSource', message: 'Lead Source is required' },
            { field: 'partnerName', message: 'Partner Name is required' },
            { field: 'businessName', message: 'Business Name is required' },
            { field: 'dateBusinessStarted', message: 'Date Business Started is required' },
            { field: 'businessPhone', message: 'Business Phone is required' },
            { field: 'naicsCode', message: 'NAICS Code is required' },
            { field: 'fein', message: 'FEIN is required' },
            { field: 'searchAddress', message: 'Search Address is required' },
            { field: 'streetAddress', message: 'Street Address is required' },
            { field: 'city', message: 'City is required' },
            { field: 'state', message: 'State / Province is required' },
            { field: 'zipCode', message: 'Zip Code / Postal Code is required' },
            { field: 'country', message: 'Country is required' },
            { field: 'email', message: 'Email is required' },
            { field: 'phone', message: 'Phone Number is required' }
        ];

        requiredFields.forEach(({ field, message }) => {
            if (!this.formData[field] || this.formData[field].trim() === '') {
                this.errors[field] = message;
                isValid = false;
            }
        });

        // FEIN format validation (XX-XXXXXXX)
        if (this.formData.fein && !FEIN_REGEX.test(this.formData.fein)) {
            this.errors.fein = 'FEIN must be in format XX-XXXXXXX';
            isValid = false;
        }

        // Email format validation
        if (this.formData.email && !this.isValidEmail(this.formData.email)) {
            this.errors.email = 'Please enter a valid email address';
            isValid = false;
        }

        // Phone format validation
        if (this.formData.phone && !this.isValidPhone(this.formData.phone)) {
            this.errors.phone = 'Please enter a valid phone number';
            isValid = false;
        }

        // Business phone format validation
        if (this.formData.businessPhone && !this.isValidPhone(this.formData.businessPhone)) {
            this.errors.businessPhone = 'Please enter a valid phone number';
            isValid = false;
        }

        // Date validation - cannot be in the future
        if (this.formData.dateBusinessStarted) {
            const selectedDate = new Date(this.formData.dateBusinessStarted);
            const today = new Date();
            today.setHours(0, 0, 0, 0);
            
            if (selectedDate > today) {
                this.errors.dateBusinessStarted = 'Date cannot be in the future';
                isValid = false;
            }
        }

        return isValid;
    }

    /**
     * Validates email format
     * @param {string} email - Email to validate
     * @returns {boolean}
     */
    isValidEmail(email) {
        return EMAIL_REGEX.test(email);
    }

    /**
     * Validates phone format
     * @param {string} phone - Phone to validate
     * @returns {boolean}
     */
    isValidPhone(phone) {
        // Remove non-digit characters and check length
        const digits = phone.replace(/\D/g, '');
        return digits.length >= 10;
    }

    // =========================================================================
    // DATA PREPARATION & ACCOUNT CREATION (PLACEHOLDER)
    // =========================================================================
    
    /**
     * Checks for duplicate accounts
     * TODO: Implement Salesforce duplicate detection integration
     * @returns {Promise<Object>} - { hasDuplicate: boolean, matches: Array }
     */
    async checkDuplicateAccount() {
        // TODO: Call Apex to check for duplicates using Salesforce Duplicate Rules
        // Check for duplicate FEIN, Business Name, or Business Phone
        return {
            hasDuplicate: false,
            matches: []
        };
    }

    /**
     * Prepares account data for Salesforce creation
     * @returns {Object} - Formatted account data
     */
    prepareAccountData() {
        return {
            // Account fields
            accountName: this.formData.businessName,
            leadSource: this.formData.leadSource,
            partnerName: this.formData.partnerName,
            dateBusinessStarted: this.formData.dateBusinessStarted,
            businessPhone: this.formData.businessPhone,
            naicsCode: this.formData.naicsCode,
            fein: this.formData.fein,
            
            // Address fields
            billingStreet: this.formData.streetAddress,
            billingCity: this.formData.city,
            billingState: this.formData.state,
            billingPostalCode: this.formData.zipCode,
            billingCountry: this.formData.country,
            
            // Primary Contact fields
            contactFirstName: this.formData.firstName,
            contactLastName: this.formData.lastName,
            contactEmail: this.formData.email,
            contactPhone: this.formData.phone,
            
            // Metadata
            accountType: 'Commercial',
            recordType: 'Business_Account'
        };
    }

    /**
     * Creates commercial account in Salesforce
     * TODO: Implement Apex callout
     * @param {Object} accountData - Prepared account data
     */
    async createCommercialAccount(accountData) {
        // TODO: Call Apex controller to create Account + Primary Contact
        // Example:
        // const result = await createCommercialAccount({ accountData });
        
        // For now, simulate success
        // eslint-disable-next-line no-console
        console.log('Creating commercial account with data:', accountData);

        // Dispatch success event
        this.dispatchEvent(new CustomEvent('accountcreated', {
            detail: {
                accountId: 'PLACEHOLDER_ID',
                accountName: accountData.accountName,
                accountType: 'Commercial',
                accountData: accountData
            },
            bubbles: true,
            composed: true
        }));
    }

    // =========================================================================
    // UTILITY METHODS
    // =========================================================================
    
    /**
     * Pre-fills form with initial data
     * @param {Object} data - Initial form data
     */
    prefillFormData(data) {
        if (data) {
            this.formData = {
                ...this.formData,
                ...data
            };
        }
    }

    /**
     * Resets form to initial state
     */
    resetForm() {
        this.formData = {
            leadSource: '',
            partnerName: '',
            businessName: '',
            dateBusinessStarted: '',
            businessPhone: '',
            naicsCode: '',
            fein: '',
            searchAddress: '',
            streetAddress: '',
            city: '',
            state: '',
            zipCode: '',
            country: '',
            firstName: '',
            lastName: '',
            email: '',
            phone: ''
        };
        this.errors = {};
        this.hasAttemptedSave = false;
        this.uploadedFile = null;
    }

    /**
     * Shows file validation error
     * @param {string} message - Error message
     */
    showFileError(message) {
        // TODO: Implement toast notification or inline error
        // eslint-disable-next-line no-console
        console.error('File error:', message);
    }

    /**
     * Handles errors from async operations
     * @param {Error} error - Error object
     * @param {string} contextMessage - Context for the error
     */
    handleError(error, contextMessage) {
        const errorMessage = error?.body?.message || error?.message || 'Unknown error';
        // eslint-disable-next-line no-console
        console.error(contextMessage, errorMessage);
    }
}
