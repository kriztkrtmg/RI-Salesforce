import { LightningElement, api, track } from 'lwc';

export default class RiQuickCreateSubmissionDocuments extends LightningElement {
    @api account;
    @api policy;
    @api isInModal = false;
    @api hasBillingRecord = false;

    @track isSubmitting = false;

    /** Primary footer label on the document manager (matches Policy Billing step). */
    get documentsContinueLabel() {
        return 'Save & Continue';
    }

    handleDocumentsComplete() {
        try {
            this.isSubmitting = true;
            // New flow: no policy status update here; that happens on Confirmation page
            this.dispatchEvent(
                new CustomEvent('documentscomplete', {
                    detail: {
                        success: true,
                        message: 'Documents saved successfully'
                    }
                })
            );
        } catch (error) {
            console.error('Error completing documents step:', error);
            this.dispatchEvent(
                new CustomEvent('documentscomplete', {
                    detail: {
                        success: false,
                        error: this.extractErrorMessage(error)
                    }
                })
            );
        } finally {
            this.isSubmitting = false;
        }
    }

    handleBackClick() {
        this.dispatchEvent(new CustomEvent('backclick', { detail: {} }));
    }

    handleSaveAndExit() {
        this.dispatchEvent(new CustomEvent('saveandexit', { detail: {} }));
    }

    handleCompleteSubmission() {
        this.handleSaveAndContinue();
    }

    async handleSaveAndContinue() {
        try {
            const documentManager = this.template.querySelector('c-ri_document-manager');
            if (documentManager && typeof documentManager.validateDocuments === 'function') {
                const validation = documentManager.validateDocuments();
                if (!validation.isValid) {
                    this.dispatchEvent(new CustomEvent('showerror', {
                        bubbles: true,
                        composed: true,
                        detail: { title: 'Validation Error', message: validation.message }
                    }));
                    return;
                }
            }
            this.handleDocumentsComplete();
        } catch (error) {
            console.error('Error completing documents step:', error);
            this.dispatchEvent(new CustomEvent('showerror', {
                bubbles: true,
                composed: true,
                detail: {
                    title: 'Error',
                    message: 'Failed to complete documents: ' + this.extractErrorMessage(error)
                }
            }));
        }
    }

    extractErrorMessage(error) {
        if (!error) return 'An unknown error occurred';
        if (typeof error === 'string') return error;
        if (error.body?.pageErrors?.length > 0) {
            return error.body.pageErrors.map(e => e.message).join(', ');
        }
        if (error.body?.output?.errors?.length > 0) {
            return error.body.output.errors.map(e => e.message).join(', ');
        }
        if (error.body?.output?.fieldErrors) {
            const msgs = [];
            Object.values(error.body.output.fieldErrors).forEach(fieldErrors => {
                fieldErrors.forEach(err => msgs.push(err.message));
            });
            if (msgs.length > 0) return msgs.join(', ');
        }
        if (error.body?.message) return error.body.message;
        if (error.message) return error.message;
        return 'An unknown error occurred';
    }
}
