import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import followUpIconResource from "@salesforce/resourceUrl/RI_Follow_Up";

export default class PolicyPipelineCreateFollowUp extends LightningElement {
    @api selectedPolicies = [];
    @track formData = {
        assignedTo: '',
        priority: 'Medium', // Default value
        followUpDate: null,
        followUpMode: 'Call', // Default value
        notes: ''
    };
    
    followUpIcon = followUpIconResource;
    
    // Get the minimum date (today) for the date picker
    get minDate() {
        const today = new Date();
        const year = today.getFullYear();
        const month = String(today.getMonth() + 1).padStart(2, '0');
        const day = String(today.getDate()).padStart(2, '0');
        return `${year}-${month}-${day}`;
    }
    
    // Options for picklists
    get priorityOptions() {
        return [
            { label: 'High', value: 'High', selected: this.formData.priority === 'High' },
            { label: 'Medium', value: 'Medium', selected: this.formData.priority === 'Medium' },
            { label: 'Low', value: 'Low', selected: this.formData.priority === 'Low' }
        ];
    }
    
    get followUpModeOptions() {
        return [
            { label: 'Call', value: 'Call', selected: this.formData.followUpMode === 'Call' },
            { label: 'Email', value: 'Email', selected: this.formData.followUpMode === 'Email' },
            { label: 'Meeting', value: 'Meeting', selected: this.formData.followUpMode === 'Meeting' },
            { label: 'Other', value: 'Other', selected: this.formData.followUpMode === 'Other' }
        ];
    }
    
    get selectedPoliciesCount() {
        return this.selectedPolicies ? this.selectedPolicies.length : 0;
    }
    
    get selectedPoliciesLabel() {
        const count = this.selectedPoliciesCount;
        return count === 1 ? '1 prospect selected' : `${count} prospects selected`;
    }
    
    // Handle form field changes
    handleInputChange(event) {
        const field = event.target.dataset.field || event.target.name;
        const value = event.target.value;
        
        this.formData = {
            ...this.formData,
            [field]: value
        };
    }
    
    // Handle form submission
    handleSubmit() {
        // Validate required fields
        if (!this.validateForm()) {
            return;
        }
        
        // Here you would typically make an Apex call to save the follow-up
        console.log('Form data to submit:', this.formData);
        console.log('Selected policies:', this.selectedPolicies);
        
        // Show success toast
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: 'Follow-up scheduled successfully',
                variant: 'success'
            })
        );
        
        // Close the modal
        this.closeModal();
    }
    
    // Validate the form
    validateForm() {
        const inputFields = this.template.querySelectorAll('.required-field');
        let isValid = true;
        
        inputFields.forEach(field => {
            if (!field.value) {
                field.reportValidity();
                isValid = false;
            }
        });
        
        return isValid;
    }
    
    // Skip and close the modal
    handleSkip() {
        this.closeModal();
    }
    
    // Close the modal
    closeModal() {
        this.dispatchEvent(new CustomEvent('closemodal'));
    }
}
