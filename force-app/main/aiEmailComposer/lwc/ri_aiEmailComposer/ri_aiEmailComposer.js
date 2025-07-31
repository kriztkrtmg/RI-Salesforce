import { LightningElement, api, track } from 'lwc';
import generateAIContent from '@salesforce/apex/RI_AIEmailComposer.generateAIContent';

export default class AiEmailComposer extends LightningElement {
    // ========================================
    // PUBLIC PROPERTIES
    // ========================================
    @api isOpen = false;
    @api policyId;
    @api emailDraft;

    // ========================================
    // PRIVATE REACTIVE PROPERTIES
    // ========================================
    @track aiPrompt = '';
    @track isGenerating = false;
    @track showError = false;
    @track errorMessage = '';
    @track showSuccess = false;
    @track successMessage = '';
    @track generationFailed = false;
    @track wasOpen = false;
    @track showGeneratedContent = false;
    @track generatedContent = '';
    @track generatedSubject = '';
    @track formattedContent = '';

    // ========================================
    // LIFECYCLE HOOKS
    // ========================================
    renderedCallback() {
        this.handleModalStateChange();
        this.renderGeneratedContent();
    }

    // ========================================
    // COMPUTED PROPERTIES
    // ========================================
    get isPromptEmpty() {
        return !this.aiPrompt?.trim();
    }

    get isGenerateDisabled() {
        return this.isGenerating || this.isPromptEmpty;
    }

    get shouldShowInputForm() {
        return !this.showGeneratedContent;
    }

    get shouldShowGeneratedContent() {
        return this.showGeneratedContent;
    }

    // ========================================
    // EVENT HANDLERS
    // ========================================
    handleClose() {
        this.resetForm();
        this.dispatchCloseEvent();
    }

    handleBackdropClick(event) {
        if (event.target.classList.contains('backdrop')) {
            this.handleClose();
        }
    }

    handlePromptChange(event) {
        this.aiPrompt = event.detail.value;
        this.clearMessages();
        this.generationFailed = false;
    }

    handleGenerate() {
        if (this.isGenerateDisabled) return;

        this.startGeneration();
        this.callAIService();
    }

    handleAccept() {
        this.dispatchGenerateEvent();
        this.resetAll();
    }

    handleIgnore() {
        this.resetAll();
        this.dispatchCloseEvent();
    }

    handleRetry() {
        this.clearMessages();
        this.generationFailed = false;
        this.handleGenerate();
    }

    // ========================================
    // PRIVATE METHODS - MODAL MANAGEMENT
    // ========================================
    handleModalStateChange() {
        if (this.isOpen && !this.wasOpen) {
            this.initializeModal();
        } else if (!this.isOpen) {
            this.wasOpen = false;
        }
    }

    initializeModal() {
        this.resetAll();
        this.focusTextarea();
        this.wasOpen = true;
    }

    focusTextarea() {
        const textarea = this.template.querySelector('lightning-textarea');
        if (textarea) {
            textarea.focus();
        }
    }

    // ========================================
    // PRIVATE METHODS - AI SERVICE
    // ========================================
    startGeneration() {
        this.isGenerating = true;
        this.clearMessages();
    }

    callAIService() {
        const params = {
            userIntent: this.aiPrompt,
            policyId: this.policyId,
            currentEmailDraft: this.emailDraft
        };

        generateAIContent(params)
            .then(this.handleAISuccess.bind(this))
            .catch(this.handleAIError.bind(this))
            .finally(() => {
                this.isGenerating = false;
            });
    }

    handleAISuccess(result) {
        this.formattedContent = this.formatHTML(result.aiContent);
        this.generatedContent = this.addLineBreakTags(this.formattedContent);
        this.generatedSubject = result.subject;
        this.showGeneratedContent = true;
        this.clearMessages();
    }

    handleAIError(error) {
        console.error('Error generating AI content:', error);
        this.handleGenerationError(error);
    }

    formatHTML(html) {
        return html
            .replace(/<br\s*\/?>/gi, '\n')  // Replace <br> tags with newlines
            .replace(/<\/p>/gi, '\n')        // Replace closing </p> tags with newlines
            .replace(/<p[^>]*>/gi, '')       // Remove opening <p> tags
            .replace(/\n\s*\n/g, '\n')       // Remove multiple consecutive newlines
            .trim();                         // Remove leading/trailing whitespace
    }

    addLineBreakTags(html) {
        return html.replace(/\n/g, '<br>');
    }

    // ========================================
    // PRIVATE METHODS - MESSAGE HANDLING
    // ========================================
    displayError(message) {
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

    clearMessages() {
        this.clearError();
        this.clearSuccess();
    }

    handleGenerationError(error) {
        const errorMessage = this.extractErrorMessage(error);
        this.displayError(errorMessage);
        this.generationFailed = true;
    }

    extractErrorMessage(error) {
        const defaultMessage = 'Failed to generate AI content. Please try again.';

        if (error.body?.message) {
            return error.body.message;
        }

        if (error.message) {
            return error.message;
        }

        return defaultMessage;
    }

    // ========================================
    // PRIVATE METHODS - STATE MANAGEMENT
    // ========================================
    resetForm() {
        this.aiPrompt = '';
        this.clearMessages();
        this.generationFailed = false;
        this.showGeneratedContent = false;
        this.generatedContent = '';
        this.generatedSubject = '';
    }

    resetAll() {
        this.aiPrompt = '';
        this.isGenerating = false;
        this.showError = false;
        this.errorMessage = '';
        this.showSuccess = false;
        this.successMessage = '';
        this.generationFailed = false;
        this.showGeneratedContent = false;
        this.generatedContent = '';
        this.generatedSubject = '';
    }

    // ========================================
    // PRIVATE METHODS - EVENT DISPATCHING
    // ========================================
    dispatchCloseEvent() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    dispatchGenerateEvent() {
        this.dispatchEvent(new CustomEvent('generate', {
            detail: {
                aiContent: this.generatedContent,
                subject: this.generatedSubject
            }
        }));
    }

    renderGeneratedContent() {
        const bodyDiv = this.template.querySelector('.generated-body');
        if (bodyDiv && this.generatedContent) {
            bodyDiv.innerHTML = this.generatedContent;
        }
    }
} 
