import { LightningElement, api, track, wire } from 'lwc';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import POLICY_BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import POLICY_BILLING_FREQUENCY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Frequency__c';
import POLICY_PAYMENT_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.Payment_Type__c';
import POLICY_PAY_MODE_FIELD from '@salesforce/schema/VRNA__Policy__c.Pay_Mode__c';
import POLICY_POLICY_TERM_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Term__c';
import POLICY_AUTO_PAY_DECLINED_FIELD from '@salesforce/schema/VRNA__Policy__c.Offered_Auto_Pay_Declined_by_insured__c';
import getPolicyDetails from '@salesforce/apex/RI_RenewPolicyController.getPolicyDetails';
import updatePolicyToWrittenSold from '@salesforce/apex/RI_RenewPolicyController.updatePolicyToWrittenSold';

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
        offeredAutoPayDeclined: ''
    };
    @track errors = {};
    @track isLoading = true;
    @track isSaving = false;
    @track hasLoaded = false;
    @track submitError = ''; // For showing submission errors within modal
    @track agencyBillingWarning = ''; // For showing agency billing warning
    @track policyRecordTypeId; // Add this property to store the policy's record type ID

    // Filter criteria for record pickers - removed for flexibility
    // Users can search and select any account they need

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

        return dynamicRequiredFields.every(field =>
            this.formData[field] && this.formData[field].toString().trim() !== ''
        );
    }

    // Computed property to show/hide auto-pay declined field
    get showAutoPayDeclinedField() {
        return this.formData.payMode === 'Manual' && this.formData.billingType === 'Direct';
    }

    // Computed property to check if agency billing warning should be shown
    get showAgencyBillingWarning() {
        return this.formData.billingType === 'Agency' && this.formData.billingFrequency === 'Annual';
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

    // Computed property to get the record type ID for picklist values
    get policyRecordTypeId() {
        // If we have the policy's record type ID, use it; otherwise fall back to default
        return this.policyRecordTypeId || (this.objectInfo.data ? this.objectInfo.data.defaultRecordTypeId : null);
    }

    // Filter for billing company record picker
    get billingCompanyFilter() {
        return {
            criteria: [
                {
                    fieldPath: "RecordType.DeveloperName",
                    operator: "eq",
                    value: "Carrier_Broker_Billing_Company"
                },
                {
                    fieldPath: "VRNA__Billing_Company__c",
                    operator: "eq",
                    value: true
                },
                {
                    fieldPath: "VRNA__MGA_Broker_Checkbox__c",
                    operator: "eq",
                    value: true
                }
            ],
            filterLogic: "1 AND (2 OR 3)"
        };
    }

    // Filter for issuing carrier record picker
    get issuingCarrierFilter() {
        return {
            criteria: [
                {
                    fieldPath: "RecordType.DeveloperName",
                    operator: "eq",
                    value: "Carrier_Broker_Billing_Company"
                },
                {
                    fieldPath: "VRNA__Issuing_Carrier__c",
                    operator: "eq",
                    value: true
                }
            ],
            filterLogic: "1 AND 2"
        };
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
                this.policyRecordTypeId = policy.RecordTypeId;
                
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
                    offeredAutoPayDeclined: policy.Offered_Auto_Pay_Declined_by_insured__c || ''
                };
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
        const { name, value } = event.target;

        // Create a new formData object to ensure proper reactivity
        this.formData = {
            ...this.formData,
            [name]: value
        };

        // Clear error when user starts typing
        if (this.errors[name]) {
            delete this.errors[name];
        }

        // Clear related validation errors when fields that affect validation logic change
        this.clearRelatedValidationErrors(name);

        // Add visual feedback for field completion
        this.addFieldCompletionFeedback(event.target);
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

        if (!this.formData.billingCompany || this.formData.billingCompany.toString().trim() === '') {
            this.errors.billingCompany = 'Billing Company is required';
            if (!firstErrorField) {
                firstErrorField = 'billingCompany';
            }
            isValid = false;
        }

        if (!this.formData.issuingCarrier || this.formData.issuingCarrier.toString().trim() === '') {
            this.errors.issuingCarrier = 'Issuing Carrier is required';
            if (!firstErrorField) {
                firstErrorField = 'issuingCarrier';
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

    async handleSave() {
        // Clear any previous submission errors
        this.submitError = '';

        if (!this.validateForm()) {
            this.submitError = 'Please correct the validation errors before submitting.';
            return;
        }

        this.isSaving = true;

        try {
            // Determine the status based on billing type and frequency
            let finalStatus = 'Written (Sold)';
            let statusMessage = 'Policy successfully renewed to Written (Sold) status';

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
}
