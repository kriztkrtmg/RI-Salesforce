import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import getPolicyData from '@salesforce/apex/SubmitToUnderwritersController.getPolicyData';
import createUnderwritingSubmission from '@salesforce/apex/SubmitToUnderwritersController.createUnderwritingSubmission';

export default class SubmitToUnderwritersModal extends LightningElement {
    @api recordId;
    @track isLoading = false;
    @track showModal = true;

    // Form data - Add your specific fields here
    @track formData = {
        // Business Information
        insuredName: '',
        dba: '',
        federalTaxId: '',
        // Add more fields as needed
        
        // Address Information
        billingStreet: '',
        billingCity: '',
        billingState: '',
        billingZip: '',
        
        // Additional Information
        submissionReason: '',
        targetPremium: ''
    };

    connectedCallback() {
        this.loadPolicyData();
    }

    async loadPolicyData() {
        this.isLoading = true;
        try {
            const policyData = await getPolicyData({ policyId: this.recordId });
            this.prefillFormData(policyData);
        } catch (error) {
            console.error('Error loading policy data:', error);
            this.showToast('Error', 'Failed to load policy data', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    prefillFormData(policyData) {
        if (policyData) {
            // Map policy/account data to form fields
            this.formData = {
                ...this.formData,
                insuredName: policyData.VRNA__Account__r?.Name || '',
                // Add more field mappings as needed
            };
        }
    }

    handleInputChange(event) {
        const field = event.target.dataset.field;
        const value = event.target.value;
        this.formData = { ...this.formData, [field]: value };
    }

    handleSubmit() {
        if (!this.validateForm()) {
            return;
        }
        this.isLoading = true;
        this.createSubmission();
    }

    async createSubmission() {
        try {
            const submissionData = {
                policyId: this.recordId,
                ...this.formData
            };

            await createUnderwritingSubmission({ submissionData: submissionData });
            
            this.showToast('Success', 'Underwriting submission created successfully', 'success');
            this.closeModal();
        } catch (error) {
            console.error('Error creating submission:', error);
            this.showToast('Error', 'Failed to create underwriting submission', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    validateForm() {
        // Add your validation logic here
        const requiredFields = ['insuredName', 'federalTaxId', 'submissionReason'];
        
        let isValid = true;
        const inputs = this.template.querySelectorAll('lightning-input, lightning-textarea');
        
        inputs.forEach(input => {
            if (requiredFields.includes(input.dataset.field)) {
                input.reportValidity();
                if (!input.checkValidity()) {
                    isValid = false;
                }
            }
        });

        if (!isValid) {
            this.showToast('Error', 'Please fill in all required fields', 'error');
        }

        return isValid;
    }

    closeModal() {
        this.showModal = false;
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(evt);
    }
}