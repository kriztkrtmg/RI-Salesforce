import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Ri_ComplainceInformation extends LightningElement {
    @api recordId;
    @api questions = [];
    @api questionAnswers = {};
    @api questionSets = [];
    
    @track showUploadSection = {};
    @track fileName = {};
    @track showComplianceQuestions = false;
    @track isUploadRequired = false;
    @track showUploadButton = true;
    @track showDocumentType = false;
    @track isMultiple = false;
    @track comments = '';
    @track documentType = '';
    @track hasUploadedDocuments = {};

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
        }));
    }

    connectedCallback() {
        this.showComplianceQuestions = this.questions && this.questions.length > 0;
    }

    handleAnswerChange(event) {
        try {
            const { name, value } = event.target;
            this.questionAnswers = { ...this.questionAnswers, [name]: value };
            
            // Show upload section if answer is "No"
            if (value === 'No') {
                this.showUploadSection = {
                    ...this.showUploadSection,
                    [name]: true,
                };
                this.isUploadRequired = true;
                // Set document type from questionSets
                const questionSet = this.questionSets.find(qs => qs.question === name);
                this.documentType = questionSet ? questionSet.documentType : 'OTH';
            } else {
                this.showUploadSection = {
                    ...this.showUploadSection,
                    [name]: false,
                };
                this.isUploadRequired = false;
            }
        } catch (error) {
            console.error('Error in handleAnswerChange:', error);
        }
    }

    handleUploadSuccess(event) {
        const { documentType, fileName } = event.detail;
        
        // Find the question that matches this document type from questionSets
        const questionSet = this.questionSets.find(qs => qs.documentType === documentType);
        const question = questionSet ? questionSet.question : null;
        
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

            // Mark as uploaded
            this.hasUploadedDocuments = {
                ...this.hasUploadedDocuments,
                [question]: true
            };
            
            this.showToast('Success', `${fileName} uploaded successfully`, 'success');
        }
    }

    validateCompliance() {
        // Validate that all questions are answered
        const unansweredQuestions = this.questions.filter(q => !this.questionAnswers[q]);
        
        if (unansweredQuestions.length > 0) {
            this.showToast('Error', 'Please answer all compliance questions', 'error');
            return false;
        }

        // Validate that documents are uploaded for "No" answers
        const noAnswers = Object.entries(this.questionAnswers).filter(([question, answer]) => answer === 'No');
        const missingDocuments = noAnswers.filter(([question]) => !this.hasUploadedDocuments[question]);
        
        if (missingDocuments.length > 0) {
            this.showToast('Error', 'Please upload required documents for questions answered with "No"', 'error');
            return false;
        }

        return true;
    }

    handleSaveAndContinue() {
        try {
            if (!this.validateCompliance()) {
                return;
            }

            // Dispatch success event with complete flag
            this.dispatchEvent(new CustomEvent('compliancecomplete', { 
                detail: { complete: true }
            }));
        } catch (error) {
            console.error('Error in handleSaveAndContinue:', error);
            this.showToast('Error', 'An error occurred while saving', 'error');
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
} 