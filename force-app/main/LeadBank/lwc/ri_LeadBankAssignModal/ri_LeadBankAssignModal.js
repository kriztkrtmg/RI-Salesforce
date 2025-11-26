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
    @api assignType;
    
    @track selectedUserId;
    @track isLoading = false;
    @track assignWindowDate; // Date picker for assign window
    @track leadDetails = {};
    @track error = null;
    errorTimeout = null;
    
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
        this.clearError();
    }

    async handleAssign() {
        this.clearError();
        
        if (!this.selectedUserId) {
            this.setError('Please select a user to assign the lead to');
            return;
        }

        // Validate assign window date
        if (!this.assignWindowDate) {
            this.setError('Please select an assign window date');
            return;
        }

        const today = new Date();
        today.setHours(0, 0, 0, 0);
        const assignDate = new Date(this.assignWindowDate);
        assignDate.setHours(0, 0, 0, 0);
        
        if (assignDate < today) {
            this.setError('Assign window date must be today or in the future');
            return;
        }

        this.isLoading = true;
        try {
            // Validate all required parameters before calling Apex
            if (!this.recordId || !this.selectedUserId || !this.assignType) {
                this.setError('Missing required assignment parameters');
                this.isLoading = false;
                return;
            }

            // Build params object matching Apex AssignLeadParams class
            const params = {
                policyId: this.recordId,
                assignedToUserId: this.selectedUserId,
                assignWindowDate: this.assignWindowDate || null,
                assignType: this.assignType
            };
            
            // Wrap in params object for @AuraEnabled method with single complex object parameter
            await assignLead({ params: params });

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
            const errorMessage = error.body?.message || error.message || 'Failed to assign lead';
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

    get isAssignDisabled() {
        return this.isLoading || !this.selectedUserId || !this.assignWindowDate;
    }

    get today() {
        return new Date().toISOString().split('T')[0];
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
                targetPremium: this.actionRow.targetPremium
            };
            
            // Load existing Assign Window date if available (for re-assign)
            if (this.actionRow.assignedWindow) {
                // Convert date to YYYY-MM-DD format for date input
                const dateValue = new Date(this.actionRow.assignedWindow);
                if (!isNaN(dateValue.getTime())) {
                    this.assignWindowDate = dateValue.toISOString().split('T')[0];
                }
            }
            
            // Load existing assigned user if available (for re-assign)
            if (this.actionRow.assignedTo) {
                this.selectedUserId = this.actionRow.assignedTo;
            }
        }
    }

    handleAssignWindowDateChange(event) {
        this.assignWindowDate = event.target.value;
        this.clearError();
    }

    handleCancel() {
        this.clearError();
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}

