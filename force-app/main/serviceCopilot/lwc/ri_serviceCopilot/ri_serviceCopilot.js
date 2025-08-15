import { LightningElement, api, track } from 'lwc';
import generateAssistance from '@salesforce/apex/RI_ServiceCopilot.generateAssistance';
import logFeedback from '@salesforce/apex/RI_ServiceCopilot.logFeedback';

export default class ServiceCopilot extends LightningElement {
    // ========================================
    // PUBLIC PROPERTIES
    // ========================================
    @api recordId;
    @api objectApiName;
    @api isOpen = false;

    // ========================================
    // PRIVATE REACTIVE PROPERTIES
    // ========================================
    @track selectedIntent = '';
    @track isGenerating = false;
    @track showError = false;
    @track errorMessage = '';
    @track showSuccess = false;
    @track successMessage = '';
    @track showGeneratedContent = false;
    @track summary = '';
    @track nextBestAction = '';

    // ========================================
    // COMPUTED PROPERTIES
    // ========================================
    get isGenerateDisabled() {
        return this.isGenerating || !this.selectedIntent;
    }

    get recordType() {
        const recordTypeMap = {
            'Account': 'Account',
            'VRNA__Policy__c': 'Policy',
            'Task': 'Task'
        };
        return recordTypeMap[this.objectApiName] || '';
    }

    get intentOptions() {
        const intentOptionsMap = {
            'Account': [
                { label: 'Summarize this account', value: 'Summarize this account' },
                { label: 'What are the key action items for this customer?', value: 'What are the key action items for this customer?' },
                { label: 'What are the coverage needs for this customer?', value: 'What are the coverage needs for this customer?' },
                { label: 'Prepare talking points for presenting a quote for this customer.', value: 'Prepare talking points for presenting a quote for this customer.' },
                { label: 'How can I retain this customer?', value: 'How can I retain this customer?' },
                { label: 'What is the customer\'s risk profile?', value: 'What is the customer\'s risk profile?' }
            ],
            'Policy': [
                { label: 'Summarize this policy', value: 'Summarize this policy' },
                { label: 'What are the key coverage details?', value: 'What are the key coverage details?' },
                { label: 'What are the policy terms and conditions?', value: 'What are the policy terms and conditions?' },
                { label: 'What endorsements are included?', value: 'What endorsements are included?' },
                { label: 'What are the premium breakdown details?', value: 'What are the premium breakdown details?' },
                { label: 'What are the renewal considerations?', value: 'What are the renewal considerations?' }
            ],
            'Task': [
                { label: 'Summarize this task', value: 'Summarize this task' },
                { label: 'What follow-ups are needed for this task?', value: 'What follow-ups are needed for this task?' },
                { label: 'What are the next steps for this task?', value: 'What are the next steps for this task?' },
                { label: 'What resources are needed to complete this task?', value: 'What resources are needed to complete this task?' },
                { label: 'What is the priority level and timeline?', value: 'What is the priority level and timeline?' },
                { label: 'What are the potential blockers or risks?', value: 'What are the potential blockers or risks?' }
            ]
        };

        return intentOptionsMap[this.recordType];
    }

    // ========================================
    // LIFECYCLE HOOKS
    // ========================================
    renderedCallback() {
        this.handleModalStateChange();
    }

    // ========================================
    // MODAL MANAGEMENT
    // ========================================
    handleModalStateChange() {
        if (this.isOpen && !this.wasOpen) {
            this.wasOpen = true;
            this.resetForm();
        } else if (!this.isOpen && this.wasOpen) {
            this.wasOpen = false;
        }
    }

    handleOpenCopilot() {
        this.isOpen = true;
    }

    handleClose() {
        this.resetForm();
        this.isOpen = false;
    }

    handleBackdropClick(event) {
        if (event.target.classList.contains('backdrop')) {
            this.handleClose();
        }
    }

    handleKeydown(event) {
        if (event.key === 'Escape') {
            this.handleClose();
        }
    }

    // ========================================
    // FORM HANDLING
    // ========================================
    handleIntentChange(event) {
        this.selectedIntent = event.detail.value;
        this.clearMessages();
        this.hideGeneratedContent();
    }

    handleGenerate() {
        if (this.isGenerateDisabled) return;

        this.setGeneratingState(true);
        this.clearMessages();
        this.hideGeneratedContent();

        this.callGenerateAssistance();
    }

    setGeneratingState(isGenerating) {
        this.isGenerating = isGenerating;
    }

    callGenerateAssistance() {
        generateAssistance({
            userIntent: this.selectedIntent,
            recordId: this.recordId,
            recordType: this.recordType
        })
            .then(this.handleSuccess.bind(this))
            .catch(this.handleError.bind(this))
            .finally(() => {
                this.setGeneratingState(false);
            });
    }

    // ========================================
    // CONTENT MANAGEMENT
    // ========================================
    handleSuccess(result) {
        if (this.isValidResponse(result)) {
            this.displayGeneratedContent(result);
            this.showMessage('AI assistance generated successfully!', 'success');
        } else {
            this.handleError(new Error('Invalid response from AI service'));
        }
    }

    isValidResponse(result) {
        return result?.summary && result?.next_best_action;
    }

    displayGeneratedContent(result) {
        this.summary = result.summary;
        this.nextBestAction = result.next_best_action;
        this.showGeneratedContent = true;
    }

    handleError(error) {
        this.showMessage(this.extractErrorMessage(error), 'error');
        this.hideGeneratedContent();
    }

    hideGeneratedContent() {
        this.showGeneratedContent = false;
        this.summary = '';
        this.nextBestAction = '';
    }

    // ========================================
    // CLIPBOARD OPERATIONS
    // ========================================
    handleCopySummary() {
        this.copyToClipboard(this.summary, 'Summary copied to clipboard successfully!');
    }

    handleCopyAction() {
        this.copyToClipboard(this.nextBestAction, 'Next Best Action copied to clipboard successfully!');
    }

    copyToClipboard(text, successMessage) {
        navigator.clipboard.writeText(text)
            .then(() => this.showMessage(successMessage, 'success'))
            .catch((error) => {
                console.error('Failed to copy to clipboard:', error);
                this.showMessage('Failed to copy to clipboard', 'error');
            });
    }

    // ========================================
    // FEEDBACK HANDLING
    // ========================================
    handlePositiveFeedback() {
        this.sendFeedback('positive');
    }

    handleNegativeFeedback() {
        this.sendFeedback('negative');
    }

    sendFeedback(feedbackType) {
        const feedbackData = this.buildFeedbackData(feedbackType);
        const feedbackMessages = this.getFeedbackMessages();

        logFeedback(feedbackData)
            .then(() => {
                this.showMessage(feedbackMessages[feedbackType], 'success');
                this.closeModalAfterDelay();
            })
            .catch(error => {
                console.error('Error sending feedback:', error);
                this.showMessage('Failed to send feedback. Please try again.', 'error');
            });
    }

    buildFeedbackData(feedbackType) {
        return {
            intent: this.selectedIntent,
            feedback: feedbackType,
            recordId: this.recordId,
            timestamp: new Date().toISOString()
        };
    }

    getFeedbackMessages() {
        return {
            positive: 'Thank you for your positive feedback!',
            negative: 'Thank you for your feedback. We\'ll use it to improve.'
        };
    }

    closeModalAfterDelay() {
        setTimeout(() => {
            this.handleClose();
        }, 1500);
    }

    // ========================================
    // UTILITY METHODS
    // ========================================
    resetForm() {
        this.selectedIntent = '';
        this.setGeneratingState(false);
        this.clearMessages();
        this.hideGeneratedContent();
    }

    clearMessages() {
        this.showError = false;
        this.showSuccess = false;
        this.errorMessage = '';
        this.successMessage = '';
    }

    showMessage(message, type = 'success') {
        const isError = type === 'error';
        this[isError ? 'showError' : 'showSuccess'] = true;
        this[isError ? 'errorMessage' : 'successMessage'] = message;

        this.hideMessageAfterDelay(isError);
    }

    hideMessageAfterDelay(isError) {
        setTimeout(() => {
            this[isError ? 'showError' : 'showSuccess'] = false;
        }, 3000);
    }

    extractErrorMessage(error) {
        return error.body?.message ||
            error.message ||
            (typeof error === 'string' ? error : 'An unexpected error occurred. Please try again.');
    }
}
