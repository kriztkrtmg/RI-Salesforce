import { LightningElement, api, track } from 'lwc';
import generateAIContent from '@salesforce/apex/RI_AIEmailComposer.generateAIContent';

export default class AiEmailComposer extends LightningElement {
    // Public properties
    @api isOpen = false;
    @api policyId;
    @api emailDraft;

    // Private reactive properties
    @track aiPrompt = '';
    @track isGenerating = false;
    @track showError = false;
    @track errorMessage = '';
    @track showSuccess = false;
    @track successMessage = '';
    @track generationFailed = false;
    @track wasOpen = false;

    // Lifecycle hooks
    renderedCallback() {
        if (this.isOpen && !this.wasOpen) {
            this.resetAll();
            this.focusModal();
            this.wasOpen = true;
        } else if (!this.isOpen) {
            this.wasOpen = false;
        }
    }

    // Event handlers
    handleClose() {
        this.resetForm();
        this.dispatchEvent(new CustomEvent('close'));
    }

    handleBackdropClick(event) {
        if (event.target.classList.contains('backdrop')) {
            this.handleClose();
        }
    }

    handlePromptChange(event) {
        this.aiPrompt = event.detail.value;
        this.clearError();
        this.clearSuccess();
        this.generationFailed = false;
    }

    handleGenerate() {
        if (!this.validateForm()) {
            return;
        }

        this.isGenerating = true;

        generateAIContent({
            userIntent: this.aiPrompt,
            policyId: this.policyId,
            currentEmailDraft: this.emailDraft
        })
            .then(result => {
                this.displaySuccess('AI content generated successfully!');
                
                // Delay the event dispatch to allow success message to be seen
                setTimeout(() => {
                    this.dispatchEvent(new CustomEvent('generate', {
                        detail: {
                            aiContent: result.aiContent,
                            subject: result.subject
                        }
                    }));
                    this.resetAll();
                }, 1000);
            })
            .catch(error => {
                console.error('Error generating AI content:', error);
                this.handleGenerationError(error);
            })
            .finally(() => {
                this.isGenerating = false;
            });
    }

    // Form validation
    validateForm() {
        if (!this.policyId) {
            this.showInlineError('Policy ID is required for AI generation.');
            return false;
        }

        if (this.aiPrompt.length > 1000) {
            this.showInlineError('Prompt is too long. Please keep it under 1000 characters.');
            this.focusTextarea();
            return false;
        }

        return true;
    }

    // Error and success handling methods
    showInlineError(message) {
        this.errorMessage = message;
        this.showError = true;
        this.showSuccess = false;
        this.successMessage = '';
    }

    clearError() {
        this.showError = false;
        this.errorMessage = '';
    }

    displaySuccess(message) {
        this.successMessage = message;
        this.showSuccess = true;
        this.showError = false;
        this.errorMessage = '';
    }

    clearSuccess() {
        this.showSuccess = false;
        this.successMessage = '';
    }

    handleGenerationError(error) {
        let errorMessage = 'Failed to generate AI content. Please try again.';

        if (error.body?.message) {
            errorMessage = error.body.message;
        } else if (error.message) {
            errorMessage = error.message;
        }

        this.showInlineError(errorMessage);
        this.generationFailed = true;
    }

    // Utility functions
    focusModal() {
        // Focus the textarea for immediate typing
        const textarea = this.template.querySelector('lightning-textarea');
        if (textarea) {
            textarea.focus();
        }
    }

    focusTextarea() {
        const textarea = this.template.querySelector('lightning-textarea');
        if (textarea) {
            textarea.focus();
        }
    }

    resetForm() {
        this.aiPrompt = '';
        this.clearError();
        this.generationFailed = false;
    }

    resetAll() {
        this.aiPrompt = '';
        this.isGenerating = false;
        this.showError = false;
        this.errorMessage = '';
        this.showSuccess = false;
        this.successMessage = '';
        this.generationFailed = false;
    }

    handleRetry() {
        this.clearError();
        this.clearSuccess();
        this.generationFailed = false;
        this.handleGenerate();
    }

    // Computed properties
    get isPromptEmpty() {
        return !this.aiPrompt || !this.aiPrompt.trim();
    }

    get isGenerateDisabled() {
        return this.isGenerating || this.isPromptEmpty;
    }
} 
