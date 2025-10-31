import { LightningElement, api, track } from 'lwc';
import generateAIContent from '@salesforce/apex/RI_AIEmailComposer.generateAIContent';

export default class AiEmailComposer extends LightningElement {
    // ========================================
    // PUBLIC PROPERTIES
    // ========================================
    @api isOpen = false;
    @api recordId;
    @api emailDraft;
    @api isImproveMode = false;
    @api type = 'email'; // 'email' or 'sms'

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

    get generateButtonLabel() {
        return this.isImproveMode ? 'Improve' : 'Generate';
    }

    get retryButtonLabel() {
        return this.isImproveMode ? 'Retry Improve' : 'Retry';
    }

    get composerTitle() {
        return this.type === 'sms' ? 'AI SMS Composer' : 'AI Email Composer';
    }

    get composerSubtitle() {
        if (this.type === 'sms') {
            return this.isImproveMode ? 'Let AI improve your existing SMS message' : 'Let AI help you craft the perfect SMS';
        }
        return this.isImproveMode ? 'Let AI improve your existing email content' : 'Let AI help you craft the perfect email';
    }

    get loadingText() {
        if (this.type === 'sms') {
            return this.isImproveMode ? 'AI is improving your SMS...' : 'AI is crafting your SMS...';
        }
        return this.isImproveMode ? 'AI is improving your email...' : 'AI is crafting your email...';
    }

    get promptPlaceholder() {
        if (this.type === 'sms') {
            if (this.isImproveMode) {
                return 'Describe how you want to improve the SMS. For example: "Make it shorter", "Add more urgency", "Make it more friendly", etc.';
            }
            return 'Describe your SMS purpose, tone, and key points. For example: \'Write a friendly reminder SMS about an upcoming policy renewal. Keep it brief and clear.\'';
        }
        
        if (this.isImproveMode) {
            return 'Describe how you want to improve the email. For example: "Make it more professional", "Add more details about the policy", "Make it more concise", etc.';
        }
        return 'Describe your email purpose, tone, key points, and any specific requirements. For example: \'Write a professional follow-up email after a meeting about insurance policy renewal. Keep it friendly but formal.\'';
    }

    get promptLabel() {
        if (this.type === 'sms') {
            return this.isImproveMode ? 'How would you like to improve this SMS?' : 'What is this SMS about?';
        }
        return this.isImproveMode ? 'How would you like to improve this email?' : 'What is this email about?';
    }

    get generatedContentTitle() {
        return this.type === 'sms' ? 'Generated SMS Content' : 'Generated Email Content';
    }

    get contentBodyLabel() {
        return this.type === 'sms' ? 'SMS Message' : 'Email Body';
    }

    get isSmsType() {
        return this.type === 'sms';
    }

    get validationMessage() {
        const contentType = this.type === 'sms' ? 'SMS' : 'email';
        return `Please describe what this ${contentType} is about.`;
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

    handleRevise() {
        this.resetAll();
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
            recordId: this.recordId,
            currentEmailDraft: this.emailDraft
        };

        // If in improve mode, ensure we pass the current email content
        if (this.isImproveMode && this.emailDraft) {
            params.currentEmailDraft = this.emailDraft;
        }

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
        return html.replace(/\n/g, '<br><br>');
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
        // Note: isImproveMode is controlled by the parent component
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
