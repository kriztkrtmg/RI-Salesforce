import { LightningElement, track, api, wire } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import { getRecord } from 'lightning/uiRecordApi';
import { updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import BILLING_FREQUENCY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Frequency__c';
import POST_BIND_INSPECTION_REQUIRED_FIELD from '@salesforce/schema/VRNA__Policy__c.Post_Bind_Inspection_Required__c';
import PAY_MODE_FIELD from '@salesforce/schema/VRNA__Policy__c.Pay_Mode__c';
import PAYMENT_METHOD_FIELD from '@salesforce/schema/VRNA__Policy__c.Payment_Type__c';
import OFFERED_300K_PERSONAL_LIABILITY_LIMIT_FIELD from '@salesforce/schema/VRNA__Policy__c.Offered_300K_Personal_Liability_Limit__c';
import INSURED_PREFER_100K_OR_CARRIER_LIMIT_FIELD from '@salesforce/schema/VRNA__Policy__c.Insured_Prefer_100K_or_Carrier_Limit__c';
import OFFERED_AUTO_PAY_DECLINED_BY_INSURED_FIELD from '@salesforce/schema/VRNA__Policy__c.Offered_Auto_Pay_Declined_by_Insured__c';
import VRNA__INITIAL_PREMIUM_AMOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Premium_Amount__c';
import VRNA__BILLING_COMPANY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__c';
import VRNA__ISSUING_CARRIER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__c';
import VRNA__AGENCY_CODE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency_Code__c';
import UW_CONTACT_FIELD from '@salesforce/schema/VRNA__Policy__c.UW_Contact__c';
import UW_CONTACT_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.UW_Contact__r.Name';
import BILLING_COMPANY_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__r.Name';
import INITIAL_AMOUNT_COLLECTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Initial_Amount_Collected__c';
import VRNA__CUSTOM_FEE_2_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Custom_Fee_2__c';
import BILLED_VIA_BROKER_FIELD from '@salesforce/schema/VRNA__Policy__c.Billed_Via_Broker__c';
import DETAILED_OPERATION_DESCRIPTIONS_FIELD from '@salesforce/schema/VRNA__Policy__c.Detailed_Operation_Descriptions__c';
import PLEASE_PROVIDE_MORE_DETAIL_FIELD from '@salesforce/schema/VRNA__Policy__c.Please_provide_more_detail__c';

export default class RI_QuickSubmissionBilling extends LightningElement {
    @api account;
    @api policy;
    @api isInModal = false;
    @api hasBillingRecord = false; // Set to true if billing record already exists for this policy

    agencyBilledMessage = 'This policy has Agency billing and an Annual billing frequency. Make sure to use the Insert Billing option later to complete the submission.';

    get bottomNavigationClass() {
        return this.isInModal ? 'bottom-navigation in-modal' : 'bottom-navigation';
    }

    get policyRecordId() {
        return this.policy?.Id;
    }

    // Wire to get policy record updates (for agency code, UW contact, billing company, and billed via broker changes from ri_AgencyCodeInput)
    @wire(getRecord, { 
        recordId: '$policyRecordId', 
        fields: [VRNA__AGENCY_CODE_FIELD, UW_CONTACT_FIELD, UW_CONTACT_NAME_FIELD, VRNA__BILLING_COMPANY_FIELD, BILLING_COMPANY_NAME_FIELD, BILLED_VIA_BROKER_FIELD] 
    })
    wiredPolicy({ error, data }) {
        if (data) {
            // Update localFormData when agency code changes from ri_AgencyCodeInput
            const agencyCode = data.fields.VRNA__Agency_Code__c?.value || '';
            if (this.localFormData && this.localFormData.agencyCode !== agencyCode) {
                this.localFormData.agencyCode = agencyCode;
            }
            
            // Update UW Contact info - try displayValue first, then relationship field, then fallback to empty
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
            
            if (this.localFormData) {
                this.localFormData.uwContactId = uwContactId;
                this.localFormData.uwContactName = uwContactName;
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
            
            if (this.localFormData) {
                this.localFormData.billingCompanyId = billingCompanyId;
                this.localFormData.billingCompanyName = billingCompanyName;
            }
            
            // Update Billed via Broker from policy (set by Agency Code Input)
            const billedViaBroker = data.fields.Billed_Via_Broker__c?.value || false;
            if (this.localFormData && this.localFormData.billedViaBroker !== billedViaBroker) {
                this.localFormData.billedViaBroker = billedViaBroker;
            }
        } else if (error) {
            console.error('Error loading policy:', error);
        }
    }
    
    // Getter for UW Contact display value
    get uwContactDisplayValue() {
        // First try from localFormData (updated via wire)
        if (this.localFormData?.uwContactName) {
            return this.localFormData.uwContactName;
        }
        // Fallback to policy object if available
        if (this.policy?.UW_Contact__r?.Name) {
            return this.policy.UW_Contact__r.Name;
        }
        return '';
    }

    connectedCallback() {
        if (this.policy) {
            // Initialize properties from policy data
            this.recordId = this.policy.Id;
            this.policyType = this.policy.VRNA__Policy_Type__c;
            this.department = this.policy.VRNA__Department__c;
            this.riskState = this.policy.VRNA__Policy_Issuing_State_picklist__c;
            this.issuingCarrierId = this.policy.VRNA__Issuing_Carrier__c;
            this.recordTypeId = this.policy.RecordTypeId;

            // Initialize form data with existing policy values
            this.localFormData = {
                billingType: this.policy.VRNA__Billing_Type__c || '',
                initialPremiumAmount: this.policy.VRNA__Initial_Premium_Amount__c || '',
                billingFrequency: this.policy.VRNA__Billing_Frequency__c || '',
                billedViaBroker: this.policy.Billed_Via_Broker__c || false,
                billingCompanyId: this.policy.VRNA__Billing_Company__c || '',
                billingCompanyName: this.policy.VRNA__Billing_Company__r?.Name || '',
                agentFee: this.policy.VRNA__Custom_Fee_2__c || '',
                agencyCode: this.policy.VRNA__Agency_Code__c || '',
                uwContactId: this.policy.UW_Contact__c || null,
                uwContactName: this.policy.UW_Contact__r?.Name || '',
                postBindInspectionRequired: this.policy.Post_Bind_Inspection_Required__c || '',
                paymentMethod: this.policy.Payment_Type__c || '',
                payMode: this.policy.Pay_Mode__c || '',
                initialAmountCollected: this.policy.Initial_Amount_Collected__c || '',
                detailedOperationsDescription: this.policy.Detailed_Operation_Descriptions__c || '',
                offered300KPersonalLiabilityLimit: this.policy.Offered_300K_Personal_Liability_limit__c || '',
                insuredPrefer100KOrCarrierLimit: this.policy.Insured_prefer_100K_or_carrier_limit__c || '',
                offeredAutoPayDeclinedByInsured: this.policy.Offered_Auto_Pay_Declined_by_insured__c || '',
                issuingCarrierId: this.policy.VRNA__Issuing_Carrier__c || '',
                moreDetail: this.policy.Please_provide_more_detail__c || ''
            };

        }
    }

    // Getter methods for computed properties
    get issuingCarrierName() {
        return this.policy?.VRNA__Issuing_Carrier__r?.Name || '';
    }

    get accountName() {
        return this.policy?.VRNA__Account__r?.Name || '';
    }

    get policyNumber() {
        return this.policy?.VRNA__Policy_Number__c || '';
    }

    get effectiveDate() {
        return this.policy?.VRNA__Effective_Date__c || '';
    }

    get expirationDate() {
        return this.policy?.VRNA__Expiration_Date__c || '';
    }

    get policyStatus() {
        return this.policy?.VRNA__Status__c || '';
    }

    get shouldShowAgencyBilledMessage() {
        // Don't show message if billing record already exists
        if (this.hasBillingRecord) {
            return false;
        }
        return this.localFormData.billingType === 'Agency' && this.localFormData.billingFrequency === 'Annual';
    }

    @track localFormData = {};

    @track isLoading = false;

    @track billingTypeOptions = [];
    @track billingFrequencyOptions = [];
    @track postBindInspectionRequiredOptions = [];
    @track paymentMethodOptions = [];
    @track payModeOptions = [];
    @track offered300KPersonalLiabilityLimitOptions = [];
    @track insuredPrefer100KOrCarrierLimitOptions = [];
    @track offeredAutoPayDeclinedByInsuredOptions = [];
    @track recordTypeId;
    @track billingCompanyErrorMessage = '';

    // Policy properties
    recordId;
    policyType;
    department;
    riskState;
    issuingCarrierId;

    get carrierAccountFilterCriteria() {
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
                },
                {
                    fieldPath: "Is_test_Carrier__c",
                    operator: "eq",
                    value: false
                }
            ],
            filterLogic: "1 AND 2 AND 3"
        }
    };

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
                },
                {
                    fieldPath: "Is_test_Carrier__c",
                    operator: "eq",
                    value: false
                }
            ],
            filterLogic: "1 AND (2 OR 3) AND 4"
        };
    }

    get showPostBindInspectionRequired() {
        const excludedCarriers = ['Orion180 Insurance Co', 'Orion180 Select Ins Co'];
        return !excludedCarriers.includes(this.issuingCarrierName);
    }

    get showOfferedAutoPay() {
        return this.department === 'Personal' && this.localFormData.payMode === 'Manual' && this.localFormData.billingType === 'Direct';
    }

    get show300KPersonalLiability() {
        const eligiblePolicyTypes = [
            'Condominium',
            'Dwelling Fire',
            'Homeowners',
            'Mobile Homeowners',
            'Personal Liability',
            'Manufactured Homes',
            'Renters'
        ];
        return eligiblePolicyTypes.includes(this.policyType);
    }

    get showInsuredPrefer100K() {
        return (
            this.show300KPersonalLiability &&
            this.localFormData.offered300KPersonalLiabilityLimit === 'No'
        );
    }

    get showMoreDetail() {
        return (
            this.showInsuredPrefer100K &&
            this.localFormData.insuredPrefer100KOrCarrierLimit === 'Insured Request'
        );
    }

    get filteredPayModeOptions() {
        if (['Cheque', 'Cash', 'Money Order'].includes(this.localFormData.paymentMethod)) {
            return this.payModeOptions.filter(
                (option) => option.value === 'Manual'
            );
        }
        return this.payModeOptions;
    }

    get isCommercialOrTrucking() {
        return this.department === 'Commercial' || this.department === 'Trucking';
    }

    get isTexasRiskState() {
        return this.riskState === 'TX';
    }
    
    // Check if Agency Code is required
    // Mandatory: For all cases
    // Optional: When "Billed via Broker" checkbox is checked
    get isAgencyCodeRequired() {
        return !this.localFormData.billedViaBroker;
    }
    
    // Check if UW Contact is required
    // Mandatory: Only for CL (Commercial Lines) policies when "Billed via Broker" checkbox is checked
    // Optional: In all other cases
    get isUWContactRequired() {
        return this.department === 'Commercial' && this.localFormData.billedViaBroker === true;
    }

    handleFieldChange(event) {
        const { name, value, type, checked } = event.target;
        if (type === 'checkbox') {
            this.localFormData[name] = checked;
        } else {
            this.localFormData[name] = value;
        }

        this.clearFieldError(name);
        
        // When "Billed via Broker" checkbox changes, clear Agency Code and UW Contact errors if they're no longer required
        if (name === 'billedViaBroker') {
            if (!this.isAgencyCodeRequired) {
                this.clearFieldError('agencyCode');
            }
            if (!this.isUWContactRequired) {
                this.clearFieldError('uwContact');
            }
            // Clear Billing Company error when checkbox state changes
            this.billingCompanyErrorMessage = '';
        }
        
        if (name === 'paymentMethod' && ['Cheque', 'Cash', 'Money Order'].includes(value)) {
            this.localFormData.payMode = 'Manual';
        }
        if (name === 'offered300KPersonalLiabilityLimit') {
            this.clearFieldError('insuredPrefer100KOrCarrierLimit');
            if (value !== 'No') {
                this.localFormData.insuredPrefer100KOrCarrierLimit = '';
            }
        }
    }

    clearFieldError(fieldName) {
        const field = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (field) {
            field.setCustomValidity('');
            // Don't call reportValidity() for detailed operations description to avoid premature validation
            if (fieldName !== 'detailedOperationsDescription') {
                field.reportValidity();
            }
        }
        
        // Clear billing company error message if it's being cleared
        if (fieldName === 'billingCompanyId') {
            this.billingCompanyErrorMessage = '';
        }
    }

    // Handle Billing Company change when Billed via Broker is checked
    handleBillingCompanyChange(event) {
        const selectedRecordId = event.detail.recordId;
        if (selectedRecordId) {
            this.localFormData.billingCompanyId = selectedRecordId;
            // Note: billingCompanyName will be populated via wire service
        } else {
            this.localFormData.billingCompanyId = '';
            this.localFormData.billingCompanyName = '';
        }
        this.billingCompanyErrorMessage = '';
        this.clearFieldError('billingCompanyId');
    }

    handleIssuingCarrierChange(event) {
        this.localFormData.issuingCarrierId = event.detail.recordId;
        this.clearFieldError('issuingCarrierId');
    }

    validatePremiumAmounts() {
        const initialPremium = parseFloat(this.localFormData.initialPremiumAmount) || 0;
        const initialCollected = parseFloat(this.localFormData.initialAmountCollected) || 0;
        const billingFreq = this.localFormData.billingFrequency;

        this.clearFieldError('initialPremiumAmount');
        this.clearFieldError('initialAmountCollected');

        // Only validate if fields have values (not empty) - this prevents premature validation
        if (this.localFormData.initialPremiumAmount && initialPremium === 0) {
            this.showErrorMessage('initialPremiumAmount', 'Initial Premium Amount cannot be 0. Please enter a value greater than 0.');
            return false;
        }

        if (this.localFormData.initialAmountCollected && initialCollected === 0) {
            this.showErrorMessage('initialAmountCollected', 'Initial Amount Collected cannot be 0. Please enter a value greater than 0.');
            return false;
        }

        if (billingFreq && billingFreq !== 'Full Payment') {
            if (initialPremium === initialCollected && initialPremium !== 0) {
                const errorMessage = 'When the Initial Amount Collected equals the Initial Premium Amount, the Billing Frequency should be set to Full Payment.';
                this.showErrorMessage('initialPremiumAmount', errorMessage);
                this.showErrorMessage('initialAmountCollected', errorMessage);
                return false;
            }
        }
        return true;
    }

    validateDetailedOperationsDescription() {
        if (!this.isCommercialOrTrucking) {
            return true;
        }

        const detailedOpsField = this.template.querySelector('[data-id="detailedOperationsDescription"]');
        if (detailedOpsField) {
            const value = this.localFormData.detailedOperationsDescription || '';
            if (value.length > 0 && value.length <= 30) {
                detailedOpsField.setCustomValidity('Description of Operations is required and must be more than 30 characters for Commercial or Trucking Written policies.');
                detailedOpsField.reportValidity();
                return false;
            } else {
                detailedOpsField.setCustomValidity('');
                detailedOpsField.reportValidity();
                return true;
            }
        }
        return true;
    }

    handleSaveAndContinue(event) {
        event.preventDefault();
        event.stopPropagation();
        
        if (!this.policy || !this.policy.Id) {
           // Show error banner only, no toast
           this.dispatchEvent(new CustomEvent('showerror', {
               bubbles: true,
               composed: true,
               detail: { title: 'Error', message: 'Policy information is not available' }
           }));
           return;
        }

        const isFieldsValid = this.validateFields();
        if (isFieldsValid) {
            this.isLoading = true;

            const fields = {
                Id: this.policy.Id,
                [BILLING_TYPE_FIELD.fieldApiName]: this.localFormData.billingType,
                [VRNA__INITIAL_PREMIUM_AMOUNT_FIELD.fieldApiName]: this.localFormData.initialPremiumAmount,
                [BILLING_FREQUENCY_FIELD.fieldApiName]: this.localFormData.billingFrequency,
                [BILLED_VIA_BROKER_FIELD.fieldApiName]: this.localFormData.billedViaBroker,
                [VRNA__BILLING_COMPANY_FIELD.fieldApiName]: this.localFormData.billingCompanyId,
                [VRNA__CUSTOM_FEE_2_FIELD.fieldApiName]: this.localFormData.agentFee,
                [VRNA__ISSUING_CARRIER_FIELD.fieldApiName]: this.localFormData.issuingCarrierId,
                [VRNA__AGENCY_CODE_FIELD.fieldApiName]: this.localFormData.agencyCode,
                [INITIAL_AMOUNT_COLLECTED_FIELD.fieldApiName]: this.localFormData.initialAmountCollected,
                [PAYMENT_METHOD_FIELD.fieldApiName]: this.localFormData.paymentMethod,
                [PAY_MODE_FIELD.fieldApiName]: this.localFormData.payMode,
                [DETAILED_OPERATION_DESCRIPTIONS_FIELD.fieldApiName]: this.localFormData.detailedOperationsDescription,
                [PLEASE_PROVIDE_MORE_DETAIL_FIELD.fieldApiName]: this.localFormData.moreDetail
            };

            if (this.showPostBindInspectionRequired) {
                fields[POST_BIND_INSPECTION_REQUIRED_FIELD.fieldApiName] = this.localFormData.postBindInspectionRequired;
            }
            if (this.show300KPersonalLiability) {
                fields[OFFERED_300K_PERSONAL_LIABILITY_LIMIT_FIELD.fieldApiName] = this.localFormData.offered300KPersonalLiabilityLimit;
            }
            if (this.showInsuredPrefer100K) {
                fields[INSURED_PREFER_100K_OR_CARRIER_LIMIT_FIELD.fieldApiName] = this.localFormData.insuredPrefer100KOrCarrierLimit;
            }
            if (this.showOfferedAutoPay) {
                fields[OFFERED_AUTO_PAY_DECLINED_BY_INSURED_FIELD.fieldApiName] = this.localFormData.offeredAutoPayDeclinedByInsured;
            }

            updateRecord({ fields: fields })
                .then(() => {
                    this.showToast('Success', 'Billing information saved successfully', 'success');
                    this.dispatchEvent(new CustomEvent('billingcomplete', {
                        detail: fields
                    }));
                })
                .catch((error) => {
                    console.error('Error updating billing information:', error);
                    // Show error banner only, no toast
                    const errorMessage = this.extractErrorMessage(error);
                    this.dispatchEvent(new CustomEvent('showerror', {
                        bubbles: true,
                        composed: true,
                        detail: { 
                            title: 'Error', 
                            message: 'Failed to update billing information: ' + errorMessage
                        }
                    }));
                })
                .finally(() => {
                    this.isLoading = false;
                });
        }
    }

    validateFields() {
        let isValid = true;
        let missingFields = [];
        this.resetFieldErrors();

        if (this.localFormData.billingType === '') {
            isValid = false;
            missingFields.push('Billing Type');
            this.showErrorMessage('billingType', 'Billing Type is required');
        }

        if (this.localFormData.initialPremiumAmount === '') {
            isValid = false;
            missingFields.push('Initial Premium Amount');
            this.showErrorMessage('initialPremiumAmount', 'Initial Premium Amount is required');
        }

        if (this.localFormData.billingFrequency === '') {
            isValid = false;
            missingFields.push('Billing Frequency');
            this.showErrorMessage('billingFrequency', 'Billing Frequency is required');
        }

        if (this.localFormData.initialAmountCollected === '') {
            isValid = false;
            missingFields.push('Initial Amount Collected');
            this.showErrorMessage('initialAmountCollected', 'Initial Amount Collected is required');
        }

        // Validate Billing Company - mandatory when "Billed via Broker" is checked
        if (this.localFormData.billedViaBroker && (!this.localFormData.billingCompanyId || this.localFormData.billingCompanyId === '')) {
            isValid = false;
            missingFields.push('Billing Company');
            this.billingCompanyErrorMessage = 'Billing Company is required when "Billed via Broker" is checked';
        }

        if (this.localFormData.paymentMethod === '') {
            isValid = false;
            missingFields.push('Payment Method');
            this.showErrorMessage('paymentMethod', 'Payment Method is required');
        }

        if (this.localFormData.payMode === '') {
            isValid = false;
            missingFields.push('Pay Mode');
            this.showErrorMessage('payMode', 'Pay Mode is required');
        }

        // Validate Agency Code
        // Mandatory: For all cases
        // Optional: When "Billed via Broker" checkbox is checked
        if (this.isAgencyCodeRequired && this.localFormData.agencyCode === '') {
            isValid = false;
            missingFields.push('Agency Code');
            this.showErrorMessage('agencyCode', 'Agency Code is required. Please use the Agency Code input in the right panel to set the value.');
        }
        
        // Validate UW Contact
        // Mandatory: Only for CL (Commercial Lines) policies when "Billed via Broker" checkbox is checked
        // Optional: In all other cases
        if (this.isUWContactRequired && (!this.localFormData.uwContactId || this.localFormData.uwContactId === '')) {
            isValid = false;
            missingFields.push('Underwriting Contact');
            this.showErrorMessage('uwContact', 'Underwriting Contact is required for Commercial policies when "Billed via Broker" is checked. Please use the Agency Code input in the right panel to set the value.');
        }

        if (this.isCommercialOrTrucking && this.localFormData.detailedOperationsDescription === '') {
            isValid = false;
            missingFields.push('Detailed Operations Description');
            this.showErrorMessage('detailedOperationsDescription', 'Detailed Operations Description is required');
        }

        // if (this.show300KPersonalLiability && this.localFormData.offered300KPersonalLiabilityLimit === '') {
        //     isValid = false;
        //     missingFields.push('Offered 300K Personal Liability Limit');
        //     this.showErrorMessage('offered300KPersonalLiabilityLimit', 'Offered 300K Personal Liability Limit is required');
        // }

        if (this.showInsuredPrefer100K && this.localFormData.insuredPrefer100KOrCarrierLimit === '') {
            isValid = false;
            missingFields.push('Insured Prefer 100K or Carrier Limit');
            this.showErrorMessage('insuredPrefer100KOrCarrierLimit', 'Insured Prefer 100K or Carrier Limit is required');
        }

        if (this.showOfferedAutoPay && this.localFormData.offeredAutoPayDeclinedByInsured === '') {
            isValid = false;
            missingFields.push('Offered Auto Pay Declined by Insured');
            this.showErrorMessage('offeredAutoPayDeclinedByInsured', 'Offered Auto Pay Declined by Insured is required');
        }

        // Validate detailed operations description for Commercial/Trucking policies
        if (this.isCommercialOrTrucking) {
            const detailedOpsValidation = this.validateDetailedOperationsDescription();
            if (!detailedOpsValidation) {
                isValid = false;
            }
        }

        // Validate premium amounts only during form submission
        if (isValid) {
            const premiumValidation = this.validatePremiumAmounts();
            if (!premiumValidation) {
                isValid = false;
            }
        }

        if (!isValid) {
            // Show error banner with missing fields, no toast
            if (missingFields.length > 0) {
                const fieldsList = missingFields.join(', ');
                this.dispatchEvent(new CustomEvent('showerror', {
                    bubbles: true,
                    composed: true,
                    detail: { 
                        title: 'Validation Error', 
                        message: `Please fill in the following required fields: ${fieldsList}` 
                    }
                }));
            } else {
                this.dispatchEvent(new CustomEvent('showerror', {
                    bubbles: true,
                    composed: true,
                    detail: { 
                        title: 'Validation Error', 
                        message: 'Please correct the errors in the form before continuing.' 
                    }
                }));
            }
            // Scroll to first error field
            this.scrollToFirstError();
            return false;
        }
        return true;
    }
    
    scrollToFirstError() {
        // Find first field with error and scroll to it
        setTimeout(() => {
            const firstErrorField = this.template.querySelector('[data-id].slds-has-error, [data-id][aria-invalid="true"]');
            if (firstErrorField) {
                firstErrorField.scrollIntoView({ behavior: 'smooth', block: 'center' });
                firstErrorField.focus();
            }
        }, 100);
    }

    showErrorMessage(fieldName, message) {
        const field = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (field) {
            field.setCustomValidity(message);
            field.reportValidity();
        }
    }

    resetFieldErrors() {
        const allFields = this.template.querySelectorAll('[data-id]');
        allFields.forEach(field => {
            field.setCustomValidity('');
            field.reportValidity();
        });
    }

    /**
     * Extracts error message from various Apex error formats
     * @param {Object} error - The error object from Apex
     * @returns {string} The extracted error message
     */
    extractErrorMessage(error) {
        if (!error) {
            return 'An unknown error occurred';
        }

        // If error is a string, return it
        if (typeof error === 'string') {
            return error;
        }

        // Check for page-level errors (validation rules)
        if (error.body?.pageErrors?.length > 0) {
            return error.body.pageErrors.map(e => e.message).join(' ');
        }

        // Check for output errors (DML errors)
        if (error.body?.output?.errors?.length > 0) {
            return error.body.output.errors.map(e => e.message).join(' ');
        }

        // Check for field-level errors
        if (error.body?.output?.fieldErrors) {
            const fieldErrorMessages = [];
            Object.values(error.body.output.fieldErrors).forEach(fieldErrors => {
                fieldErrors.forEach(err => fieldErrorMessages.push(err.message));
            });
            if (fieldErrorMessages.length > 0) {
                return fieldErrorMessages.join(' ');
            }
        }

        // Standard error message from Apex
        if (error.body?.message) {
            return error.body.message;
        }

        // JavaScript error message
        if (error.message) {
            return error.message;
        }

        // Last fallback
        return 'An unknown error occurred';
    }

    showToast(title, message, variant) {
        // Only show toast for success/warning, not for errors
        if (variant !== 'error') {
            const evt = new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            });
            this.dispatchEvent(evt);
        }
    }

    handleBackClick() {
        try {
            // Dispatch back click event to parent
            this.dispatchEvent(new CustomEvent('backclick', {
                detail: {}
            }));
        } catch (error) {
            console.error('Error in handleBackClick:', error);
        }
    }

    @wire(getObjectInfo, { objectApiName: POLICY_OBJECT })
    wiredObjectInfo({ data }) {
        if (data) {
            this.recordTypeId = data.defaultRecordTypeId;
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: BILLING_TYPE_FIELD,
    })
    wiredBillingTypePicklistValues({ data }) {
        if (data) {
            this.billingTypeOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value,
            }));
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: BILLING_FREQUENCY_FIELD,
    })
    wiredBillingFrequencyPicklistValues({ data }) {
        if (data) {
            this.billingFrequencyOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value,
            }));
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: POST_BIND_INSPECTION_REQUIRED_FIELD,
    })
    wiredPostBindInspectionRequiredPicklistValues({ data }) {
        if (data) {
            this.postBindInspectionRequiredOptions = data.values.map(
                (item) => ({
                    label: item.label,
                    value: item.value,
                })
            );
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: PAYMENT_METHOD_FIELD,
    })
    wiredPaymentMethodPicklistValues({ data }) {
        if (data) {
            this.paymentMethodOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value,
            }));
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: PAY_MODE_FIELD,
    })
    wiredPayModePicklistValues({ data }) {
        if (data) {
            this.payModeOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value,
            }));
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: OFFERED_300K_PERSONAL_LIABILITY_LIMIT_FIELD,
    })
    wiredOffered300KPersonalLiabilityLimitPicklistValues({ data }) {
        if (data) {
            this.offered300KPersonalLiabilityLimitOptions = data.values.map(
                (item) => ({
                    label: item.label,
                    value: item.value,
                })
            );
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: INSURED_PREFER_100K_OR_CARRIER_LIMIT_FIELD,
    })
    wiredInsuredPrefer100KOrCarrierLimitPicklistValues({ data }) {
        if (data) {
            this.insuredPrefer100KOrCarrierLimitOptions = data.values.map(
                (item) => ({
                    label: item.label,
                    value: item.value,
                })
            );
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: OFFERED_AUTO_PAY_DECLINED_BY_INSURED_FIELD,
    })
    wiredOfferedAutoPayDeclinedByInsuredPicklistValues({ data }) {
        if (data) {
            this.offeredAutoPayDeclinedByInsuredOptions = data.values.map(
                (item) => ({
                    label: item.label,
                    value: item.value,
                })
            );
        }
    }
}
