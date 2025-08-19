import { LightningElement, track, api } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { NavigationMixin } from 'lightning/navigation';

export default class Ri_Quick_Submission extends NavigationMixin(LightningElement) {
    @api recordId;
    
    @track currentStepIndex = 0;
    @track isLoading = false;
    
    @track account = null;
    @track policy = null;
    @track billingData = null;
    @track documents = null;

    get currentStep() {
        return this.allSteps[this.currentStepIndex];
    }
    
    get currentStepName() {
        return this.currentStep?.name || '';
    }
    
    get currentStepDescription() {
        return this.currentStep?.description || '';
    }
    
    get showBackButton() {
        return this.currentStepIndex > 0;
    }
    
    get showNextButton() {
        return this.currentStepIndex < this.allSteps.length - 1;
    }
    
    get isStepCAO() {
        return this.currentStepIndex === 0;
    }
    
    get isStepBilling() {
        return this.currentStepIndex === 1;
    }
    
    get isStepDocuments() {
        return this.currentStepIndex === 2;
    }

    handleCAOComplete(event) {
        this.account = event.detail.account;
        this.policy = event.detail.policy;
        
        this.currentStepIndex = 1; // Move to Billing step
    }

    handleBillingComplete(event) {
        const billingData = event.detail;

        this.billingData = billingData;
        this.currentStepIndex = 2; // Move to Documents step
        this.showToast("Success", "Billing information saved successfully", "success");
    }
    
    handleDocumentsComplete(event) {
        const { policy, documents } = event.detail;

        this.policy = policy;
        this.documents = documents;

        this.showToast("Success", "Policy submitted successfully.", "success");

        this.navigateToPolicyPage();
    }

    navigateToPolicyPage() {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.policy.Id,
                objectApiName: 'VRNA__Policy__c',
                actionName: 'view'
            }
        });
    }

    handleBackClick() {
        if (this.currentStepIndex > 0) {
            this.currentStepIndex = this.currentStepIndex - 1;
        }
    }
    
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
    
    getStepById(stepId) {
        return this.allSteps.find(step => step.id === stepId);
    }
}