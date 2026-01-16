import { LightningElement, api, track } from 'lwc';
import { createRecord, updateRecord } from 'lightning/uiRecordApi';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';

export default class RiQuickSubmissionDocuments extends LightningElement {
    @api account;
    @api policy;
    @api isInModal = false;

    isProposalCreated = false;
    @track isSubmitting = false;

    async handleDocumentsComplete() {
        try {
            this.isSubmitting = true;

            const statusUpdate = await this.updatePolicyStatusToWritten();
            
            // Check if there was a validation error that moved policy to Pending
            if (statusUpdate.errorMessage) {
                this.dispatchEvent(
                    new CustomEvent('documentscomplete', {
                        detail: {
                            success: true,
                            message: statusUpdate.errorMessage,
                            statusUpdate: { status: statusUpdate.status },
                            isPending: true // Flag to indicate it's in Pending due to validation error
                        }
                    })
                );
            } else {
                // Successfully moved to Written (Sold)
                this.dispatchEvent(
                    new CustomEvent('documentscomplete', {
                        detail: {
                            success: true,
                            message: 'Submission completed successfully',
                            statusUpdate: statusUpdate
                        }
                    })
                );
            }
        } catch (error) {
            console.error('Failed to update policy status:', error);
            const errorMessage = this.extractErrorMessage(error);
            this.dispatchEvent(
                new CustomEvent('documentscomplete', {
                    detail: {
                        success: false,
                        error: errorMessage,
                    },
                })
            );
        } finally {
            this.isSubmitting = false;
        }
    }



    async updatePolicyStatusToWritten() {

        try {
            // Try to update to "Written (Sold)" first
            // Include billing company to preserve it during status update
            const fields = {
                Id: this.policy.Id,
                [STATUS_FIELD.fieldApiName]: 'Written (Sold)',
                'VRNA__Billing_Company__c': this.policy.VRNA__Billing_Company__c
            };
            await updateRecord({ fields });

            // Return only the status change, parent will update its policy object
            return { status: 'Written (Sold)' };
        } catch (error) {
            console.error('Failed to update policy status:', error);
            
            // Fallback to "Pending" status
            const fallbackFields = {
                Id: this.policy.Id,
                [STATUS_FIELD.fieldApiName]: 'Pending',
                'VRNA__Billing_Company__c': this.policy.VRNA__Billing_Company__c
            };

            await updateRecord({ fields: fallbackFields });
            
            // Return status as Pending with the error message to show to user
            return { 
                status: 'Pending',
                errorMessage: this.extractErrorMessage(error)
            };
        }
    }

    handleBackClick() {
        // Dispatch back click event to parent
        this.dispatchEvent(new CustomEvent('backclick', {
            detail: {}
        }));
    }

    handleCompleteSubmission() {
        // This is called from ri_DocumentManager's Complete Submission button
        this.handleSaveAndContinue();
    }

    async handleSaveAndContinue() {
        try {
            // Validate documents first
            const documentManager = this.template.querySelector('c-ri_document-manager');
            if (documentManager && typeof documentManager.validateDocuments === 'function') {
                const validation = documentManager.validateDocuments();
                if (!validation.isValid) {
                    // Show error banner only, no toast
                    this.dispatchEvent(new CustomEvent('showerror', {
                        bubbles: true,
                        composed: true,
                        detail: { title: 'Validation Error', message: validation.message }
                    }));
                    return;
                }
            }

            // Proceed with completion logic
            await this.handleDocumentsComplete();
        } catch (error) {
            console.error('Error completing submission:', error);
            const errorMessage = this.extractErrorMessage(error);
            // Show error banner only, no toast
            this.dispatchEvent(new CustomEvent('showerror', {
                bubbles: true,
                composed: true,
                detail: { 
                    title: 'Error', 
                    message: 'Failed to complete submission: ' + errorMessage
                }
            }));
        }
    }

    /**
     * Extracts error message from various Apex error formats
     * @param {Object} error - The error object from Apex
     * @returns {string} The extracted error message
     */
    extractErrorMessage(error) {
        if (!error) {
            return 'An unknown error occurred';
        }

        // If error is a string, return it
        if (typeof error === 'string') {
            return error;
        }

        // Check for page-level errors (validation rules)
        if (error.body?.pageErrors?.length > 0) {
            return error.body.pageErrors.map(e => e.message).join(', ');
        }

        // Check for output errors (DML errors)
        if (error.body?.output?.errors?.length > 0) {
            return error.body.output.errors.map(e => e.message).join(', ');
        }

        // Check for field-level errors
        if (error.body?.output?.fieldErrors) {
            const fieldErrorMessages = [];
            Object.values(error.body.output.fieldErrors).forEach(fieldErrors => {
                fieldErrors.forEach(err => fieldErrorMessages.push(err.message));
            });
            if (fieldErrorMessages.length > 0) {
                return fieldErrorMessages.join(', ');
            }
        }

        // Standard error message from Apex
        if (error.body?.message) {
            return error.body.message;
        }

        // JavaScript error message
        if (error.message) {
            return error.message;
        }

        // Last fallback
        return 'An unknown error occurred';
    }
}