import { LightningElement, api, track } from 'lwc';
import { createRecord, updateRecord } from 'lightning/uiRecordApi';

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
                        account: this.account,
                    },
                })
            );
        } catch (error) {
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
        if (!this.policy || !this.policy.Id) {
            throw new Error('Missing policy for Proposed Carrier');
        }

        const fields = {
            Policy__c: this.policy.Id,
            Carrier_Name__c:
                this.policy?.VRNA__Issuing_Carrier__r?.Name || this.policy?.VRNA__Issuing_Carrier__c || '',
            Status__c: 'Won',
            Premium__c: this.policy?.VRNA__Initial_Premium_Amount__c || null,
            Policy_Term__c: this.policy?.Policy_Term__c || null,
        };

        await createRecord({ apiName: 'Proposed_Carrier__c', fields });
    }

    async updatePolicyStatusToWritten() {
        const fields = {
            Id: this.policy.Id,
            VRNA__Status__c: 'Written (Sold)'
        };
        const result = await updateRecord({ fields });
        return { ...this.policy, VRNA__Status__c: 'Written (Sold)', Id: result.id };
    }
} 