import { LightningElement, api} from 'lwc';
import followUpIconResource from "@salesforce/resourceUrl/RI_Follow_Up";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class PolicyPipelineMarkAsLost extends LightningElement {
    followUpIcon = followUpIconResource;
    @api selectedPolicies = [];
    
    // Hardcoded lost reason options
    lostReasonOptions = [
        { label: 'Price too high', value: 'Price too high' },
        { label: 'Coverage inadequate', value: 'Coverage inadequate' },
        { label: 'Competitor chosen', value: 'Competitor chosen' },
        { label: 'Not interested', value: 'Not interested' },
        { label: 'Timing not right', value: 'Timing not right' },
        { label: 'Insufficient documentation', value: 'Insufficient documentation' },
        { label: 'Does not meet underwriting guidelines', value: 'Does not meet underwriting guidelines' },
        { label: 'Other', value: 'Other' }
    ];

    // Transform selected policies into form data structure
    get policiesWithLostData() {
        if (!this.selectedPolicies) return [];
        
        return this.selectedPolicies.map(policy => ({
            id: policy.Id,
            displayName: policy.Name,
            lostReason: '', // Default empty
            nextXDate: null, // Default empty
            detailedLostReason: '', // Default empty
        }));
    }
    
    get selectedPoliciesCount() {
        return this.selectedPolicies ? this.selectedPolicies.length : 0;
    }
    
    get selectedPoliciesLabel() {
        const count = this.selectedPoliciesCount;
        return count === 1 ? '1 prospect selected' : `${count} prospects selected`;
    }

    // Handle lost reason selection
    handleLostReasonChange(event) {
        const policyId = event.target.dataset.policyId;
        const selectedValue = event.detail.value;
        
        // Update the internal data structure
        const policyData = this.policiesWithLostData.find(p => p.id === policyId);
        if (policyData) {
            policyData.lostReason = selectedValue;
        }

        console.log(`Policy ${policyId} lost reason changed to: ${selectedValue}`);
    }

    // Handle next X-date change
    handleNextDateChange(event) {
        const policyId = event.target.dataset.policyId;
        const selectedDate = event.target.value;
        
        // Update the internal data structure
        const policyData = this.policiesWithLostData.find(p => p.id === policyId);
        if (policyData) {
            policyData.nextXDate = selectedDate;
        }

        console.log(`Policy ${policyId} next X-date changed to: ${selectedDate}`);
    }

    // Handle mark as lost action
    handleMarkAsLost() {
        try {
            // Validate that all policies have a lost reason selected
            const incompletePolicies = this.policiesWithLostData.filter(p => !p.lostReason);
            
            if (incompletePolicies.length > 0) {
                // Show error for missing lost reasons
                this.showToast('Error', 'Please select a lost reason for all policies.', 'error');
                return;
            }

            // Prepare data for submission
            const lostPoliciesData = this.policiesWithLostData.map(policy => ({
                policyId: policy.id,
                lostReason: policy.lostReason,
                nextXDate: policy.nextXDate || null
            }));

            console.log('Submitting lost policies data:', lostPoliciesData);

            // Dispatch event with the data
            this.dispatchEvent(new CustomEvent('markaslost', {
                detail: {
                    lostPoliciesData: lostPoliciesData
                }
            }));

            // Close modal after successful submission
            this.closeModal();

        } catch (error) {
            console.error('Error marking policies as lost:', error);
            this.showToast('Error', 'An error occurred while marking policies as lost.', 'error');
        }
    }

    // Close the modal
    closeModal() {
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    // Helper method to show toast messages
    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
        });
        this.dispatchEvent(evt);
    }
}
