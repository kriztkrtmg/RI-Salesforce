/**
 * @description Quote Assist Modal Component
 * @author      Renegade
 * @date        2025
 */
import { LightningElement, api, wire } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecord } from 'lightning/uiRecordApi';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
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
const REMARKET_SHELL_REDIRECT_DELAY = 20000; // 20 seconds to read the message
const MIN_DAYS = 1;
const MAX_DAYS = 100;
const UNKNOWN_USER = 'Unknown User';
const LOADING_TEXT = 'Loading...';
const SUCCESS_MESSAGE = 'Quote Assist request created successfully';
const DEFAULT_ERROR_MESSAGE = 'An unexpected error occurred';

export default class Ri_QuoteAssist extends NavigationMixin(LightningElement) {
    @api recordId;

    // ============================================
    // Page Reference for ScreenAction context
    // ============================================
    pageRef;

    @wire(CurrentPageReference)
    wiredPageRef({ data, error }) {
        this.pageRef = data;
        if (data && !this.recordId && !this.policyInfo && this.computedRecordId) {
            // If recordId becomes available via page reference and we haven't initialized yet
            // Initialize the component
            this.initializeComponent();
        }
    }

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
    redirectTimeoutId = null;
    isOnQuoteAssist = false;
    existingQuoteAssistType = '';
    existingRemarketShellId = '';
    redirectCountdown = 0;

    // ============================================
    // Constants & Options
    // ============================================
    quoteAssistTypeOptions = [
        { label: QUOTE_ASSIST_TYPE, value: QUOTE_ASSIST_TYPE },
        // { label: QUOTE_HANDOFF_TYPE, value: QUOTE_HANDOFF_TYPE } // TODO: This should be removed once we release quote hand-off feature to the users
    ];

    // ============================================
    // Computed Properties
    // ============================================
    /**
     * @description Gets the recordId from @api or page reference (for ScreenAction quick actions)
     * @return {String} The policy record ID
     */
    get computedRecordId() {
        // Try @api recordId first (for embedded components)
        // Then try page reference state (for ScreenAction quick actions)
        return (
            this.recordId ||
            this.pageRef?.state?.recordId ||
            this.pageRef?.state?.c__recordId
        );
    }

    // ============================================
    // Lifecycle Hooks
    // ============================================
    connectedCallback() {
        // Delay initialization to allow pageRef to be populated
        // Use setTimeout to ensure wire adapter has time to populate
        setTimeout(() => {
            this.initializeComponent();
        }, 0);
    }

    disconnectedCallback() {
        this.clearTimeout();
        this.clearRedirectTimeout();
    }

    // ============================================
    // Initialization
    // ============================================
    async initializeComponent() {
        try {
            this.isLoading = true;
            this.clearMessages();

            const policyId = this.computedRecordId;

            // Validate recordId is present
            if (!policyId) {
                this.showError('Policy record ID is required. Please ensure you are accessing this from a valid policy record.');
                return;
            }

            this.policyInfo = await getPolicyInfo({ policyId: policyId });
            this.queueId = await getQuoteAssistQueueId();

            if (this.policyInfo?.accountManagerId) {
                this.accountManagerId = this.policyInfo.accountManagerId;
            }

            // Track if policy is currently on Quote Assist
            this.isOnQuoteAssist = this.policyInfo?.isOnQuoteAssist === true;
            this.existingQuoteAssistType = this.policyInfo?.existingQuoteAssistType || '';
            
            // Track existing remarket shell if present
            this.existingRemarketShellId = this.policyInfo?.existingRemarketShellId || '';
            
            // If remarket shell exists, start redirect countdown
            if (this.existingRemarketShellId) {
                this.startRedirectCountdown();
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

    get showForm() {
        return !this.isOnQuoteAssist && !this.hasExistingRemarketShell;
    }

    get hasExistingRemarketShell() {
        return !!this.existingRemarketShellId;
    }

    get redirectCountdownIsOne() {
        return this.redirectCountdown === 1;
    }

    get neededInDaysError() {
        if (!this.neededInDays) {
            return '';
        }
        
        const days = Number.parseInt(this.neededInDays, 10);
        if (!Number.isInteger(days)) {
            return `Needed In (Days) must be a valid number.`;
        }
        if (days < MIN_DAYS) {
            return `Needed In (Days) must be at least ${MIN_DAYS}.`;
        }
        if (days > MAX_DAYS) {
            return `Needed In (Days) must be at most ${MAX_DAYS}.`;
        }
        return '';
    }

    get bannerMessage() {
        if (!this.isOnQuoteAssist) {
            return '';
        }

        const isQuoteHandoff = this.existingQuoteAssistType === QUOTE_HANDOFF_TYPE;
        
        if (isQuoteHandoff) {
            return 'This policy already has an active Quote Assist request. Please reach out to the account manager to update the status of the existing request before creating a new one.';
        } else {
            return 'This policy already has an active Quote Assist request. Please reach out to the quote assist team to update the status of the existing request before creating a new one.';
        }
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

        // Validate days is a positive number within range
        const days = Number.parseInt(this.neededInDays, 10);
        return Number.isInteger(days) && days >= MIN_DAYS && days <= MAX_DAYS;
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
            } else if (days > MAX_DAYS) {
                errors.push(`Needed In (Days) must be at most ${MAX_DAYS}.`);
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

            const { targetPolicyId, remarketShellCreated } = await this.getTargetPolicyId();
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

            // Build success message with remarket shell information if applicable
            let successMsg = SUCCESS_MESSAGE;
            if (remarketShellCreated) {
                successMsg += ' A remarket shell policy has been created for this policy.';
            }

            this.showSuccess(successMsg);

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
        const policyId = this.computedRecordId;
        if (this.policyInfo?.isCancellationPolicy) {
            const remarketShellId = await getOrCreateRemarketShell({ policyId: policyId });
            
            // Validate that remarket shell was created successfully
            if (!remarketShellId || remarketShellId.trim() === '') {
                throw new Error('Failed to create remarket shell. The quote assist request cannot be created without a valid remarket shell policy.');
            }
            
            return {
                targetPolicyId: remarketShellId,
                remarketShellCreated: true
            };
        }
        return {
            targetPolicyId: policyId,
            remarketShellCreated: false
        };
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

    clearRedirectTimeout() {
        if (this.redirectTimeoutId) {
            clearInterval(this.redirectTimeoutId);
            this.redirectTimeoutId = null;
        }
        this.redirectCountdown = 0;
    }

    resetForm() {
        this.resetFormFields();
        this.clearMessages();
        this.clearTimeout();
        this.clearRedirectTimeout();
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

    // ============================================
    // Navigation
    // ============================================
    startRedirectCountdown() {
        this.redirectCountdown = REMARKET_SHELL_REDIRECT_DELAY / 1000; // Convert to seconds
        
        // Update countdown every second
        this.redirectTimeoutId = setInterval(() => {
            this.redirectCountdown -= 1;
            
            if (this.redirectCountdown <= 0) {
                this.clearRedirectTimeout();
                this.navigateToRemarketShell();
            }
        }, 1000);
    }

    handleNavigateToRemarketShell() {
        // Clear the countdown if user clicks manually
        this.clearRedirectTimeout();
        this.navigateToRemarketShell();
    }

    navigateToRemarketShell() {
        if (!this.existingRemarketShellId) {
            return;
        }

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.existingRemarketShellId,
                objectApiName: 'VRNA__Policy__c',
                actionName: 'view'
            }
        });
    }
}
