import { LightningElement, api, track } from 'lwc';
import { updateRecord } from 'lightning/uiRecordApi';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import BINDING_CONSENT_PROVIDED_FIELD from '@salesforce/schema/VRNA__Policy__c.Binding_Consent_Provided__c';

export default class RiQuickSubmissionDocuments extends LightningElement {
    @api account;
    @api policy;
    @api isInModal = false;
    @api hasBillingRecord = false; // Passed from parent to indicate if billing exists

    isProposalCreated = false;
    @track isSubmitting = false;
    
    // Binding Consent Modal
    @track showConsentModal = false;
    @track consentConfirmed = false; // Track if user clicked "I Agree"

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
            
            // Add binding consent if user confirmed
            if (this.consentConfirmed) {
                fields[BINDING_CONSENT_PROVIDED_FIELD.fieldApiName] = true;
            }
            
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
            
            // Reset consent flag so user has to confirm again on next attempt
            this.consentConfirmed = false;
            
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

    // Check if binding consent is required (Agency + Annual billing + billing record exists)
    // Consent popup only makes sense when billing is already created
    // If billing doesn't exist, policy goes to Pending status with a warning message
    get requiresBindingConsent() {
        return this.hasBillingRecord && 
               this.policy?.VRNA__Billing_Type__c === 'Agency' && 
               this.policy?.VRNA__Billing_Frequency__c === 'Annual';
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

            // Check if binding consent is required and not yet confirmed
            if (this.requiresBindingConsent && !this.consentConfirmed) {
                // Show consent modal before proceeding
                this.showConsentModal = true;
                return;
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

    // Binding Consent Modal Handlers
    handleConsentConfirmed(event) {
        // User confirmed consent, set flag and proceed with save
        this.consentConfirmed = true;
        this.showConsentModal = false;
        // Call handleSaveAndContinue again - this time it will proceed since consentConfirmed is true
        this.handleSaveAndContinue();
    }

    handleConsentCancelled() {
        // User cancelled consent, close modal and don't proceed
        this.consentConfirmed = false;
        this.showConsentModal = false;
        this.isSubmitting = false;
    }
}