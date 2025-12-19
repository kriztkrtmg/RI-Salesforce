import { LightningElement, api, track } from 'lwc';
import { createRecord, updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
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
            if(!this.isProposalCreated) {
                await this.createProposedCarrier();
                this.isProposalCreated = true;
            }

            const statusUpdate = await this.updatePolicyStatusToWritten();
            this.dispatchEvent(
                new CustomEvent('documentscomplete', {
                    detail: {
                        success: true,
                        message: 'Submission completed successfully',
                        statusUpdate: statusUpdate // Only pass the status, not the full policy
                    }
                })
            );
        } catch (error) {
            console.error('Failed to update policy status:', error);
            this.dispatchEvent(
                new CustomEvent('documentscomplete', {
                    detail: {
                        success: false,
                        error: error?.body?.message || error?.message || 'Final submission failed',
                    },
                })
            );
        } finally {
            this.isSubmitting = false;
        }
    }

    async createProposedCarrier() {
        try {
        if (!this.policy || !this.policy.Id) {
            console.error('Missing policy for Proposed Carrier');
            throw new Error('Missing policy for Proposed Carrier');
        }

        const fields = {
            Policy__c: this.policy.Id,
            Carrier_Name__c: this.policy?.VRNA__Issuing_Carrier__r?.Id || this.policy?.VRNA__Issuing_Carrier__c || '',
            Status__c: 'Won',
            Premium__c: this.policy?.VRNA__Initial_Premium_Amount__c || null,
            Policy_Term__c: this.policy?.Policy_Term__c || null,
        };

            await createRecord({ apiName: 'Proposed_Carrier__c', fields });
        } catch (error) {
            console.warn('Failed to create proposed carrier:', error);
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
            
            // Return only the status change
            return { status: 'Pending' };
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
                    this.showToast('Validation Error', validation.message, 'error');
                    return;
                }
            }

            // Proceed with completion logic
            await this.handleDocumentsComplete();
        } catch (error) {
            console.error('Error completing submission:', error);
            this.showToast('Error', 'Failed to complete submission: ' + (error.body?.message || error.message), 'error');
        }
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title,
            message,
            variant
        });
        this.dispatchEvent(event);
        
        // Dispatch error event to parent to show inline error banner
        if (variant === 'error') {
            this.dispatchEvent(new CustomEvent('showerror', {
                bubbles: true,
                composed: true,
                detail: { title, message }
            }));
        }
    }
}