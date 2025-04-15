import { LightningElement, api, track, wire } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import imageUrl from "@salesforce/resourceUrl/Thumbs_Up";
import { updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import EFFECTIVE_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Effective_Date__c';
import EXPIRATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';

export default class Ri_NewBusinessFlowLandingPage extends NavigationMixin(LightningElement) {
	@api policyId;
	isAddQuotes = false;
	isLaunchRater = false;
	@track isPopUpModal = false;
	@track proposalStatusOptions = [];
	addMore = false;
	imageUrl = imageUrl;
	exploreMarketsImageUrl = "https://s3.us-east-1.amazonaws.com/ri.sage-image/new_business/explore_markets_sample.png";

	// Track modal fields
    effectiveDate;
    expirationDate;
    
    handleStatusChange(event) {
		const selectedProposals = event.detail.selectedRows;
		const triggerStatuses = ['Received By Carrier', 'Denied By Carrier'];
	
		const filtered = selectedProposals.filter(
			proposal => triggerStatuses.includes(proposal.status)
		);
	
		if (filtered.length > 0) {
			this.handleGoToPopUpModal();
		} else {
			this.dispatchEvent(
				new ShowToastEvent({
					title: 'No Valid Status',
					message: 'Please select a quote with status "Received By Carrier" or "Denied By Carrier".',
					variant: 'warning'
				})
			);
		}
	}
	
	handleGoToPolicyPage() {
		window.open(`/${this.policyId}`, "_blank");
	}

	handleAddQuotes() {
		this.isAddQuotes = true;
	}

	handleLaunchRater() {
		this.isLaunchRater = true;
	}

	handleAddMore() {
		this.addMore = true;
	}

	handleGoToPopUpModal() {
		this.isPopUpModal = true;
	}

	closePopUpModal() {
		this.isPopUpModal = false;
	}

	handleEffectiveDateChange(event) {
        this.effectiveDate = event.target.value;
    }

    handleExpirationDateChange(event) {
        this.expirationDate = event.target.value;
    }

	async handleSave() {
		// Validate required fields
		if (!this.effectiveDate || !this.expirationDate) {
			this.dispatchEvent(
				new ShowToastEvent({
					title: 'Validation Error',
					message: 'Please fill in both Effective Date and Expiration Date.',
					variant: 'error'
				})
			);
			return;
		}
	
		if (!this.policyId) {
			this.dispatchEvent(
				new ShowToastEvent({
					title: 'Error',
					message: 'Policy ID is missing. Please check the component context.',
					variant: 'error'
				})
			);
			return;
		}

        try {
            const fields = {};
            fields[STATUS_FIELD.fieldApiName] = 'Quoting'; // Change status to Quoting
            fields[EFFECTIVE_DATE_FIELD.fieldApiName] = this.effectiveDate;
            fields[EXPIRATION_DATE_FIELD.fieldApiName] = this.expirationDate;
			fields['Id'] = this.policyId;

			const recordInput = { fields };
            await updateRecord(recordInput);

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: 'Policy updated successfully',
                    variant: 'success'
                })
            );

            this.closePopUpModal();
            this.handleGoToPolicyPage();
        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error updating record',
                    message: error.body.message,
                    variant: 'error'
                })
            );
        }
    }

    // Add event listener when component is connected
    connectedCallback() {
        this.template.addEventListener('statuschange', this.handleStatusChange.bind(this));
    }

    // Remove event listener when component is disconnected
    disconnectedCallback() {
        this.template.removeEventListener('statuschange', this.handleStatusChange.bind(this));
    }
}
