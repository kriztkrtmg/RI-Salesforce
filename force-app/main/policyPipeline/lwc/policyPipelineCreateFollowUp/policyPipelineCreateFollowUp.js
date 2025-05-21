import { LightningElement, api, track, wire } from 'lwc';
import followUpIconResource from "@salesforce/resourceUrl/RI_Follow_Up";
import getUserName from '@salesforce/apex/RI_Utils.getUserName';
import getPicklistLabels from '@salesforce/apex/RI_Utils.getPicklistLabels';

export default class PolicyPipelineCreateFollowUp extends LightningElement {
    @api selectedPolicies = [];
    @track formData = {
        priority: 'Normal', // Default value
        followUpDate: null,
        followUpMode: 'Call', // Default value
        description: ''
    };
    userName;
    
    // Values to exclude from Subject picklist
    excludedSubjectValues = ['Non-Renewal', 'Payment Due', 'Renewal'];
    
    // Properties to store the retrieved data
    subjectValues = [];
    priorityValues = [];
    

    // Get the picklist values for Subject and Priority
    @wire(getPicklistLabels, { sObjectName: 'Task', fieldApiNames: ['Subject', 'Priority'] })
    wiredPicklistValues({ error, data }) {
        if (data) {
            // Convert Subject picklist value-to-label map to array of options
            if (data.Subject) {
                this.subjectValues = Object.entries(data.Subject)
                    // Filter out excluded values
                    .filter(([value]) => !this.excludedSubjectValues.includes(value))
                    .map(([value, label]) => ({
                        label: label,
                        value: value
                    }));
            }
            
            // Convert Priority picklist value-to-label map to array of options
            if (data.Priority) {
                this.priorityValues = Object.entries(data.Priority).map(([value, label]) => ({
                    label: label,
                    value: value
                }));
            }
        } else if (error) {
            console.error('Error fetching picklist values:', error);
        }
    }

    @wire(getUserName)
    wiredUserName({ error, data }) {
        if (data) {
            this.userName = data;
        } else if (error) {
            console.error('Error fetching user name', error);
        }
    }
    
    connectedCallback() {
        this.formData.followUpDate = this.minDate;
    }
    
    followUpIcon = followUpIconResource;
    
    // Get the minimum date (today) for the date picker
    get minDate() {
        const today = new Date();
        const year = today.getFullYear();
        const month = String(today.getMonth() + 1).padStart(2, '0');
        const day = String(today.getDate()).padStart(2, '0');
        return `${year}-${month}-${day}`;
    }
    // Get the submit button label based on submission state
    get submitButtonLabel() {
        return this.isSubmitting ? 'Setting Follow-up...' : 'Set Follow-up';
    }
    
    // Options for picklists
    get priorityOptions() {
        if (this.priorityValues && this.priorityValues.length > 0) {
            return this.priorityValues.map(item => ({
                label: item.label,
                value: item.value,
                selected: this.formData.priority === item.value
            }));
        }
        return [];
    }
    
    get followUpModeOptions() {
        if (this.subjectValues && this.subjectValues.length > 0) {
            return this.subjectValues.map(item => ({
                label: item.label,
                value: item.value,
                selected: this.formData.followUpMode === item.value
            }));
        }
        return [];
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
    
    // Handle form submission - now dispatches an event instead of calling Apex directly
    handleSubmit() {
        // Validate required fields
        if (!this.validateForm()) {
            return;
        }
        // Dispatch event to parent component with form data
        const createFollowUpEvent = new CustomEvent('createfollowup', {
            detail: {
                ...this.formData
            }
        });
        
        this.dispatchEvent(createFollowUpEvent);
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
    
    // Close the modal
    closeModal() {
        this.dispatchEvent(new CustomEvent('closemodal'));
    }
    
}
