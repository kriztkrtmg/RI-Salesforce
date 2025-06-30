import { LightningElement, api, track, wire } from 'lwc';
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
import OFFERED_300K_PERSONAL_LIABILITY_LIMIT_FIELD from '@salesforce/schema/VRNA__Policy__c.Offered_300K_Personal_Liability_Limit__c';
import INSURED_PREFER_100K_OR_CARRIER_LIMIT_FIELD from '@salesforce/schema/VRNA__Policy__c.Insured_Prefer_100K_or_Carrier_Limit__c';
import OFFERED_AUTO_PAY_DECLINED_BY_INSURED_FIELD from '@salesforce/schema/VRNA__Policy__c.Offered_Auto_Pay_Declined_by_Insured__c';
import VRNA__INITIAL_PREMIUM_AMOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Premium_Amount__c';
import VRNA__BILLING_COMPANY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__c';
import VRNA__ISSUING_CARRIER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__c';
import VRNA__AGENCY_CODE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency_Code__c';
import VRNA__SUB_PRODUCER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Sub_Producer__c';
import VRNA__INITIAL_AGENCY_COMMISSION_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Agency_Commission__c';
import VRNA__CUSTOM_FEE_2_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Custom_Fee_2__c';
import BILLED_VIA_BROKER_FIELD from '@salesforce/schema/VRNA__Policy__c.Billed_Via_Broker__c';
import DETAILED_OPERATION_DESCRIPTIONS_FIELD from '@salesforce/schema/VRNA__Policy__c.Detailed_Operation_Descriptions__c';
import PLEASE_PROVIDE_MORE_DETAIL_FIELD from '@salesforce/schema/VRNA__Policy__c.Please_provide_more_detail__c';

export default class Ri_BillingInformation extends LightningElement {
    @api recordId;
    @api wonQuote;
    @api policyData;
    @api formData = {};
    @api policyType;
    @api department;
    @api riskState;
    @api issuingCarrierName;
    
    @track localFormData = {
        billingType: '',
        initialPremiumAmount: '',
        billingFrequency: '',
        billedViaBroker: false,
        billingCompanyId: '',
        agentFee: '',
        issuingCarrierId: '',
        agencyCode: '',
        subProducerId: '',
        postBindInspectionRequired: '',
        paymentMethod: '',
        payMode: '',
        policyTerm: '',
        initialAmountCollected: '',
        offered300KPersonalLiabilityLimit: '',
        insuredPrefer100KOrCarrierLimit: '',
        moreDetail: '',
        detailedOperationsDescription: '',
        offeredAutoPayDeclinedByInsured: ''
    };
    @track isLoading = false;

    // Picklist options
    @track billingTypeOptions = [];
    @track billingFrequencyOptions = [];
    @track postBindInspectionRequiredOptions = [];
    @track paymentMethodOptions = [];
    @track payModeOptions = [];
    @track policyTermOptions = [];
    @track offered300KPersonalLiabilityLimitOptions = [];
    @track insuredPrefer100KOrCarrierLimitOptions = [];
    @track offeredAutoPayDeclinedByInsuredOptions = [];
    @track recordTypeId;

    // Filter criteria for record pickers
    carrierAccountFilterCriteria = {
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
    get showOfferedAutoPay() {
        return this.department === 'Personal' && this.localFormData.payMode === 'Manual' && this.localFormData.billingType === 'Direct';
    }

    get showPostBindInspectionRequired() {
        const excludedCarriers = ['Orion180 Insurance Co', 'Orion180 Select Ins Co'];
        return !excludedCarriers.includes(this.issuingCarrierName);
    }

    get show300KPersonalLiability() {
        const eligiblePolicyTypes = [
            'Condominium',
            'Dwelling Fire',
            'Homeowners',
            'Mobile Homeowners',
            'Personal Liability',
            'Renters',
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

    connectedCallback() {
        // Initialize with existing form data if available
        if (this.formData && Object.keys(this.formData).length > 0) {
            this.localFormData = { ...this.formData };
        } else if (this.policyData && this.policyData.fields) {
            // Initialize with policy data if available
            const fields = this.policyData.fields;
            this.localFormData = {
                billingType: fields.VRNA__Billing_Type__c?.value || '',
                initialPremiumAmount: fields.VRNA__Initial_Premium_Amount__c?.value || '',
                billingFrequency: fields.VRNA__Billing_Frequency__c?.value || '',
                billedViaBroker: fields.Billed_Via_Broker__c?.value || false,
                billingCompanyId: fields.VRNA__Billing_Company__c?.value || '',
                agentFee: fields.VRNA__Custom_Fee_2__c?.value || '',
                issuingCarrierId: fields.VRNA__Issuing_Carrier__c?.value || '',
                agencyCode: fields.VRNA__Agency_Code__c?.value || '',
                subProducerId: fields.VRNA__Sub_Producer__c?.value || '',
                postBindInspectionRequired: fields.Post_Bind_Inspection_Required__c?.value || '',
                paymentMethod: fields.Payment_Type__c?.value || '',
                payMode: fields.Pay_Mode__c?.value || '',
                policyTerm: fields.Policy_Term__c?.value || '',
                initialAmountCollected: fields.VRNA__Initial_Agency_Commission__c?.value || '',
                offered300KPersonalLiabilityLimit: fields.Offered_300K_Personal_Liability_Limit__c?.value || '',
                insuredPrefer100KOrCarrierLimit: fields.Insured_Prefer_100K_or_Carrier_Limit__c?.value || '',
                moreDetail: fields.Please_provide_more_detail__c?.value || '',
                detailedOperationsDescription: fields.Detailed_Operation_Descriptions__c?.value || '',
                offeredAutoPayDeclinedByInsured: fields.Offered_Auto_Pay_Declined_by_Insured__c?.value || ''
            };
        } else {
            // Initialize with won quote data as fallback
            this.localFormData.initialPremiumAmount = this.wonQuote?.Premium__c || '';
            this.localFormData.issuingCarrierId = this.wonQuote?.CarrierId || '';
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

    handleIssuingCarrierChange(event) {
        this.localFormData.issuingCarrierId = event.detail.recordId;
        this.clearFieldError('issuingCarrierId');
    }

    handleSubProducerChange(event) {
        this.localFormData.subProducerId = event.detail.recordId;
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

    validateFields() {
        let isValid = true;
        this.resetFieldErrors();
        
        // Validate required billing fields
        const requiredFields = {
            billingType: 'Billing Type',
            initialPremiumAmount: 'Initial Premium Amount',
            billingFrequency: 'Billing Frequency',
            billingCompanyId: 'Billing Company',
            agencyCode: 'Agency Code',
            paymentMethod: 'Payment Method',
            payMode: 'Pay Mode',
        };

        // Add Policy Term and Detailed Operations Description to required fields for Commercial/Trucking
        if (this.isCommercialOrTrucking) {
            requiredFields.policyTerm = 'Policy Term';
            requiredFields.detailedOperationsDescription = 'Detailed Operations Description';
        }

        // Add Post-Bind Inspection Required to required fields only if it should be shown
        if (this.showPostBindInspectionRequired) {
            requiredFields.postBindInspectionRequired = 'Post Bind Inspection Required';
        }

        // Validate each required field
        Object.entries(requiredFields).forEach(([fieldName, label]) => {
            if (!this.localFormData[fieldName]) {
                this.showFieldError(fieldName, `${label} is required`);
                isValid = false;
            }
        });

        // Additional validation for Detailed Operations Description length
        if (this.isCommercialOrTrucking) {
            const inputField = this.template.querySelector('[data-id="detailedOperationsDescription"]');
            if (!this.localFormData.detailedOperationsDescription || this.localFormData.detailedOperationsDescription.length < 30) {
                if (inputField) {
                    inputField.setCustomValidity('Description of Operations is required and must be more than 30 characters for Commercial or Trucking Written policies.');
                    inputField.reportValidity();
                }
                isValid = false;
            }
        }

        // Validate conditional fields
        if (this.show300KPersonalLiability && !this.localFormData.offered300KPersonalLiabilityLimit) {
            this.showFieldError('offered300KPersonalLiabilityLimit', 'Offered $300K Personal Liability limit is required');
            isValid = false;
        }

        if (this.showInsuredPrefer100K && !this.localFormData.insuredPrefer100KOrCarrierLimit) {
            this.showFieldError('insuredPrefer100KOrCarrierLimit', 'Insured prefer $100K or carrier limit is required');
            isValid = false;
        }

        if (this.showMoreDetail && !this.localFormData.moreDetail) {
            this.showFieldError('moreDetail', 'Please provide more detail is required');
            isValid = false;
        }

        if (this.showOfferedAutoPay && !this.localFormData.offeredAutoPayDeclinedByInsured) {
            this.showFieldError('offeredAutoPayDeclinedByInsured', 'Offered Auto-Pay? Declined by Insured? is required');
            isValid = false;
        }

        return isValid;
    }

    showFieldError(fieldName, message) {
        const inputField = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (inputField) {
            inputField.setCustomValidity(message);
            inputField.reportValidity();
        } else {
            this.showToast('Error', message, 'error');
        }
    }

    resetFieldErrors() {
        const fields = this.template.querySelectorAll('lightning-input, lightning-combobox, lightning-record-picker, lightning-textarea');
        fields.forEach((field) => {
            field.setCustomValidity('');
            field.reportValidity();
        });
    }

    async handleSaveAndContinue() {
        try {
            this.isLoading = true;
            
            // Validate required fields
            if (!this.validateFields()) {
                this.showToast('Error', 'Please fill in all required fields', 'error');
                this.isLoading = false;
                return;
            }

            // Prepare fields for update
            const fields = {
                Id: this.recordId,
                [BILLING_TYPE_FIELD.fieldApiName]: this.localFormData.billingType,
                [VRNA__INITIAL_PREMIUM_AMOUNT_FIELD.fieldApiName]: this.localFormData.initialPremiumAmount,
                [BILLING_FREQUENCY_FIELD.fieldApiName]: this.localFormData.billingFrequency,
                [BILLED_VIA_BROKER_FIELD.fieldApiName]: this.localFormData.billedViaBroker,
                [VRNA__BILLING_COMPANY_FIELD.fieldApiName]: this.localFormData.billingCompanyId,
                [VRNA__CUSTOM_FEE_2_FIELD.fieldApiName]: this.localFormData.agentFee,
                [VRNA__ISSUING_CARRIER_FIELD.fieldApiName]: this.localFormData.issuingCarrierId,
                [VRNA__AGENCY_CODE_FIELD.fieldApiName]: this.localFormData.agencyCode,
                [VRNA__SUB_PRODUCER_FIELD.fieldApiName]: this.localFormData.subProducerId,
                [VRNA__INITIAL_AGENCY_COMMISSION_FIELD.fieldApiName]: this.localFormData.initialAmountCollected,
                [PAYMENT_METHOD_FIELD.fieldApiName]: this.localFormData.paymentMethod,
                [PAY_MODE_FIELD.fieldApiName]: this.localFormData.payMode,
                [DETAILED_OPERATION_DESCRIPTIONS_FIELD.fieldApiName]: this.localFormData.detailedOperationsDescription,
                [PLEASE_PROVIDE_MORE_DETAIL_FIELD.fieldApiName]: this.localFormData.moreDetail
            };

            // Add conditional fields
            if (this.showPostBindInspectionRequired) {
                fields[POST_BIND_INSPECTION_REQUIRED_FIELD.fieldApiName] = this.localFormData.postBindInspectionRequired;
            }

            if (this.isCommercialOrTrucking) {
                fields[POLICY_TERM_FIELD.fieldApiName] = this.localFormData.policyTerm;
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

            // Update the record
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
            this.showToast('Error', 'Failed to update billing information: ' + error.body?.message || error.message, 'error');
        } finally {
            this.isLoading = false;
            this.dispatchEvent(new CustomEvent('formupdate', { 
                detail: {
                    modalKey: 'billingInformation',
                    formData: this.localFormData,
                    success: false,
                    refreshData: false
                }
            }));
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
    wiredObjectInfo({ data, error }) {
        if (data) {
            this.recordTypeId = data.defaultRecordTypeId;
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: BILLING_TYPE_FIELD,
    })
    wiredBillingTypePicklistValues({ data, error }) {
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
    wiredBillingFrequencyPicklistValues({ data, error }) {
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
    wiredPostBindInspectionRequiredPicklistValues({ data, error }) {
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
    wiredPaymentMethodPicklistValues({ data, error }) {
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
    wiredPayModePicklistValues({ data, error }) {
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
    wiredPolicyTermPicklistValues({ data, error }) {
        if (data) {
            this.policyTermOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value,
            }));
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: OFFERED_300K_PERSONAL_LIABILITY_LIMIT_FIELD,
    })
    wiredOffered300KPersonalLiabilityLimitPicklistValues({ data, error }) {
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
    wiredInsuredPrefer100KOrCarrierLimitPicklistValues({ data, error }) {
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
    wiredOfferedAutoPayDeclinedByInsuredPicklistValues({ data, error }) {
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