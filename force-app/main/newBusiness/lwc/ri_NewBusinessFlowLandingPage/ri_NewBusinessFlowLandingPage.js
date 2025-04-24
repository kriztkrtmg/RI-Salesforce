import { LightningElement, api, track } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import imageUrl from "@salesforce/resourceUrl/Thumbs_Up";
import { updateRecord } from 'lightning/uiRecordApi';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import EFFECTIVE_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Effective_Date__c';
import EXPIRATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';

export default class Ri_NewBusinessFlowLandingPage extends NavigationMixin(LightningElement) {
    @api policyId;
    @api effectiveDate;
	@track quoteId;

    isAddQuotes = false;
    isLaunchRater = false;
    @track isPopUpModal = false;
    @track isSaving = false;
    addMore = false;
    imageUrl = imageUrl;
    exploreMarketsImageUrl = "https://s3.us-east-1.amazonaws.com/ri.sage-image/new_business/explore_markets_sample.png";
    effectiveDate;
    expirationDate;
	hasValidStatus;
    hasQuoteSelected = false;

    handleGoToPolicyPage() {
        window.open(`/${this.policyId}`, "_blank");
    }

	handleGoToPopUpModal() {
		if (this.hasValidStatus && this.hasQuoteSelected)  {
			this.isPopUpModal = true;
		} 
        else if (!this.hasQuoteSelected) {
			this.showToast(
				'Warning', 
				'Please select at least one quote to be quoted ',
				'warning'
			);
        }
        else {
			this.showToast(
				'Invalid Status', 
				'Only quotes with "Received from Carrier" or "Denied by Carrier" status can be quoted.',
				'warning'
			);
		}
    }

    handleAddQuotes() {
        this.isAddQuotes = true;
        this.isLaunchRater = false;
    }

    handleLaunchRater() {
        this.isLaunchRater = true;
        this.isAddQuotes = false;
    }

    handleAddMore() {
        this.addMore = true;
    }

    closePopUpModal() {
        this.isPopUpModal = false;
    }

    handleEffectiveDateChange(event) {
        this.effectiveDate = event.detail.value;
    }

    handleExpirationDateChange(event) {
        this.expirationDate = event.detail.value;
    }

	handleNotify(event) {
        try {
            // Safely extract detail with defaults
            const listOfObjects = Array.isArray(event.detail) ? event.detail : 
                                (event.detail ? [event.detail] : []);

            const triggerStatuses = ['Received from Carrier', 'Denied by Carrier'];
        
            if(listOfObjects.length > 0) {
                this.hasQuoteSelected = true;
            } 
            else {
                this.hasQuoteSelected = false;
                this.hasValidStatus = false;
            }
            for (const item of listOfObjects) {
                if (!item) continue;
                
                if (item.Status__c && triggerStatuses.includes(item.Status__c)) {
                    this.hasValidStatus = true;
                    break;
                }
            }
            
        } catch (error) {
            console.error('An error occurred while handling the notification process::', error);
            console.error('Stack trace for debugging:', error.stack);
            this.showToast('Status Change Error', 'We encountered an issue while updating the status. Please try again later.', 'error');
        }
    }

    validateFields() {
        let isValid = true;
        let missingFields = [];
        this.resetFieldErrors();
    
        if (!this.effectiveDate) {
            isValid = false;
            missingFields.push("Effective Date");
        }
    
        if (!this.expirationDate) {
            isValid = false;
            missingFields.push("Expiration Date");
        }

        if (!isValid) {
            this.showToast(
                "Error",
                `Please fill in the following fields: ${missingFields.join(", ")}`,
                "error"
            );
            return false;
        }
    
        return true;
    }

    async handleSave() {
        if (this.isSaving) return;

		await Promise.resolve();
        
        if (!this.validateFields()) return;
    
        this.isSaving = true;
        
        try {
            await updateRecord({
                fields: {
                    [STATUS_FIELD.fieldApiName]: 'Quoting',
                    [EFFECTIVE_DATE_FIELD.fieldApiName]: this.effectiveDate,
                    [EXPIRATION_DATE_FIELD.fieldApiName]: this.expirationDate,
                    Id: this.policyId
                }
            });
    
            this.showToast('Success', 'Policy updated successfully', 'success');
            this.closePopUpModal();
            this.handleGoToPolicyPage();
        } catch (error) {
            console.error('Error saving policy:', error);
            this.showToast('Error', error.body?.message || 'Failed to update policy', 'error');
        } finally {
            this.isSaving = false;
        }
    }

    showToast(title, message, variant, mode = 'dismissible') {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
            mode: mode
        });
        this.dispatchEvent(event);
    }

    resetFieldErrors() {
        // Reset lightning-input fields
        const fields = this.template.querySelectorAll("lightning-input");
        fields.forEach((field) => {
            field.setCustomValidity("");
			field.reportValidity(); // Reset field validity
        });
    }
}
