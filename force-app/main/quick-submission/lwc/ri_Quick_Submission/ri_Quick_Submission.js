import { LightningElement, track, api } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";

export default class Ri_Quick_Submission extends LightningElement {
    @api recordId; // Optional: if launched from a record context
    
    @track currentStepIndex = 0; // Index-based instead of number-based
    @track isLoading = false;
    
    @track caoData = null;
    @track billingData = null;
    @track accountId = null;
    @track policyId = null;
    @track lob = null;

    @track uploadedFiles = [];
    
    // Accepted file formats
    get acceptedFormats() {
        return ['.pdf', '.docx', '.png', '.jpg', '.jpeg'];
    }
    
    // Named steps array
    get allSteps() {
        return [
            { 
                id: 'cao', 
                name: "CAO", 
                description: "Contact, Account & Opportunities/Policies",
                component: 'ri-quick-submission-cao',
                stepClass: this.getStepClass(0),
                isCompleted: this.currentStepIndex > 0,
                isCurrent: this.currentStepIndex === 0
            },
            { 
                id: 'billing', 
                name: "Billing", 
                description: "Billing Information & Payment Details",
                component: 'ri-quick-submission-billing',
                stepClass: this.getStepClass(1),
                isCompleted: this.currentStepIndex > 1,
                isCurrent: this.currentStepIndex === 1
            },
            { 
                id: 'documents', 
                name: "Documents", 
                description: "Upload Supporting Documents",
                component: 'ri-quick-submission-documents',
                stepClass: this.getStepClass(2),
                isCompleted: this.currentStepIndex > 2,
                isCurrent: this.currentStepIndex === 2
            }
        ];
    }
    
    get currentStep() {
        return this.allSteps[this.currentStepIndex];
    }
    
    get currentStepName() {
        return this.currentStep?.name || '';
    }
    
    get currentStepDescription() {
        return this.currentStep?.description || '';
    }
    
    get showStepIndicator() {
        return this.currentStepIndex > 0;
    }
    
    get showBackButton() {
        return this.currentStepIndex > 0;
    }
    
    get showNextButton() {
        return this.currentStepIndex < this.allSteps.length - 1;
    }
    
    get isStepCAO() {
        console.log('isStepCAO', this.currentStepIndex);
        return this.currentStepIndex === 0;
    }
    
    get isStepBilling() {
        return this.currentStepIndex === 1;
    }
    
    get isStepDocuments() {
        return this.currentStepIndex === 2;
    }
    
    get isPersonal() {
        return this.lob === 'Personal';
    }
    
    get isCommercial() {
        return this.lob === 'Commercial';
    }
    
    // Handle CAO step completion
    handleCAOComplete(event) {
        const { lob, isValid, formData } = event.detail;
        
        this.lob = lob;
        this.caoData = formData;
        
        if (isValid) {
            this.currentStepIndex = 1; // Move to Billing step
            this.showToast("Success", "CAO information saved successfully", "success");
        }
    }
    
    // Handle Billing step completion
    handleBillingComplete(event) {
        const { isValid, billingData } = event.detail;
        
        if (isValid) {
            this.billingData = billingData;
            this.currentStepIndex = 2; // Move to Documents step
            this.showToast("Success", "Billing information saved successfully", "success");
        }
    }
    
    // Handle Documents step completion
    handleDocumentsComplete(event) {
        const { isValid, documentsData } = event.detail;
        
        if (isValid) {
            this.isLoading = true;
            
            // Simulate final processing
            setTimeout(() => {
                this.isLoading = false;
                this.showToast("Success", "Quick Submission completed successfully!", "success");
                
                // Close the modal or navigate away
                this.dispatchEvent(new CustomEvent('submissioncomplete', {
                    detail: {
                        accountId: this.accountId,
                        policyId: this.policyId,
                        lob: this.lob,
                        caoData: this.caoData,
                        billingData: this.billingData,
                        documentsData: documentsData
                    }
                }));
            }, 2000);
        }
    }
    
    // Handle back button clicks
    handleBackClick() {
        if (this.currentStepIndex > 0) {
            this.currentStepIndex = this.currentStepIndex - 1;
        }
    }
    
    // Handle step navigation
    handleStepClick(event) {
        const stepId = event.currentTarget.dataset.step;
        const stepIndex = this.allSteps.findIndex(step => step.id === stepId);
        
        // Only allow navigation to completed steps or next step
        if (stepIndex <= this.currentStepIndex || stepIndex === this.currentStepIndex + 1) {
            this.currentStepIndex = stepIndex;
        }
    }
    
    // Handle file upload
    handleFileUpload(event) {
        const files = event.detail.files;
        this.uploadedFiles = files;
        this.showToast("Success", `${files.length} file(s) uploaded successfully`, "success");
    }
    

    
    // Handle close
    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }
    
    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
    
    // Get step CSS class based on status
    getStepClass(stepIndex) {
        let baseClass = 'step-item';
        if (stepIndex < this.currentStepIndex) {
            return `${baseClass} completed`;
        } else if (stepIndex === this.currentStepIndex) {
            return `${baseClass} active`;
        } else {
            return `${baseClass} pending`;
        }
    }
    
    // Get step by ID
    getStepById(stepId) {
        return this.allSteps.find(step => step.id === stepId);
    }
}