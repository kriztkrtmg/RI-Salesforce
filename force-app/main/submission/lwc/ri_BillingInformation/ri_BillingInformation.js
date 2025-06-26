import { LightningElement, api, track, wire } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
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

        // Handle special cases
        if (name === 'paymentMethod' && ['Cheque', 'Cash', 'Money Order'].includes(value)) {
            this.localFormData.payMode = 'Manual';
        }

        // Validate premium amounts when relevant fields change
        if (['initialPremiumAmount', 'initialAmountCollected', 'billingFrequency'].includes(name)) {
            this.validatePremiumAmounts();
        }
    }

    handleBillingCompanyChange(event) {
        this.localFormData.billingCompanyId = event.detail.recordId;
    }

    handleIssuingCarrierChange(event) {
        this.localFormData.issuingCarrierId = event.detail.recordId;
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

    handleSaveAndContinue() {
        // Dispatch event with the correct structure expected by parent
        this.dispatchEvent(new CustomEvent('formupdate', { 
            detail: {
                modalKey: 'billingInformation',
                formData: this.localFormData
            }
        }));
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
            this.postBindInspectionRequiredOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value,
            }));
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
            this.offered300KPersonalLiabilityLimitOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value,
            }));
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: INSURED_PREFER_100K_OR_CARRIER_LIMIT_FIELD,
    })
    wiredInsuredPrefer100KOrCarrierLimitPicklistValues({ data, error }) {
        if (data) {
            this.insuredPrefer100KOrCarrierLimitOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value,
            }));
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: OFFERED_AUTO_PAY_DECLINED_BY_INSURED_FIELD,
    })
    wiredOfferedAutoPayDeclinedByInsuredPicklistValues({ data, error }) {
        if (data) {
            this.offeredAutoPayDeclinedByInsuredOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value,
            }));
        }
    }
} 