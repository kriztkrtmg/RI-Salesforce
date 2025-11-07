import { LightningElement, api, track, wire } from 'lwc';
import getPicklistLabels from '@salesforce/apex/RI_Utils.getPicklistLabels';
import { logInteraction } from 'c/ri_PolicyPipelineUtils';

export default class Ri_PolicyUpdateFollowUp extends LightningElement {
    @api selectedPolicies = [];
    @api isLoading = false;
    @track policiesData = [];

    connectedCallback() {
        if (this.selectedPolicies) {
            this.policiesData = this.selectedPolicies.map((policy) => ({
                policyId: policy.Id,
                displayName: policy.Name,
                currentFollowUpDate: policy?.Policy_Follow_Up_Date__c ? this.formatDate(policy?.Policy_Follow_Up_Date__c) : "",
                currentFollowUpReason: policy.Policy_Follow_Up_Reason__c,
                newFollowUpDate: null,
                newFollowUpReason: null,
            }));
        }
    }

    @wire(getPicklistLabels, {
        sObjectName: 'VRNA__Policy__c',
        fieldApiNames: ['Policy_Follow_Up_Reason__c'],
    })
    wiredPicklistValues({ data, error }) {
        if (data) {
            this.followUpReasonOptions = Object.entries(data.Policy_Follow_Up_Reason__c).map(
                ([label, value]) => ({
                    label: label,
                    value: value,
                })
            );
        }
        if (error) {
            this.followUpReasonOptions = [];
            console.error('Error fetching picklist values:', error);
        }
    }

    handleFollowUpDate(event) {
        const policyId = event.target.dataset.policyId;
        const selectedDate = event.target.value;

        const policyIndex = this.policiesData.findIndex(
            (p) => p.policyId === policyId
        );

        if (policyIndex !== -1) {
            this.policiesData[policyIndex].newFollowUpDate = selectedDate;
            this.policiesData = [...this.policiesData];
        }
    }

    handleFollowUpReason(event) {
        const policyId = event.target.dataset.policyId;
        const selectedReason = event.target.value;

        const policyIndex = this.policiesData.findIndex(
            (p) => p.policyId === policyId
        );

        if (policyIndex !== -1) {
            this.policiesData[policyIndex].newFollowUpReason = selectedReason;
            this.policiesData = [...this.policiesData];
        }
    }

    handleUpdateFollowUp() {
        try {
            const updateFollowUpData = this.policiesData.map((policy) => ({
                policyId: policy.policyId,
                newFollowUpDate: policy.newFollowUpDate,
                newFollowUpReason: policy.newFollowUpReason,
            }));
            this.dispatchEvent(
                new CustomEvent('updatefollowup', {
                    detail: {
                        updateFollowUpData: updateFollowUpData,
                    },
                })
            );
            logInteraction({ actionName: 'Follow-up Updated', description: 'Follow-up updated successfully: ', numberOfRecords: this.policiesData.length });
            this.closeModal();
        }
        catch (error) {
            console.error('Error updating follow up.', error);
        }
    }

    closeModal() {
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    formatDate(dateString) {
		if (!dateString) return "";

		return new Date(dateString + 'T00:00:00').toLocaleDateString('en-US', {
			year: 'numeric',
			month: 'short',
			day: '2-digit'
		});
	}
}