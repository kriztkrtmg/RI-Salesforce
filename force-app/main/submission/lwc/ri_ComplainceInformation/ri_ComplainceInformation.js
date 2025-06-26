import { LightningElement, api, track } from 'lwc';

export default class Ri_ComplainceInformation extends LightningElement {
    @api recordId;
    _questions = [];
    @api questionAnswers = {};
    
    @track showUploadSection = {};
    @track fileName = {};
    @track showComplianceQuestions = false;
    @track isUploadRequired = false;
    @track showUploadButton = true;
    @track showDocumentType = false;
    @track isMultiple = false;
    @track comments = '';
    @track documentType = '';

    @api
    set questions(value) {
        this._questions = value;
        this.showComplianceQuestions = value && value.length > 0;
    }
    get questions() {
        return this._questions || [];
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

    get questionAnswersList() {
        return this.questions.map((q) => ({
            question: q,
            value: this.questionAnswers[q] || '',
            showUpload: this.showUploadSection[q] || false,
            fileName: this.fileName[q] || '',
            documentType: this.getDocumentTypeForQuestion(q)
        }));
    }

    getDocumentTypeForQuestion(question) {
        // Map questions to document types - this should match the original mapping
        const questionToDocumentType = {
            'Signed Application provided?': 'SIGNAPP',
            'Proof of Prior?': 'AUTOPOP',
            'Any excluded drivers?': 'AUTODREXL',
            'UM limits less than Bodily Injury or UM/UIM is rejected?': 'AUTOUMUIM',
            'Defensive Driving Discount applied?': 'AUTODEFDRV',
            'Good Student Discount applied?': 'AUTOGOODS',
            'Proof of Homeownership Discount applied?': 'PLAUTOPOH',
            'PIP rejected?': 'AUTOPIPREJ',
            'Address discrepancies?': 'OTH',
            'Central Alarm discount applied?': 'HOMECCENTAL',
            'Wind Mitigation discount applied?': 'HOMEWM',
            'Have 4-point inspections done?': 'HOME4POINT',
            'Waiver Form Submitted? Flood policy rejection/acceptance form.': 'WAIVER',
            'Proof of Prior/New Purchase provided?': 'HOMEPONP',
            'NFIP policy submitted?': 'Policy Document',
            'Carrier requested photos?': 'PHOTO',
            'Different carriers for underlying policies?': 'UNDPOLICY',
            'Beneficiary forms submitted?': 'LIFEBENAPP',
            'Beneficiary and tax forms submitted?': 'LIFEBENAPP',
            'Loss Runs provided with the quote?': 'LOSSRUN',
            'Terrorism Form signed if rejected?': 'SIGNTRIA',
            'Quote Proposal signed?': 'CLQPROP',
            'Supplemental Applications submitted?': 'CLSIGNSAPP',
            'Diligent effort forms submitted?': 'SIGNSLDD',
            'Policy Binder submitted?': 'BIND',
            'MVRs provided with Quote if applicable?': 'MVR',
            'IFTA reports provided with the quote?': 'TRUCKIFTA',
            'FEIN/MC/DOT numbers provided?': 'TRUCKMCDOT'
        };
        
        return questionToDocumentType[question] || 'OTH';
    }

    connectedCallback() {
        this.showComplianceQuestions = this.questions.length > 0;
    }

    handleAnswerChange(event) {
        try {
            const { name, value } = event.target;
            
            // Update local state first
            const updatedAnswers = { ...this.questionAnswers, [name]: value };
            
            // Show upload section if answer is "No"
            if (value === 'No') {
                this.showUploadSection = {
                    ...this.showUploadSection,
                    [name]: true,
                };
                this.isUploadRequired = true;
            } else {
                this.showUploadSection = {
                    ...this.showUploadSection,
                    [name]: false,
                };
                this.isUploadRequired = false;
            }
            
            // Dispatch event to parent with updated answers
            this.dispatchEvent(new CustomEvent('formupdate', {
                detail: {
                    modalKey: 'complianceInformation',
                    formData: updatedAnswers
                }
            }));
        } catch (error) {
            console.error('Error in handleAnswerChange:', error);
        }
    }

    handleUploadSuccess(event) {
        const { documentType, fileName } = event.detail;
        
        // Find the question that matches this document type
        const question = this.questions.find(q => this.getDocumentTypeForQuestion(q) === documentType);
        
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
            
            // Update fileName for display
            this.fileName = {
                ...this.fileName,
                [question]: fileName
            };
            
            // Dispatch event to parent with updated answers
            this.dispatchEvent(new CustomEvent('formupdate', {
                detail: {
                    modalKey: 'complianceInformation',
                    formData: this.questionAnswers
                }
            }));
        }
    }

    handleSaveAndContinue() {
        try {
            this.dispatchEvent(new CustomEvent('formupdate', { 
                detail: {
                    modalKey: 'complianceInformation',
                    formData: this.questionAnswers
                }
            }));
        } catch (error) {
            console.error('Error in handleSaveAndContinue:', error);
        }
    }
} 