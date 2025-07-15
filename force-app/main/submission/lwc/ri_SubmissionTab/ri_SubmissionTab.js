import { LightningElement, track, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import { updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import POLICY_ISSUING_STATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c';
import ISSUING_CARRIER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__c';
import BILLING_COMPANY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__c';
import SUB_PRODUCER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Sub_Producer__c';
import INITIAL_PREMIUM_AMOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Premium_Amount__c';
import VRNA__NAICS_Code__c from '@salesforce/schema/VRNA__Policy__c.VRNA__NAICS_Code__c';
import PRIMARY_PRODUCER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Primary_Producer__c';
import VRNA__HOUSE__c from '@salesforce/schema/VRNA__Policy__c.VRNA__House__c';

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
import INITIAL_AMOUNT_COLLECTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Initial_Amount_Collected__c';
import VRNA__EFFECTIVE_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Effective_Date__c';
import VRNA__EXPIRATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';
import DATE_BOUND_FIELD from '@salesforce/schema/VRNA__Policy__c.Date_Bound__c';
import VRNA__POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Number__c';

import SIGNED_APPLICATION_PROVIDED_FIELD from '@salesforce/schema/VRNA__Policy__c.Signed_Application_provided__c';
import PROOF_OF_PRIOR_FIELD from '@salesforce/schema/VRNA__Policy__c.Proof_of_Prior__c';
import ANY_EXCLUDED_DRIVERS_FIELD from '@salesforce/schema/VRNA__Policy__c.Any_excluded_drivers__c';
import UM_LIMITS_LESS_THAN_BI_FIELD from '@salesforce/schema/VRNA__Policy__c.UM_UIM_is_rejected_lower_limit_than_BI__c';
import PIP_REJECTED_FIELD from '@salesforce/schema/VRNA__Policy__c.PIP_Rejected__c';
import DEFENSIVE_DRIVING_DISCOUNT_APPLIED_FIELD from '@salesforce/schema/VRNA__Policy__c.Defensive_Driving_Discount_Applied__c';
import GOOD_STUDENT_DISCOUNT_APPLIED_FIELD from '@salesforce/schema/VRNA__Policy__c.Good_Student_Discount_Applied__c';
import PROOF_OF_HOMEOWNERSHIP_DISCOUNT_APPLIED_FIELD from '@salesforce/schema/VRNA__Policy__c.Proof_of_Homeownership_Discount_Applied__c';
import ADDRESS_DISCREPANCIES_FIELD from '@salesforce/schema/VRNA__Policy__c.Address_Discrepancies__c';
import CENTRAL_ALARM_DISCOUNT_APPLIED_FIELD from '@salesforce/schema/VRNA__Policy__c.Central_Alarm_Discount_Applied__c';
import WIND_MITIGATION_DISCOUNT_APPLIED_FIELD from '@salesforce/schema/VRNA__Policy__c.Wind_Mitigation_discount__c';
import FOUR_POINT_INSPECTION_FIELD from '@salesforce/schema/VRNA__Policy__c.Have_4_point_inspections_done__c';
import FLOOD_POLICY_REJECTION_ACCEPTANCE_FORM_FIELD from '@salesforce/schema/VRNA__Policy__c.Flood_Policy_Rejection_Acceptance_Form__c';
import PROOF_OF_PRIOR_OR_NEW_PURCHASE_FIELD from '@salesforce/schema/VRNA__Policy__c.Proof_of_Prior_New_Purchase_Provided__c';
import NFIP_POLICY_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.NFIP_Policy_Submitted__c';
import CARRIER_REQUESTED_PHOTOS_FIELD from '@salesforce/schema/VRNA__Policy__c.Carrier_Requested_Photos__c';
import DIFFERENT_CARRIERS_FOR_UNDERLYING_POLICIES_FIELD from '@salesforce/schema/VRNA__Policy__c.Different_carriers_for_base_policies__c';
import BENEFICIARY_FORMS_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Beneficiary_Forms_Submitted__c';
import BENEFICIARY_AND_TAX_FORMS_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Beneficiary_and_Tax_Forms_Submitted__c';
import LOSS_RUNS_PROVIDED_WITH_THE_QUOTE_FIELD from '@salesforce/schema/VRNA__Policy__c.Loss_Runs_Provided_with_the_Quote__c';
import TERRORISM_FORM_SIGNED_IF_REJECTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Terrorism_Form_Signed_if_Rejected__c';
import QUOTE_PROPOSAL_SIGNED_FIELD from '@salesforce/schema/VRNA__Policy__c.Quote_Proposal_Signed__c';
import SUPPLEMENTAL_APPLICATIONS_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Supplemental_Applications_Submitted__c';
import DILIGENT_EFFORT_FORMS_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Diligent_Effort_Forms_Submitted__c';
import UM_UIM_IS_REJECTED_FIELD from '@salesforce/schema/VRNA__Policy__c.UM_UIM_is_Rejected__c';
import TERRORISM_FORM_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Terrorism_Form_Submitted__c';
import POLICY_BINDER_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Binder_Submitted__c';
import MVR_PROVIDED_WITH_QUOTE_FIELD from '@salesforce/schema/VRNA__Policy__c.MVRs_Provided_with_Quote_if_Applicable__c';
import IFTA_REPORTS_PROVIDED_WITH_QUOTE_FIELD from '@salesforce/schema/VRNA__Policy__c.IFTA_reports_provided_with_the_quote__c';
import FEIN_MC_DOT_NUMBERS_PROVIDED_FIELD from '@salesforce/schema/VRNA__Policy__c.FEIN_MC_DOT_numbers_provided__c';
import QUOTE_PROPOSAL_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Quote_Proposal_Submitted__c';

// Constants for policy states
const WRITTEN_SOLD = 'Written (Sold)';
const PENDING = 'Pending';

// Field arrays organized by category for better readability
const BILLING_FIELDS = [
    POLICY_TYPE_FIELD,
    DEPARTMENT_FIELD,
    POLICY_ISSUING_STATE_FIELD,
    ISSUING_CARRIER_FIELD,
    BILLING_COMPANY_FIELD,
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
    VRNA__HOUSE__c
];

const POLICY_FIELDS = [
    VRNA__EFFECTIVE_DATE_FIELD,
    VRNA__EXPIRATION_DATE_FIELD,
    DATE_BOUND_FIELD,
    VRNA__POLICY_NUMBER_FIELD,
    VRNA__NAICS_Code__c,
    PRIMARY_PRODUCER_FIELD,
    SUB_PRODUCER_FIELD,
];

const COMPLIANCE_FIELDS = [
    SIGNED_APPLICATION_PROVIDED_FIELD,
    PROOF_OF_PRIOR_FIELD,
    ANY_EXCLUDED_DRIVERS_FIELD,
    UM_LIMITS_LESS_THAN_BI_FIELD,
    PIP_REJECTED_FIELD,
    DEFENSIVE_DRIVING_DISCOUNT_APPLIED_FIELD,
    GOOD_STUDENT_DISCOUNT_APPLIED_FIELD,
    PROOF_OF_HOMEOWNERSHIP_DISCOUNT_APPLIED_FIELD,
    ADDRESS_DISCREPANCIES_FIELD,
    CENTRAL_ALARM_DISCOUNT_APPLIED_FIELD,
    WIND_MITIGATION_DISCOUNT_APPLIED_FIELD,
    FOUR_POINT_INSPECTION_FIELD,
    FLOOD_POLICY_REJECTION_ACCEPTANCE_FORM_FIELD,
    PROOF_OF_PRIOR_OR_NEW_PURCHASE_FIELD,
    NFIP_POLICY_SUBMITTED_FIELD,
    CARRIER_REQUESTED_PHOTOS_FIELD,
    DIFFERENT_CARRIERS_FOR_UNDERLYING_POLICIES_FIELD,
    BENEFICIARY_FORMS_SUBMITTED_FIELD,
    BENEFICIARY_AND_TAX_FORMS_SUBMITTED_FIELD,
    LOSS_RUNS_PROVIDED_WITH_THE_QUOTE_FIELD,
    TERRORISM_FORM_SIGNED_IF_REJECTED_FIELD,
    QUOTE_PROPOSAL_SIGNED_FIELD,
    SUPPLEMENTAL_APPLICATIONS_SUBMITTED_FIELD,
    DILIGENT_EFFORT_FORMS_SUBMITTED_FIELD,
    UM_UIM_IS_REJECTED_FIELD,
    TERRORISM_FORM_SUBMITTED_FIELD,
    POLICY_BINDER_SUBMITTED_FIELD,
    MVR_PROVIDED_WITH_QUOTE_FIELD,
    IFTA_REPORTS_PROVIDED_WITH_QUOTE_FIELD,
    FEIN_MC_DOT_NUMBERS_PROVIDED_FIELD,
    QUOTE_PROPOSAL_SUBMITTED_FIELD
];

// Question sets for different policy types and departments
const QUESTION_SETS = {
    'Personal Auto Insurance': [
        {
            question: 'Signed Application provided?',
            field: 'signedApplication',
            documentType: 'SIGNAPP',
        },
        { question: 'Proof of Prior?', field: 'proofOfPrior', documentType: 'AUTOPOP' },
        { question: 'Any excluded drivers?', field: 'excludedDrivers', documentType: 'AUTODREXL' },
        {
            question: 'UM limits less than Bodily Injury or UM/UIM is rejected?',
            field: 'umUimRejection',
            documentType: 'AUTOUMUIM',
        },
        {
            question: 'Defensive Driving Discount applied?',
            field: 'defensiveDriving',
            documentType: 'AUTODEFDRV',
        },
        {
            question: 'Good Student Discount applied?',
            field: 'goodStudent',
            documentType: 'AUTOGOODS',
        },
        {
            question: 'Proof of Homeownership Discount applied?',
            field: 'homeownershipProof',
            documentType: 'PLAUTOPOH',
        },
        { question: 'PIP rejected?', field: 'pipRejection', documentType: 'AUTOPIPREJ' },
        { question: 'Address discrepancies?', field: 'addressDiscrepancy', documentType: 'OTH' },
    ],
    'Homeowners/Dwelling Fire/Condominium Insurance': [
        {
            question: 'Signed Application provided?',
            field: 'signedApplication',
            documentType: 'SIGNAPP',
        },
        {
            question: 'Central Alarm discount applied?',
            field: 'centralAlarm',
            documentType: 'HOMECCENTAL',
        },
        {
            question: 'Wind Mitigation discount applied?',
            field: 'windMitigation',
            documentType: 'HOMEWM',
        },
        {
            question: 'Have 4-point inspections done?',
            field: 'fourPointInspection',
            documentType: 'HOME4POINT',
        },
        {
            question: 'Waiver Form Submitted? Flood policy rejection/acceptance form.',
            field: 'floodWaiverForm',
            documentType: 'WAIVER',
        },
        {
            question: 'Proof of Prior/New Purchase provided?',
            field: 'proofOfPriorOrPurchase',
            documentType: 'HOMEPONP',
        },
    ],
    'Flood Insurance': [
        {
            question: 'Signed Application provided?',
            field: 'signedApplication',
            documentType: 'APP',
        },
        {
            question: 'NFIP policy submitted?',
            field: 'nfipPolicy',
            documentType: 'Policy Document',
        },
        { question: 'Carrier requested photos?', field: 'carrierPhotos', documentType: 'PHOTO' },
    ],
    'Personal Umbrella Insurance': [
        {
            question: 'Signed Application provided?',
            field: 'signedApplication',
            documentType: 'SIGNAPP',
        },
        {
            question: 'Different carriers for underlying policies?',
            field: 'differentCarriers',
            documentType: 'UNDPOLICY',
        },
    ],
    'Term Life Insurance': [
        {
            question: 'Signed Application provided?',
            field: 'signedApplication',
            documentType: 'SIGNAPP',
        },
        {
            question: 'Beneficiary forms submitted?',
            field: 'beneficiaryForms',
            documentType: 'LIFEBENAPP',
        },
    ],
    'Whole/Universal Life Insurance': [
        {
            question: 'Signed Application provided?',
            field: 'signedApplication',
            documentType: 'SIGNAPP',
        },
        {
            question: 'Beneficiary and tax forms submitted?',
            field: 'beneficiaryAndTaxForms',
            documentType: 'LIFEBENAPP',
        },
    ],
    'All Commercial Line (CL) Policies': [
        {
            question: 'Loss Runs provided with the quote?',
            field: 'lossRuns',
            documentType: 'LOSSRUN',
        },
        {
            question: 'Terrorism Form signed if rejected?',
            field: 'terrorismForm',
            documentType: 'SIGNTRIA',
        },
        { question: 'Quote Proposal signed?', field: 'quoteProposal', documentType: 'CLQPROP' },
        {
            question: 'Supplemental Applications submitted?',
            field: 'supplementalApplications',
            documentType: 'CLSIGNSAPP',
        },
        {
            question: 'Diligent effort forms submitted?',
            field: 'diligentEffortForms',
            documentType: 'SIGNSLDD',
        },
    ],
    'Trucking Insurance': [
        {
            question: 'Quote Proposal submitted?',
            field: 'quoteProposal',
            documentType: 'TRUCKQPROP',
        },
        { question: 'Policy Binder submitted?', field: 'policyBinder', documentType: 'BIND' },
        { question: 'MVRs provided with Quote if applicable?', field: 'mvrs', documentType: 'MVR' },
        { question: 'UM/UIM is rejected?', field: 'umUimRejection', documentType: 'TRUCKUMUIM' },
        { question: 'Terrorism Form submitted?', field: 'terrorismForm', documentType: 'SIGNTRIA' },
        {
            question: 'Loss Runs provided with the quote?',
            field: 'lossRuns',
            documentType: 'LOSSRUN',
        },
        {
            question: 'IFTA reports provided with the quote?',
            field: 'iftaReports',
            documentType: 'TRUCKIFTA',
        },
        {
            question: 'FEIN/MC/DOT numbers provided?',
            field: 'identificationNumbers',
            documentType: 'TRUCKMCDOT',
        },
        {
            question: 'Diligent effort forms submitted?',
            field: 'diligentEffortForms',
            documentType: 'SIGNSLDD',
        },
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
    Commercial: 'All Commercial Line (CL) Policies',
    Trucking: 'Trucking Insurance',
};

const YES_NO_OPTIONS = [
    { label: '--None--', value: '' },
    { label: 'Yes', value: 'Yes' },
    { label: 'No', value: 'No' },
    { label: 'Upload Later', value: 'Upload Later' },
    { label: 'Need to Send for eSign', value: 'Need to Send for eSign' },
    { label: 'Not Applicable', value: 'Not Applicable' },
];

export default class Ri_SubmissionTab extends LightningElement {
    @api wonQuotes = [];
    @api recordId;
    @api actionRow;

    // Form data for all modals, this is for the state management for new, incomplete, and complete
    @track formData = {
        policyInformation: {
            issuingCarrier: {
                id: '',
                name: '',
            },
            billingCompany: '',
            policyEffectiveDate: '',
            policyExpirationDate: '',
            policyBoundDate: '',
            policyNumber: '',
            premium: '',
            naicsCode: '',
            primaryProducerId: '',
            subProducerId: '',
            house: false,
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
            postBindInspectionRequired: '',
            paymentMethod: '',
            payMode: '',
            policyTerm: '',
            initialAmountCollected: '',
            offered300KPersonalLiabilityLimit: '',
            insuredPrefer100KOrCarrierLimit: '',
            moreDetail: '',
            detailedOperationsDescription: '',
            offeredAutoPayDeclinedByInsured: '',
        },
        complianceInformation: {},
    };

    @track allFormsCompletedDispatched = false;

    // Policy data fetched from the policy record
    @track policyData = null;
    
    // Submit functionality properties
    @track isSubmitting = false;
    @track policyState = null;
    @track allFormsCompleted = false;

    // UI states
    @track steps = [
        {
            label: 'Verify and provide policy information.',
            state: 'new',
            modalKey: 'policyInformation',
        },
        {
            label: 'Provide your billing information.',
            state: 'new',
            modalKey: 'billingInformation',
        },
        {
            label: 'Provide documents and compliance information.',
            state: 'new',
            modalKey: 'complianceInformation',
        },
    ];

    @track modals = {
        policyInformation: false,
        billingInformation: false,
        complianceInformation: false,
    };

    @track _complianceQuestions = [];

    set complianceQuestions(value) {
        this._complianceQuestions = value;
    }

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
    get complainceFields() {
        return COMPLIANCE_FIELDS;
    }
    set questionAnswers(val) {
        this._questionAnswers = val;
        this.localQuestionAnswers = { ...val };
    }
    get questionAnswers() {
        return this._questionAnswers;
    }

    //The won quote
    get firstWonQuote() {
        return this.wonQuotes && this.wonQuotes.length > 0 ? this.wonQuotes[0] : null;
    }
    //Quote won from carrier
    get carrierName() {
        return this.firstWonQuote.CarrierName;
    }

    //Premium from the won quote
    get premiumAmount() {
        return '$' + `${this.firstWonQuote?.Premium__c ? this.firstWonQuote.Premium__c.toLocaleString('en-US') : 0}`;
    }

    get policyType() {
        return this.policyData?.VRNA__Policy_Type__c?.value || '';
    }

    get department() {
        return this.policyData?.VRNA__Department__c?.value || '';
    }
    get effectiveDate() {
        return this.policyData?.VRNA__Effective_Date__c?.value || '';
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
                questions = QUESTION_SETS[setPolicyTypeKey].map((item) => item.question);
            } else if (setDepartmentKey && QUESTION_SETS[setDepartmentKey]) {
                questions = QUESTION_SETS[setDepartmentKey].map((item) => item.question);
            }
            return questions;
        }
        return [];
    }

    get yesNoOptions() {
        return YES_NO_OPTIONS;
    }

    // Submit button state
    get isSubmitDisabled() {
        return !this.allFormsCompleted;
    }

    get processedSteps() {
        return this.steps.map((step, index) => {
            const formData = this.formData[step.modalKey];
            const isFormEmpty = !formData || Object.keys(formData).length === 0;
            let isFormComplete = false;

            if (step.modalKey === 'complianceInformation') {
                const complianceState = this.getComplianceState();
                isFormComplete = complianceState === 'complete';
            } else {
                isFormComplete = this.isFormComplete(formData, step.modalKey);
            }

            let state = 'new';
            if (isFormComplete) {
                state = 'complete';
            } else if (step.modalKey === 'complianceInformation') {
                state = this.getComplianceState();
            } else if (isFormEmpty) {
                state = 'new';
            } else {
                state = 'incomplete';
            }

            const badgeClass =
                state === 'complete'
                    ? 'step-badge step-badge-complete'
                    : state === 'incomplete'
                      ? 'step-badge step-badge-incomplete'
                      : 'step-badge step-badge-new';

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
                badgeLabel:
                    state === 'complete'
                        ? 'All Set'
                        : state === 'incomplete'
                          ? 'Incomplete'
                          : 'New',
                showAdd: state === 'new',
                showEdit: state === 'incomplete' || state === 'complete',
                showBadge: state !== 'new', // Hide badge when state is 'new'
            };
        });
    }

    connectedCallback() {
        this.initializeComplianceQuestions();
        this.updateStepStates();
    }

    initializeComplianceQuestions() {
        if (this.policyType) {
            const setPolicyTypeKey = POLICY_TYPE_TO_QUESTION_SET[this.policyType];
            const setDepartmentKey = DEPARTMENT_TO_QUESTION_SET[this.department];

            let questions = [];
            if (setPolicyTypeKey && QUESTION_SETS[setPolicyTypeKey]) {
                questions = QUESTION_SETS[setPolicyTypeKey].map((item) => item.question);
            } else if (setDepartmentKey && QUESTION_SETS[setDepartmentKey]) {
                questions = QUESTION_SETS[setDepartmentKey].map((item) => item.question);
            }

            this.complianceQuestions = questions;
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

    handleClosePolicyInformation() {
        this.modals.policyInformation = false;
    }

    handleCloseBillingInformation() {
        this.modals.billingInformation = false;
    }

    handleCloseComplianceInformation() {
        this.modals.complianceInformation = false;
    }

    //Modal Open and close handlers after save
    openModal(stepIndex) {
        const step = this.steps[stepIndex];
        this.modals[step.modalKey] = true;

        // If opening compliance modal, ensure questionAnswers is updated
        if (step.modalKey === 'complianceInformation') {
            // Force a reactive update by creating a new object reference
            this.questionAnswers = { ...this.formData.complianceInformation };
        }
    }

    // Method to open the next modal in sequence
    openNextModal(currentModalKey) {
        const modalSequence = ['policyInformation', 'billingInformation', 'complianceInformation'];
        const currentIndex = modalSequence.indexOf(currentModalKey);
        
        if (currentIndex >= 0 && currentIndex < modalSequence.length - 1) {
            // Find the next incomplete modal
            for (let i = currentIndex + 1; i < modalSequence.length; i++) {
                const nextModalKey = modalSequence[i];
                const nextStepIndex = this.steps.findIndex(step => step.modalKey === nextModalKey);
                
                if (nextStepIndex >= 0) {
                    // Check if this modal is incomplete
                    const formData = this.formData[nextModalKey];
                    const isFormComplete = this.isFormComplete(formData, nextModalKey);
                    
                    // Only open if the modal is incomplete
                    if (!isFormComplete) {                      
                        this.openModal(nextStepIndex);
                        return;
                    } else {
                        console.log(`Skipping ${nextModalKey} (already complete)`);
                    }
                }
            }
        }
    }

    async handleFormUpdate(event) {
        try {
            const { modalKey, formData, success, refreshData, continueToNext } = event.detail;
            if (success) {
                this.updateFormData(modalKey, formData);
                if (refreshData) {
                    this.refreshPolicyData();
                    // Refresh won quotes when policy information or billing information is updated
                    if (modalKey === 'policyInformation' || modalKey === 'billingInformation') {
                        await this.refreshWonQuotes();
                    }
                }
                this.updateStepStates();
            }
            this.modals[modalKey] = false;
            
            // Auto-advance to next modal if continueToNext is true
            if (success && continueToNext) {
                this.openNextModal(modalKey);
            }
        } catch (error) {
            console.error('Error in handleFormUpdate:', error);
        }
    }

    // Method to refresh won quotes data
    async refreshWonQuotes() {
        // Dispatch an event to refresh won quotes in the parent component
        this.dispatchEvent(new CustomEvent('refreshwonquotes', {
            detail: {
                policyId: this.recordId
            }
        }));
        
        // Wait a moment for the refresh to complete
        await new Promise(resolve => setTimeout(resolve, 1000));
        
        // Force refresh of the policy data to get updated won quote information
        await this.refreshPolicyData();
    }

    // Public method to refresh won quotes data (can be called from parent)
    @api
    async refreshWonQuotesData() {
        await this.refreshWonQuotes();
    }

    // Method to update form data from child components
    updateFormData(modalKey, data) {
        // For all modals, replace the entire form data
        this.formData[modalKey] = { ...data };
        this.updateStepStates();
    }

    // Method to determine step state based on form data
    updateStepStates() {
        this.steps = this.steps.map((step) => {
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

        // Check if all forms are complete and dispatch event if needed
        this.checkAndDispatchAllFormsComplete();
    }

    // Method to check if form is complete based on modal type
    isFormComplete(formData, modalKey) {
        if (!formData || Object.keys(formData).length === 0) {
            return false;
        }
        const requiredPolicyFields = [
            'issuingCarrier',
            'policyEffectiveDate',
            'policyExpirationDate',
            'policyBoundDate',
            'policyNumber',
            'premium',
        ];
        let allPolicyFieldsPresent = requiredPolicyFields.every(
            (field) => formData[field] && formData[field].toString().trim() !== ''
        );
        
        // Check that either primaryProducerId OR house is present
        const hasPrimaryProducer = formData.primaryProducerId && formData.primaryProducerId.toString().trim() !== '';
        const hasHouse = formData.house === true; // house is a boolean field
        // Either primary producer OR house must be present
        const hasProducerOrHouse = hasPrimaryProducer || hasHouse;
        const requiredBillingFields = this.getRequiredBillingFields(formData);

        switch (modalKey) {
            case 'policyInformation':
                // If department is Commercial or Trucking, require naicsCode
                if (this.department === 'Commercial' || this.department === 'Trucking') {
                    allPolicyFieldsPresent = allPolicyFieldsPresent && formData.naicsCode && formData.naicsCode.toString().trim() !== '';
                }
                // Require either primaryProducerId OR house to be present
                return allPolicyFieldsPresent && hasProducerOrHouse;
            case 'billingInformation': {
                const basicValidation = requiredBillingFields.every(
                    (field) => formData[field] && formData[field].toString().trim() !== ''
                );
                
                // Additional validation for Detailed Operations Description length for Commercial/Trucking
                if ((this.department === 'Commercial' || this.department === 'Trucking') && 
                    formData.detailedOperationsDescription) {
                    if (formData.detailedOperationsDescription.length < 30) {
                        return false;
                    }
                }
                
                return basicValidation;
            }
            case 'complianceInformation':
                // Check compliance completion based on question sets
                return this.getComplianceState() === 'complete';
            default:
                return false;
        }
    }

    // Method to get compliance state
    getComplianceState() {
        const questionSet = this.questionSets;
        if (!questionSet || questionSet.length === 0) {
            return 'complete'; // No compliance questions required = complete
        }

        const validValues = ['Yes', 'Upload Later', 'Need to Send for eSign', 'Not Applicable'];
        const complianceData = this.formData.complianceInformation;

        // Count valid and invalid answers
        let validCount = 0;
        let invalidCount = 0;

        questionSet.forEach((questionItem) => {
            const fieldName = questionItem.field;
            const fieldValue = complianceData[fieldName];

            if (fieldValue && validValues.includes(fieldValue)) {
                validCount++;
            } else {
                invalidCount++;
            }
        });
        if (validCount === questionSet.length) {
            return 'complete';
        } else if (validCount > 0 && invalidCount > 0) {
            return 'incomplete'; // Some valid, some invalid
        } else {
            return 'new'; // All invalid or no answers
        }
    }

    // Method to check if all forms are complete and dispatch event
    checkAndDispatchAllFormsComplete() {
        const policyComplete = this.isFormComplete(
            this.formData.policyInformation,
            'policyInformation'
        );
        const billingComplete = this.isFormComplete(
            this.formData.billingInformation,
            'billingInformation'
        );
        const complianceComplete = this.isFormComplete(
            this.formData.complianceInformation,
            'complianceInformation'
        );

        if (policyComplete && billingComplete && complianceComplete) {
            this.allFormsCompleted = true;
            this.dispatchAllFormsCompleteEvent();
        } else {
            // Reset the flag if any form becomes incomplete
            this.allFormsCompleted = false;
            this.allFormsCompletedDispatched = false;
        }
    }

    // Method to dispatch all forms complete event
    dispatchAllFormsCompleteEvent() {
        // Only dispatch if we haven't already dispatched for this completion
        if (!this.allFormsCompletedDispatched) {
            this.allFormsCompletedDispatched = true;
            const event = new CustomEvent('allformscomplete', {
                detail: {
                    complete: true,
                    policyInformation: this._filterNonEmptyValues(this.formData.policyInformation),
                    billingInformation: this._filterNonEmptyValues(
                        this.formData.billingInformation
                    ),
                    complianceInformation: this._filterNonEmptyValues(
                        this.formData.complianceInformation
                    )
                }
            });
            this.dispatchEvent(event);
        }
    }

    _filterNonEmptyValues(data) {
        const filtered = {};
        if (data) {
            Object.keys(data).forEach((key) => {
                const value = data[key];
                if (value !== null && value !== undefined && value !== '') {
                    filtered[key] = value;
                }
            });
        }
        return filtered;
    }

    // Handle compliance completion from compliance information component
    handleComplianceComplete(event) {
        try {
            const { complete, questionAnswers, success, refreshData } = event.detail;

            if (success && complete) {
                // Update compliance data in formData
                if (questionAnswers) {
                    this.formData.complianceInformation = { ...questionAnswers };
                }

                // Refresh policy data if requested
                if (refreshData) {
                    this.refreshPolicyData();
                }

                // Close the compliance modal
                this.modals.complianceInformation = false;

                // Update step states and check for completion
                this.updateStepStates();

                // Show success message
                this.dispatchEvent(
                    new CustomEvent('showtoast', {
                        detail: {
                            title: 'Success',
                            message: 'Compliance information completed successfully',
                            variant: 'success'
                        }
                    })
                );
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
        fields: [...BILLING_FIELDS, ...POLICY_FIELDS, ...COMPLIANCE_FIELDS],
    })
    wiredPolicyRecord(result) {
        const { data, error } = result;
        if (data) {
            this.policyData = data.fields;

            // Initialize form data from policy data
            this.initializeFormDataFromPolicy();
            // Initialize compliance questions based on policy type and department
            this.initializeComplianceQuestions();
        } else if (error) {
            console.error('Error loading policy data:', error);
        }
    }

    initializeFormDataFromPolicy() {
        if (!this.policyData) {
            return;
        }
        // Initialize policy information form data
        this.initializePolicyInformationFromPolicy();

        // Initialize billing information form data
        this.initializeBillingInformationFromPolicy();

        // Initialize compliance data from policy data
        this.initializeComplianceDataFromPolicy();

        // Update step states
        this.updateStepStates();
    }

    // Method to initialize policy information from policy data
    initializePolicyInformationFromPolicy() {
        this.formData.policyInformation = {
            issuingCarrier: {
                id: this.firstWonQuote?.Carrier_Name__c || '',
                name: this.firstWonQuote?.CarrierName || '',
            },
            billingCompany: this.firstWonQuote?.CarrierName || '',
            policyEffectiveDate: this.policyData.VRNA__Effective_Date__c?.value,
            policyExpirationDate: this.policyData.VRNA__Expiration_Date__c?.value,
            policyBoundDate: this.policyData.Date_Bound__c?.value,
            policyNumber: this.policyData.VRNA__Policy_Number__c?.value,
            premium: this.policyData.VRNA__Initial_Premium_Amount__c?.value,
            naicsCode: this.policyData.VRNA__NAICS_Code__c?.value || '',    
            primaryProducerId: this.policyData.VRNA__Primary_Producer__c?.value || '',
            subProducerId: this.policyData.VRNA__Sub_Producer__c?.value || '',
            house: this.policyData.VRNA__House__c?.value || false,
        };
    }


    // Method to initialize billing information from policy data
    initializeBillingInformationFromPolicy() {
        this.formData.billingInformation = {
            billingType: this.policyData.VRNA__Billing_Type__c?.value || '',
            initialPremiumAmount: this.policyData.VRNA__Initial_Premium_Amount__c?.value || '',
            billingFrequency: this.policyData.VRNA__Billing_Frequency__c?.value || '',
            billedViaBroker: this.policyData.Billed_Via_Broker__c?.value || false,
            billingCompanyId: this.policyData.VRNA__Billing_Company__c?.value || '',
            agentFee: this.policyData.VRNA__Custom_Fee_2__c?.value || '',
            issuingCarrierId: this.policyData.VRNA__Issuing_Carrier__c?.value || '',
            agencyCode: this.policyData.VRNA__Agency_Code__c?.value || '',
            postBindInspectionRequired:
                this.policyData.Post_Bind_Inspection_Required__c?.value || '',
            paymentMethod: this.policyData.Payment_Type__c?.value || '',
            payMode: this.policyData.Pay_Mode__c?.value || '',
            policyTerm: this.policyData.Policy_Term__c?.value || '',
            initialAmountCollected: this.policyData.Initial_Amount_Collected__c?.value || '',
            offered300KPersonalLiabilityLimit:
                this.policyData.Offered_300K_Personal_Liability_limit__c?.value || '',
            insuredPrefer100KOrCarrierLimit:
                this.policyData.Insured_prefer_100K_or_carrier_limit__c?.value || '',
            moreDetail: this.policyData.Please_provide_more_detail__c?.value || '',
            detailedOperationsDescription:
                this.policyData.Detailed_Operation_Descriptions__c?.value || '',
            offeredAutoPayDeclinedByInsured:
                this.policyData.Offered_Auto_Pay_Declined_by_insured__c?.value || '',
        };
    }

    // Method to initialize compliance data from policy data
    initializeComplianceDataFromPolicy() {
        const fieldMapping = {
            signedApplication: this.policyData.Signed_Application_provided__c?.value,
            proofOfPrior: this.policyData.Proof_of_Prior__c?.value,
            excludedDrivers: this.policyData.Any_excluded_drivers__c?.value,
            umUimRejection: this.policyData.UM_UIM_is_rejected_lower_limit_than_BI__c?.value,
            defensiveDriving: this.policyData.Defensive_Driving_Discount_applied__c?.value,
            goodStudent: this.policyData.Good_Student_Discount_applied__c?.value,
            homeownershipProof: this.policyData.Proof_of_Homeownership_Discount_applied__c?.value,
            pipRejection: this.policyData.PIP_rejected__c?.value,
            addressDiscrepancy: this.policyData.Address_discrepancies__c?.value,
            centralAlarm: this.policyData.Central_Alarm_discount_applied__c?.value,
            windMitigation: this.policyData.Wind_Mitigation_discount__c?.value,
            fourPointInspection: this.policyData.Have_4_point_inspections_done__c?.value,
            floodWaiverForm: this.policyData.Flood_policy_rejection_acceptance_form__c?.value,
            proofOfPriorOrPurchase: this.policyData.Proof_of_Prior_New_Purchase_provided__c?.value,
            nfipPolicy: this.policyData.NFIP_policy_submitted__c?.value,
            carrierPhotos: this.policyData.Carrier_requested_photos__c?.value,
            differentCarriers: this.policyData.Different_carriers_for_base_policies__c?.value,
            beneficiaryForms: this.policyData.Beneficiary_forms_submitted__c?.value,
            beneficiaryAndTaxForms: this.policyData.Beneficiary_and_tax_forms_submitted__c?.value,
            lossRuns: this.policyData.Loss_Runs_provided_with_the_quote__c?.value,
            terrorismForm: this.policyData.Terrorism_Form_signed_if_rejected__c?.value,
            quoteProposal: this.policyData.Quote_Proposal_signed__c?.value,
            supplementalApplications: this.policyData.Supplemental_Applications_submitted__c?.value,
            diligentEffortForms: this.policyData.Diligent_effort_forms_submitted__c?.value,
            umUimRejected: this.policyData.UM_UIM_is_rejected__c?.value,
            terrorismFormSubmitted: this.policyData.Terrorism_Form_submitted__c?.value,
            policyBinder: this.policyData.Policy_Binder_submitted__c?.value,
            mvrs: this.policyData.MVRs_provided_with_Quote_if_applicable__c?.value,
            iftaReports: this.policyData.IFTA_reports_provided_with_the_quote__c?.value,
            identificationNumbers: this.policyData.FEIN_MC_DOT_numbers_provided__c?.value,
            quoteProposalSubmitted: this.policyData.Quote_Proposal_submitted__c?.value,
        };

        // Initialize all compliance fields with values from policy data or null
        this.formData.complianceInformation = {};
        Object.keys(fieldMapping).forEach((fieldName) => {
            this.formData.complianceInformation[fieldName] = fieldMapping[fieldName] || null;
        });
    }

    // Method to get required billing fields based on conditional logic
    getRequiredBillingFields(formData) {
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

        // Add conditional required fields based on department and policy type
        if (this.department === 'Commercial' || this.department === 'Trucking') {
            requiredBillingFields.push('policyTerm', 'detailedOperationsDescription');
        }

        // Add Post-Bind Inspection Required for certain carriers
        const excludedCarriers = ['Orion180 Insurance Co', 'Orion180 Select Ins Co'];
        if (!excludedCarriers.includes(this.issuingCarrierName)) {
            requiredBillingFields.push('postBindInspectionRequired');
        }

        // Add conditional fields for Personal policies
        const eligiblePolicyTypes = [
            'Condominium',
            'Dwelling Fire',
            'Homeowners',
            'Mobile Homeowners',
            'Personal Liability',
            'Renters',
        ];
        if (eligiblePolicyTypes.includes(this.policyType)) {
            requiredBillingFields.push('offered300KPersonalLiabilityLimit');
        }

        // Add conditional fields based on other field values
        if (formData.offered300KPersonalLiabilityLimit === 'No') {
            requiredBillingFields.push('insuredPrefer100KOrCarrierLimit');
        }

        if (formData.insuredPrefer100KOrCarrierLimit === 'Insured Request') {
            requiredBillingFields.push('moreDetail');
        }

        // Add conditional field for Personal department with specific payment conditions
        if (this.department === 'Personal' && 
            formData.payMode === 'Manual' && 
            formData.billingType === 'Direct') {
            requiredBillingFields.push('offeredAutoPayDeclinedByInsured');
        }

        return requiredBillingFields;
    }

    // Submit policy method - same functionality as parent component
    async handleSubmitPolicy() {
        try {
            this.isSubmitting = true;
            
            // Set policy state based on billing information
            this.setPolicyState();
            
            await updateRecord({
                fields: {
                    [STATUS_FIELD.fieldApiName]: this.policyState,
                    Id: this.recordId,
                },
            });
            
            // Check if this is Platform branch
            if (this.actionRow?.VRNA__Branch__c === 'Platform') {
                // For Platform branch, dispatch a different event to show thank you page
                this.dispatchEvent(new CustomEvent('platformsubmissioncompleted'));
            } else {
                // For other branches, dispatch the regular submission completed event
                this.dispatchEvent(new CustomEvent('submissioncompleted'));
            }
            
        } catch (error) {
            console.error('Error updating policy status:', JSON.stringify(error));
            
            // Try to handle specific field errors first
            const hasFieldErrors = this.handleFieldErrors(error);
            
            // If no field errors were found, show generic error
            if (!hasFieldErrors) {
                this.showToast(
                    'Error',
                    error.body?.message || 'Failed to update policy status',
                    'error'
                );
            }
        } finally {
            this.isSubmitting = false;
        }
    }

    // Method to set policy state based on billing information
    setPolicyState() {
        const billingInformation = this.formData.billingInformation;
        if (billingInformation) {
            const { billingType, billingFrequency } = billingInformation;
            if (billingType === 'Agency' && billingFrequency === 'Annual') {
                this.policyState = PENDING;
            } else {
                this.policyState = WRITTEN_SOLD;
            }
        } else {
            this.policyState = WRITTEN_SOLD;
        }
    }

    // Method to handle field errors
    handleFieldErrors(error) {
        const fieldErrors = error?.body?.output?.fieldErrors || {};
        let hasFieldErrors = false;
        
        // Process each field error and show toast messages
        Object.keys(fieldErrors).forEach(fieldApiName => {
            const errors = fieldErrors[fieldApiName];
            if (errors && errors.length > 0) {
                hasFieldErrors = true;
                const errorMessage = errors[0].message || 'Invalid value';
                const fieldLabel = errors[0].fieldLabel || fieldApiName;
                
                // Show toast for the specific field error
                this.showToast(
                    'Validation Error', 
                    `${fieldLabel}: ${errorMessage}`, 
                    'error'
                );
            }
        });
        
        return hasFieldErrors;
    }

    // Method to show toast messages
    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(evt);
    }
}
