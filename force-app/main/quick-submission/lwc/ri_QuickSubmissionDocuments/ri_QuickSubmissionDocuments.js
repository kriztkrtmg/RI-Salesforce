import { LightningElement, api, track } from 'lwc';
import { createRecord, updateRecord } from 'lightning/uiRecordApi';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';

export default class RiQuickSubmissionDocuments extends LightningElement {
    @api account;
    @api policy;

    isProposalCreated = false;
    @track isSubmitting = false;

    async handleDocumentsComplete() {
        try {
            this.isSubmitting = true;
            if(!this.isProposalCreated) {
                await this.createProposedCarrier();
                this.isProposalCreated = true;
            }

            const updatedPolicy = await this.updatePolicyStatusToWritten();
            this.dispatchEvent(
                new CustomEvent('documentscomplete', {
                    detail: {
                        success: true,
                        message: 'Submission completed successfully',
                        policy: updatedPolicy,
                        account: this.account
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
            const fields = {
                Id: this.policy.Id,
                [STATUS_FIELD.fieldApiName]: 'Written (Sold)'
            };

            const result = await updateRecord({ fields });

            const updatedPolicy = { ...this.policy, VRNA__Status__c: 'Written (Sold)', Id: result.id };
            return updatedPolicy;
        } catch (error) {
            // Fallback to "Pending" status
            const fallbackFields = {
                Id: this.policy.Id,
                [STATUS_FIELD.fieldApiName]: 'Pending'
            };

            const fallbackResult = await updateRecord({ fields: fallbackFields });
            const fallbackPolicy = { ...this.policy, VRNA__Status__c: 'Pending', Id: fallbackResult.id };
            return fallbackPolicy;
        }
    }

    handleBackClick() {
        // Dispatch back click event to parent
        this.dispatchEvent(new CustomEvent('backclick', {
            detail: {}
        }));
    }
}