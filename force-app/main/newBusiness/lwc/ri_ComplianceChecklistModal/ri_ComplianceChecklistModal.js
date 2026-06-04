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
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getRecord } from 'lightning/uiRecordApi';
import NAME_FIELD from '@salesforce/schema/Account.Name';
//TODO add documet type from VDocs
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


export default class Ri_ComplianceChecklistModal extends LightningElement {
    @api effectiveDate;
    @api expirationDate;
    @api dateBound;
    @api policyNumber;
    @api proposedDate;
    @api policyId;
    @api policyType;
    @api department;
    @api policyRecordTypeId;
    @api recordId;
    @api questions = [];
    @api quotePremiumAmount;
    @api selectedCarrierAccountId;
    @api riskState;

    @track questionAnswers = {};
    @track isLoading = false;
    @track fileName = {};
    @track hasUploadedDocuments = {};
    @track showUploadSection = {};
    @track isUploadRequired = false;
    @track showUploadButton = true;
    @track showDocumentType = false;
    @track isMultiple = false;
    @track comments = '';

    // Billing fields
    @track billingType = '';
    @track initialPremiumAmount = '';
    @track billingFrequency = '';
    @track billedViaBroker = false;
    @track billingCompanyId = '';
    @track agentFee = '';
    @track issuingCarrierId = '';
    @track agencyCode = '';
    @track subProducerId = '';
    @track postBindInspectionRequired = '';
    @track paymentMethod = '';
    @track payMode = '';
    @track policyTerm = '';
    @track initialAmountCollected = '';
    @track billingTypeOptions = [];
    @track billingFrequencyOptions = [];
    @track postBindInspectionRequiredOptions = [];
    @track paymentMethodOptions = [];
    @track payModeOptions = [];
    @track policyTermOptions = [];
    @track offered300KPersonalLiabilityLimitOptions = [];
    @track insuredPrefer100KOrCarrierLimitOptions = [];
    @track moreDetail = '';
    @track detailedOperationsDescription = '';
    @track recordTypeId;
    @track offeredAutoPayDeclinedByInsuredOptions = [];
    @track offeredAutoPayDeclinedByInsured = '';
    @track compliance = {};
    @track showComplianceQuestions = false;
    @track insertBillings = false;
    @track issuingCarrierName = '';
    @track offered300KPersonalLiabilityLimit = '';
    @track insuredPrefer100KOrCarrierLimit = '';
    
    @api
    stopLoading() {
        this.isLoading = false;
    }

    @api
    closeModal() {
        this.handleCancel();
    }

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

    subProducerFilterCriteria = {
        criteria: [
            {
                fieldPath: "RecordType.DeveloperName",
                operator: "eq",
                value: "Employee"
            },
            {
                fieldPath: "VRNA__Vendor_Type__c",
                operator: "eq",
                value: "Sub-Producer"
            }
        ],
        filterLogic: "1 AND 2"
    };

    // Add new getter methods for conditional visibility
    get showOfferedAutoPay() {
        return this.department === 'Personal' && this.payMode === 'Manual' && this.billingType === 'Direct';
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
            'Manufactured Homes',
            'Renters',
        ];
        return eligiblePolicyTypes.includes(this.policyType);
    }

    get showInsuredPrefer100K() {
        return (
            this.show300KPersonalLiability &&
            this.offered300KPersonalLiabilityLimit === 'No'
        );
    }

    get showMoreDetail() {
        return (
            this.showInsuredPrefer100K &&
            this.insuredPrefer100KOrCarrierLimit === 'Insured Request'
        );
    }

    get filteredPayModeOptions() {
        if (['Cheque', 'Cash', 'Money Order'].includes(this.paymentMethod)) {
            return this.payModeOptions.filter(
                (option) => option.value === 'Manual'
            );
        }
        return this.payModeOptions;
    }

    get isCommercialOrTrucking() {
        return this.department === 'Commercial' || this.department === 'Trucking';
    }

    /**
     * Initializes the component and sets up initial state
     */
    connectedCallback() {
        this.initializeQuestions();
        this.initialPremiumAmount = this.quotePremiumAmount;
        this.issuingCarrierId = this.selectedCarrierAccountId;
    }

    /**
     * Initializes the compliance questions based on policy type and department
     */
    initializeQuestions() {
        if (this.policyType) {
            const setPolicyTypeKey = POLICY_TYPE_TO_QUESTION_SET[this.policyType];
            const setDepartmentKey = DEPARTMENT_TO_QUESTION_SET[this.department];

            if (setPolicyTypeKey && QUESTION_SETS[setPolicyTypeKey]) {
                this.questions = QUESTION_SETS[setPolicyTypeKey].map(item => item.question);
                // Initialize questionAnswers with empty values
                this.questions.forEach((question) => {
                    this.questionAnswers[question] = '';
                });
            } else if (setDepartmentKey && QUESTION_SETS[setDepartmentKey]) {
                this.questions = QUESTION_SETS[setDepartmentKey].map(item => item.question);
                // Initialize questionAnswers with empty values
                this.questions.forEach((question) => {
                    this.questionAnswers[question] = '';
                });
            } else {
                this.questions = [];
            }
            this.showComplianceQuestions = this.questions.length > 0;
        }
    }

    get questionAnswersList() {
        this.showComplianceQuestions = this.questions.length > 0;
        return this.questions.map((q) => ({
            question: q,
            value: this.questionAnswers[q] || '',
            showUpload: this.showUploadSection[q] || false,
            fileName: this.fileName[q] || '',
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

    validateFields() {
        let isValid = true;
        this.resetFieldErrors();
        // Validate required billing fields
        const requiredFields = {
            billingType: 'Billing Type',
            initialPremiumAmount: 'Initial Premium Amount',
            billingFrequency: 'Billing Frequency',
            billingCompanyId: 'Billing Company',
            issuingCarrierId: 'Issuing Carrier',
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
        // if (this.showPostBindInspectionRequired) {
        //     requiredFields.postBindInspectionRequired = 'Post Bind Inspection Required';
        // }

        // Validate each required field
        Object.entries(requiredFields).forEach(([fieldName, label]) => {
            if (!this[fieldName]) {
                this.showErrorMessage(fieldName, `${label} is required`);
                isValid = false;
            }
        });

        // Additional validation for Detailed Operations Description length
        if (this.isCommercialOrTrucking) {
            const inputField = this.template.querySelector('[data-id="detailedOperationsDescription"]');
            if (!this.detailedOperationsDescription || this.detailedOperationsDescription.length < 30) {
                if (inputField) {
                    inputField.setCustomValidity('Description of Operations is required and must be more than 30 characters for Commercial or Trucking Written policies.');
                    inputField.reportValidity();
                }
                isValid = false;
            }
        }

        // Validate insert billings when billing type is Agency and billing frequency is set as Annual
        if (this.billingType === 'Agency' && this.billingFrequency === 'Annual') {
            this.showToast('Warning', 'Insert Billings is required when Billing Type is Agency and Billing Frequency is Annual', 'warning');
            this.insertBillings = true;
        } else {
            this.insertBillings = false;
        }

        // Validate conditional fields
        // if (
        //     this.show300KPersonalLiability &&
        //     !this.offered300KPersonalLiabilityLimit
        // ) {
        //     this.showErrorMessage(
        //         'offered300KPersonalLiabilityLimit',
        //         'Offered $300K Personal Liability limit is required'
        //     );
        //     isValid = false;
        // }

        if (
            this.showInsuredPrefer100K &&
            !this.insuredPrefer100KOrCarrierLimit
        ) {
            this.showErrorMessage(
                'insuredPrefer100KOrCarrierLimit',
                'Insured prefer $100K or carrier limit is required'
            );
            isValid = false;
        }

        if (this.showMoreDetail && !this.moreDetail) {
            this.showErrorMessage(
                'moreDetail',
                'Please provide more detail is required'
            );
            isValid = false;
        }

        if (this.showOfferedAutoPay && !this.offeredAutoPayDeclinedByInsured) {
            this.showErrorMessage(
                'offeredAutoPayDeclinedByInsured',
                'Offered Auto-Pay? Declined by Insured? is required'
            );
            isValid = false;
        }

        // Validate compliance questions
        const complianceValidation = this.validateAnswers();
        if (!complianceValidation.isValid) {
            isValid = false;
        }
        return isValid;
    }

    showErrorMessage(fieldName, message) {
        const inputField = this.template.querySelector(
            `[data-id="${fieldName}"]`
        );
        if (inputField) {
            inputField.setCustomValidity(message);
            inputField.reportValidity();
        } else {
            this.showToast('Error', message, 'error');
        }
    }

    get isTexasRiskState() {
        return this.riskState === 'TX';
    }

    resetFieldErrors() {
        const fields = this.template.querySelectorAll('lightning-input');
        fields.forEach((field) => {
            field.setCustomValidity('');
            field.reportValidity();
        });
        const comboboxes = this.template.querySelectorAll('lightning-combobox');
        comboboxes.forEach((combobox) => {
            combobox.setCustomValidity('');
            combobox.reportValidity();
        });
        const recordPickers = this.template.querySelectorAll(
            'lightning-record-picker'
        );
        recordPickers.forEach((recordPicker) => {
            recordPicker.setCustomValidity('');
            recordPicker.reportValidity();
        });
    }

    handleAnswerChange(event) {
        const { name, value } = event.target;
        this.questionAnswers = { ...this.questionAnswers, [name]: value };

        // Show upload section if answer is "No"
        if (value === 'No') {
            this.showUploadSection = {
                ...this.showUploadSection,
                [name]: true,
            };
            // Set document type based on the question
            const setPolicyTypeKey = POLICY_TYPE_TO_QUESTION_SET[this.policyType];
            const setDepartmentKey = DEPARTMENT_TO_QUESTION_SET[this.department];


            const policySet = QUESTION_SETS[setPolicyTypeKey] || [];
            const departmentSet = QUESTION_SETS[setDepartmentKey] || [];

            const documentType = policySet.find(item => item.question === name)?.documentType
                || departmentSet.find(item => item.question === name)?.documentType
                || 'OTH';

            this.documentType = documentType;
            this.isUploadRequired = true;
        } else {
            this.showUploadSection = {
                ...this.showUploadSection,
                [name]: false,
            };
            this.isUploadRequired = false;
        }
    }

    /**
     * Handles changes to billing company selection
     * @param {Event} event - The change event from the record picker
     */
    handleBillingCompanyChange(event) {
        this.billingCompanyId = event.detail.recordId;
        const inputField = this.template.querySelector('[data-id="billingCompanyId"]');
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
    }

    /**
     * Handles changes to issuing carrier selection
     * @param {Event} event - The change event from the record picker
     */
    handleIssuingCarrierChange(event) {
        this.issuingCarrierId = event.detail.recordId;
    }

    /**
     * Handles changes to sub-producer selection
     * @param {Event} event - The change event from the record picker
     */
    handleSubProducerChange(event) {
        this.subProducerId = event.detail.recordId;
    }

    /**
     * Handles changes to 300K personal liability limit selection
     * @param {Event} event - The change event from the combobox
     */
    handleOffered300KPersonalLiabilityLimitChange(event) {
        // Clear error for this field
        const inputField = this.template.querySelector('[data-id="offered300KPersonalLiabilityLimit"]');
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
        this.offered300KPersonalLiabilityLimit = event.detail.value;
        this.clearErrorsForHiddenFields();
    }

    /**
     * Handles changes to insured preference for 100K or carrier limit
     * @param {Event} event - The change event from the combobox
     */
    handleInsuredPrefer100KOrCarrierLimitChange(event) {
        const inputField = this.template.querySelector('[data-id="insuredPrefer100KOrCarrierLimit"]');
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
        this.insuredPrefer100KOrCarrierLimit = event.detail.value;
        this.clearErrorsForHiddenFields();
    }

    /**
     * Handles changes to more detail text area
     * @param {Event} event - The change event from the textarea
     */
    handleMoreDetailChange(event) {
        const inputField = this.template.querySelector('[data-id="moreDetail"]');
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
        this.moreDetail = event.detail.value;
        this.clearErrorsForHiddenFields();
    }

    /**
     * Handles changes to description of operations text area
     * @param {Event} event - The change event from the textarea
     */
    handleDetailedOperationsDescriptionChange(event) {
        this.detailedOperationsDescription = event.detail.value;
        // Clear error for this field, or set error if not long enough for Commercial/Trucking
        const inputField = this.template.querySelector('[data-id="detailedOperationsDescription"]');
        if (inputField) {
            if (this.isCommercialOrTrucking && (!this.detailedOperationsDescription || this.detailedOperationsDescription.length < 30)) {
                inputField.setCustomValidity('Description of Operations is required and must be more than 30 characters for Commercial or Trucking Written policies.');
            } else {
                inputField.setCustomValidity('');
            }
            inputField.reportValidity();
        }
    }

    /**
     * Handles changes to auto-pay declined status
     * @param {Event} event - The change event from the combobox
     */
    handleOfferedAutoPayDeclinedByInsuredChange(event) {
        const inputField = this.template.querySelector('[data-id="offeredAutoPayDeclinedByInsured"]');
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
        this.offeredAutoPayDeclinedByInsured = event.detail.value;
        this.clearErrorsForHiddenFields();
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
        } else if (error) {
            console.error(
                'Error loading offered 300K personal liability limit picklist:',
                error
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
        } else if (error) {
            console.error(
                'Error loading insured prefer 100K or carrier limit picklist:',
                error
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
        } else if (error) {
            console.error(
                'Error loading offered auto pay declined by insured picklist:',
                error
            );
        }
    }

    handleBillingFieldChange(event) {
        const { name, value, type, checked } = event.target;
        if (type === 'checkbox') {
            this[name] = checked;
        } else {
            this[name] = value;
        }

        // Clear error for this field
        const inputField = this.template.querySelector(`[data-id="${name}"]`);
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }

        // If Billing Frequency is changed to 'Full Payment', clear both errors
        if (name === 'billingFrequency' && value === 'Full Payment') {
            const premiumField = this.template.querySelector('[data-id="initialPremiumAmount"]');
            const collectedField = this.template.querySelector('[data-id="initialAmountCollected"]');
            if (premiumField) {
                premiumField.setCustomValidity('');
                premiumField.reportValidity();
            }
            if (collectedField) {
                collectedField.setCustomValidity('');
                collectedField.reportValidity();
            }
        }

        // Add validation for initial premium amount and initial amount collected
        if (
            name === 'initialPremiumAmount' ||
            name === 'initialAmountCollected' ||
            name === 'billingFrequency'
        ) {
            this.validatePremiumAmounts();
        }
    }

    validatePremiumAmounts() {
        const initialPremium = parseFloat(this.initialPremiumAmount) || 0;
        const initialCollected = parseFloat(this.initialAmountCollected) || 0;
        const billingFreq = this.billingFrequency;

        // Reset any existing error
        const premiumField = this.template.querySelector(
            '[data-id="initialPremiumAmount"]'
        );
        const collectedField = this.template.querySelector(
            '[data-id="initialAmountCollected"]'
        );
        if (premiumField) premiumField.setCustomValidity('');
        if (collectedField) collectedField.setCustomValidity('');

        // Check if billing frequency is not Full Payment
        if (billingFreq && billingFreq !== 'Full Payment') {
            // If amounts are equal, show error
            if (initialPremium === initialCollected && initialPremium !== 0) {
                const errorMessage =
                    'When the Initial Amount Collected equals the Initial Premium Amount, the Billing Frequency should be set to Full Payment.';
                if (premiumField) premiumField.setCustomValidity(errorMessage);
                if (collectedField)
                    collectedField.setCustomValidity(errorMessage);
                premiumField.reportValidity();
                collectedField.reportValidity();
            }
        }
    }

    /**
     * Handles changes to post-bind inspection required field
     * @param {Event} event - The change event from the combobox
     */
    handlePostBindInspectionRequiredChange(event) {
        this.postBindInspectionRequired = event.detail.value;
        const inputField = this.template.querySelector('[data-id="postBindInspectionRequired"]');
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
    }

    /**
     * Handles changes to payment method selection
     * @param {Event} event - The change event from the combobox
     */
    handlePaymentMethodChange(event) {
        this.paymentMethod = event.detail.value;
        const inputField = this.template.querySelector('[data-id="paymentMethod"]');
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
        // Reset pay mode if payment method changes to one that only allows Manual
        if (['Cheque', 'Cash', 'Money Order'].includes(this.paymentMethod)) {
            this.payMode = 'Manual';
        }
    }

    /**
     * Handles changes to pay mode selection
     * @param {Event} event - The change event from the combobox
     */
    handlePayModeChange(event) {
        this.payMode = event.detail.value;
        const inputField = this.template.querySelector('[data-id="payMode"]');
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
    }

    /**
     * Handles changes to policy term selection
     * @param {Event} event - The change event from the combobox
     */
    handlePolicyTermChange(event) {
        this.policyTerm = event.detail.value;
        // Clear error for this field
        const inputField = this.template.querySelector('[data-id="policyTerm"]');
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
    }

    /**
     * Validates all compliance question answers
     * @returns {Object} Object containing validation results
     */
    validateAnswers() {
        let isValid = true;
        let hasESignRequired = false;
        let allQuestionsAnswered = true;
        for (const [question, answer] of Object.entries(this.questionAnswers)) {
            if (!answer) {
                continue;
                // allQuestionsAnswered = false;
                // isValid = false;
                // this.showToast(
                //     'Error',
                //     `Please answer all compliance questions`,
                //     'error'
                // );
                // break;
            }
            if (answer === 'Need to Send for eSign') {
                hasESignRequired = true;
            }
            if (answer === 'No') {
                if (!this.hasUploadedDocuments[question]) {
                    this.showToast(
                        'Error',
                        `Please upload the required document for: ${question}`,
                        'error'
                    );
                    isValid = false;
                    break;
                }
            }
        }
        return { isValid, hasESignRequired, allQuestionsAnswered };
    }

    /**
     * Determines the policy status based on validation results
     * @param {Object} validationResult - The result of validateAnswers()
     * @returns {string|null} The determined policy status
     */
    determinePolicyStatus(validationResult) {
        const { hasESignRequired, allQuestionsAnswered } = validationResult;
        // Check for 'Upload Later' in compliance answers
        const hasUploadLater = Object.values(this.questionAnswers).includes(
            'Upload Later'
        );
        if (hasESignRequired || hasUploadLater || this.insertBillings) {
            return 'Pending';
        }
        if (allQuestionsAnswered) {
            return 'Written (Sold)';
        }
        return null;
    }

    /**
     * Handles the save operation for the compliance form
     * Validates fields and dispatches save event
     */
    handleSave() {
        if (!this.validateFields()) {
            this.showToast('Error', 'Please fill in all required fields', 'error');
            return;
        }
        const validationResult = this.validateAnswers();

        const newStatus = this.determinePolicyStatus(validationResult);

        const compliance = {};
        const policyTypeKey = POLICY_TYPE_TO_QUESTION_SET[this.policyType];
        const departmentKey = DEPARTMENT_TO_QUESTION_SET[this.department];
        
        let policyQuestionSet = [];
        
        if (policyTypeKey && QUESTION_SETS[policyTypeKey]) {
            policyQuestionSet = QUESTION_SETS[policyTypeKey];
        } else if (departmentKey && QUESTION_SETS[departmentKey]) {
            policyQuestionSet = QUESTION_SETS[departmentKey];
        }
        
        policyQuestionSet.forEach(({ question, field }) => {
        const answer = this.questionAnswers[question];
            if (answer !== undefined) {
            compliance[field] = answer;
        }
        });
        // Combine all data from both modals
        const allData = {
            effectiveDate: this.effectiveDate,
            expirationDate: this.expirationDate,
            dateBound: this.dateBound,
            policyNumber: this.policyNumber,
            proposedDate: this.proposedDate,
            policyId: this.policyId,
            policyType: this.policyType,
            policyRecordTypeId: this.policyRecordTypeId,
            billingType: this.billingType,
            initialPremiumAmount: this.initialPremiumAmount,
            billingFrequency: this.billingFrequency,
            billedViaBroker: this.billedViaBroker,
            billingCompanyId: this.billingCompanyId,
            agentFee: this.agentFee,
            issuingCarrierId: this.issuingCarrierId,
            agencyCode: this.agencyCode,
            subProducerId: this.subProducerId,
            postBindInspectionRequired: this.postBindInspectionRequired,
            paymentMethod: this.paymentMethod,
            payMode: this.payMode,
            policyTerm: this.policyTerm,
            initialAmountCollected: this.initialAmountCollected,
            offered300KPersonalLiabilityLimit:
                this.offered300KPersonalLiabilityLimit,
            insuredPrefer100KOrCarrierLimit:
                this.insuredPrefer100KOrCarrierLimit,
            moreDetail: this.moreDetail,
            insertBillings: this.insertBillings,
            detailedOperationsDescription: this.detailedOperationsDescription,
            offeredAutoPayDeclinedByInsured:
                this.offeredAutoPayDeclinedByInsured,
            compliance: compliance,
            status: newStatus
        };
        this.isLoading = true;
        this.dispatchEvent(new CustomEvent('save', { detail: allData }));
    }

    /**
     * Returns all current values from the component
     * @returns {Object} Object containing all current field values
     */
    @api
    getCurrentValues() {
        return {
            billingType: this.billingType,
            billingFrequency: this.billingFrequency,
            billingCompanyId: this.billingCompanyId,
            agentFee: this.agentFee,
            initialAmountCollected: this.initialAmountCollected,
            detailedOperationsDescription: this.detailedOperationsDescription,
            moreDetail: this.moreDetail,
            billedViaBroker: this.billedViaBroker,
            offered300KPersonalLiabilityLimit: this.offered300KPersonalLiabilityLimit,
            insuredPrefer100KOrCarrierLimit: this.insuredPrefer100KOrCarrierLimit,
            offeredAutoPayDeclinedByInsured: this.offeredAutoPayDeclinedByInsured,
            issuingCarrierId: this.issuingCarrierId,
            agencyCode: this.agencyCode,
            subProducerId: this.subProducerId,
            postBindInspectionRequired: this.postBindInspectionRequired,
            paymentMethod: this.paymentMethod,
            payMode: this.payMode,
            policyTerm: this.policyTerm,
            initialPremiumAmount: this.initialPremiumAmount,
            compliance: this.compliance
        };
    }

    /**
     * Handles the "Do It Later" action
     * Passes current values to parent component
     */
    handleDoItLater() {
        this.isLoading = true;
        this.dispatchEvent(new CustomEvent('doitlater', { 
            detail: this.getCurrentValues()
        }));
    }

    /**
     * Handles the cancel action
     * Dispatches cancel event
     */
    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    /**
     * Shows a toast notification
     * @param {string} title - The title of the toast
     * @param {string} message - The message to display
     * @param {string} variant - The variant of the toast
     */
    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
        });
        this.dispatchEvent(evt);
    }

    /**
     * Handles successful file upload
     * Updates question answers and UI state
     * @param {Event} event - The event containing upload details
     */
    handleUploadSuccess(event) {
        const { documentType, fileName } = event.detail;
        // Find the question that matches this document type
        const setPolicyTypeKey = POLICY_TYPE_TO_QUESTION_SET[this.policyType];
        const setDepartmentKey = DEPARTMENT_TO_QUESTION_SET[this.department];
        

        const policySet = QUESTION_SETS[setPolicyTypeKey] || [];
        const departmentSet = QUESTION_SETS[setDepartmentKey] || [];

        const question = policySet.find(item => item.documentType === documentType)?.question
            || departmentSet.find(item => item.documentType === documentType)?.question;
        if (question) {
            // Update the answer to Yes
            this.questionAnswers = {
                ...this.questionAnswers,
                [question]: 'Yes'
            };
            // Hide the upload section
            this.showUploadSection = {
                ...this.showUploadSection,
                [question]: false
            };
            // Show success message
            this.showToast('Success', `${fileName} uploaded successfully`, 'success');
        }
    }

    @wire(getRecord, { recordId: '$issuingCarrierId', fields: [NAME_FIELD] })
    wiredCarrierRecord({ error, data }) {
        if (data) {
            this.issuingCarrierName = data.fields.Name.value;
            // Optionally, clear the field if needed
            const excludedCarriers = ['Orion180 Insurance Co', 'Orion180 Select Ins Co'];
            if (excludedCarriers.includes(this.issuingCarrierName)) {
                this.postBindInspectionRequired = '';
            }
        } else if (error) {
            this.issuingCarrierName = '';
        }
    }

    clearErrorsForHiddenFields() {
        // Offered $300K Personal Liability limit?
        if (!this.show300KPersonalLiability) {
            const inputField = this.template.querySelector('[data-id="offered300KPersonalLiabilityLimit"]');
            if (inputField) {
                inputField.setCustomValidity('');
                inputField.reportValidity();
            }
        }
        // Insured prefer $100K or carrier limit?
        if (!this.showInsuredPrefer100K) {
            const inputField = this.template.querySelector('[data-id="insuredPrefer100KOrCarrierLimit"]');
            if (inputField) {
                inputField.setCustomValidity('');
                inputField.reportValidity();
            }
        }
        // Please provide more detail
        if (!this.showMoreDetail) {
            const inputField = this.template.querySelector('[data-id="moreDetail"]');
            if (inputField) {
                inputField.setCustomValidity('');
                inputField.reportValidity();
            }
        }
        // Offered Auto-Pay? Declined by Insured?
        if (!this.showOfferedAutoPay) {
            const inputField = this.template.querySelector('[data-id="offeredAutoPayDeclinedByInsured"]');
            if (inputField) {
                inputField.setCustomValidity('');
                inputField.reportValidity();
            }
        }
    }
}
