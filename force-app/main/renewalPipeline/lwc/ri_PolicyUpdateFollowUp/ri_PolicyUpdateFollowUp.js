import { LightningElement, api, track, wire } from 'lwc';
import getPicklistLabels from '@salesforce/apex/RI_Utils.getPicklistLabels';
import { logInteraction } from 'c/ri_PolicyPipelineUtils';

var DT = new Date();
const TODAY_DATE = `${DT.getFullYear()}-${String(DT.getMonth() + 1).padStart(2, "0")}-${String(DT.getDate()).padStart(2, "0")}`;

// Map pipeline type to the picklist field that holds the follow-up reason options
const REASON_FIELD_MAP = {
    new_business: 'NB_Policy_Follow_Up_Reason__c',
    cancellation: 'Cancellation_Policy_Follow_Up_Reason__c',
};
const DEFAULT_REASON_FIELD = 'Policy_Follow_Up_Reason__c';

export default class Ri_PolicyUpdateFollowUp extends LightningElement {
    @api selectedPolicies = [];
    @api isLoading;
    /**
     * Controls which set of follow-up fields to read/write.
     * Accepted values: 'new_business' | 'cancellation' | undefined (defaults to renewal)
     */
    @api pipelineType;
    @track policiesData = [];
    followUpReasonOptions = [];
    @track isPicklistLoading = true;
    @track validationError = '';
    todaysDate = TODAY_DATE;

    get reasonFieldApiName() {
        return REASON_FIELD_MAP[this.pipelineType] || DEFAULT_REASON_FIELD;
    }

    get modalTitle() {
        if (this.pipelineType === 'new_business') {
            return 'Update NB Follow-Up';
        }
        if (this.pipelineType === 'cancellation') {
            return 'Update Cancellation Follow-Up';
        }
        return 'Update Follow-Up';
    }

    connectedCallback() {
        if (this.selectedPolicies) {
            this.policiesData = this.selectedPolicies.map((policy) => ({
                policyId: policy.Id,
                displayName: policy.Name,
                currentFollowUpDate: this.getFollowUpDate(policy),
                currentFollowUpReason: this.getFollowUpReason(policy),
                newFollowUpDate: null,
                newFollowUpReason: this.getFollowUpReason(policy),
                currentFollowUpNote: this.getCurrentFollowUpNote(policy),
                newFollowUpNote: '',
                supersededPolicy: (policy?.VRNA__Status__c === 'Non-Renewed' && policy?.VRNA__Superseded_By__c)
                    ? policy?.VRNA__Superseded_By__c
                    : null,
                priorExpiredPolicy: (policy?.VRNA__Prior_Expired_Policy__c && policy?.VRNA__Prior_Expired_Policy__r?.VRNA__Status__c === 'Non-Renewed')
                    ? policy?.VRNA__Prior_Expired_Policy__c
                    : null,
                context: null,
                calculatedEffectiveDate: this.formatDate(this.getCalculatedEffectiveDate(policy)),
                isValid: true,
                validationMessage: '',
            }));
        }
    }

    @wire(getPicklistLabels, {
        sObjectName: 'VRNA__Policy__c',
        fieldApiNames: '$reasonFieldApiNames',
    })
    wiredPicklistValues({ data, error }) {
        if (data) {
            const fieldKey = this.reasonFieldApiName;
            const fieldData = data[fieldKey];
            if (fieldData) {
                this.followUpReasonOptions = Object.entries(fieldData).map(
                    ([label, value]) => ({
                        label: label,
                        value: value,
                    })
                );
            }
            this.isPicklistLoading = false;
        }
        if (error) {
            this.followUpReasonOptions = [];
            this.isPicklistLoading = false;
            console.error('Error fetching picklist values:', error);
        }
    }

    get reasonFieldApiNames() {
        return [this.reasonFieldApiName];
    }

    get showLoading() {
        return this.isLoading || this.isPicklistLoading;
    }

    get showContent() {
        return !this.isPicklistLoading;
    }
    
    handleFollowUpDate(event) {
        const policyId = event.target.dataset.policyId;
        const selectedDate = event.target.value;

        const policyIndex = this.policiesData.findIndex(
            (p) => p.policyId === policyId
        );

        if (policyIndex !== -1) {
            this.policiesData[policyIndex].newFollowUpDate = selectedDate;

            // Validate against today's date first
            const isBeforeToday = this.isDateBeforeToday(selectedDate);
            // const validation = this.validateFollowUpDates(this.policiesData[policyIndex]);

            if(isBeforeToday) {
                this.policiesData[policyIndex].isValid = false;
                this.policiesData[policyIndex].validationMessage = `Value must be ${this.formatDate(this.todaysDate)} or later.`;
            }
            //  else {
            //     this.policiesData[policyIndex].isValid = validation.isValid;
            //     this.policiesData[policyIndex].validationMessage = validation.message;
            // }

            // Update global error message
            if (!this.policiesData[policyIndex].isValid) {
                this.validationError = this.policiesData[policyIndex].validationMessage;
            } else if (!this.policiesData.some(p => !p.isValid)) {
                this.validationError = '';
            }

            this.policiesData = [...this.policiesData];
        }
    }

    isDateBeforeToday(dateString) {
        if (!dateString) return false;
        
        const selectedDate = new Date(dateString);
        const today = new Date(this.todaysDate);
        
        return selectedDate < today;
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

    handleFollowUpNote(event) {
        const policyId = event.target.dataset.policyId;
        const selectedNote = event.target.value;

        const policyIndex = this.policiesData.findIndex(
            (p) => p.policyId === policyId
        );

        if (policyIndex !== -1) {
            this.policiesData[policyIndex].newFollowUpNote = selectedNote;
            this.policiesData = [...this.policiesData];
        }
    }

    handleUpdateFollowUp() {
        try {
            const hasInvalidDates = this.policiesData.some(policy => !policy.isValid);
            if (hasInvalidDates) {
                this.validationError = 'Please ensure follow-up dates are before their respective effective dates.';
                return;
            };

            // Clear error if validation passes
            this.validationError = '';

            const selectedRecords = this.policiesData.map((policy) => ({
                policyId: policy.policyId,
                newFollowUpDate: policy.newFollowUpDate,
                newFollowUpReason: policy.newFollowUpReason,
                supersededPolicy: policy.supersededPolicy,
                priorExpiredPolicy: policy.priorExpiredPolicy,
                currentFollowUpNote: policy.currentFollowUpNote,
                newFollowUpNote: policy.newFollowUpNote,
                context: policy.context,
                fieldContext: this.pipelineType || null
            }));

            // Expand records: if supersededPolicy or priorExpiredPolicy exists, create a record for it
            // Explicitly introduced for Non-Renewed policies.
            const expandedData = selectedRecords.flatMap((policy) => {
                const records = [policy];
                
                if (policy.supersededPolicy) {
                    records.push({
                        policyId: policy.supersededPolicy,
                        newFollowUpDate: policy.newFollowUpDate,
                        newFollowUpReason: policy.newFollowUpReason,
                        supersededPolicy: policy.supersededPolicy,
                        priorExpiredPolicy: policy.priorExpiredPolicy,
                        currentFollowUpNote: policy.currentFollowUpNote,
                        newFollowUpNote: policy.newFollowUpNote,
                        context: 'child'
                    });
                }

                if (policy.priorExpiredPolicy) {
                    records.push({
                        policyId: policy.priorExpiredPolicy,
                        newFollowUpDate: policy.newFollowUpDate,
                        newFollowUpReason: policy.newFollowUpReason,
                        supersededPolicy: policy.supersededPolicy,
                        priorExpiredPolicy: policy.priorExpiredPolicy,
                        currentFollowUpNote: policy.currentFollowUpNote,
                        newFollowUpNote: policy.newFollowUpNote,
                        context: 'parent'
                    });
                }
                return records;
            });

            const filteredData = expandedData.reduce((uniqueData, current) => {
                const existingIndex = uniqueData.findIndex(item => item.policyId === current.policyId);
                
                if (existingIndex === -1) {
                    // No duplicate found, add it
                    uniqueData.push(current);
                } else {
                    const existing = uniqueData[existingIndex];                    
                    // Priority: parent > null > child
                    // Replace if current has higher priority than existing
                    if (current.context === 'parent') {
                        // Parent always wins, replace existing
                        uniqueData[existingIndex] = current;
                    } else if (current.context === null && existing.context === 'child') {
                        // Null context replaces child context
                        uniqueData[existingIndex] = current;
                    }
                    // If current is 'child', don't replace (lowest priority)
                }
                return uniqueData;
            }, []);

            this.dispatchEvent(
                new CustomEvent('updatefollowup', {
                    detail: {
                        updateFollowUpData: filteredData,
                    },
                })
            );

            logInteraction({ actionName: 'Follow-up Updated', description: 'Follow-up updated successfully: ', numberOfRecords: this.policiesData.length });
        }
        catch (error) {
            console.error('Error updating follow up.', error);
            this.validationError = 'An error occurred while updating follow-up details. Please try again.';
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

    get isButtonDisabled() {
        return this.policiesData.some(policy =>
            !policy.newFollowUpDate || !policy.newFollowUpReason || !policy.isValid);
    }

    getFollowUpDate(policy) {
        if (this.pipelineType === 'new_business') {
            return policy?.NB_Policy_Follow_Up_Date__c
                ? this.formatDate(policy.NB_Policy_Follow_Up_Date__c)
                : '';
        }
        if (this.pipelineType === 'cancellation') {
            return policy?.Cancellation_Policy_Follow_Up_Date__c
                ? this.formatDate(policy.Cancellation_Policy_Follow_Up_Date__c)
                : '';
        }
        // Default: renewal — reads from superseding policy when Non-Renewed
        return (policy?.VRNA__Status__c === 'Non-Renewed' && policy?.VRNA__Superseded_By__c)
            ? (policy?.VRNA__Superseded_By__r?.Policy_Follow_Up_Date__c
                ? this.formatDate(policy?.VRNA__Superseded_By__r?.Policy_Follow_Up_Date__c) : "")
            : (policy?.Policy_Follow_Up_Date__c ? this.formatDate(policy?.Policy_Follow_Up_Date__c) : "");
    }

    getFollowUpReason(policy) {
        if (this.pipelineType === 'new_business') {
            return policy?.NB_Policy_Follow_Up_Reason__c || null;
        }
        if (this.pipelineType === 'cancellation') {
            return policy?.Cancellation_Policy_Follow_Up_Reason__c || null;
        }
        return (policy?.VRNA__Status__c === 'Non-Renewed' && policy?.VRNA__Superseded_By__c)
            ? (policy?.VRNA__Superseded_By__r?.Policy_Follow_Up_Reason__c || null)
            : (policy?.Policy_Follow_Up_Reason__c || null);
    }

    getCurrentFollowUpNote(policy) {
        if (this.pipelineType === 'new_business') {
            return policy?.NB_Policy_Follow_Up_Notes__c || '';
        }
        if (this.pipelineType === 'cancellation') {
            return policy?.Cancellation_Policy_Follow_Up_Notes__c || '';
        }
        return policy?.Policy_Follow_Up_Notes__c || '';
    }

    getCalculatedEffectiveDate(policy) {
        if (policy?.VRNA__Status__c === 'Non-Renewed') {
            if (policy?.VRNA__Superseded_By__c && policy?.VRNA__Superseded_By__r?.VRNA__Effective_Date__c) {
                return policy?.VRNA__Superseded_By__r?.VRNA__Effective_Date__c;
            } else {
                return policy?.VRNA__Expiration_Date__c;
            }
        } else {
            if (policy?.VRNA__Effective_Date__c) {
                return policy?.VRNA__Effective_Date__c;
            } else if (policy?.VRNA__Prior_Expired_Policy__r?.VRNA__Status__c === 'Non-Renewed' &&  policy?.VRNA__Prior_Expired_Policy__r?.VRNA__Expiration_Date__c) {
                return policy?.VRNA__Prior_Expired_Policy__r?.VRNA__Expiration_Date__c;
            } else {
                return null;
            }
        }
    }

    validateFollowUpDates(policy) {
        if (!policy.newFollowUpDate || !policy.calculatedEffectiveDate) {
            return { isValid: true, message: '' };
        }

        const followUpDate = new Date(policy.newFollowUpDate);
        const effectiveDate = new Date(policy.calculatedEffectiveDate);

        // Allow follow-up date up to 30 days after calculated effective date
        const maxAllowedDate = new Date(effectiveDate);
        maxAllowedDate.setDate(maxAllowedDate.getDate() + 30);

        if (followUpDate >= maxAllowedDate) {
            return {
                isValid: false,
                message: `Follow-up date cannot exceed ${this.formatDate(maxAllowedDate.toISOString().split('T')[0])}.`
            }
        }

        return { isValid: true, message: '' };
    }

    get policiesWithNotes() {
        return this.policiesData
            .filter(policy => policy.currentFollowUpNote && policy.currentFollowUpNote.trim().length > 0)
            .map(policy => ({
                policyId: policy.policyId,
                displayName: policy.displayName,
                formattedNotes: this.formatNotesForDisplay(policy.currentFollowUpNote)
            }));
    }

    formatNotesForDisplay(notesText) {
        if (!notesText) return [];
        
        return notesText
            .split('|||')
            .filter(line => line.trim())
            .map((line, index) => ({
                id: `note-${index}`,
                text: line
            }));
    }
}