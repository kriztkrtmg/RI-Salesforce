import { LightningElement, api, track, wire } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import BILLING_FREQUENCY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Frequency__c';
import POST_BIND_INSPECTION_REQUIRED_FIELD from '@salesforce/schema/VRNA__Policy__c.Post_Bind_Inspection_Required__c';
import PAY_MODE_FIELD from '@salesforce/schema/VRNA__Policy__c.Pay_Mode__c';
import POLICY_TERM_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Term__c';
import PAYMENT_METHOD_FIELD from '@salesforce/schema/VRNA__Policy__c.Payment_Type__c';

const QUESTION_SETS = {
    'Personal Auto Insurance': [
        'Signed Application provided?',
        'Proof of Prior?',
        'Any excluded drivers?',
        'UM limits less than Bodily Injury or UM/UIM is rejected?',
        'Defensive Driving Discount applied?',
        'Good Student Discount applied?',
        'Proof of Homeownership Discount applied?',
        'PIP rejected?',
        'Address discrepancies?',
    ],
    'Homeowners/Dwelling Fire/Condominium Insurance': [
        'Signed Application provided?',
        'Central Alarm discount applied?',
        'Wind Mitigation discount applied?',
        'Have 4-point inspections done?',
        'Waiver Form Submitted? Flood policy rejection/acceptance form.',
        'Proof of Prior/New Purchase provided?',
    ],
    'Flood Insurance': [
        'Signed Application provided?',
        'NFIP policy submitted?',
        'Carrier requested photos?',
    ],
    'Personal Umbrella Insurance': [
        'Signed Application provided?',
        'Different carriers for underlying policies?',
    ],
    'Term Life Insurance': [
        'Signed Application provided?',
        'Beneficiary forms submitted?',
    ],
    'Whole/Universal Life Insurance': [
        'Signed Application provided?',
        'Beneficiary and tax forms submitted?',
    ],
    'All Commercial Line (CL) Policies': [
        'Loss Runs provided with the quote?',
        'Terrorism Form signed if rejected?',
        'Quote Proposal signed?',
        'Supplemental Applications submitted?',
        'Diligent effort forms submitted?',
    ],
    'Trucking Insurance': [
        'Quote Proposal submitted?',
        'Policy Binder submitted?',
        'MVRs provided with Quote if applicable?',
        'UM/UIM is rejected?',
        'Terrorism Form submitted?',
        'Loss Runs provided with the quote?',
        'IFTA reports provided with the quote?',
        'FEIN/MC/DOT numbers provided?',
        'Diligent effort forms submitted?',
    ],
};

// Mapping from policyType to the appropriate question set key
const POLICY_TYPE_TO_QUESTION_SET = {
    'Personal Auto': 'Personal Auto Insurance',
    Homeowners: 'Homeowners/Dwelling Fire/Condominium Insurance',
    'Dwelling Fire': 'Homeowners/Dwelling Fire/Condominium Insurance',
    Condominium: 'Homeowners/Dwelling Fire/Condominium Insurance',
    Flood: 'Flood Insurance',
    'Personal Umbrella': 'Personal Umbrella Insurance',
    'Term Life': 'Term Life Insurance',
    'Whole Life': 'Whole/Universal Life Insurance',
    'Universal Life': 'Whole/Universal Life Insurance',
    Commercial: 'All Commercial Line (CL) Policies',
    Trucking: 'Trucking Insurance',
};

export default class Ri_ComplianceChecklistModal extends LightningElement {
    @api policyType;
    @api policyRecordTypeId;
    @track questionAnswers = {};
    @track questions = [];
    @track isLoading = false;

    // Billing fields
    @track billingType = '';
    @track initialPremiumAmount = '';
    @track billingFrequency = '';
    @track billedViaBroker = false;
    @track billingCompany = '';
    @track agentFee = '';
    @track issuingCarrier = '';
    @track agencyCode = '';
    @track subProducer = '';
    @track postBindInspectionRequired = '';
    @track paymentMethod = '';
    @track payMode = '';
    @track policyTerm = '';
    @track billingTypeOptions = [];
    @track billingFrequencyOptions = [];
    @track postBindInspectionRequiredOptions = [];
    @track paymentMethodOptions = [];
    @track payModeOptions = [];
    @track policyTermOptions = [];

    @track recordTypeId;

    connectedCallback() {
        this.initializeQuestions();
    }

    initializeQuestions() {
        if (this.policyType) {
            const setKey = POLICY_TYPE_TO_QUESTION_SET[this.policyType];
            if (setKey && QUESTION_SETS[setKey]) {
                this.questions = QUESTION_SETS[setKey];
                // Initialize questionAnswers with empty values
                this.questions.forEach((question) => {
                    this.questionAnswers[question] = '';
                });
            } else {
                console.warn(
                    `No question set found for policy type: ${this.policyType}`
                );
                this.questions = [];
            }
        }
    }

    get questionAnswersList() {
        return this.questions.map((q) => ({
            question: q,
            value: this.questionAnswers[q] || '',
        }));
    }

    get yesNoOptions() {
        return [
            { label: '--None--', value: '' },
            { label: 'Yes', value: 'Yes' },
            { label: 'No', value: 'No' },
            { label: 'Upload Later', value: 'Upload Later' },
            {
                label: 'Need to Send for eSign',
                value: 'Need to Send for eSign',
            },
            { label: 'Not Applicable', value: 'Not Applicable' },
        ];
    }

    handleAnswerChange(event) {
        const { name, value } = event.target;
        this.questionAnswers = { ...this.questionAnswers, [name]: value };
    }

    // First, fetch object info to handle default record type
    @wire(getObjectInfo, { objectApiName: POLICY_OBJECT })
    wiredObjectInfo({ data, error }) {
        if (data) {
            this.recordTypeId =
                this.policyRecordTypeId || data.defaultRecordTypeId;
            this.isLoading = false;
        } else if (error) {
            console.error('Error loading object info:', error);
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
        } else if (error) {
            console.error('Error loading billing type picklist:', error);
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
        } else if (error) {
            console.error('Error loading billing frequency picklist:', error);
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
        } else if (error) {
            console.error(
                'Error loading post bind inspection required picklist:',
                error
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
        } else if (error) {
            console.error('Error loading payment method picklist:', error);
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
        } else if (error) {
            console.error('Error loading pay mode picklist:', error);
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
        } else if (error) {
            console.error('Error loading policy term picklist:', error);
        }
    }

    handleBillingFieldChange(event) {
        const { name, value, type, checked } = event.target;
        if (type === 'checkbox') {
            this[name] = checked;
        } else {
            this[name] = value;
        }
    }

    handlePostBindInspectionRequiredChange(event) {
        this.postBindInspectionRequired = event.detail.value;
    }

    handlePaymentMethodChange(event) {
        this.paymentMethod = event.detail.value;
    }

    handlePayModeChange(event) {
        this.payMode = event.detail.value;
    }

    handlePolicyTermChange(event) {
        this.policyTerm = event.detail.value;
    }

    handleSave() {
        const saveEvent = new CustomEvent('save', {
            detail: {
                billing: {
                    billingType: this.billingType,
                    initialPremiumAmount: this.initialPremiumAmount,
                    billingFrequency: this.billingFrequency,
                    billedViaBroker: this.billedViaBroker,
                    billingCompany: this.billingCompany,
                    agentFee: this.agentFee,
                    issuingCarrier: this.issuingCarrier,
                    agencyCode: this.agencyCode,
                    subProducer: this.subProducer,
                    postBindInspectionRequired: this.postBindInspectionRequired,
                    paymentMethod: this.paymentMethod,
                    payMode: this.payMode,
                    policyTerm: this.policyTerm,
                },
                compliance: this.questionAnswers,
            },
        });
        this.dispatchEvent(saveEvent);
    }

    handleDoItLater() {
        this.dispatchEvent(new CustomEvent('doitlater'));
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancel'));
    }
}
