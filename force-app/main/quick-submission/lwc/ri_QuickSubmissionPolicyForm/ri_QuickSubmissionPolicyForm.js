import { LightningElement, api, track, wire } from 'lwc';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import getPolicyRecordTypeId from '@salesforce/apex/RI_QuickProposal.getPolicyRecordTypeId';
import checkDuplicatePolicy from '@salesforce/apex/RI_QuickSubmissionService.checkDuplicatePolicy';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';

export default class Ri_QuickSubmissionPolicyForm extends LightningElement {
    @api department;
    
    _selectedPolicyData;
    @track policyData = {
        policyCoverageType: '',
        policyNumber: '',
        carrier: '',
        effectiveDate: '',
        expirationDate: '',
        policyBoundDate: '',
        premium: '',
        house: false
    };

    @api
    get selectedPolicyData() {
        return this._selectedPolicyData;
    }

    set selectedPolicyData(value) {
        this._selectedPolicyData = value;
        this.updateFormFromSelectedPolicy();
    }

    @track isLoading = false;
    @track policyRecordTypeId;
    @track policyCoverageTypeOptions = [];
    @track error;
    
    // Track which fields are prefilled for highlighting
    @track prefilledFields = new Set();
    
    // Duplicate policy checking
    @track isCheckingDuplicate = false;
    @track hasDuplicatePolicy = false;
    @track duplicatePolicy = null;

    @track carrierFilter = {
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
            },
            {
                fieldPath: 'Is_test_Carrier__c',
                operator: 'eq',
                value: false
            }
        ],
        filterLogic: '1 AND 2 AND 3'
    };

    // Wire service to get policy record type ID based on department
    @wire(getPolicyRecordTypeId, { lob: '$department', selectedAccountId: null })
    wiredPolicyRecordTypeId({ data, error }) {
        if (data) {
            this.policyRecordTypeId = data;
            this.error = undefined;
        } else if (error) {
            console.error('Error fetching policy record type ID:', error);
            this.error = error;
            this.policyRecordTypeId = null;
        }
    }

    // Wire service to get policy coverage type picklist values
    @wire(getPicklistValues, {
        recordTypeId: '$policyRecordTypeId',
        fieldApiName: POLICY_TYPE_FIELD
    })
    wiredPolicyCoverageTypeOptions({ data, error }) {
        if (data) {
            this.policyCoverageTypeOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value
            }));
        } else if (error) {
            console.error('Error fetching policy coverage type options:', error);
            this.policyCoverageTypeOptions = [];
        }
    }

    @api getFormData() {
        if (!this.validateFields()) {
            console.error('Policy form validation failed, returning null');
            return null;
        }

        const formData = { ...this.policyData };
              
        return formData;
    }

    get now() {
        return new Date().toISOString().split('T')[0];
    }

    setFormData(data) {
        this.policyData = { ...data };
    }



    updateFormFromSelectedPolicy() {
        if (this.selectedPolicyData) {
            // Format dates for input fields
            const formatDate = (dateString) => {
                if (!dateString) return '';
                const date = new Date(dateString);
                return date.toISOString().split('T')[0];
            };

            const carrierValue = this.selectedPolicyData.VRNA__Issuing_Carrier__c || '';

            this.policyData = {
                policyCoverageType: this.selectedPolicyData.VRNA__Policy_Type__c || '',
                carrier: carrierValue,
                effectiveDate: formatDate(this.selectedPolicyData.VRNA__Effective_Date__c),
                expirationDate: formatDate(this.selectedPolicyData.VRNA__Expiration_Date__c),
                policyBoundDate: formatDate(this.selectedPolicyData.Date_Bound__c),
                policyNumber: this.selectedPolicyData.VRNA__Policy_Number__c || '',
                premium: this.selectedPolicyData.VRNA__Initial_Premium_Amount__c || '',
                house: this.selectedPolicyData.VRNA__House__c || false
            };

            // If the selected policy doesn't have a carrier value, explicitly clear the carrier field
            if (!carrierValue) {
                // Use setTimeout to ensure the DOM is updated before clearing the field
                setTimeout(() => {
                    this.clearCarrierField();
                }, 0);
            }
        } else {
            // Clear all fields when no policy is selected
            this.policyData = {
                policyCoverageType: '',
                carrier: '',
                effectiveDate: '',
                expirationDate: '',
                policyBoundDate: '',
                policyNumber: '',
                premium: '',
                house: false
            };
            
            this.forceResetCarrierField();
        }
    }

    clearCarrierField() {
        this.policyData.carrier = '';
        this.clearFieldError('carrier');
        
        // Clear the visual state of the record picker
        const recordPicker = this.template.querySelector("lightning-record-picker[data-id='carrier']");
        if (recordPicker) {
            recordPicker.clearSelection();
        }
        
        // Force a re-render by updating the value
        this.policyData = { ...this.policyData };
    }

    handleCarrierSelectChange(event) {
        // lightning-record-picker returns recordId in event.detail.recordId
        const carrierId = event.detail.recordId;
        
        // Remove field from prefilled tracking when user manually changes it
        this.prefilledFields.delete('carrier');
        
        if (carrierId && carrierId !== null && carrierId !== '') {
            this.policyData.carrier = carrierId;
            this.clearFieldError('carrier');
        } else {
            // If carrier is cleared (recordId is null), ensure the field is properly reset
            this.policyData.carrier = '';
            this.clearFieldError('carrier');
            
            // Force the record picker to reset its internal state
            setTimeout(() => {
                const recordPicker = this.template.querySelector("lightning-record-picker[data-id='carrier']");
                if (recordPicker) {
                    recordPicker.clearSelection();
                }
            }, 0);
        }
        
        // Force a re-render
        this.policyData = { ...this.policyData };
    }

    handleCarrierBlur() {
        // Additional handling when the carrier field loses focus
        if (!this.policyData.carrier) {
            this.clearFieldError('carrier');
        }
    }

    forceResetCarrierField() {
        // Force reset the carrier field completely
        this.policyData.carrier = '';
        this.clearFieldError('carrier');
        
        const recordPicker = this.template.querySelector("lightning-record-picker[data-id='carrier']");
        if (recordPicker) {
            recordPicker.clearSelection();
        }
        
        // Force a re-render
        this.policyData = { ...this.policyData };
    }

    handleFieldChange(event) {
        const { name, value } = event.target;
        this.policyData[name] = value;
        
        // Remove field from prefilled tracking when user manually changes it
        this.prefilledFields.delete(name);
        
        // Clear validation error for the field being changed
        this.clearFieldError(name);
        
        // Real-time date validation - show errors immediately when invalid values are entered
        if (name === 'effectiveDate' || name === 'expirationDate' || name === 'policyBoundDate') {
            // Validate immediately and show errors
            this.validateDateField(name, true);
            
            // When effective date changes, re-validate dependent fields
            if (name === 'effectiveDate') {
                if (this.policyData.expirationDate) {
                    this.validateDateField('expirationDate', true);
                }
                if (this.policyData.policyBoundDate) {
                    this.validateDateField('policyBoundDate', true);
                }
            }
        }
        
        // Check for duplicates when policy number, effective date, carrier, or policy type changes
        if (name === 'policyNumber' || name === 'effectiveDate' || name === 'carrier' || name === 'policyCoverageType') {
            // Clear any existing duplicate error first
            this.clearFieldError('policyNumber');
            this.clearDuplicatePolicyState();
            
            // Trigger duplicate check
            this.debounceDuplicateCheck();
        }
    }

    /**
     * Normalize a date (remove time component)
     * @param {string|Date} date - The date to normalize
     * @returns {Date} - Normalized date with time set to midnight
     */
    normalizeDate(date) {
        const d = new Date(date);
        d.setHours(0, 0, 0, 0);
        return d;
    }

    /**
     * Format a date for display
     * @param {Date} date - The date to format
     * @returns {string} - Formatted date string
     */
    formatDate(date) {
        return date.toLocaleDateString('en-US', {
            month: 'short',
            day: 'numeric',
            year: 'numeric'
        });
    }

    /**
     * Main date validation method - validates and shows errors only when called from validateFields()
     * @param {string} fieldName - The name of the date field to validate
     * @param {boolean} showErrors - Whether to show error messages (default: true)
     * @returns {boolean} - Returns true if valid, false otherwise
     */
    validateDateField(fieldName, showErrors = true) {
        const value = this.policyData[fieldName];
        if (!value) return true; // Empty handled elsewhere

        const fieldValue = this.normalizeDate(value);
        const today = this.normalizeDate(new Date());
        let errorMessage = '';

        switch (fieldName) {
            case 'expirationDate':
                errorMessage = this.validateExpirationDate(fieldValue);
                break;
            case 'policyBoundDate':
                errorMessage = this.validatePolicyBoundDate(fieldValue, today);
                break;
            default:
                return true; // No validation rule for other fields
        }

        const isValid = !errorMessage;
        if (showErrors) {
            if (isValid) {
                this.clearFieldError(fieldName);
            } else {
                this.showErrorMessage(fieldName, errorMessage);
            }
        }

        return isValid;
    }

    /**
     * Specific rule: expirationDate must be > effectiveDate
     * @param {Date} expirationDate - The expiration date to validate
     * @returns {string} - Error message if invalid, empty string if valid
     */
    validateExpirationDate(expirationDate) {
        const { effectiveDate } = this.policyData;
        if (!effectiveDate) return '';
        const effective = this.normalizeDate(effectiveDate);
        if (expirationDate <= effective) {
            return 'Expiration Date must be later than Effective Date';
        }
        return '';
    }

    /**
     * Specific rule: policyBoundDate must not be after effectiveDate or in future
     * @param {Date} boundDate - The bound date to validate
     * @param {Date} today - Today's date (normalized)
     * @returns {string} - Error message if invalid, empty string if valid
     */
    validatePolicyBoundDate(boundDate, today) {
        const { effectiveDate } = this.policyData;
        // Check if after effective date
        if (effectiveDate) {
            const effective = this.normalizeDate(effectiveDate);
            if (boundDate > effective) {
                return `Value must be ${this.formatDate(effective)} or earlier.`;
            }
        }
        // Check if in the future
        if (boundDate > today) {
            return `Value must be ${this.formatDate(today)} or earlier.`;
        }
        return '';
    }

    validateFields() {
        let isValid = true;
        let missingFields = [];

        // Policy Details validation
        if (!this.policyData.policyCoverageType) {
            isValid = false;
            missingFields.push("Policy/Coverage Type");
            this.showErrorMessage("policyCoverageType", "Policy/Coverage Type is required");
        }
        if (!this.policyData.effectiveDate) {
            isValid = false;
            missingFields.push("Effective Date");
            this.showErrorMessage("effectiveDate", "Effective Date is required");
        }
        if (!this.policyData.expirationDate) {
            isValid = false;
            missingFields.push("Expiration Date");
            this.showErrorMessage("expirationDate", "Expiration Date is required");
        } else if (!this.validateDateField('expirationDate', true)) {
            isValid = false;
            missingFields.push("Expiration Date");
        }
        if (!this.policyData.policyBoundDate) {
            isValid = false;
            missingFields.push("Policy Bound Date");
            this.showErrorMessage("policyBoundDate", "Policy Bound Date is required");
        } else if (!this.validateDateField('policyBoundDate', true)) {
            isValid = false;
            missingFields.push("Policy Bound Date");
        }
        if (!this.policyData.policyNumber) {
            isValid = false;
            missingFields.push("Policy Number");
            this.showErrorMessage("policyNumber", "Policy Number is required");
        }
        if (!this.policyData.premium) {
            isValid = false;
            missingFields.push("Premium");
            this.showErrorMessage("premium", "Premium is required");
        } else if (parseFloat(this.policyData.premium) === 0) {
            isValid = false;
            missingFields.push("Premium");
            this.showErrorMessage("premium", "Premium cannot be 0. Please enter a value greater than 0.");
        }
        if (!this.policyData.carrier) {
            isValid = false;
            missingFields.push("Carrier");
            this.showErrorMessage("carrier", "Carrier is required");
        }
        
        // Check for duplicate policy - error should already be shown inline in the field
        if (this.hasDuplicatePolicy && this.duplicatePolicy) {
            isValid = false;
        }
        
        if (!isValid) {
            console.error('Policy form validation failed. Missing fields:', missingFields);
        }

        return isValid;
    }

    @api
    validate() {
        const result = this.validateFields();
        return result;
    }

    showErrorMessage(field, message) {
        const inputField = this.template.querySelector(`[data-id="${field}"]`);
        if (inputField) {
            inputField.setCustomValidity(message);
            inputField.reportValidity();
        }
    }

    clearFieldError(field) {
        const inputField = this.template.querySelector(`[data-id="${field}"]`);
        if (inputField) {
            inputField.setCustomValidity('');
            // Don't call reportValidity() here to prevent premature validation
        }
    }

    scrollToError(elementName) {
        const inputField = this.template.querySelector(`[data-id="${elementName}"]`);
        if (inputField) {
            inputField.scrollIntoView({
                behavior: 'smooth',
                block: 'center',
                inline: 'nearest'
            });
        }
    }

    // Method to check if a field is prefilled
    isFieldPrefilled(fieldName) {
        return this.prefilledFields.has(fieldName);
    }


    // Getter methods for CSS classes
    get policyCoverageTypeClass() {
        return this.isFieldPrefilled('policyCoverageType') ? 'prefilled-field' : '';
    }

    get policyNumberClass() {
        return this.isFieldPrefilled('policyNumber') ? 'prefilled-field' : '';
    }

    get carrierClass() {
        return this.isFieldPrefilled('carrier') ? 'prefilled-field' : '';
    }

    get effectiveDateClass() {
        return this.isFieldPrefilled('effectiveDate') ? 'prefilled-field' : '';
    }

    get expirationDateClass() {
        return this.isFieldPrefilled('expirationDate') ? 'prefilled-field' : '';
    }

    get policyBoundDateClass() {
        return this.isFieldPrefilled('policyBoundDate') ? 'prefilled-field' : '';
    }

    get premiumClass() {
        return this.isFieldPrefilled('premium') ? 'prefilled-field' : '';
    }

    // Method to prefill policy fields from selected policy
    @api
    prefillPolicyFields(policy) {
        if (!policy) return;
        
        // Clear previous prefilled fields
        this.prefilledFields.clear();
        
        // Format dates for input fields
        const formatDate = (dateString) => {
            if (!dateString) return '';
            const date = new Date(dateString);
            return date.toISOString().split('T')[0];
        };
        
        // Prefill policy information fields using correct field names
        this.policyData = {
            ...this.policyData, // Keep existing values for fields not being prefilled
            policyCoverageType: policy.VRNA__Policy_Type__c || this.policyData.policyCoverageType,
            policyNumber: policy.VRNA__Policy_Number__c || this.policyData.policyNumber,
            carrier: policy.VRNA__Issuing_Carrier__c || this.policyData.carrier,
            effectiveDate: formatDate(policy.VRNA__Effective_Date__c) || this.policyData.effectiveDate,
            expirationDate: formatDate(policy.VRNA__Expiration_Date__c) || this.policyData.expirationDate,
            policyBoundDate: formatDate(policy.Date_Bound__c) || this.policyData.policyBoundDate,
            premium: policy.VRNA__Initial_Premium_Amount__c ? policy.VRNA__Initial_Premium_Amount__c.toString() : this.policyData.premium,
            agencyCode: policy.VRNA__Agency_Code__c || this.policyData.agencyCode
        };
        
        // Track which fields were prefilled
        if (policy.VRNA__Policy_Type__c) this.prefilledFields.add('policyCoverageType');
        if (policy.VRNA__Policy_Number__c) this.prefilledFields.add('policyNumber');
        if (policy.VRNA__Issuing_Carrier__c) this.prefilledFields.add('carrier');
        if (policy.VRNA__Effective_Date__c) this.prefilledFields.add('effectiveDate');
        if (policy.VRNA__Expiration_Date__c) this.prefilledFields.add('expirationDate');
        if (policy.Date_Bound__c) this.prefilledFields.add('policyBoundDate');
        if (policy.VRNA__Initial_Premium_Amount__c) this.prefilledFields.add('premium');
        
        // Force re-render
        this.policyData = { ...this.policyData };
        
        // Check for duplicates when policy data is prefilled
        if (policy.VRNA__Policy_Number__c && policy.VRNA__Effective_Date__c && 
            policy.VRNA__Issuing_Carrier__c && policy.VRNA__Policy_Type__c) {
            // Clear any existing duplicate state first
            this.clearDuplicatePolicyState();
            this.clearFieldError('policyNumber');
            
            // Trigger duplicate check for prefilled policy data
            this.debounceDuplicateCheck();
        }
        
        
        // Prefilled fields will be highlighted via CSS classes
        
    }

    // Method to clear policy fields when policy is deselected
    @api
    clearPolicyFields() {
        
        // Clear prefilled fields tracking to remove highlighting
        this.prefilledFields.clear();
        
        // Clear all policy fields
        this.policyData = {
            ...this.policyData, // Keep existing values for fields not being cleared
            policyCoverageType: '',
            policyNumber: '',
            carrier: '',
            effectiveDate: '',
            expirationDate: '',
            policyBoundDate: '',
            premium: ''
        };
        
        // Reset carrier field UI
        this.forceResetCarrierField();
        
        // Clear duplicate policy state
        this.hasDuplicatePolicy = false;
        this.duplicatePolicy = null;
        this.clearFieldError('policyNumber');
        
        // Force re-render
        this.policyData = { ...this.policyData };
        
    }

    // Debounce duplicate checking to avoid excessive API calls
    debounceDuplicateCheck() {
        clearTimeout(this.duplicateCheckTimeout);
        this.duplicateCheckTimeout = setTimeout(() => {
            this.checkForDuplicatePolicy();
        }, 500); // Wait 500ms after user stops typing
    }

    shouldCheckDuplicate() {
        return this.policyData.policyNumber && this.policyData.effectiveDate && 
               this.policyData.carrier && this.policyData.policyCoverageType;
    }

    async checkForDuplicatePolicy() {
        if (this.isCheckingDuplicate || !this.shouldCheckDuplicate()) return;
        
        this.isCheckingDuplicate = true;
        try {
            const result = await checkDuplicatePolicy({
                policyNumber: this.policyData.policyNumber,
                effectiveDate: this.policyData.effectiveDate,
                carrierId: this.policyData.carrier,
                policyType: this.policyData.policyCoverageType
            });
            
            this.hasDuplicatePolicy = result.hasDuplicate;
            this.duplicatePolicy = result.duplicatePolicy;
            
            // Show error directly in the policy number field if duplicate found
            if (this.hasDuplicatePolicy && this.duplicatePolicy) {
                this.showErrorMessage('policyNumber', 'Policy number already exists');
            } else {
                // Clear any existing error if no duplicate found
                this.clearFieldError('policyNumber');
            }
            
        } catch (error) {
            console.error('Error checking for duplicate policy:', error);
            this.hasDuplicatePolicy = false;
            this.duplicatePolicy = null;
            
        } finally {
            this.isCheckingDuplicate = false;
        }
    }

    // Method to clear duplicate policy state
    clearDuplicatePolicyState() {
        this.hasDuplicatePolicy = false;
        this.duplicatePolicy = null;
    }
}
