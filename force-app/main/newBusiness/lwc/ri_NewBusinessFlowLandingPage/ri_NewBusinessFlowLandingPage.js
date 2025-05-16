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
    @api fullAccountName;
    @api policyType;

    isAddQuotes = false;
    isLaunchRater = false;
    @track isPopUpModal = false;
    @track isSaving = false;
    @track quoteId;
    addMore = false;
    imageUrl = imageUrl;
    effectiveDate;
    expirationDate;
	hasValidStatus;
    hasQuoteSelected = false;
    showMarketAccess = true;
    @track isProposalModal = false;
    @track proposedDate = '';
    @track proposalComments = '';
    @track fileName = '';
    @track selectedQuotes = [];

    handleGoToPolicyPage() {
        window.open(`/${this.policyId}`, "_blank");
    }

	handleGoToPopUpModal() {
        // Assume selected quotes are stored in this.selectedQuotes (set by handleNotify or similar)
        const listOfObjects = this.selectedQuotes || [];
        const quotingTriggerStatuses = ['Received from Carrier', 'Denied by Carrier'];
        const proposalTriggerStatuses = ['Proposed to Insured', 'Rejected by Insured', 'Won'];
        let hasQuotingStatus = false;
        let hasProposalStatus = false;

        for (const item of listOfObjects) {
            if (!item) continue;
            if (quotingTriggerStatuses.includes(item.Status__c)) {
                hasQuotingStatus = true;
            }
            if (proposalTriggerStatuses.includes(item.Status__c)) {
                hasProposalStatus = true;
            }
        }

        if (hasProposalStatus) {
            this.isProposalModal = true;
            this.isPopUpModal = false;
        } else if (hasQuotingStatus) {
            this.isPopUpModal = true;
            this.isProposalModal = false;
        } else if (!this.hasQuoteSelected) {
            this.showToast(
                'Warning',
                'Please select at least one quote to be quoted ',
                'warning'
            );
        }
    }

    handleAddQuotes() {
        this.isAddQuotes = true;
        this.isLaunchRater = false;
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
            this.selectedQuotes = listOfObjects;
            this.hasQuoteSelected = listOfObjects.length > 0;
        } catch (error) {
            console.error('An error occurred while handling the notification process::', error);
            console.error('Stack trace for debugging:', error.stack);
            this.showToast('Status Change Error', 'We encountered an issue while updating the status. Please try again later.', 'error');
        }
    }

    async updatePolicyStatus(newStatus) {
        try {
            await updateRecord({
                fields: {
                    [STATUS_FIELD.fieldApiName]: newStatus,
                    Id: this.policyId
                }
            });
            this.showToast('Success', `Policy status updated to ${newStatus}`, 'success');
        } catch (error) {
            console.error('Error updating policy status:', error);
            this.showToast('Error', error.body?.message || 'Failed to update policy status', 'error');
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

    // to conditionally show Market Access
	get showMarketAccessSection() {
		return this.showMarketAccess && !this.isAddQuotes;
	}

    handleProposedDateChange(event) {
        this.proposedDate = event.detail.value;
    }

    handleProposalCommentsChange(event) {
        this.proposalComments = event.detail.value;
    }

    handleFileChange(event) {
		const file = event.target.files[0];
		if (file) {
			this.fileName = file.name;
			this.fileData = file;
			this.fileExtension = file.name.split(".").pop();
			this.isFileUploadedDisabled = !this.fileData;
		}
	}

    closeProposalModal() {
        this.isProposalModal = false;
    }
    
    async handleProposalSave() {
        // Validate required fields
        let missingFields = [];
        if (!this.effectiveDate) missingFields.push('Effective Date');
        if (!this.expirationDate) missingFields.push('Expiration Date');
        // If files are uploaded, Proposed Date is required
        if (this.fileData && !this.proposedDate) {
            missingFields.push('Proposed Date (required when uploading files)');
        }
        if (missingFields.length > 0) {
            this.showToast('Error', `Please fill in the following fields: ${missingFields.join(', ')}`, 'error');
            return;
        }
        // Update policy status to 'Proposal' and prefill dates
        try {
            await updateRecord({
                fields: {
                    [STATUS_FIELD.fieldApiName]: 'Proposal',
                    [EFFECTIVE_DATE_FIELD.fieldApiName]: this.effectiveDate,
                    [EXPIRATION_DATE_FIELD.fieldApiName]: this.expirationDate,
                    Id: this.policyId
                }
            });
            this.showToast('Success', 'Policy updated successfully', 'success');
            this.isProposalModal = false;
            this.handleGoToPolicyPage();
        } catch (error) {
            console.error('Error saving policy:', error);
            this.showToast('Error', error.body?.message || 'Failed to update policy', 'error');
        }
    }
}