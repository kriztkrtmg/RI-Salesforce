import { LightningElement, api, track, wire } from 'lwc';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getRecord } from 'lightning/uiRecordApi';
import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import POLICY_BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import POLICY_BILLING_FREQUENCY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Frequency__c';
import POLICY_PAYMENT_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.Payment_Type__c';
import POLICY_PAY_MODE_FIELD from '@salesforce/schema/VRNA__Policy__c.Pay_Mode__c';
import POLICY_POLICY_TERM_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Term__c';
import POLICY_AUTO_PAY_DECLINED_FIELD from '@salesforce/schema/VRNA__Policy__c.Offered_Auto_Pay_Declined_by_insured__c';
import VRNA__AGENCY_CODE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency_Code__c';
import UW_CONTACT_FIELD from '@salesforce/schema/VRNA__Policy__c.UW_Contact__c';
import UW_CONTACT_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.UW_Contact__r.Name';
import BILLED_VIA_BROKER_FIELD from '@salesforce/schema/VRNA__Policy__c.Billed_Via_Broker__c';
import VRNA__BILLING_COMPANY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__c';
import BILLING_COMPANY_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__r.Name';
import getPolicyDetails from '@salesforce/apex/RI_RenewPolicyController.getPolicyDetails';
import updatePolicyToWrittenSold from '@salesforce/apex/RI_RenewPolicyController.updatePolicyToWrittenSold';
import hasBillingRecord from '@salesforce/apex/RI_QuickSubmissionService.hasBillingRecord';

export default class RiRenewPolicy extends LightningElement {
    @api rowId;
    @track formData = {
        status: 'Written (Sold)',
        policyNumber: '',
        effectiveDate: '',
        expirationDate: '',
        policyTerm: '',
        billingType: '',
        billingFrequency: '',
        paymentType: '',
        initialPremium: '',
        payMode: '',
        initialAmountCollected: '',
        billingCompany: '',
        issuingCarrier: '',
        offeredAutoPayDeclined: '',
        detailedOperationsDescription: '',
        agencyCode: '',
        uwContactId: '',
        naicsCode: '',
        billedViaBroker: false
    };
    @track errors = {};
    @track isLoading = true;
    @track isSaving = false;
    @track hasLoaded = false;
    @track submitError = ''; // For showing submission errors within modal
    @track agencyBillingWarning = ''; // For showing agency billing warning
    @track policyRecordTypeId; // Add this property to store the policy's record type ID
    @track department; // Store department to determine if it's Commercial
    @track accountId; // Store account ID for NAICS update
    @track uwContactName = ''; // Store UW Contact name for display
    @track billingCompanyName = ''; // Store Billing Company name for display
    @track selectedNaicsData = null; // Store selected NAICS data
    @track existingNaicsData = null; // Store existing NAICS data from account
    
    // Binding Consent Modal
    @track showConsentModal = false;
    @track pendingSaveData = null; // Store save data while waiting for consent
    @track policyHasBilling = false; // Track if policy has billing record
    @track consentConfirmed = false; // Track if user clicked "I Agree"
    
    // Wire to get policy record updates (for agency code, UW contact, billing company, and billed via broker changes from ri_AgencyCodeInput)
    @wire(getRecord, { 
        recordId: '$rowId', 
        fields: [VRNA__AGENCY_CODE_FIELD, UW_CONTACT_FIELD, UW_CONTACT_NAME_FIELD, VRNA__BILLING_COMPANY_FIELD, BILLING_COMPANY_NAME_FIELD, BILLED_VIA_BROKER_FIELD] 
    })
    wiredPolicy({ error, data }) {
        if (data) {
            // Update Agency Code from policy (set by Agency Code Input)
            const agencyCode = data.fields.VRNA__Agency_Code__c?.value || '';
            if (this.formData && this.formData.agencyCode !== agencyCode) {
                this.formData.agencyCode = agencyCode;
            }
            
            // Update UW Contact info
            const uwContactField = data.fields.UW_Contact__c;
            const uwContactId = uwContactField?.value || null;
            let uwContactName = uwContactField?.displayValue || '';
            
            // If displayValue is not available, try to get from relationship field
            if (!uwContactName && uwContactId) {
                const uwContactRelationship = data.fields.UW_Contact__r;
                if (uwContactRelationship?.value?.fields?.Name?.value) {
                    uwContactName = uwContactRelationship.value.fields.Name.value;
                }
            }
            
            // Update Billing Company from policy (set by Agency Code Input)
            const billingCompanyField = data.fields.VRNA__Billing_Company__c;
            const billingCompanyId = billingCompanyField?.value || null;
            let billingCompanyName = billingCompanyField?.displayValue || '';
            
            // If displayValue is not available, try to get from relationship field
            if (!billingCompanyName && billingCompanyId) {
                const billingCompanyRelationship = data.fields.VRNA__Billing_Company__r;
                if (billingCompanyRelationship?.value?.fields?.Name?.value) {
                    billingCompanyName = billingCompanyRelationship.value.fields.Name.value;
                }
            }
            
            if (this.formData) {
                this.formData.billingCompany = billingCompanyId;
                this.billingCompanyName = billingCompanyName;
            }
            
            if (this.formData) {
                this.formData.uwContactId = uwContactId;
            }
            this.uwContactName = uwContactName;
            
            // Update Billed via Broker from policy (set by Agency Code Input)
            const billedViaBroker = data.fields.Billed_Via_Broker__c?.value || false;
            if (this.formData && this.formData.billedViaBroker !== billedViaBroker) {
                this.formData.billedViaBroker = billedViaBroker;
            }
        } else if (error) {
            console.error('Error loading policy:', error);
        }
    }

    // Filter criteria for record pickers
    get billingCompanyFilter() {
        return {
            criteria: [
                {
                    fieldPath: 'RecordType.DeveloperName',
                    operator: 'eq',
                    value: 'Carrier_Broker_Billing_Company'
                },
                {
                    fieldPath: 'VRNA__Billing_Company__c',
                    operator: 'eq',
                    value: true
                },
                {
                    fieldPath: 'VRNA__MGA_Broker_Checkbox__c',
                    operator: 'eq',
                    value: true
                }
            ],
            filterLogic: '1 AND (2 OR 3)'
        };
    }

    get issuingCarrierFilter() {
        return {
            criteria: [
                {
                    fieldPath: 'RecordType.DeveloperName',
                    operator: 'eq',
                    value: 'Carrier_Broker_Billing_Company'
                },
                {
                    fieldPath: 'VRNA__Issuing_Carrier__c',
                    operator: 'eq',
                    value: true
                }
            ],
            filterLogic: '1 AND 2'
        };
    }

    // Wire to get object info for picklist values
    @wire(getObjectInfo, { objectApiName: POLICY_OBJECT })
    objectInfo;

    // Wire to get picklist values for billing type - use policy's record type if available, otherwise default
    @wire(getPicklistValues, { recordTypeId: '$policyRecordTypeId', fieldApiName: POLICY_BILLING_TYPE_FIELD })
    billingTypePicklistValues;

    // Wire to get picklist values for billing frequency - use policy's record type if available, otherwise default
    @wire(getPicklistValues, { recordTypeId: '$policyRecordTypeId', fieldApiName: POLICY_BILLING_FREQUENCY_FIELD })
    billingFrequencyPicklistValues;

    // Wire to get picklist values for payment type - use policy's record type if available, otherwise default
    @wire(getPicklistValues, { recordTypeId: '$policyRecordTypeId', fieldApiName: POLICY_PAYMENT_TYPE_FIELD })
    paymentTypePicklistValues;

    // Wire to get picklist values for pay mode - use policy's record type if available, otherwise default
    @wire(getPicklistValues, { recordTypeId: '$policyRecordTypeId', fieldApiName: POLICY_PAY_MODE_FIELD })
    payModePicklistValues;

    // Wire to get picklist values for policy term - use policy's record type if available, otherwise default
    @wire(getPicklistValues, { recordTypeId: '$policyRecordTypeId', fieldApiName: POLICY_POLICY_TERM_FIELD })
    policyTermPicklistValues;

    // Wire to get picklist values for auto-pay declined - use policy's record type if available, otherwise default
    @wire(getPicklistValues, { recordTypeId: '$policyRecordTypeId', fieldApiName: POLICY_AUTO_PAY_DECLINED_FIELD })
    autoPayDeclinedPicklistValues;

    // Computed property for submit button label
    get submitButtonLabel() {
        return this.isSaving ? 'Saving...' : 'Submit Renewal';
    }

    get requiredFields() {
        return [
            'policyNumber', 'effectiveDate', 'expirationDate', 'policyTerm',
            'billingType', 'billingFrequency', 'paymentType', 'payMode',
            'initialPremium', 'initialAmountCollected', 'billingCompany', 'issuingCarrier'
        ];
    }

    // Computed property to check if form is complete
    get isFormComplete() {
        // Create a dynamic list of required fields based on current form state
        const dynamicRequiredFields = [
            'policyNumber', 'effectiveDate', 'expirationDate', 'policyTerm',
            'billingType', 'billingFrequency', 'paymentType', 'payMode',
            'initialPremium', 'initialAmountCollected', 'billingCompany', 'issuingCarrier'
        ];
        
        // Add auto-pay declined field if pay mode is manual
        if (this.showAutoPayDeclinedField) {
            dynamicRequiredFields.push('offeredAutoPayDeclined');
        }
        
        // Add CL-specific fields
        if (this.isCommercial) {
            if (!this.formData.detailedOperationsDescription || this.formData.detailedOperationsDescription.trim() === '') {
                return false;
            }
            if (!this.formData.naicsCode || this.formData.naicsCode.trim() === '') {
                return false;
            }
        }
        
        // Add Agency Code if billing type is Agency
        if (this.formData.billingType === 'Agency' && (!this.formData.agencyCode || this.formData.agencyCode.trim() === '')) {
            return false;
        }

        return dynamicRequiredFields.every(field =>
            this.formData[field] && this.formData[field].toString().trim() !== ''
        );
    }
    
    // Check if policy is Commercial
    get isCommercial() {
        return this.department === 'Commercial';
    }

    // Computed property to show/hide auto-pay declined field
    get showAutoPayDeclinedField() {
        return this.formData.payMode === 'Manual' && this.formData.billingType === 'Direct';
    }
    
    
    // Check if Agency Code is required
    // Mandatory: For all cases
    // Optional: When "Billed via Broker" checkbox is checked
    get isAgencyCodeRequired() {
        return !this.formData.billedViaBroker;
    }
    
    // Check if UW Contact is required
    // Mandatory: Only for CL (Commercial Lines) policies when "Billed via Broker" checkbox is checked
    // Optional: In all other cases
    get isUWContactRequired() {
        return this.isCommercial && this.formData.billedViaBroker === true;
    }

    // Computed property to check if agency billing warning should be shown
    // Only show warning when billing type is Agency, frequency is Annual, AND no billing record exists yet
    // If billing already exists, user will see the consent popup instead and can proceed to Written (Sold)
    get showAgencyBillingWarning() {
        return !this.policyHasBilling && this.formData.billingType === 'Agency' && this.formData.billingFrequency === 'Annual';
    }

    // Computed property for agency billing warning message
    get agencyBillingWarningMessage() {
        if (this.showAgencyBillingWarning) {
            return 'Warning: Agency billing with Annual frequency will move the policy to Pending status. Billing must be completed before moving to Written (Sold).';
        }
        return '';
    }

    // Getter for policy term options
    get policyTermOptions() {
        if (this.policyTermPicklistValues.data) {
            return this.policyTermPicklistValues.data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        }
        return [];
    }

    // Getter for billing type options
    get billingTypeOptions() {
        if (this.billingTypePicklistValues.data) {
            return this.billingTypePicklistValues.data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        }
        return [];
    }

    // Getter for billing frequency options
    get billingFrequencyOptions() {
        if (this.billingFrequencyPicklistValues.data) {
            return this.billingFrequencyPicklistValues.data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        }
        return [];
    }

    // Getter for payment type options
    get paymentTypeOptions() {
        if (this.paymentTypePicklistValues.data) {
            return this.paymentTypePicklistValues.data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        }
        return [];
    }

    // Getter for pay mode options
    get payModeOptions() {
        if (this.payModePicklistValues.data) {
            return this.payModePicklistValues.data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        }
        return [];
    }

    // Getter for auto-pay declined options
    get autoPayDeclinedOptions() {
        if (this.autoPayDeclinedPicklistValues.data) {
            return this.autoPayDeclinedPicklistValues.data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        }
        return [];
    }

    connectedCallback() {
        if (this.rowId) {
            this.loadPolicyDetails();
        } else {
            this.isLoading = false;
        }
    }

    async loadPolicyDetails() {
        try {
            this.isLoading = true;
            this.hasLoaded = false;
            const policy = await getPolicyDetails({ policyId: this.rowId });
            if (policy) {
                // Store the policy's record type ID
                this.policyRecordTypeId = policy.RecordTypeId || (this.objectInfo.data ? this.objectInfo.data.defaultRecordTypeId : null);
                
                this.department = policy.VRNA__Department__c || '';
                this.accountId = policy.VRNA__Account__c || '';
                
                // Set billing company name for display
                this.billingCompanyName = policy.VRNA__Billing_Company__r?.Name || '';
                
                this.formData = {
                    status: 'Written (Sold)',
                    policyNumber: policy.VRNA__Policy_Number__c || '',
                    effectiveDate: policy.VRNA__Effective_Date__c ? this.formatDateForInput(policy.VRNA__Effective_Date__c) : '',
                    expirationDate: policy.VRNA__Expiration_Date__c ? this.formatDateForInput(policy.VRNA__Expiration_Date__c) : '',
                    policyTerm: policy.Policy_Term__c || '',
                    billingType: policy.VRNA__Billing_Type__c || '',
                    billingFrequency: policy.VRNA__Billing_Frequency__c || '',
                    paymentType: policy.Payment_Type__c || '',
                    initialPremium: policy.VRNA__Initial_Premium_Amount__c ? policy.VRNA__Initial_Premium_Amount__c.toString() : '',
                    payMode: policy.Pay_Mode__c || '',
                    initialAmountCollected: policy.Initial_Amount_Collected__c ? policy.Initial_Amount_Collected__c.toString() : '',
                    billingCompany: policy.VRNA__Billing_Company__c || '',
                    issuingCarrier: policy.VRNA__Issuing_Carrier__c || '',
                    offeredAutoPayDeclined: policy.Offered_Auto_Pay_Declined_by_insured__c || '',
                    detailedOperationsDescription: policy.Detailed_Operation_Descriptions__c || '',
                    agencyCode: policy.VRNA__Agency_Code__c || '',
                    uwContactId: policy.UW_Contact__c || '',
                    naicsCode: policy.VRNA__Account__r?.Business_NAICS_Text__c || '',
                    billedViaBroker: policy.Billed_Via_Broker__c || false
                };
                
                // Set existing NAICS data if available
                if (policy.VRNA__Account__r?.Business_NAICS_Code__r) {
                    this.existingNaicsData = {
                        naicsCode: policy.VRNA__Account__r.Business_NAICS_Code__r.NAICS_Code__c || '',
                        description: policy.VRNA__Account__r.Business_NAICS_Code__r.NAICS_Description__c || '',
                        sicCode: policy.VRNA__Account__r.Business_NAICS_Code__r.NAICS_SIC__c || '',
                        nationalIndustryTitle: policy.VRNA__Account__r.Business_NAICS_Code__r.Industry_Title__c || ''
                    };
                } else {
                    this.existingNaicsData = null;
                }
                
                // Check if policy has billing record
                await this.checkPolicyHasBilling();
                
                this.hasLoaded = true;
            } else {
                this.submitError = 'No policy data received';
            }
        } catch (error) {
            console.error('Error in loadPolicyDetails:', error);
            console.error('Error details:', error.body?.message || error.message);
            this.submitError = 'Failed to load policy details: ' + (error.body?.message || error.message || 'Unknown error');
            // Scroll to the error element
            this.scrollToSubmitError();
        } finally {
            this.isLoading = false;
        }
    }

    // Wire error handlers
    handleObjectInfoError(error) {
        console.error('Error getting object info:', error);
        this.submitError = 'Failed to load object information';
        // Scroll to the error element
        this.scrollToSubmitError();
    }

    handlePicklistError(error) {
        console.error('Error getting picklist values:', error);
        this.submitError = 'Failed to load picklist options';
        // Scroll to the error element
        this.scrollToSubmitError();
    }

    // Watchers for picklist values
    renderedCallback() {
        // Handle object info errors
        if (this.objectInfo.error) {
            this.handleObjectInfoError(this.objectInfo.error);
        }

        // Handle picklist errors
        if (this.policyTermPicklistValues.error) {
            this.handlePicklistError(this.policyTermPicklistValues.error);
        }

        if (this.autoPayDeclinedPicklistValues.error) {
            this.handlePicklistError(this.autoPayDeclinedPicklistValues.error);
        }

        if (this.billingTypePicklistValues.error) {
            this.handlePicklistError(this.billingTypePicklistValues.error);
        }

        if (this.billingFrequencyPicklistValues.error) {
            this.handlePicklistError(this.billingFrequencyPicklistValues.error);
        }

        if (this.paymentTypePicklistValues.error) {
            this.handlePicklistError(this.paymentTypePicklistValues.error);
        }

        if (this.payModePicklistValues.error) {
            this.handlePicklistError(this.payModePicklistValues.error);
        }
    }

    handleInputChange(event) {
        const { name, value, type, checked } = event.target;
        
        // Handle checkbox inputs
        const fieldValue = type === 'checkbox' ? checked : value;

        // Create a new formData object to ensure proper reactivity
        this.formData = {
            ...this.formData,
            [name]: fieldValue
        };

        // Clear error when user starts typing
        if (this.errors[name]) {
            delete this.errors[name];
        }

        // Clear related validation errors when fields that affect validation logic change
        this.clearRelatedValidationErrors(name);
        
        // When "Billed via Broker" checkbox changes, clear Agency Code and UW Contact errors if they're no longer required
        if (name === 'billedViaBroker') {
            if (!this.isAgencyCodeRequired) {
                this.clearFieldError('agencyCode');
            }
            if (!this.isUWContactRequired) {
                this.clearFieldError('uwContact');
            }
        }

        // Add visual feedback for field completion
        this.addFieldCompletionFeedback(event.target);
    }
    
    clearFieldError(fieldName) {
        if (this.errors[fieldName]) {
            delete this.errors[fieldName];
        }
    }

    clearRelatedValidationErrors(changedFieldName) {
        // Clear billing frequency errors when policy term or dates change
        if (['policyTerm', 'effectiveDate', 'expirationDate'].includes(changedFieldName)) {
            if (this.errors.billingFrequency) {
                delete this.errors.billingFrequency;
            }
        }

        // Clear auto-pay declined errors when pay mode changes
        if (changedFieldName === 'payMode' || changedFieldName === 'billingType') {
            if (this.errors.offeredAutoPayDeclined) {
                delete this.errors.offeredAutoPayDeclined;
            }
        }

        // Clear agency billing related errors when billing type or frequency changes
        if (['billingType', 'billingFrequency'].includes(changedFieldName)) {
            if (this.errors.billingCompany) {
                delete this.errors.billingCompany;
            }
            if (this.errors.initialPremium) {
                delete this.errors.initialPremium;
            }
            if (this.errors.initialAmountCollected) {
                delete this.errors.initialAmountCollected;
            }
            if (this.errors.paymentType) {
                delete this.errors.paymentType;
            }
        }

        // Clear any general submission errors when user makes changes
        if (this.submitError) {
            this.submitError = '';
        }

        // Clear the specific field error that was just changed
        if (this.errors[changedFieldName]) {
            delete this.errors[changedFieldName];
        }
    }

    addFieldCompletionFeedback(fieldElement) {
        // Add visual feedback when field is completed
        if (fieldElement.value && fieldElement.value.trim() !== '') {
            fieldElement.classList.add('field-completed');
        } else {
            fieldElement.classList.remove('field-completed');
        }
    }

    handleBillingCompanyChange(event) {
        // For lightning-record-picker, event.detail.recordId contains the selected record ID
        this.formData.billingCompany = event.detail.recordId;
        
        if (this.errors.billingCompany) {
            delete this.errors.billingCompany;
        }
        // Clear submission errors when user makes changes
        if (this.submitError) {
            this.submitError = '';
        }
    }

    handleIssuingCarrierChange(event) {
        // For lightning-record-picker, event.detail.recordId contains the selected record ID
        this.formData.issuingCarrier = event.detail.recordId;
        
        if (this.errors.issuingCarrier) {
            delete this.errors.issuingCarrier;
        }
        // Clear submission errors when user makes changes
        if (this.submitError) {
            this.submitError = '';
        }
    }

    validateForm() {
        this.errors = {};
        let isValid = true;
        let firstErrorField = null;

        // Policy Information validation
        if (!this.formData.policyNumber || this.formData.policyNumber.trim() === '') {
            this.errors.policyNumber = 'Policy Number is required';
            if (!firstErrorField) {
                firstErrorField = 'policyNumber';
            }
            isValid = false;
        }

        if (!this.formData.effectiveDate) {
            this.errors.effectiveDate = 'Effective Date is required';
            if (!firstErrorField) {
                firstErrorField = 'effectiveDate';
            }
            isValid = false;
        }

        if (!this.formData.expirationDate) {
            this.errors.expirationDate = 'Expiration Date is required';
            if (!firstErrorField) {
                firstErrorField = 'expirationDate';
            }
            isValid = false;
        }

        if (!this.formData.policyTerm) {
            this.errors.policyTerm = 'Policy Term is required';
            if (!firstErrorField) {
                firstErrorField = 'policyTerm';
            }
            isValid = false;
        }

        // Billing & Payment validation
        if (!this.formData.billingType) {
            this.errors.billingType = 'Billing Type is required';
            if (!firstErrorField) {
                firstErrorField = 'billingType';
            }
            isValid = false;
        }

        if (!this.formData.billingFrequency) {
            this.errors.billingFrequency = 'Billing Frequency is required';
            if (!firstErrorField) {
                firstErrorField = 'billingFrequency';
            }
            isValid = false;
        }

        if (!this.formData.paymentType) {
            this.errors.paymentType = 'Payment Method is required';
            if (!firstErrorField) {
                firstErrorField = 'paymentType';
            }
            isValid = false;
        }

        if (!this.formData.payMode) {
            this.errors.payMode = 'Pay Mode is required';
            if (!firstErrorField) {
                firstErrorField = 'payMode';
            }
            isValid = false;
        }

        // Auto-pay declined validation (only if pay mode is manual)
        if (this.showAutoPayDeclinedField && !this.formData.offeredAutoPayDeclined) {
            this.errors.offeredAutoPayDeclined = 'Offered Auto-Pay? Declined by insured? is required when Pay Mode is Manual and Billing Type is Direct';
            if (!firstErrorField) {
                firstErrorField = 'offeredAutoPayDeclined';
            }
            isValid = false;
        }

        if (!this.formData.initialPremium || parseFloat(this.formData.initialPremium) <= 0) {
            this.errors.initialPremium = 'Initial Premium Amount must be greater than 0';
            if (!firstErrorField) {
                firstErrorField = 'initialPremium';
            }
            isValid = false;
        }

        if (!this.formData.initialAmountCollected || parseFloat(this.formData.initialAmountCollected) <= 0 || parseFloat(this.formData.initialAmountCollected) > parseFloat(this.formData.initialPremium)) {
            this.errors.initialAmountCollected = 'Initial Amount Collected must be greater than 0 and less than Initial Premium Amount';
            if (!firstErrorField) {
                firstErrorField = 'initialAmountCollected';
            }
            isValid = false;
        }

        // Billing Company is read-only and set automatically via Agency Code Input - no validation needed

        if (!this.formData.issuingCarrier || this.formData.issuingCarrier.toString().trim() === '') {
            this.errors.issuingCarrier = 'Issuing Carrier is required';
            if (!firstErrorField) {
                firstErrorField = 'issuingCarrier';
            }
            isValid = false;
        }

        // CL-specific validation
        if (this.isCommercial) {
            // Description of Operation validation
            if (!this.formData.detailedOperationsDescription || this.formData.detailedOperationsDescription.trim() === '') {
                this.errors.detailedOperationsDescription = 'Description of Operations is required for Commercial policies';
                if (!firstErrorField) {
                    firstErrorField = 'detailedOperationsDescription';
                }
                isValid = false;
            } else if (this.formData.detailedOperationsDescription.trim().length <= 30) {
                this.errors.detailedOperationsDescription = 'Description of Operations must be more than 30 characters';
                if (!firstErrorField) {
                    firstErrorField = 'detailedOperationsDescription';
                }
                isValid = false;
            }
            
            // NAICS validation
            if (!this.selectedNaicsData && !this.existingNaicsData) {
                this.errors.naicsCode = 'NAICS Code is required for Commercial policies';
                if (!firstErrorField) {
                    firstErrorField = 'naicsCode';
                }
                isValid = false;
            }
        }

        // Validate Agency Code
        // Mandatory: For all cases
        // Optional: When "Billed via Broker" checkbox is checked
        if (this.isAgencyCodeRequired && (!this.formData.agencyCode || this.formData.agencyCode.trim() === '')) {
            this.errors.agencyCode = 'Agency Code is required. Please use the Agency Code lookup to set the value.';
            if (!firstErrorField) {
                firstErrorField = 'agencyCode';
            }
            isValid = false;
        }
        
        // Validate UW Contact
        // Mandatory: Only for CL (Commercial Lines) policies when "Billed via Broker" checkbox is checked
        // Optional: In all other cases
        if (this.isUWContactRequired && (!this.formData.uwContactId || this.formData.uwContactId === '')) {
            this.errors.uwContact = 'Underwriting Contact is required for Commercial policies when "Billed via Broker" is checked. Please use the Agency Code input in the right panel to set the value.';
            if (!firstErrorField) {
                firstErrorField = 'uwContact';
            }
            isValid = false;
        }

        // Date validation
        if (this.formData.effectiveDate && this.formData.expirationDate) {
            const effectiveDate = new Date(this.formData.effectiveDate);
            const expirationDate = new Date(this.formData.expirationDate);

            if (effectiveDate >= expirationDate) {
                this.errors.expirationDate = 'Expiration Date must be after Effective Date';
                if (!firstErrorField) {
                    firstErrorField = 'expirationDate';
                }
                isValid = false;
            }
        }

        // Scroll to first error field if validation fails
        if (!isValid && firstErrorField) {
            this.scrollToErrorField(firstErrorField);
        }

        return isValid;
    }

    scrollToErrorField(fieldName) {
        // Wait for the next tick to ensure errors are rendered
        setTimeout(() => {
            const fieldElement = this.template.querySelector(`[name="${fieldName}"]`);
            if (fieldElement) {
                fieldElement.scrollIntoView({
                    behavior: 'smooth',
                    block: 'center'
                });
                fieldElement.focus();
            }
        }, 100);
    }

    // Check if binding consent is required (Agency + Annual billing + billing record exists)
    // Consent popup only makes sense when billing is already created
    // If billing doesn't exist, policy goes to Pending status with a warning message
    get requiresBindingConsent() {
        return this.policyHasBilling && 
               this.formData.billingType === 'Agency' && 
               this.formData.billingFrequency === 'Annual';
    }

    /**
     * Check if the current policy has a billing record
     */
    async checkPolicyHasBilling() {
        try {
            this.policyHasBilling = await hasBillingRecord({ policyId: this.rowId });
        } catch (error) {
            console.error('Error checking billing record:', error);
            this.policyHasBilling = false;
        }
    }

    async handleSave() {
        // Clear any previous submission errors
        this.submitError = '';

        if (!this.validateForm()) {
            this.submitError = 'Please correct the validation errors before submitting.';
            return;
        }

        // Check if binding consent is required and not yet confirmed
        if (this.requiresBindingConsent && !this.consentConfirmed) {
            // Store the save request and show consent modal
            this.showConsentModal = true;
            return;
        }

        this.isSaving = true;

        try {
            // Determine the status based on billing type and frequency
            let finalStatus = 'Written (Sold)';
            let statusMessage = 'Policy successfully renewed';

            if (this.showAgencyBillingWarning) {
                finalStatus = 'Pending';
                statusMessage = 'Policy moved to Pending status due to Agency billing with Annual frequency. Billing must be completed before moving to Written (Sold).';
            }

            // Prepare the data for the Apex method as a Map
            const policyUpdateData = {
                // Policy Information
                policyNumber: this.formData.policyNumber,
                effectiveDate: this.formData.effectiveDate,
                expirationDate: this.formData.expirationDate,
                policyTerm: this.formData.policyTerm,

                // Billing & Payment Information
                billingType: this.formData.billingType,
                billingFrequency: this.formData.billingFrequency,
                paymentType: this.formData.paymentType,
                payMode: this.formData.payMode,
                initialPremium: parseFloat(this.formData.initialPremium) || 0,
                initialAmountCollected: parseFloat(this.formData.initialAmountCollected) || 0,
                billingCompany: this.formData.billingCompany,
                issuingCarrier: this.formData.issuingCarrier,
                offeredAutoPayDeclined: this.formData.offeredAutoPayDeclined,
                
                // Additional fields
                detailedOperationsDescription: this.formData.detailedOperationsDescription || '',
                agencyCode: this.formData.agencyCode || '',
                uwContactId: this.formData.uwContactId || '',
                billedViaBroker: this.formData.billedViaBroker || false,

                // Binding Consent (set when user clicked "I Agree" in consent modal)
                bindingConsentProvided: this.consentConfirmed,

                // Status
                status: finalStatus
            };

            const result = await updatePolicyToWrittenSold({
                policyId: this.rowId,
                policyData: policyUpdateData
            });

            if (result) {
                // Dispatch success event to parent with more details
                this.dispatchEvent(new CustomEvent('policyrenewed', {
                    detail: {
                        policyId: this.rowId,
                        status: finalStatus,
                        policyData: policyUpdateData,
                        success: true,
                        message: statusMessage,
                        requiresBilling: this.showAgencyBillingWarning
                    }
                }));
                // this.refreshTable();

                // Let parent component handle closing the modal and showing toast
            } else {
                this.submitError = 'Failed to update policy. Please try again.';
                console.error('Save failed: No result returned');
                // Reset consent flag so user has to confirm again on next attempt
                this.consentConfirmed = false;
                // Scroll to the error element
                this.scrollToSubmitError();
            }
        } catch (error) {
            console.error('Error in handleSave:', error);
            let errorMessage = 'Failed to save policy: ';

            if (error.body && error.body.message) {
                errorMessage += error.body.message;
            } else if (error.message) {
                errorMessage += error.message;
            } else {
                errorMessage += 'Unknown error occurred.';
            }

            this.submitError = errorMessage;
            // Reset consent flag so user has to confirm again on next attempt
            this.consentConfirmed = false;
            // Scroll to the error element
            this.scrollToSubmitError();
        } finally {
            this.isSaving = false;
        }
    }

    handleCancel() {
        this.closeForm();
    }

    closeForm() {
        // Dispatch close event to parent component
        this.dispatchEvent(new CustomEvent('close', {
            detail: {
                policyId: this.rowId,
                hasChanges: this.hasUnsavedChanges()
            }
        }));
    }

    hasUnsavedChanges() {
        // Compare current form data with original data
        // For now, we'll check if any required fields have been modified
        const requiredFields = [
            'policyNumber', 'effectiveDate', 'expirationDate', 'policyTerm',
            'billingType', 'billingFrequency', 'paymentType', 'payMode',
            'initialPremium', 'initialAmountCollected', 'billingCompany', 'issuingCarrier'
        ];

        return requiredFields.some(field =>
            this.formData[field] && this.formData[field].toString().trim() !== ''
        );
    }

    formatDateForInput(dateString) {
        if (!dateString) return '';
        
        // If it's already in 'YYYY-MM-DD', just return it
        if (/^\d{4}-\d{2}-\d{2}$/.test(dateString)) {
            return dateString;
        }
    
        // Otherwise, parse and format safely
        const date = new Date(dateString);
        return [
            date.getFullYear(),
            String(date.getMonth() + 1).padStart(2, '0'),
            String(date.getDate()).padStart(2, '0')
        ].join('-');
    }

    scrollToSubmitError() {
        // Wait for the next tick to ensure errors are rendered
        setTimeout(() => {
            const errorElement = this.template.querySelector('.submission-error');
            if (errorElement) {
                errorElement.scrollIntoView({
                    behavior: 'smooth',
                    block: 'center'
                });
                errorElement.focus();
            }
        }, 100);
    }

    refreshTable() {
        // Dispatch a custom event to notify parent component to refresh data
        this.dispatchEvent(new CustomEvent('refreshdata', {
            detail: {
                message: 'Table data refresh requested'
            }
        }));
    }
    
    // NAICS Input Event Handlers
    handleNaicsSelected(event) {
        const { detail } = event;
        // Map the data structure from ri_NAICSInput component
        this.selectedNaicsData = {
            naicsCode: detail.naicsCode,
            description: detail.description,
            sicCode: detail.sicCode || null,
            nationalIndustryTitle: detail.nationalIndustryTitle || null
        };
        
        // Clear NAICS error if present
        if (this.errors.naicsCode) {
            delete this.errors.naicsCode;
        }
    }

    handleNaicsCleared(event) {
        event.preventDefault();
        this.selectedNaicsData = null;
        
        // Clear NAICS error if present
        if (this.errors.naicsCode) {
            delete this.errors.naicsCode;
        }
    }

    // Binding Consent Modal Handlers
    handleConsentConfirmed(event) {
        // User confirmed consent, set flag and proceed with save
        this.consentConfirmed = true;
        this.showConsentModal = false;
        // Call handleSave again - this time it will proceed since consentConfirmed is true
        this.handleSave();
    }

    handleConsentCancelled() {
        // User cancelled consent, close modal and don't proceed
        this.consentConfirmed = false;
        this.showConsentModal = false;
        this.isSaving = false;
    }
}
