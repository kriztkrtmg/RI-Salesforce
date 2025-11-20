/**
 * @description       : Modal component for claiming leads
 * @author            : Sumee
 * @group             : Lead Bank
 */
import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import claimLead from '@salesforce/apex/RI_LeadBankPipelineController.claimLead';

export default class Ri_LeadBankClaimModal extends LightningElement {
    @api recordId;
    @api actionRow;
    
    @track isLoading = false;
    @track leadDetails = {};
    
    get formattedEffectiveDate() {
        if (!this.leadDetails.effectiveDate) {
            return '';
        }
        try {
            const date = new Date(this.leadDetails.effectiveDate);
            return date.toLocaleDateString('en-US', {
                year: 'numeric',
                month: 'short',
                day: '2-digit'
            });
        } catch (e) {
            return this.leadDetails.effectiveDate;
        }
    }

    async handleClaim() {
        this.isLoading = true;
        try {
            // Claim the lead by updating both Lead_Assigned_To__c and OwnerId to current user
            await claimLead({
                policyId: this.recordId
            });

            this.showToast('Success', 'Lead claimed successfully!', 'success');
            
            // Dispatch success event to parent
            this.dispatchEvent(new CustomEvent('claimsuccess', {
                detail: {
                    policyId: this.recordId
                }
            }));

            // Close modal
            this.dispatchEvent(new CustomEvent('closemodal'));
        } catch (error) {
            this.showToast('Error', 'Failed to claim lead: ' + (error.body?.message || error.message), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    connectedCallback() {
        // Initialize lead details from actionRow
        if (this.actionRow) {
            this.leadDetails = {
                accountName: this.actionRow.accountName,
                policyName: this.actionRow.Name,
                policyType: this.actionRow.policyType,
                riskState: this.actionRow.riskState,
                effectiveDate: this.actionRow.Effective_Date__c,
                referralSource: this.actionRow.ReferralSource,
                targetPremium: this.actionRow.targetPremium
            };
        }
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}

