import { LightningElement, track, api, wire } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import { updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import BILLING_FREQUENCY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Frequency__c';
import POST_BIND_INSPECTION_REQUIRED_FIELD from '@salesforce/schema/VRNA__Policy__c.Post_Bind_Inspection_Required__c';
import PAY_MODE_FIELD from '@salesforce/schema/VRNA__Policy__c.Pay_Mode__c';
import POLICY_TERM_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Term__c';
import PAYMENT_METHOD_FIELD from '@salesforce/schema/VRNA__Policy__c.Payment_Type__c';
import VRNA__INITIAL_PREMIUM_AMOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Premium_Amount__c';
import VRNA__BILLING_COMPANY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__c';
import VRNA__AGENCY_CODE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency_Code__c';
import INITIAL_AMOUNT_COLLECTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Initial_Amount_Collected__c';
import VRNA__CUSTOM_FEE_2_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Custom_Fee_2__c';
import BILLED_VIA_BROKER_FIELD from '@salesforce/schema/VRNA__Policy__c.Billed_Via_Broker__c';
import DETAILED_OPERATION_DESCRIPTIONS_FIELD from '@salesforce/schema/VRNA__Policy__c.Detailed_Operation_Descriptions__c';

export default class RI_QuickSubmissionBilling extends LightningElement {
    @api account;
    @api policy;

    // Initialize properties that will be set in connectedCallback
    recordId;
    policyType;
    department;
    riskState;
    issuingCarrierId;

    @track localFormData = {
        billingType: '',
        initialPremiumAmount: '',
        billingFrequency: '',
        billedViaBroker: false,
        billingCompanyId: '',
        agentFee: '',
        agencyCode: '',
        postBindInspectionRequired: '',
        paymentMethod: '',
        payMode: '',
        policyTerm: '',
        initialAmountCollected: '',
        detailedOperationsDescription: ''
    };
    
    @track isLoading = false;

    // Picklist options
    @track billingTypeOptions = [];
    @track billingFrequencyOptions = [];
    @track postBindInspectionRequiredOptions = [];
    @track paymentMethodOptions = [];
    @track payModeOptions = [];
    @track policyTermOptions = [];
    @track recordTypeId;

    // Filter criteria for record pickers
    billingCompanyFilterCriteria = {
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
            }
        ],
        filterLogic: "1 AND 2"
    };

    // Conditional visibility getters
    get showPostBindInspectionRequired() {
        const excludedCarriers = ['Orion180 Insurance Co', 'Orion180 Select Ins Co'];
        // Since issuingCarrierId is an ID, we'll show the field by default
        // You may need to fetch the carrier name if needed for this logic
        return true;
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

    connectedCallback() {
        if (this.policy) {
            // Initialize properties from policy data
            this.recordId = this.policy.Id;
            this.policyType = this.policy.VRNA__Policy_Type__c;
            this.department = this.policy.VRNA__Department__c;
            this.riskState = this.policy.VRNA__Risk_State__c;
            this.issuingCarrierId = this.policy.VRNA__Issuing_Carrier__c;

            // Initialize form data with existing policy values
            this.localFormData = {
                billingType: this.policy.VRNA__Billing_Type__c || '',
                initialPremiumAmount: this.policy.VRNA__Initial_Premium_Amount__c || '',
                billingFrequency: this.policy.VRNA__Billing_Frequency__c || '',
                billedViaBroker: this.policy.Billed_Via_Broker__c || false,
                billingCompanyId: this.policy.VRNA__Billing_Company__c || '',
                agentFee: this.policy.VRNA__Custom_Fee_2__c || '',
                agencyCode: this.policy.VRNA__Agency_Code__c || '',
                postBindInspectionRequired: this.policy.Post_Bind_Inspection_Required__c || '',
                paymentMethod: this.policy.Payment_Type__c || '',
                payMode: this.policy.Pay_Mode__c || '',
                policyTerm: this.policy.Policy_Term__c || '',
                initialAmountCollected: this.policy.Initial_Amount_Collected__c || '',
                detailedOperationsDescription: this.policy.Detailed_Operation_Descriptions__c || ''
            };
        }
    }

    handleFieldChange(event) {
        const { name, value, type, checked } = event.target;
        if (type === 'checkbox') {
            this.localFormData[name] = checked;
        } else {
            this.localFormData[name] = value;
        }

        // Clear validation error when user starts typing
        this.clearFieldError(name);

        // Handle special cases
        if (name === 'paymentMethod' && ['Cheque', 'Cash', 'Money Order'].includes(value)) {
            this.localFormData.payMode = 'Manual';
        }

        // Validate premium amounts when relevant fields change
        if (['initialPremiumAmount', 'initialAmountCollected', 'billingFrequency'].includes(name)) {
            this.validatePremiumAmounts();
        }
    }

    clearFieldError(fieldName) {
        const field = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (field) {
            field.setCustomValidity('');
            field.reportValidity();
        }
    }

    handleBillingCompanyChange(event) {
        this.localFormData.billingCompanyId = event.detail.recordId;
        this.clearFieldError('billingCompanyId');
    }

    validatePremiumAmounts() {
        const initialPremium = parseFloat(this.localFormData.initialPremiumAmount) || 0;
        const initialCollected = parseFloat(this.localFormData.initialAmountCollected) || 0;
        const billingFreq = this.localFormData.billingFrequency;

        // Reset any existing error
        const premiumField = this.template.querySelector('[data-id="initialPremiumAmount"]');
        const collectedField = this.template.querySelector('[data-id="initialAmountCollected"]');
        if (premiumField) premiumField.setCustomValidity('');
        if (collectedField) collectedField.setCustomValidity('');

        // Check if billing frequency is not Full Payment
        if (billingFreq && billingFreq !== 'Full Payment') {
            // If amounts are equal, show error
            if (initialPremium === initialCollected && initialPremium !== 0) {
                const errorMessage = 'When the Initial Amount Collected equals the Initial Premium Amount, the Billing Frequency should be set to Full Payment.';
                if (premiumField) premiumField.setCustomValidity(errorMessage);
                if (collectedField) collectedField.setCustomValidity(errorMessage);
                premiumField.reportValidity();
                collectedField.reportValidity();
            }
        }
    }

    validateDetailedOperationsDescription() {
        // Only validate if the field is rendered (Commercial or Trucking department)
        if (!this.isCommercialOrTrucking) {
            return true;
        }

        const detailedOpsField = this.template.querySelector('[data-id="detailedOperationsDescription"]');
        if (detailedOpsField) {
            const value = this.localFormData.detailedOperationsDescription || '';
            if (value.length > 0 && value.length < 30) {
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
   
    async handleSaveAndContinue() {
        try {
            this.isLoading = true;

            // Validate detailed operations description before saving
            if (!this.validateDetailedOperationsDescription()) {
                throw new Error('Description of Operations is required and must be more than 30 characters for Commercial or Trucking Written policies.');
            }

            const fields = {
                Id: this.recordId,
                [BILLING_TYPE_FIELD.fieldApiName]: this.localFormData.billingType,
                [VRNA__INITIAL_PREMIUM_AMOUNT_FIELD.fieldApiName]: this.localFormData.initialPremiumAmount,
                [BILLING_FREQUENCY_FIELD.fieldApiName]: this.localFormData.billingFrequency,
                [BILLED_VIA_BROKER_FIELD.fieldApiName]: this.localFormData.billedViaBroker,
                [VRNA__BILLING_COMPANY_FIELD.fieldApiName]: this.localFormData.billingCompanyId,
                [VRNA__CUSTOM_FEE_2_FIELD.fieldApiName]: this.localFormData.agentFee,
                [VRNA__AGENCY_CODE_FIELD.fieldApiName]: this.localFormData.agencyCode,
                [INITIAL_AMOUNT_COLLECTED_FIELD.fieldApiName]: this.localFormData.initialAmountCollected,
                [PAYMENT_METHOD_FIELD.fieldApiName]: this.localFormData.paymentMethod,
                [PAY_MODE_FIELD.fieldApiName]: this.localFormData.payMode,
                [POLICY_TERM_FIELD.fieldApiName]: this.localFormData.policyTerm,
                [DETAILED_OPERATION_DESCRIPTIONS_FIELD.fieldApiName]: this.localFormData.detailedOperationsDescription
            };

            // Add conditional fields
            if (this.showPostBindInspectionRequired) {
                fields[POST_BIND_INSPECTION_REQUIRED_FIELD.fieldApiName] = this.localFormData.postBindInspectionRequired;
            }

            //Update the record
            await updateRecord({ fields });
            
            // Show success message
            this.showToast('Success', 'Billing information updated successfully', 'success');
            
            // Dispatch event to parent to refresh state and close modal
            this.dispatchEvent(new CustomEvent('formupdate', { 
                detail: {
                    modalKey: 'billingInformation',
                    formData: this.localFormData,
                    success: true,
                    refreshData: true
                }
            }));
            
        } catch (error) {
            console.error('Error updating billing information:', error);
            this.showToast('Error', 'Failed to update billing information: ' + (error.body?.message || error.message), 'error');
            this.dispatchEvent(new CustomEvent('formupdate', { 
                detail: {
                    modalKey: 'billingInformation',
                    formData: this.localFormData,
                    success: false,
                    refreshData: false
                }
            }));
        } finally {
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(evt);
    }

    // Wire methods for picklist values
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
        fieldApiName: POLICY_TERM_FIELD,
    })
    wiredPolicyTermPicklistValues({ data }) {
        if (data) {
            this.policyTermOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value,
            }));
        }
    }
} 
