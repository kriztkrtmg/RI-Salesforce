/**
 * @description       : Modal component for assigning leads to users
 * @author            : Sumee
 * @group             : Lead Bank
 */
import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import assignLead from '@salesforce/apex/RI_LeadBankPipelineController.assignLead';

export default class Ri_LeadBankAssignModal extends LightningElement {
    @api recordId;
    @api actionRow;
    
    @track selectedUserId;
    @track isLoading = false;
    @track assignWindowDate; // Date picker for assign window
    @track leadDetails = {};
    
    get accountManagerFilterCriteria() {
        return {
            criteria: [
                {
                    fieldPath: "IsActive",
                    operator: "eq",
                    value: true
                }
            ],
            filterLogic: "1"
        };
    }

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


    handleUserSelect(event) {
        const userId = event.detail.recordId;
        if (userId) {
            this.selectedUserId = userId;
        } else {
            this.selectedUserId = null;
        }
    }

    async handleAssign() {
        if (!this.selectedUserId) {
            this.showToast('Error', 'Please select a user to assign the lead to', 'error');
            return;
        }

        // Validate and calculate assign window days from date picker
        if (!this.assignWindowDate) {
            this.showToast('Error', 'Please select an assign window date', 'error');
            return;
        }

        const today = new Date();
        today.setHours(0, 0, 0, 0);
        const assignDate = new Date(this.assignWindowDate);
        assignDate.setHours(0, 0, 0, 0);
        
        if (assignDate < today) {
            this.showToast('Error', 'Assign window date must be today or in the future', 'error');
            return;
        }

        const diffTime = assignDate - today;
        const assignWindowDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));

        this.isLoading = true;
        try {
            await assignLead({
                policyId: this.recordId,
                assignedToUserId: this.selectedUserId,
                assignWindowDays: assignWindowDays
            });

            this.showToast('Success', 'Lead assigned successfully!', 'success');
            
            // Dispatch success event to parent
            this.dispatchEvent(new CustomEvent('assignsuccess', {
                detail: {
                    policyId: this.recordId,
                    assignedToUserId: this.selectedUserId
                }
            }));

            // Close modal
            this.dispatchEvent(new CustomEvent('closemodal'));
        } catch (error) {
            this.showToast('Error', 'Failed to assign lead: ' + (error.body?.message || error.message), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    get isAssignDisabled() {
        return this.isLoading || !this.selectedUserId;
    }

    get today() {
        return new Date().toISOString().split('T')[0];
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

    handleAssignWindowDateChange(event) {
        this.assignWindowDate = event.target.value;
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}

