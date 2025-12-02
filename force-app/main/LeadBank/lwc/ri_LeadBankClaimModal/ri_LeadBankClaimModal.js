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
    @track error = null;
    errorTimeout = null;
    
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

    get formattedAssignWindow() {
        if (!this.leadDetails.assignedWindow) {
            return '';
        }
        try {
            const date = new Date(this.leadDetails.assignedWindow);
            return date.toLocaleDateString('en-US', {
                year: 'numeric',
                month: 'short',
                day: '2-digit'
            });
        } catch (e) {
            return this.leadDetails.assignedWindow;
        }
    }

    get formattedTargetPremium() {
        if (!this.leadDetails.targetPremium) {
            return '';
        }
        try {
            const amount = parseFloat(this.leadDetails.targetPremium);
            return new Intl.NumberFormat('en-US', {
                style: 'currency',
                currency: 'USD',
                minimumFractionDigits: 0,
                maximumFractionDigits: 0
            }).format(amount);
        } catch (e) {
            return this.leadDetails.targetPremium;
        }
    }

    async handleClaim() {
        this.clearError();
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
            const errorMessage = error.body?.message || error.message || 'Failed to claim lead';
            this.setError(errorMessage);
        } finally {
            this.isLoading = false;
        }
    }

    setError(message) {
        this.error = message;
        // Auto-clear error after 7 seconds
        if (this.errorTimeout) {
            clearTimeout(this.errorTimeout);
        }
        this.errorTimeout = setTimeout(() => {
            this.clearError();
        }, 7000);
        
        // Scroll to top to show error
        this.scrollToTop();
    }

    clearError() {
        this.error = null;
        if (this.errorTimeout) {
            clearTimeout(this.errorTimeout);
            this.errorTimeout = null;
        }
    }

    scrollToTop() {
        const modalContent = this.template.querySelector('.modal-content');
        if (modalContent) {
            modalContent.scrollTop = 0;
        }
    }

    connectedCallback() {
        // Clear any previous errors
        this.clearError();
        
        // Initialize lead details from actionRow
        if (this.actionRow) {
            this.leadDetails = {
                accountName: this.actionRow.accountName,
                policyName: this.actionRow.Name,
                policyType: this.actionRow.policyType,
                riskState: this.actionRow.riskState,
                effectiveDate: this.actionRow.Effective_Date__c,
                referralSource: this.actionRow.ReferralSource,
                targetPremium: this.actionRow.targetPremium,
                department: this.actionRow.department,
                assignedWindow: this.actionRow.assignedWindow
            };
        }
    }

    handleCancel() {
        this.clearError();
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}