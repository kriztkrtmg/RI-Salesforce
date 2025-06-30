import { LightningElement, track, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import POLICY_ISSUING_STATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c';
import ISSUING_CARRIER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__c';
import BILLING_COMPANY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__c';
import SUB_PRODUCER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Sub_Producer__c';
import INITIAL_PREMIUM_AMOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Premium_Amount__c';
import AGENCY_CODE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency_Code__c';
import BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import BILLING_FREQUENCY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Frequency__c';
import PAYMENT_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.Payment_Type__c';
import PAY_MODE_FIELD from '@salesforce/schema/VRNA__Policy__c.Pay_Mode__c';
import POLICY_TERM_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Term__c';
import POST_BIND_INSPECTION_REQUIRED_FIELD from '@salesforce/schema/VRNA__Policy__c.Post_Bind_Inspection_Required__c';
import OFFERED_300K_PERSONAL_LIABILITY_LIMIT_FIELD from '@salesforce/schema/VRNA__Policy__c.Offered_300K_Personal_Liability_Limit__c';
import INSURED_PREFER_100K_OR_CARRIER_LIMIT_FIELD from '@salesforce/schema/VRNA__Policy__c.Insured_Prefer_100K_or_Carrier_Limit__c';
import OFFERED_AUTO_PAY_DECLINED_BY_INSURED_FIELD from '@salesforce/schema/VRNA__Policy__c.Offered_Auto_Pay_Declined_by_Insured__c';
import DETAILED_OPERATIONS_DESCRIPTION_FIELD from '@salesforce/schema/VRNA__Policy__c.Detailed_Operation_Descriptions__c';
import MORE_DETAIL_FIELD from '@salesforce/schema/VRNA__Policy__c.Please_provide_more_detail__c';
import BILLED_VIA_BROKER_FIELD from '@salesforce/schema/VRNA__Policy__c.Billed_Via_Broker__c';
import AGENT_FEE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Custom_Fee_2__c';
import INITIAL_AMOUNT_COLLECTED_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Agency_Commission__c';
import VRNA__EFFECTIVE_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Effective_Date__c';
import VRNA__EXPIRATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';
import DATE_BOUND_FIELD from '@salesforce/schema/VRNA__Policy__c.Date_Bound__c';
import VRNA__POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Number__c';

// Question sets for different policy types and departments
const QUESTION_SETS = {
    'Personal Auto Insurance': [
      { question: 'Signed Application provided?', field: 'signedApplication', documentType: 'SIGNAPP' },
      { question: 'Proof of Prior?', field: 'proofOfPrior', documentType: 'AUTOPOP' },
      { question: 'Any excluded drivers?', field: 'excludedDrivers', documentType: 'AUTODREXL' },
      { question: 'UM limits less than Bodily Injury or UM/UIM is rejected?', field: 'umUimRejection', documentType: 'AUTOUMUIM' },
      { question: 'Defensive Driving Discount applied?', field: 'defensiveDriving', documentType: 'AUTODEFDRV' },
      { question: 'Good Student Discount applied?', field: 'goodStudent', documentType: 'AUTOGOODS' },
      { question: 'Proof of Homeownership Discount applied?', field: 'homeownershipProof', documentType: 'PLAUTOPOH' },
      { question: 'PIP rejected?', field: 'pipRejection', documentType: 'AUTOPIPREJ' },
      { question: 'Address discrepancies?', field: 'addressDiscrepancy', documentType: 'OTH' },
    ],
    'Homeowners/Dwelling Fire/Condominium Insurance': [
      { question: 'Signed Application provided?', field: 'signedApplication', documentType: 'SIGNAPP' },
      { question: 'Central Alarm discount applied?', field: 'centralAlarm', documentType: 'HOMECCENTAL' },
      { question: 'Wind Mitigation discount applied?', field: 'windMitigation', documentType: 'HOMEWM' },
      { question: 'Have 4-point inspections done?', field: 'fourPointInspection', documentType: 'HOME4POINT' },
      { question: 'Waiver Form Submitted? Flood policy rejection/acceptance form.', field: 'floodWaiverForm', documentType: 'WAIVER' },
      { question: 'Proof of Prior/New Purchase provided?', field: 'proofOfPriorOrPurchase', documentType: 'HOMEPONP' },
    ],
    'Flood Insurance': [
      { question: 'Signed Application provided?', field: 'signedApplication', documentType: 'APP' },
      { question: 'NFIP policy submitted?', field: 'nfipPolicy', documentType: 'Policy Document' },
      { question: 'Carrier requested photos?', field: 'carrierPhotos', documentType: 'PHOTO' },
    ],
    'Personal Umbrella Insurance': [
      { question: 'Signed Application provided?', field: 'signedApplication', documentType: 'SIGNAPP' },
      { question: 'Different carriers for underlying policies?', field: 'differentCarriers', documentType: 'UNDPOLICY' },
    ],
    'Term Life Insurance': [
      { question: 'Signed Application provided?', field: 'signedApplication', documentType: 'SIGNAPP' },
      { question: 'Beneficiary forms submitted?', field: 'beneficiaryForms', documentType: 'LIFEBENAPP' },
    ],
    'Whole/Universal Life Insurance': [
      { question: 'Signed Application provided?', field: 'signedApplication', documentType: 'SIGNAPP' },
      { question: 'Beneficiary and tax forms submitted?', field: 'beneficiaryAndTaxForms', documentType: 'LIFEBENAPP' },
    ],
    'All Commercial Line (CL) Policies': [
      { question: 'Loss Runs provided with the quote?', field: 'lossRuns', documentType: 'LOSSRUN' },
      { question: 'Terrorism Form signed if rejected?', field: 'terrorismForm', documentType: 'SIGNTRIA' },
      { question: 'Quote Proposal signed?', field: 'quoteProposal', documentType: 'CLQPROP' },
      { question: 'Supplemental Applications submitted?', field: 'supplementalApplications', documentType: 'CLSIGNSAPP' },
      { question: 'Diligent effort forms submitted?', field: 'diligentEffortForms', documentType: 'SIGNSLDD' },
    ],
    'Trucking Insurance': [
      { question: 'Quote Proposal submitted?', field: 'quoteProposal', documentType: 'TRUCKQPROP' },
      { question: 'Policy Binder submitted?', field: 'policyBinder', documentType: 'BIND' },
      { question: 'MVRs provided with Quote if applicable?', field: 'mvrs', documentType: 'MVR' },
      { question: 'UM/UIM is rejected?', field: 'umUimRejection', documentType: 'TRUCKUMUIM' },
      { question: 'Terrorism Form submitted?', field: 'terrorismForm', documentType: 'SIGNTRIA' },
      { question: 'Loss Runs provided with the quote?', field: 'lossRuns', documentType: 'LOSSRUN' },
      { question: 'IFTA reports provided with the quote?', field: 'iftaReports', documentType: 'TRUCKIFTA' },
      { question: 'FEIN/MC/DOT numbers provided?', field: 'identificationNumbers', documentType: 'TRUCKMCDOT' },
      { question: 'Diligent effort forms submitted?', field: 'diligentEffortForms', documentType: 'SIGNSLDD' },
    ],
};

// Mapping from policyType to the appropriate question set key
const POLICY_TYPE_TO_QUESTION_SET = {
    'Personal Auto': 'Personal Auto Insurance',
    'Homeowners': 'Homeowners/Dwelling Fire/Condominium Insurance',
    'Dwelling Fire': 'Homeowners/Dwelling Fire/Condominium Insurance',
    'Condominium': 'Homeowners/Dwelling Fire/Condominium Insurance',
    'Flood': 'Flood Insurance',
    'Personal Umbrella': 'Personal Umbrella Insurance',
    'Term Life': 'Term Life Insurance',
    'Whole Life': 'Whole/Universal Life Insurance',
    'Universal Life': 'Whole/Universal Life Insurance',
};

const DEPARTMENT_TO_QUESTION_SET = {
    'Commercial': 'All Commercial Line (CL) Policies',
    'Trucking': 'Trucking Insurance',
};

const YES_NO_OPTIONS = [
    { label: '--None--', value: '' },
    { label: 'Yes', value: 'Yes' },
    { label: 'No', value: 'No' },
    { label: 'Upload Later', value: 'Upload Later' },
    { label: 'Need to Send for eSign', value: 'Need to Send for eSign' },
    { label: 'Not Applicable', value: 'Not Applicable' }
];

export default class Ri_SubmissionTab extends LightningElement {
    @api wonQuotes = [];
    @api recordId;


    get questionSets() {
        if (this.policyType) {
            const setPolicyTypeKey = POLICY_TYPE_TO_QUESTION_SET[this.policyType];
            const setDepartmentKey = DEPARTMENT_TO_QUESTION_SET[this.department];

            if (setPolicyTypeKey && QUESTION_SETS[setPolicyTypeKey]) {
                return QUESTION_SETS[setPolicyTypeKey];
            } else if (setDepartmentKey && QUESTION_SETS[setDepartmentKey]) {
                return QUESTION_SETS[setDepartmentKey];
            }
        }
        return [];
    }
    
    @track formData = {
        policyInformation: {
            issuingCarrier: {
                id: '',
                name: ''
            },
            billingCompany: '',
            policyEffectiveDate: '',
            policyExpirationDate: '',
            policyBoundDate: '',
            policyNumber: '',
            premium: '',
            address: ''
        },
        billingInformation: {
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
        }
    };
    
    @track complianceQuestions = [];
    @track complianceQuestionAnswers = {};
    
    // Policy data fetched from the policy record
    @track policyData = null;

    // UI states
    @track steps = [
        {
            label: 'Verify and provide policy information.',
            state: 'new',
            modalKey: 'policyInformation'
        },
        {
            label: 'Provide your billing information.',
            state: 'new',
            modalKey: 'billingInformation'
        },
        {
            label: 'Provide documents and compliance information.',
            state: 'new',
            modalKey: 'complianceInformation'
        }
    ];

    @track modals = {
        policyInformation: false,
        billingInformation: false,
        complianceInformation: false
    };


    //The won quote
    get firstWonQuote() {
        return this.wonQuotes && this.wonQuotes.length > 0 ? this.wonQuotes[0] : null;
    }
    //Quote won from carrier
    get carrierName() {
        return this.firstWonQuote.CarrierName;
    }

    //Premium from the won quote
    get premium() {
        return this.firstWonQuote.Premium__c;
    }

    get policyType() {
        return this.policyData?.VRNA__Policy_Type__c?.value || '';
    }

    get department() {
        return this.policyData?.VRNA__Department__c?.value || '';
    }

    get riskState() {
        return this.policyData?.VRNA__Policy_Issuing_State_picklist__c?.value || '';
    }

    get issuingCarrierName() {
        return this.firstWonQuote.CarrierName;
    }

    get complianceQuestions() {
        if (this.policyType) {
            const setPolicyTypeKey = POLICY_TYPE_TO_QUESTION_SET[this.policyType];
            const setDepartmentKey = DEPARTMENT_TO_QUESTION_SET[this.department];

            let questions = [];
            if (setPolicyTypeKey && QUESTION_SETS[setPolicyTypeKey]) {
                questions = QUESTION_SETS[setPolicyTypeKey].map(item => item.question);
            } else if (setDepartmentKey && QUESTION_SETS[setDepartmentKey]) {
                questions = QUESTION_SETS[setDepartmentKey].map(item => item.question);
            }
            return questions;
        }
        return [];
    }

    get yesNoOptions() {
        return YES_NO_OPTIONS;
    }

    get processedSteps() {
        return this.steps.map((step, index) => {
            const formData = this.formData[step.modalKey];
            const isFormEmpty = !formData || Object.keys(formData).length === 0;
            const isFormComplete = this.isFormComplete(formData, step.modalKey);

            let state = 'new';
            if (isFormComplete) {
                state = 'complete';
            } else if (isFormEmpty) {
                state = 'new';
            } else {
                state = 'incomplete';
            }

            const badgeClass = state === 'complete' ? 'step-badge step-badge-complete' : 
                             state === 'incomplete' ? 'step-badge step-badge-incomplete' : 'step-badge step-badge-new';
            
            // Determine connector class - last step gets last-connector, others get step-connector
            let connectorClass = '';
            if (this.hasConnector(index)) {
                connectorClass = 'step-connector';
            } else if (index === this.steps.length - 1) {
                // Last step gets a shorter connector
                connectorClass = 'step-connector last-connector';
            }

            return {
                ...step,
                stepIndex: index,
                state: state,
                icon: this.getStepIcon({ complete: state === 'complete', state: state }),
                iconClass: this.getStepClass({ complete: state === 'complete', state: state }),
                connectorClass: connectorClass,
                badgeClass: badgeClass,
                badgeLabel: state === 'complete' ? 'Complete' : 
                           state === 'incomplete' ? 'Incomplete' : 'New',
                showAdd: state === 'new',
                showEdit: state === 'incomplete' || state === 'complete'
            };
        });
    }

    connectedCallback() {
        console.log('1 won quote', JSON.stringify(this.firstWonQuote));
        this.initializeComplianceQuestions();
        this.updateStepStates();
    }

    initializeComplianceQuestions() {
        if (this.policyType) {
            const setPolicyTypeKey = POLICY_TYPE_TO_QUESTION_SET[this.policyType];
            const setDepartmentKey = DEPARTMENT_TO_QUESTION_SET[this.department];

            let questions = [];
            if (setPolicyTypeKey && QUESTION_SETS[setPolicyTypeKey]) {
                questions = QUESTION_SETS[setPolicyTypeKey].map(item => item.question);
            } else if (setDepartmentKey && QUESTION_SETS[setDepartmentKey]) {
                questions = QUESTION_SETS[setDepartmentKey].map(item => item.question);
            }

            this.complianceQuestions = questions;

            // Initialize question answers with empty values
            const questionAnswers = {};
            questions.forEach((question) => {
                questionAnswers[question] = '';
            });
            this.complianceQuestionAnswers = questionAnswers;
        }
    }

    hasConnector(i) {
        return i < this.steps.length - 1;
    }

    getStepIcon(step) {
        if (step.complete) {
            return '✓';
        } else if (step.state === 'new') {
            return '+';
        } else {
            return '!';
        }
    }

    getStepClass(step) {
        if (step.complete) {
            return 'step-checkmark step-complete';
        } else if (step.state === 'new') {
            return 'step-checkmark step-new';
        } else {
            return 'step-checkmark step-incomplete';
        }
    }

    handleAddDetails(event) {
        const stepIndex = event.currentTarget.dataset.stepIndex;
        this.openModal(stepIndex);
    }


    //Modal Open and close handlers after save
    openModal(stepIndex) {
        const step = this.steps[stepIndex];
        this.modals[step.modalKey] = true;
        console.log('1 modal open', JSON.stringify(this.modals));
    }

    handleFormUpdate(event) {
        try {
            const { modalKey, formData, success, refreshData } = event.detail;
            if (success) {
                // Update form data
                this.updateFormData(modalKey, formData);
                // Close the modal after successful form update
                // Refresh policy data if requested
                if (refreshData) {
                    this.refreshPolicyData();
                }
                this.updateStepStates();
            }
            this.modals[modalKey] = false;
            console.log('2 modal close', JSON.stringify(this.modals));
        } catch (error) {
            console.error('Error in handleFormUpdate:', error);
        }
    }


    // Method to update form data from child components
    updateFormData(modalKey, data) {
        // For all modals, replace the entire form data
        this.formData[modalKey] = { ...data };
        this.updateStepStates();
    }

    // Method to determine step state based on form data
    updateStepStates() {
        this.steps = this.steps.map(step => {
            const formData = this.formData[step.modalKey];
            const isFormEmpty = !formData || Object.keys(formData).length === 0;
            const isFormComplete = this.isFormComplete(formData, step.modalKey);

            if (isFormEmpty) {
                step.state = 'new';
            } else if (isFormComplete) {
                step.state = 'complete';
            } else {
                step.state = 'incomplete';
            }

            return step;
        });
    }

    // Method to check if form is complete based on modal type
    isFormComplete(formData, modalKey) {
        if (!formData || Object.keys(formData).length === 0) {
            return false;
        }

        switch (modalKey) {
            case 'policyInformation':
                // Check all required fields for policy information
                const requiredPolicyFields = [
                    'issuingCarrier', 
                    'policyEffectiveDate', 
                    'policyExpirationDate', 
                    'policyBoundDate',
                    'policyNumber', 
                    'premium'
                ];
                return requiredPolicyFields.every(field => 
                    formData[field] && formData[field].toString().trim() !== ''
                );
            case 'billingInformation':
                // Check required billing fields
                const requiredBillingFields = [
                    'billingType',
                    'initialPremiumAmount',
                    'billingFrequency',
                    'billingCompanyId',
                    'issuingCarrierId',
                    'agencyCode',
                    'paymentMethod',
                    'payMode'
                ];
                return requiredBillingFields.every(field => 
                    formData[field] && formData[field].toString().trim() !== ''
                );
            case 'complianceInformation':
                // For compliance, check if the step state is complete
                // This is now managed by the handleComplianceComplete method
                const complianceStep = this.steps.find(step => step.modalKey === 'complianceInformation');
                return complianceStep ? complianceStep.state === 'complete' : false;
            default:
                return false;
        }
    }

    // Handle compliance completion from compliance information component
    handleComplianceComplete(event) {
        try {
            const { complete, questionAnswers, success } = event.detail;
            
            if (success && complete) {
                // Store compliance answers
                this.complianceQuestionAnswers = questionAnswers || {};
                
                // Mark compliance step as complete
                this.steps = this.steps.map(step => {
                    if (step.modalKey === 'complianceInformation') {
                        step.state = 'complete';
                    }
                    return step;
                });
                
                // Close the compliance modal
                this.modals.complianceInformation = false;
                
                // Refresh policy data
                this.refreshPolicyData();
                
                // Show success message
                this.dispatchEvent(new CustomEvent('showtoast', {
                    detail: { 
                        title: 'Success', 
                        message: 'Compliance information completed successfully', 
                        variant: 'success' 
                    }
                }));
            }
        } catch (error) {
            console.error('Error in handleComplianceComplete:', error);
        }
    }

    // Method to refresh policy data after updates
    refreshPolicyData() {
        if (this.policyData) {
            this.initializeFormDataFromPolicy();
        }
    }

    // Wire service to fetch policy data
    @wire(getRecord, { 
        recordId: '$recordId', 
        fields: [
            POLICY_TYPE_FIELD,
            DEPARTMENT_FIELD,
            POLICY_ISSUING_STATE_FIELD,
            ISSUING_CARRIER_FIELD,
            BILLING_COMPANY_FIELD,
            SUB_PRODUCER_FIELD,
            INITIAL_PREMIUM_AMOUNT_FIELD,
            AGENCY_CODE_FIELD,
            BILLING_TYPE_FIELD,
            BILLING_FREQUENCY_FIELD,
            PAYMENT_TYPE_FIELD,
            PAY_MODE_FIELD,
            POLICY_TERM_FIELD,
            POST_BIND_INSPECTION_REQUIRED_FIELD,
            OFFERED_300K_PERSONAL_LIABILITY_LIMIT_FIELD,
            INSURED_PREFER_100K_OR_CARRIER_LIMIT_FIELD,
            OFFERED_AUTO_PAY_DECLINED_BY_INSURED_FIELD,
            DETAILED_OPERATIONS_DESCRIPTION_FIELD,
            MORE_DETAIL_FIELD,
            BILLED_VIA_BROKER_FIELD,
            AGENT_FEE_FIELD,
            INITIAL_AMOUNT_COLLECTED_FIELD,
            VRNA__EFFECTIVE_DATE_FIELD,
            VRNA__EXPIRATION_DATE_FIELD,
            DATE_BOUND_FIELD,
            VRNA__POLICY_NUMBER_FIELD
        ]
    })
    wiredPolicyRecord(result) {
        const { data, error } = result;
        if (data) {
            this.policyData = data.fields;
            console.log('1 policy data', JSON.stringify(this.policyData));
            this.initializeFormDataFromPolicy();
            this.initializeComplianceQuestions();
        } else if (error) {
            console.error('Error loading policy data:', error);
        }
    }

    initializeFormDataFromPolicy() {
        if (!this.policyData) {
            console.log('Policy data not available yet, skipping initialization');
            return;
        }
        
        console.log('2 policy data', JSON.stringify(this.policyData));
        // Update policy information form data with actual policy field values
        // Use policy record data first, then fall back to won quote data
        this.formData.policyInformation = {
            issuingCarrier: {
                id: this.firstWonQuote?.Carrier_Name__c || '',
                name: this.firstWonQuote?.CarrierName || ''
            },
            billingCompany: this.firstWonQuote?.CarrierName || '',
            policyEffectiveDate: this.policyData.VRNA__Effective_Date__c?.value ,
            policyExpirationDate: this.policyData.VRNA__Expiration_Date__c?.value ,
            policyBoundDate: this.policyData.Date_Bound__c?.value ,
            policyNumber: this.policyData.VRNA__Policy_Number__c?.value ,
            premium: this.policyData.VRNA__Initial_Premium_Amount__c?.value,
            address: this.firstWonQuote?.Address
        };
        
        // Update billing information form data
        this.formData.billingInformation = {
            billingType: this.policyData.VRNA__Billing_Type__c?.value || '',
            initialPremiumAmount: this.policyData.VRNA__Initial_Premium_Amount__c?.value || '',
            billingFrequency: this.policyData.VRNA__Billing_Frequency__c?.value || '',
            billedViaBroker: this.policyData.Billed_Via_Broker__c?.value || false,
            billingCompanyId: this.policyData.VRNA__Billing_Company__c?.value || '',
            agentFee: this.policyData.VRNA__Custom_Fee_2__c?.value || '',
            issuingCarrierId: this.policyData.VRNA__Issuing_Carrier__c?.value || '',
            agencyCode: this.policyData.VRNA__Agency_Code__c?.value || '',
            subProducerId: this.policyData.VRNA__Sub_Producer__c?.value || '',
            postBindInspectionRequired: this.policyData.Post_Bind_Inspection_Required__c?.value || '',
            paymentMethod: this.policyData.Payment_Type__c?.value || '',
            payMode: this.policyData.Pay_Mode__c?.value || '',
            policyTerm: this.policyData.Policy_Term__c?.value || '',
            initialAmountCollected: this.policyData.VRNA__Initial_Agency_Commission__c?.value || '',
            offered300KPersonalLiabilityLimit: this.policyData.Offered_300K_Personal_Liability_Limit__c?.value || '',
            insuredPrefer100KOrCarrierLimit: this.policyData.Insured_Prefer_100K_or_Carrier_Limit__c?.value || '',
            moreDetail: this.policyData.Please_provide_more_detail__c?.value || '',
            detailedOperationsDescription: this.policyData.Detailed_Operation_Descriptions__c?.value || '',
            offeredAutoPayDeclinedByInsured: this.policyData.Offered_Auto_Pay_Declined_by_Insured__c?.value || ''
        };
    }
}