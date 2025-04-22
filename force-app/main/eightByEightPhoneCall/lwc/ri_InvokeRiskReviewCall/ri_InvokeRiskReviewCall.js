import { LightningElement, api, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import initiatePhoneCallToCustomer from "@salesforce/apex/RI_EightByEightCallController.initiatePhoneCallToCustomer";
import { getRecord } from "lightning/uiRecordApi";

export default class RiskReviewCall extends LightningElement {
	@api recordId; // Policy Id from the record page
	@track callPurpose;
	@track isLoading = false;
	@track showConfirmation = false;
	@track errorMessage;
	@track contactNumber;
	@track accountName;
	@track riskReviewCallAttempted;

	// Wire the policy record to get additional information
	@wire(getRecord, {
		recordId: "$recordId",
		fields: [
			"VRNA__Policy__c.VRNA__Account__r.Name",
			"VRNA__Policy__c.VRNA__Account__r.Normalized_Phone_Number__c",
			"VRNA__Policy__c.Risk_Review_Contact_Attempted__c"
		]
	})
	policyRecord({ error, data }) {
		if (data) {
			this.contactNumber = data.fields.VRNA__Account__r.value.fields.Normalized_Phone_Number__c.value;
			this.accountName = data.fields.VRNA__Account__r.value.fields.Name.value;
			this.riskReviewCallAttempted = data.fields.Risk_Review_Contact_Attempted__c.value;
			this.errorMessage = undefined;
		} else if (error) {
			this.errorMessage = this.extractErrorMessage(error);
			this.dispatchEvent(
				new ShowToastEvent({
					title: "Error loading policy data",
					message: this.errorMessage,
					variant: "error"
				})
			);
		}
	}

	// Handle click on the call button
	handleCallClick() {
		this.showConfirmation = true;
	}

	// Cancel the call confirmation
	handleCancel() {
		this.showConfirmation = false;
	}

	// Confirm and initiate the call
	handleConfirm() {
		this.isLoading = true;
		this.callPurpose = "Risk Review Call";

		initiatePhoneCallToCustomer({ recordId: this.recordId, callPurpose: this.callPurpose })
			.then(() => {
				this.dispatchEvent(
					new ShowToastEvent({
						title: "Call Initiated",
						message:
							"Risk review call has been initiated successfully. Please switch to your 8x8 application to handle the call.",
						variant: "success"
					})
				);
				this.isLoading = false;
			})
			.catch((error) => {
				this.errorMessage = this.extractErrorMessage(error);
				this.dispatchEvent(
					new ShowToastEvent({
						title: "Error",
						message: this.errorMessage,
						variant: "error"
					})
				);
				this.isLoading = false;
			})
			.finally(() => {
				this.showConfirmation = false;
			});
	}

	// Extract error message from various error types
	extractErrorMessage(error) {
		let message = "Unknown error";

		if (error) {
			// UI API read errors
			if (Array.isArray(error.body)) {
				message = error.body.map((e) => e.message).join(", ");
			}
			// UI API DML, Apex and network errors
			else if (error.body && typeof error.body.message === "string") {
				message = error.body.message;
			}
			// JS errors
			else if (typeof error.message === "string") {
				message = error.message;
			}
			// Last fallback to statusText
			else if (error.statusText) {
				message = error.statusText;
			}
		}

		return message;
	}

	// Check if phone number is available
	get phoneAvailable() {
		return this.contactNumber && this.contactNumber.trim() !== "";
	}
}
