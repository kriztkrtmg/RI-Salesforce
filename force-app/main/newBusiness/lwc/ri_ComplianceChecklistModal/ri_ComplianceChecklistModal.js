import { LightningElement, api, track, wire } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import BILLING_FREQUENCY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Frequency__c';
import POST_BIND_INSPECTION_REQUIRED_FIELD from '@salesforce/schema/VRNA__Policy__c.Post_Bind_Inspection_Required__c';
import PAY_MODE_FIELD from '@salesforce/schema/VRNA__Policy__c.Pay_Mode__c';
import POLICY_TERM_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Term__c';
import PAYMENT_METHOD_FIELD from '@salesforce/schema/VRNA__Policy__c.Payment_Type__c';
import prepareUploadRequest from '@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest';
import getSynergyToken from '@salesforce/apex/RI_DocumentUploadController.getSynergyToken';
import getUploadUrl from '@salesforce/apex/RI_DocumentUploadController.getUploadUrl';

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
    @track fileData;
    @track fileName = '';
    @track fileExtension;
    @track isFileUploadedDisabled = true;
    @track hasUploadedDocuments = false;
    @track showUploadSection = false;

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
            showUpload: this.showUploadSection[q] || false,
            fileName: this.fileName[q] || ''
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

        //Validate Billing Type
        if (!this.billingType) {
            this.showErrorMessage('billingType', 'Billing Type is required');
            isValid = false;
        }

        //Validate Billing Frequency
        if (!this.billingFrequency) {
            this.showErrorMessage('billingFrequency', 'Billing Frequency is required');
            isValid = false;
        }

        //Validate Billing Company
        if (!this.billingCompany) {
            this.showErrorMessage('billingCompany', 'Billing Company is required');
            isValid = false;
        }
        
        //Validate Issuing Carrier
        if (!this.issuingCarrier) {
            this.showErrorMessage('issuingCarrier', 'Issuing Carrier is required');
            isValid = false;
        }
        
        //Validate Post Bind Inspection Required
        if (!this.postBindInspectionRequired) {
            this.showErrorMessage('postBindInspectionRequired', 'Post Bind Inspection Required is required');
            isValid = false;
        }
        
        //Validate Payment Method
        if (!this.paymentMethod) {
            this.showErrorMessage('paymentMethod', 'Payment Method is required');
            isValid = false;
        }
        
        //Validate Pay Mode
        if (!this.payMode) {
            this.showErrorMessage('payMode', 'Pay Mode is required');
            isValid = false;
        }
        
        //Validate Policy Term
        if (!this.policyTerm) {
            this.showErrorMessage('policyTerm', 'Policy Term is required');
            isValid = false;
        }
        
        //Validate Initial Premium Amount
        if (!this.initialPremiumAmount) {
            this.showErrorMessage('initialPremiumAmount', 'Initial Premium Amount is required');
            isValid = false;
        }
        
        //Validate Agency Code
        if (!this.agencyCode) {
            this.showErrorMessage('agencyCode', 'Agency Code is required');
            isValid = false;
        }

        //Validate Initial Amount Collected
        if (!this.initialAmountCollected) {
            this.showErrorMessage('initialAmountCollected', 'Initial Amount Collected is required');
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
        }
    }

    resetFieldErrors() {
        // Reset lightning-input fields
        const fields = this.template.querySelectorAll('lightning-input');
        fields.forEach((field) => {
            field.setCustomValidity('');
            field.reportValidity();
        });

        // Reset lightning-combobox fields
        const comboboxes = this.template.querySelectorAll('lightning-combobox');
        comboboxes.forEach((combobox) => {
            combobox.setCustomValidity('');
            combobox.reportValidity();
        });

        // Reset lightning-record-picker fields
        const recordPickers = this.template.querySelectorAll('lightning-record-picker');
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
            this.showUploadSection = { ...this.showUploadSection, [name]: true };
        } else {
            this.showUploadSection = { ...this.showUploadSection, [name]: false };
        }
    }

    handleFileChange(event) {
        const file = event.target.files[0];
        if (file) {
            this.fileName = file.name;
            this.fileData = file;
            this.fileExtension = file.name.split('.').pop();
            this.hasUploadedDocuments = true;
            this.isFileUploadedDisabled = !this.fileData;
        }
    }

    async handleFileUpload(questionName, id, documentType) {
        if (this.fileData[questionName]) {
            const file = this.fileData[questionName];
            this.isLoading = true;
            try {
                const uploadFileRequestMeta = await prepareUploadRequest({
                    fileName: this.fileName[questionName],
                    fileExtension: this.fileExtension[questionName],
                    recordId: id,
                    documentType: documentType,
                    comments: `Compliance document for: ${questionName}`,
                    customDocumentTypeName: 'Custom'
                });

                await this.fileUpload(file, uploadFileRequestMeta);
            } catch (error) {
                console.error('Error uploading file:', error);
                this.showToast('Error', error.body.message, 'error');
            } finally {
                this.isLoading = false;
            }
        }
    }

    async fileUpload(file, uploadFileRequestMeta) {
        if (!file || !uploadFileRequestMeta) {
            console.error('File or meta data is missing');
            this.showToast('Error', 'File or meta data is missing', 'error');
            return;
        }

        try {
            const [token, url] = await Promise.all([
                getSynergyToken(),
                getUploadUrl()
            ]);

            const myHeaders = new Headers();
            myHeaders.append('Authorization', 'Bearer ' + token);
            const formData = new FormData();
            formData.append('file', file);
            formData.append('uploadFileRequestMeta', uploadFileRequestMeta);

            const response = await fetch(url, {
                method: 'POST',
                headers: myHeaders,
                body: formData,
                redirect: 'follow'
            });

            if (!response.ok) {
                throw new Error(`Upload Failed HTTP status: ${response.status}`);
            }

            const result = await response.json();
            if (result && !Object.values(result).includes('Successfully linked file')) {
                throw new Error(`Upload Failed due to error result: ${result}`);
            }
        } catch (error) {
            console.error('Error during file upload:', error);
            this.showToast('Error', 'File upload failed: ' + error.message, 'error');
            throw error;
        }
    }

    validateAnswers() {
        let isValid = true;

        // Check each answer
        for (const [question, answer] of Object.entries(this.questionAnswers)) {
            if (answer === 'No') {
                // If answer is No, check if document is uploaded
                if (!this.hasUploadedDocuments[question]) {
                    this.showToast('Error', `Please upload the required document for: ${question}`, 'error');
                    isValid = false;
                    break;
                }
            }
        }

        return { isValid };
    }

    handleSave() {
        const { isValid, status } = this.validateAnswers();
        
        if (!isValid) {
            return;
        }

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
                status: status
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
}