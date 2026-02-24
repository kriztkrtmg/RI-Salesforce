import { LightningElement, api, track } from 'lwc';
import { updateRecord } from 'lightning/uiRecordApi';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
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
            // NOTE: Do NOT save binding consent here - consent should only be saved
            // when policy successfully moves to "Written (Sold)" status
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
        console.log('Complete Submission button clicked');
        // This is called from ri_DocumentManager's Complete Submission button
        this.handleSaveAndContinue();
    }

    // Check if Agency Billing
    get isAgencyBilling() {
        return this.policy?.VRNA__Billing_Type__c === 'Agency';
    }

    async handleSaveAndContinue() {
        try {

            console.log('handleSaveAndContinue called');
            // Validate documents first
            const documentManager = this.template.querySelector('c-ri_document-manager');
            console.log('documentManager', documentManager);
            if (documentManager && typeof documentManager.validateDocuments === 'function') {
                const validation = documentManager.validateDocuments();
                console.log('validation result', validation);

                if (!validation.isValid) {
                    console.log('validation failed', validation.message);
                    // Show error banner only, no toast
                    this.dispatchEvent(new CustomEvent('showerror', {
                        bubbles: true,
                        composed: true,
                        detail: { title: 'Validation Error', message: validation.message }
                    }));
                    return;
                }
            }

            console.log('Passed validation');

            // Agency billing: move policy to Pending and direct agent to Policy page for binding consent
            if (this.isAgencyBilling) {
                const pendingMessage = 'Agency billing policies must be finalized from the Policy page after binding consent is captured.';
                this.isSubmitting = true;
                try {
                    await updateRecord({
                        fields: {
                            Id: this.policy.Id,
                            [STATUS_FIELD.fieldApiName]: 'Pending',
                            'VRNA__Billing_Company__c': this.policy.VRNA__Billing_Company__c
                        }
                    });
                    this.dispatchEvent(
                        new CustomEvent('documentscomplete', {
                            detail: {
                                success: true,
                                message: pendingMessage,
                                statusUpdate: { status: 'Pending' },
                                isPending: true
                            }
                        })
                    );
                } catch (err) {
                    console.error('Failed to move Agency policy to Pending:', err);
                    this.dispatchEvent(new CustomEvent('showerror', {
                        bubbles: true,
                        composed: true,
                        detail: {
                            title: 'Error',
                            message: this.extractErrorMessage(err) || 'Failed to update policy status.'
                        }
                    }));
                } finally {
                    this.isSubmitting = false;
                }
                return;
            }

            console.log('Calling handleDocumentsComplete');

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