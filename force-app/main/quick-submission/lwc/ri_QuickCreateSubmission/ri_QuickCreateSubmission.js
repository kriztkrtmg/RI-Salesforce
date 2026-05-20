import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getAccountAndPolicyForSubmission from '@salesforce/apex/RI_QuickSubmissionService.getAccountAndPolicyForSubmission';
import hasBillingRecord from '@salesforce/apex/RI_QuickSubmissionService.hasBillingRecord';

export default class Ri_QuickCreateSubmission extends LightningElement {
    @api accountId;
    @api policyId;
    @api headerLabel = 'Quick Submission';

    @track currentStepIndex = 0;
    @track account = null;
    @track policy = null;
    @track policyHasBilling = false;

    @track errorMessage = null;
    @track errorTitle = null;
    errorTimeoutId = null;

    @track submissionStatusPending = false;
    @track submissionPendingMessage = null;

    @track isInitializing = true;

    async connectedCallback() {
        if (this.accountId && this.policyId) {
            await this.initializeData();
        } else {
            this.showError('Missing Parameters', 'Account ID and Policy ID are required');
            this.isInitializing = false;
        }
    }

    async initializeData() {
        try {
            const result = await getAccountAndPolicyForSubmission({
                accountId: this.accountId,
                policyId: this.policyId
            });

            if (result && result.account && result.policy) {
                this.account = result.account;
                this.policy = result.policy;
            } else {
                this.showError('Data Error', 'Failed to load account and policy data');
            }
        } catch (error) {
            this.showError('Error', 'Failed to load data: ' + this.extractErrorMessage(error));
        } finally {
            this.isInitializing = false;
        }
    }

    // ── Step Getters ───────────────────────────────────

    get isStepPolicyBilling() {
        return this.currentStepIndex === 0;
    }

    get isStepDocuments() {
        return this.currentStepIndex === 1;
    }

    get isStepConfirmation() {
        return this.currentStepIndex === 2;
    }

    get isStepSuccess() {
        return this.currentStepIndex === 3;
    }

    // ── Step Handlers ──────────────────────────────────

    async handlePolicyBillingComplete(event) {
        const { account, policy } = event.detail;
        this.account = account;
        this.policy = policy;

        await this.checkPolicyHasBilling();

        this.currentStepIndex = 1;
        this.showToast('Success', 'Policy and billing information saved successfully', 'success');
    }

    handleDocumentsComplete(event) {
        const detail = event.detail || {};

        if (detail.success) {
            if (detail.isPending) {
                this.showError('Policy Status', detail.message);
            } else {
                this.showToast('Success', detail.message || 'Documents saved successfully', 'success');
            }
            this.currentStepIndex = 2;
        } else if (detail.error) {
            this.showError('Submission Error', detail.error);
        }
    }

    handleDocumentsBackClick() {
        this.currentStepIndex = 0;
    }

    handleConfirmationBackClick() {
        this.currentStepIndex = 1;
    }

    handleEditStep(event) {
        const step = event.detail?.step;
        if (step != null && step >= 0 && step <= 1) {
            this.currentStepIndex = step;
        }
    }

    handleConfirmSubmission(event) {
        const detail = event.detail || {};
        this.submissionStatusPending = detail.isPending === true;
        this.submissionPendingMessage = detail.message || null;
        if (!this.submissionStatusPending) {
            this.showToast('Success', 'Policy has been submitted', 'success');
        }
        this.currentStepIndex = 3;
    }

    handleSaveAndExit() {
        this.dispatchEvent(
            new CustomEvent('saveandexit', { detail: { policyId: this.policy.Id } })
        );
    }

    handleBackClick() {
        if (this.currentStepIndex > 0) {
            this.currentStepIndex--;
        } else {
            this.dispatchEvent(new CustomEvent('back'));
        }
    }

    // ── Billing Check ──────────────────────────────────

    async checkPolicyHasBilling() {
        try {
            this.policyHasBilling = await hasBillingRecord({ policyId: this.policy.Id });
        } catch (error) {
            this.policyHasBilling = false;
        }
    }

    // ── Toast & Error ──────────────────────────────────

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
        if (variant !== 'error') {
            this.clearError();
        }
    }

    showError(title, message) {
        if (this.errorTimeoutId) {
            clearTimeout(this.errorTimeoutId);
            this.errorTimeoutId = null;
        }

        this.errorTitle = title;
        this.errorMessage = message;

        this.errorTimeoutId = setTimeout(() => {
            this.clearError();
        }, 10000);
    }

    clearError() {
        this.errorMessage = null;
        this.errorTitle = null;
        if (this.errorTimeoutId) {
            clearTimeout(this.errorTimeoutId);
            this.errorTimeoutId = null;
        }
    }

    handleShowError(event) {
        const { title, message } = event.detail || {};
        this.showError(title || 'Error', message || 'An error occurred');
    }

    handleCloseError() {
        this.clearError();
    }

    extractErrorMessage(error) {
        if (!error) return 'An unknown error occurred';
        if (typeof error === 'string') return error;
        if (error.body?.pageErrors?.length > 0) {
            return error.body.pageErrors.map(e => e.message).join(' ');
        }
        if (error.body?.output?.errors?.length > 0) {
            return error.body.output.errors.map(e => e.message).join(' ');
        }
        if (error.body?.output?.fieldErrors) {
            const msgs = [];
            Object.values(error.body.output.fieldErrors).forEach(fieldErrors => {
                fieldErrors.forEach(err => msgs.push(err.message));
            });
            if (msgs.length > 0) return msgs.join(' ');
        }
        if (error.body?.message) return error.body.message;
        if (error.message) return error.message;
        return 'An unknown error occurred';
    }
}
