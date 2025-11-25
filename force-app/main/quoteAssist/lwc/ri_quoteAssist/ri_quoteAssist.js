/**
 * @description Quote Assist Modal Component
 * @author      Renegade
 * @date        2025
 */
import { LightningElement, api, wire } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecord } from 'lightning/uiRecordApi';
import USER_NAME_FIELD from '@salesforce/schema/User.Name';
import USER_ID from '@salesforce/user/Id';
import getPolicyInfo from '@salesforce/apex/RI_QuoteAssistController.getPolicyInfo';
import getOrCreateRemarketShell from '@salesforce/apex/RI_QuoteAssistController.getOrCreateRemarketShell';
import getQuoteAssistQueueId from '@salesforce/apex/RI_QuoteAssistController.getQuoteAssistQueueId';
import createQuoteAssist from '@salesforce/apex/RI_QuoteAssistController.createQuoteAssist';

// Constants
const QUOTE_ASSIST_TYPE = 'Quote Assist';
const QUOTE_HANDOFF_TYPE = 'Quote Hand-off';
const MODAL_CLOSE_DELAY = 2000;
const MIN_DAYS = 1;
const UNKNOWN_USER = 'Unknown User';
const LOADING_TEXT = 'Loading...';
const SUCCESS_MESSAGE = 'Quote Assist request created successfully';
const DEFAULT_ERROR_MESSAGE = 'An unexpected error occurred';

export default class Ri_QuoteAssist extends LightningElement {
    @api recordId;

    // ============================================
    // State Management
    // ============================================
    isLoading = true;
    isSubmitting = false;

    // Form Fields
    quoteAssistType = '';
    accountManagerId = '';
    accountManagerName = '';
    quoteAssistReason = '';
    neededInDays = '';
    carriersRequested = '';

    // UI State
    showAccountManagerLookup = false;
    showQueueDisplay = false;
    queueName = 'Quote Assist Queue';
    queueId = '';

    // Messages
    errorMessage = '';
    successMessage = '';

    // Data
    policyInfo = null;
    currentUserId = USER_ID;
    closeTimeoutId = null;

    // ============================================
    // Constants & Options
    // ============================================
    quoteAssistTypeOptions = [
        { label: QUOTE_ASSIST_TYPE, value: QUOTE_ASSIST_TYPE },
        { label: QUOTE_HANDOFF_TYPE, value: QUOTE_HANDOFF_TYPE }
    ];

    // ============================================
    // Lifecycle Hooks
    // ============================================
    connectedCallback() {
        this.initializeComponent();
    }

    disconnectedCallback() {
        this.clearTimeout();
    }

    // ============================================
    // Initialization
    // ============================================
    async initializeComponent() {
        try {
            this.isLoading = true;
            this.clearMessages();

            this.policyInfo = await getPolicyInfo({ policyId: this.recordId });
            this.queueId = await getQuoteAssistQueueId();

            if (this.policyInfo?.accountManagerId) {
                this.accountManagerId = this.policyInfo.accountManagerId;
            }
        } catch (error) {
            this.showError(this.getErrorMessage(error));
        } finally {
            this.isLoading = false;
        }
    }

    // ============================================
    // Wire Services
    // ============================================
    @wire(getRecord, { recordId: '$accountManagerId', fields: [USER_NAME_FIELD] })
    wiredAccountManager({ error, data }) {
        if (data && this.accountManagerId) {
            this.accountManagerName = data.fields?.Name?.value || data.fields?.Name?.displayValue || UNKNOWN_USER;
        } else if (error) {
            console.error('Error fetching account manager name:', error);
            this.accountManagerName = UNKNOWN_USER;
        }
    }

    // ============================================
    // Quote Assist Type Handlers
    // ============================================
    handleQuoteAssistTypeChange(event) {
        this.quoteAssistType = event.detail.value;
        this.updateAssigneeFieldVisibility();
    }

    updateAssigneeFieldVisibility() {
        const isQuoteAssist = this.quoteAssistType === QUOTE_ASSIST_TYPE;
        const isQuoteHandoff = this.quoteAssistType === QUOTE_HANDOFF_TYPE;

        // Quote Assist -> Queue, Quote Hand-off -> Account Manager
        this.showQueueDisplay = isQuoteAssist;
        this.showAccountManagerLookup = isQuoteHandoff;

        // Reset assignee fields when switching types
        if (isQuoteAssist) {
            this.accountManagerId = '';
            this.accountManagerName = '';
        } else if (isQuoteHandoff && this.policyInfo?.accountManagerId) {
            this.accountManagerId = this.policyInfo.accountManagerId;
        }
    }

    // ============================================
    // Form Field Handlers
    // ============================================
    handleReasonChange(event) {
        this.quoteAssistReason = event.detail.value || '';
    }

    handleNeededInDaysChange(event) {
        this.neededInDays = event.detail.value || '';
    }

    handleCarriersRequestedChange(event) {
        this.carriersRequested = event.detail.value || '';
    }

    // Generic handler for form field updates
    updateField(fieldName, value) {
        this[fieldName] = value || '';
    }

    // ============================================
    // Getters
    // ============================================
    get showAssigneeDisplay() {
        return this.showAccountManagerLookup || this.showQueueDisplay;
    }

    get assigneeDisplayName() {
        if (this.showAccountManagerLookup) {
            return this.accountManagerName || LOADING_TEXT;
        }
        if (this.showQueueDisplay) {
            return this.queueName;
        }
        return '';
    }

    get isSubmittingDisabled() {
        return this.isSubmitting || !this.validateForm();
    }

    get formContentClass() {
        return this.isSubmitting
            ? 'form-content-wrapper submitting'
            : 'form-content-wrapper';
    }

    // ============================================
    // Validation
    // ============================================
    validateForm() {
        // Check required fields
        if (!this.quoteAssistType) {
            return false;
        }
        if (!this.quoteAssistReason?.trim()) {
            return false;
        }
        if (!this.neededInDays) {
            return false;
        }

        // Validate assignee based on type
        if (this.quoteAssistType === QUOTE_HANDOFF_TYPE && !this.accountManagerId) {
            return false;
        }

        // Validate days is a positive number
        const days = Number.parseInt(this.neededInDays, 10);
        return Number.isInteger(days) && days >= MIN_DAYS;
    }

    getValidationErrors() {
        const errors = [];

        if (!this.quoteAssistType) {
            errors.push('Quote Assist Type is required.');
        }

        if (this.quoteAssistType === QUOTE_HANDOFF_TYPE && !this.accountManagerId) {
            errors.push('Quote Assist Assigned To (Account Manager) is required.');
        }

        if (!this.quoteAssistReason?.trim()) {
            errors.push('Quote Assist Reason is required.');
        }

        if (!this.neededInDays) {
            errors.push('Needed In (Days) is required.');
        } else {
            const days = Number.parseInt(this.neededInDays, 10);
            if (!Number.isInteger(days) || days < MIN_DAYS) {
                errors.push(`Needed In (Days) must be at least ${MIN_DAYS}.`);
            }
        }

        return errors;
    }

    // ============================================
    // Submission
    // ============================================
    handleFormSubmit(event) {
        event.preventDefault();
        event.stopPropagation();
        this.handleSubmit();
    }

    async handleSubmit() {
        this.clearMessages();

        const validationErrors = this.getValidationErrors();
        if (validationErrors.length > 0) {
            this.showError(validationErrors.join(' '));
            return;
        }

        try {
            this.isSubmitting = true;

            const targetPolicyId = await this.getTargetPolicyId();
            const assigneeId = this.getAssigneeId();

            const quoteAssistData = {
                policyId: targetPolicyId,
                quoteAssistType: this.quoteAssistType,
                assigneeId: assigneeId,
                reason: this.quoteAssistReason.trim(),
                neededInDays: Number.parseInt(this.neededInDays, 10),
                carriersRequested: this.carriersRequested?.trim() || '',
                requestedById: this.currentUserId
            };

            await createQuoteAssist({ quoteAssistData });

            this.showSuccess(SUCCESS_MESSAGE);

            // Reset form fields but keep success message visible
            this.resetFormFields();

            this.closeTimeoutId = setTimeout(() => {
                this.closeModal();
                this.closeTimeoutId = null;
            }, MODAL_CLOSE_DELAY);

        } catch (error) {
            this.showError(this.getErrorMessage(error));
        } finally {
            this.isSubmitting = false;
        }
    }

    async getTargetPolicyId() {
        if (this.policyInfo?.isCancellationPolicy) {
            return await getOrCreateRemarketShell({ policyId: this.recordId });
        }
        return this.recordId;
    }

    getAssigneeId() {
        const assigneeMap = {
            [QUOTE_ASSIST_TYPE]: this.queueId,
            [QUOTE_HANDOFF_TYPE]: this.accountManagerId
        };
        return assigneeMap[this.quoteAssistType] || '';
    }

    // ============================================
    // Utility Methods
    // ============================================
    handleCancel() {
        this.closeModal();
    }

    resetFormFields() {
        // Clear form fields
        this.quoteAssistType = '';
        this.accountManagerId = '';
        this.accountManagerName = '';
        this.quoteAssistReason = '';
        this.neededInDays = '';
        this.carriersRequested = '';

        // Reset UI state
        this.showAccountManagerLookup = false;
        this.showQueueDisplay = false;
    }

    clearTimeout() {
        if (this.closeTimeoutId) {
            clearTimeout(this.closeTimeoutId);
            this.closeTimeoutId = null;
        }
    }

    resetForm() {
        this.resetFormFields();
        this.clearMessages();
        this.clearTimeout();
    }

    closeModal() {
        // Dispatch CloseActionScreenEvent for ScreenAction context
        this.dispatchEvent(new CloseActionScreenEvent());

        // Dispatch custom 'close' event for embedded component contexts
        const closeEvent = new CustomEvent('close', {
            bubbles: true,
            composed: true
        });
        this.dispatchEvent(closeEvent);
    }

    showError(message) {
        this.errorMessage = message;
        this.successMessage = '';
    }

    showSuccess(message) {
        this.successMessage = message;
        this.errorMessage = '';
    }

    clearMessages() {
        this.errorMessage = '';
        this.successMessage = '';
    }

    getErrorMessage(error) {
        if (!error) {
            return DEFAULT_ERROR_MESSAGE;
        }

        // Handle Apex errors
        if (error.body?.message) {
            return error.body.message;
        }

        // Handle JavaScript errors
        if (error.message) {
            return error.message;
        }

        // Handle field validation errors
        if (error.body?.fieldErrors && typeof error.body.fieldErrors === 'object') {
            const fieldErrors = Object.values(error.body.fieldErrors)
                .flat()
                .filter(Boolean)
                .map(err => err.message)
                .filter(Boolean)
                .join(' ');
            if (fieldErrors) {
                return fieldErrors;
            }
        }

        return DEFAULT_ERROR_MESSAGE;
    }
}
