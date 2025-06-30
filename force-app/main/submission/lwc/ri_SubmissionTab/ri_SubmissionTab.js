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

export default class Ri_SubmissionTab extends LightningElement {
    @api wonQuotes = [];
    @api recordId;
    @track comments= '';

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
    
    @track modals = {
        policyInformation: false,
        billingInformation: false,
        complianceInformation: false
    };
    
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

    @track policyData = null;
    @track complianceQuestions = [];
    @track complianceQuestionAnswers = {};
    @track wiredPolicyResult;

    get firstWonQuote() {
        return this.wonQuotes && this.wonQuotes.length > 0 ? this.wonQuotes[0] : null;
    }

    get carrierName() {
        return this.firstWonQuote ? this.firstWonQuote.CarrierName : 'N/A';
    }

    get premium() {
        return this.firstWonQuote ? this.firstWonQuote.Premium__c : 'N/A';
    }

    get policyType() {
        return this.policyData?.fields?.VRNA__Policy_Type__c?.value || this.firstWonQuote?.PolicyType || '';
    }

    get department() {
        return this.policyData?.fields?.VRNA__Department__c?.value || this.firstWonQuote?.Department || '';
    }

    get riskState() {
        return this.policyData?.fields?.VRNA__Policy_Issuing_State_picklist__c?.value || this.firstWonQuote?.RiskState || '';
    }

    get issuingCarrierName() {
        return this.carrierName;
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
        return [
            { label: '--None--', value: '' },
            { label: 'Yes', value: 'Yes' },
            { label: 'No', value: 'No' },
            { label: 'Upload Later', value: 'Upload Later' },
            { label: 'Need to Send for eSign', value: 'Need to Send for eSign' },
            { label: 'Not Applicable', value: 'Not Applicable' }
        ];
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
            
            console.log(`Step ${index}: state=${state}, badgeClass=${badgeClass}`);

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
        this.initializePolicyInformationData();
        this.initializeComplianceQuestions();
        this.updateStepStates();
    }

    initializePolicyInformationData() {
        if (this.firstWonQuote) {
            this.formData.policyInformation = {
                issuingCarrier: {
                    id: this.firstWonQuote.Carrier_Name__c || '',
                    name: this.firstWonQuote.CarrierName || ''
                },
                billingCompany: this.firstWonQuote.CarrierName || '',
                policyEffectiveDate: this.firstWonQuote.EffectiveDate || '',
                policyExpirationDate: this.firstWonQuote.ExpirationDate || '',
                policyBoundDate: this.firstWonQuote.BoundDate || '',
                policyNumber: this.firstWonQuote.PolicyNumber || '',
                premium: this.firstWonQuote.Premium__c || '',
                address: this.firstWonQuote.Address || ''
            };
        }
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

    handleEditDetails(event) {
        const stepIndex = event.currentTarget.dataset.stepIndex;
        this.openModal(stepIndex);
    }

    openModal(stepIndex) {
        const step = this.steps[stepIndex];
        this.modals[step.modalKey] = true;
    }

    handleClosePolicyInformation() {
        this.modals.policyInformation = false;
        this.updateStepStates();
    }

    handleCloseBillingInformation() {
        this.modals.billingInformation = false;
        this.updateStepStates();
    }

    handleCloseComplianceInformation() {
        this.modals.complianceInformation = false;
        this.updateStepStates();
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

    // Method to get form data for a specific step (for edit mode)
    getFormDataForStep(stepIndex) {
        const step = this.steps[stepIndex];
        return this.formData[step.modalKey] || {};
    }

    // Handle form updates from child components
    handleFormUpdate(event) {
        try {
            const { modalKey, formData, success, refreshData } = event.detail;
            
            if (success) {
                // Update form data
                this.updateFormData(modalKey, formData);
                
                // Close the modal after successful form update
                this.modals[modalKey] = false;
                
                // Refresh policy data if requested
                if (refreshData) {
                    this.refreshPolicyData();
                }
            }
        } catch (error) {
            console.error('Error in handleFormUpdate:', error);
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
        // Use refreshApex to refresh the wired policy record
        if (this.wiredPolicyResult) {
            refreshApex(this.wiredPolicyResult);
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
            INITIAL_AMOUNT_COLLECTED_FIELD
        ] 
    })
    wiredPolicyRecord(result) {
        this.wiredPolicyResult = result;
        const { data, error } = result;
        
        if (data) {
            this.policyData = data;
            this.initializeFormDataFromPolicy(data);
            this.initializeComplianceQuestions();
        } else if (error) {
            console.error('Error loading policy data:', error);
        }
    }

    initializeFormDataFromPolicy(policyData) {
        if (policyData && policyData.fields) {
            const fields = policyData.fields;
            
            // Update billing information form data
            this.formData.billingInformation = {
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
        }
    }
}