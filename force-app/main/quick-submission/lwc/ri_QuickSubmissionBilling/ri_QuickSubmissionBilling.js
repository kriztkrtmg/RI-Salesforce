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
import OFFERED_300K_PERSONAL_LIABILITY_LIMIT_FIELD from '@salesforce/schema/VRNA__Policy__c.Offered_300K_Personal_Liability_Limit__c';
import INSURED_PREFER_100K_OR_CARRIER_LIMIT_FIELD from '@salesforce/schema/VRNA__Policy__c.Insured_Prefer_100K_or_Carrier_Limit__c';
import OFFERED_AUTO_PAY_DECLINED_BY_INSURED_FIELD from '@salesforce/schema/VRNA__Policy__c.Offered_Auto_Pay_Declined_by_Insured__c';
import VRNA__INITIAL_PREMIUM_AMOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Premium_Amount__c';
import VRNA__BILLING_COMPANY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__c';
import VRNA__ISSUING_CARRIER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__c';
import VRNA__AGENCY_CODE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency_Code__c';
import INITIAL_AMOUNT_COLLECTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Initial_Amount_Collected__c';
import VRNA__CUSTOM_FEE_2_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Custom_Fee_2__c';
import BILLED_VIA_BROKER_FIELD from '@salesforce/schema/VRNA__Policy__c.Billed_Via_Broker__c';
import DETAILED_OPERATION_DESCRIPTIONS_FIELD from '@salesforce/schema/VRNA__Policy__c.Detailed_Operation_Descriptions__c';
import PLEASE_PROVIDE_MORE_DETAIL_FIELD from '@salesforce/schema/VRNA__Policy__c.Please_provide_more_detail__c';


export default class RI_QuickSubmissionBilling extends LightningElement {
    @api account;
    @api policy;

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
        issuingCarrierId: '',
        agencyCode: '',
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
                detailedOperationsDescription: this.policy.Detailed_Operation_Descriptions__c || '',
                offered300KPersonalLiabilityLimit: this.policy.Offered_300K_Personal_Liability_Limit__c || '',
                insuredPrefer100KOrCarrierLimit: this.policy.Insured_Prefer_100K_or_Carrier_Limit__c || '',
                moreDetail: this.policy.Please_provide_more_detail__c || '',
                offeredAutoPayDeclinedByInsured: this.policy.Offered_Auto_Pay_Declined_by_Insured__c || '',
                issuingCarrierId: this.policy.VRNA__Issuing_Carrier__c || '',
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

        this.clearFieldError(name);
        if (name === 'paymentMethod' && ['Cheque', 'Cash', 'Money Order'].includes(value)) {
            this.localFormData.payMode = 'Manual';
            this.clearFieldError('payMode');
        }
        if (['initialPremiumAmount', 'initialAmountCollected', 'billingFrequency'].includes(name)) {
            this.validatePremiumAmounts();
        }
        if (name === 'detailedOperationsDescription' && this.isCommercialOrTrucking) {
            this.validateDetailedOperationsDescription();
        }
        if (name === 'offered300KPersonalLiabilityLimit') {
            this.clearFieldError('insuredPrefer100KOrCarrierLimit');
            this.clearFieldError('moreDetail');
            if (value !== 'No') {
                this.localFormData.insuredPrefer100KOrCarrierLimit = '';
                this.localFormData.moreDetail = '';
            }
        }
        if (name === 'insuredPrefer100KOrCarrierLimit') {
            this.clearFieldError('moreDetail');
            if (value !== 'Insured Request') {
                this.localFormData.moreDetail = '';
            }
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

    validatePremiumAmounts() {
        const initialPremium = parseFloat(this.localFormData.initialPremiumAmount) || 0;
        const initialCollected = parseFloat(this.localFormData.initialAmountCollected) || 0;
        const billingFreq = this.localFormData.billingFrequency;

        this.clearFieldError('initialPremiumAmount');
        this.clearFieldError('initialAmountCollected');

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
        if (this.isLoading) {
            return;
        }

        const isFieldsValid = this.validateFields();
        const isPremiumAmountsValid = this.validatePremiumAmounts();
        const isDetailedOpsValid = this.validateDetailedOperationsDescription();

        if (isFieldsValid && isPremiumAmountsValid && isDetailedOpsValid) {
            try {
                this.isLoading = true;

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
                    [INITIAL_AMOUNT_COLLECTED_FIELD.fieldApiName]: this.localFormData.initialAmountCollected,
                    [PAYMENT_METHOD_FIELD.fieldApiName]: this.localFormData.paymentMethod,
                    [PAY_MODE_FIELD.fieldApiName]: this.localFormData.payMode,
                    [POLICY_TERM_FIELD.fieldApiName]: this.localFormData.policyTerm,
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

                await updateRecord({ fields });

                this.showToast('Success', 'Billing information saved successfully', 'success');

                this.dispatchEvent(new CustomEvent('billingcomplete', {
                    detail: {
                        formData: this.localFormData,
                    }
                }));

            } catch (error) {
                console.error('Error updating billing information:', error);
                this.showToast('Error', 'Failed to update billing information: ' + (error.body?.message || error.message), 'error');
            } finally {
                this.isLoading = false;
            }
        } else {
            this.showToast('Validation Error', 'Please fix the errors shown on the form before continuing.', 'error');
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

        if (this.localFormData.billingCompanyId === '') {
            isValid = false;
            missingFields.push('Billing Company');
            this.showErrorMessage('billingCompanyId', 'Billing Company is required');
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

        if (this.localFormData.agencyCode === '') {
            isValid = false;
            missingFields.push('Agency Code');
            this.showErrorMessage('agencyCode', 'Agency Code is required');
        }

        if (this.isCommercialOrTrucking && this.localFormData.detailedOperationsDescription === '') {
            isValid = false;
            missingFields.push('Detailed Operations Description');
            this.showErrorMessage('detailedOperationsDescription', 'Detailed Operations Description is required');
        }

        if (this.showPostBindInspectionRequired && this.localFormData.postBindInspectionRequired === '') {
            isValid = false;
            missingFields.push('Post Bind Inspection Required');
            this.showErrorMessage('postBindInspectionRequired', 'Post Bind Inspection Required is required');
        }

        if (this.show300KPersonalLiability && this.localFormData.offered300KPersonalLiabilityLimit === '') {
            isValid = false;
            missingFields.push('Offered 300K Personal Liability Limit');
            this.showErrorMessage('offered300KPersonalLiabilityLimit', 'Offered 300K Personal Liability Limit is required');
        }

        if (this.showInsuredPrefer100K && this.localFormData.insuredPrefer100KOrCarrierLimit === '') {
            isValid = false;
            missingFields.push('Insured Prefer 100K or Carrier Limit');
            this.showErrorMessage('insuredPrefer100KOrCarrierLimit', 'Insured Prefer 100K or Carrier Limit is required');
        }

        if (this.showMoreDetail && this.localFormData.moreDetail === '') {
            isValid = false;
            missingFields.push('Please provide more detail');
            this.showErrorMessage('moreDetail', 'Please provide more detail is required');
        }

        if (this.showOfferedAutoPay && this.localFormData.offeredAutoPayDeclinedByInsured === '') {
            isValid = false;
            missingFields.push('Offered Auto Pay Declined by Insured');
            this.showErrorMessage('offeredAutoPayDeclinedByInsured', 'Offered Auto Pay Declined by Insured is required');
        }

        if (!isValid) {
            return false;
        }
        return true;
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

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(evt);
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
