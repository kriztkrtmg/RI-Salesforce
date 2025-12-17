import { LightningElement, api, wire, track } from 'lwc';
import followUpIconResource from '@salesforce/resourceUrl/RI_Follow_Up';
import getPicklistLabels from '@salesforce/apex/RI_Utils.getPicklistLabels';
import { logInteraction } from 'c/ri_PolicyPipelineUtils';

export default class Ri_PolicyPipelineMarkAsLost extends LightningElement {
    followUpIcon = followUpIconResource;
    @api selectedPolicies = [];
    @api isLoading = false;
    @api pipelineType;
    @track policiesData = [];
    lostReasonOptions = [];

    connectedCallback() {
        if (this.selectedPolicies) {
            this.policiesData = this.selectedPolicies.map((policy) => ({
                policyId: policy.Id,
                displayName: policy.Name,
                expirationDate: policy.VRNA__Expiration_Date__c,
                lostReason: '',
                nextXDate: null,
                detailedLostReason: '',
            }));
        }
    }

    @wire(getPicklistLabels, {
        sObjectName: 'VRNA__Policy__c',
        fieldApiNames: ['Lost_Reason__c'],
    })
    wiredPicklistValues({ data, error }) {
        if (data) {
            this.lostReasonOptions = Object.entries(data.Lost_Reason__c).map(
                ([label, value]) => ({
                    label: label,
                    value: value,
                })
            );
        }
        if (error) {
            this.lostReasonOptions = [];
            console.error('Error fetching picklist values:', error);
        }
    }

    handleLostReasonChange(event) {
        const policyId = event.target.dataset.policyId;
        const selectedValue = event.detail.value;

        const policyIndex = this.policiesData.findIndex(
            (p) => p.policyId === policyId
        );
        if (policyIndex !== -1) {
            this.policiesData[policyIndex].lostReason = selectedValue;
            this.policiesData = [...this.policiesData];
        }
    }

    handleNextDateChange(event) {
        const policyId = event.target.dataset.policyId;
        const selectedDate = event.target.value;

        const policyIndex = this.policiesData.findIndex(
            (p) => p.policyId === policyId
        );
        if (policyIndex !== -1) {
            this.policiesData[policyIndex].nextXDate = selectedDate;
            this.policiesData = [...this.policiesData];
        }
    }

    handleDetailedReasonChange(event) {
        const policyId = event.target.dataset.policyId;
        const detailedReason = event.target.value;

        const policyIndex = this.policiesData.findIndex(
            (p) => p.policyId === policyId
        );
        if (policyIndex !== -1) {
            this.policiesData[policyIndex].detailedLostReason = detailedReason;
            this.policiesData = [...this.policiesData];
        }
    }
    handleMarkAsLost() {
        try {
            const lostPoliciesData = this.policiesData.map((policy) => ({
                policyId: policy.policyId,
                lostReason: policy.lostReason,
                nextXDate: policy.nextXDate,
                detailedLostReason: policy.detailedLostReason,
                howCouldThisPolicyHaveBeenSaved:
                    policy.howCouldThisPolicyHaveBeenSaved,
                pipelineType: this.pipelineType,
            }));
            this.dispatchEvent(
                new CustomEvent('markaslost', {
                    detail: {
                        lostPoliciesData: lostPoliciesData,
                    },
                })
            );
            logInteraction({ actionName: 'Policy Marked as Lost', description: 'Policy marked as lost and NextX date set.', numberOfRecords: this.policiesData.length });
            this.closeModal();
        } catch (error) {
            console.error('Error marking policies as lost:', error);
        }
    }

    closeModal() {
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    get minDate() {
        const today = new Date();
        const year = today.getFullYear();
        const month = String(today.getMonth() + 1).padStart(2, '0');
        const day = String(today.getDate()).padStart(2, '0');
        return `${year}-${month}-${day}`;
    }
    get isButtonDisabled() {
        // Check if any policy has empty required fields
        const isRequiredFieldsEmpty = this.policiesData.some(
            (policy) =>
                !policy.lostReason ||
                !policy.detailedLostReason ||
                policy.lostReason.trim() === '' ||
                policy.detailedLostReason.trim() === ''
        );

        // Check if any policy needs X-date but doesn't have it
        // If expiration date is empty, then next X-date is required
        const isXDateRequiredButMissing = this.policiesData.some(
            (policy) => !policy.expirationDate && !policy.nextXDate
        );

        // Check if any policy has invalid next X-date (before today)
        const hasInvalidNextXDate = this.policiesData.some((policy) => {
            if (policy.nextXDate) {
                const nextXDate = new Date(policy.nextXDate);
                const minDateObj = new Date(this.minDate);
                return nextXDate < minDateObj;
            }
            return false;
        });

        return (
            isRequiredFieldsEmpty ||
            isXDateRequiredButMissing ||
            hasInvalidNextXDate ||
            this.isLoading
        );
    }
}
