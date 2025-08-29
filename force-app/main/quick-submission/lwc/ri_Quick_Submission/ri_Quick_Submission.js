import { LightningElement, track, api } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { NavigationMixin } from 'lightning/navigation';

export default class Ri_Quick_Submission extends NavigationMixin(LightningElement) {
    @api recordId;
    
    @track currentStepIndex = 0;
    
    @track account = null;
    @track policy = null;
    @track documents = null;
    
    get isStepCAO() {
        return this.currentStepIndex === 0;
    }
    
    get isStepBilling() {
        return this.currentStepIndex === 1;
    }
    
    get isStepDocuments() {
        return this.currentStepIndex === 2;
    }

    get isStepSummary() {
        return this.currentStepIndex === 3;
    }

    handleCAOComplete(event) {
        this.account = event.detail.account;
        this.policy = event.detail.policy;
        
        this.currentStepIndex = 1; // Move to Billing step
    }

    handleBillingComplete(event) {
        const billingData = event.detail;
        this.policy = {
            ...this.policy,
            ...billingData
        };
        
        this.currentStepIndex = 2; // Move to Documents step
        this.showToast("Success", "Billing information saved successfully", "success");
    }
    
    handleBackClick() {
        if (this.currentStepIndex > 0) {
            this.currentStepIndex--;
        }
    }
    
    handleDocumentsComplete(event) {
        const { success, message, error, policy, account } = event.detail;

        if (success) {
            if (policy) {
                this.policy = policy;
            }
            if (account) {
                this.account = account;
            }
            
            this.showToast("Success", message, "success");
            this.currentStepIndex = 3;
        } else {
            this.showToast("Error", "Failed to submit policy: " + error, "error");
        }
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }

    handleShowToast(event) {
        const { title, message, variant } = event.detail;
        this.showToast(title, message, variant);
    }
}