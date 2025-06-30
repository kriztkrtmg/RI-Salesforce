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
    @track localQuestionAnswers = {};
    @track isLoading = false;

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
            value: this.localQuestionAnswers[q] || '',
            showUpload: this.showUploadSection[q] || false,
            fileName: this.fileName[q] || '',
        }));
    }

    connectedCallback() {
        this.showComplianceQuestions = this.questions && this.questions.length > 0;
        // Initialize local question answers from the api property
        this.localQuestionAnswers = { ...this.questionAnswers };
    }

    handleAnswerChange(event) {
        try {
            const { name, value } = event.target;
            this.localQuestionAnswers = { ...this.localQuestionAnswers, [name]: value };
            
            // Clear validation error when user selects an answer
            this.clearFieldError(name);
            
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

    clearFieldError(fieldName) {
        const field = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (field) {
            field.setCustomValidity('');
            field.reportValidity();
        }
    }

    handleUploadSuccess(event) {
        const { documentType, fileName } = event.detail;
        
        // Find the question that matches this document type from questionSets
        const questionSet = this.questionSets.find(qs => qs.documentType === documentType);
        const question = questionSet ? questionSet.question : null;
        
        if (question) {
            // Update the answer to Yes
            this.localQuestionAnswers = {
                ...this.localQuestionAnswers,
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
        let isValid = true;
        this.resetFieldErrors();
        
        // Validate that all questions are answered
        this.questions.forEach(question => {
            if (!this.localQuestionAnswers[question]) {
                this.showFieldError(question, 'Please answer this question');
                isValid = false;
            }
        });

        if (!isValid) {
            this.showToast('Error', 'Please answer all compliance questions', 'error');
            return false;
        }

        // Validate that documents are uploaded for "No" answers
        const noAnswers = Object.entries(this.localQuestionAnswers).filter(([question, answer]) => answer === 'No');
        const missingDocuments = noAnswers.filter(([question]) => !this.hasUploadedDocuments[question]);
        
        if (missingDocuments.length > 0) {
            missingDocuments.forEach(([question]) => {
                this.showFieldError(question, 'Please upload the required document for this question');
            });
            this.showToast('Error', 'Please upload required documents for questions answered with "No"', 'error');
            return false;
        }

        return true;
    }

    showFieldError(fieldName, message) {
        const field = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (field) {
            field.setCustomValidity(message);
            field.reportValidity();
        }
    }

    resetFieldErrors() {
        const fields = this.template.querySelectorAll('lightning-combobox');
        fields.forEach(field => {
            field.setCustomValidity('');
            field.reportValidity();
        });
    }

    async handleSaveAndContinue() {
        try {
            this.isLoading = true;
            
            if (!this.validateCompliance()) {
                this.isLoading = false;
                return;
            }

            // TODO: Here you would typically save the compliance data to the database
            // For now, we'll just dispatch the success event
            // In the future, you might want to:
            // 1. Create a custom object to store compliance answers
            // 2. Update the policy record with compliance status
            // 3. Create records for uploaded documents
            
            // Show success message
            this.showToast('Success', 'Compliance information completed successfully', 'success');
            
            // Dispatch success event with complete flag
            this.dispatchEvent(new CustomEvent('compliancecomplete', { 
                detail: { 
                    complete: true,
                    questionAnswers: this.localQuestionAnswers,
                    success: true
                }
            }));
        } catch (error) {
            console.error('Error in handleSaveAndContinue:', error);
            this.showToast('Error', 'An error occurred while saving', 'error');
        } finally {
            this.isLoading = false;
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