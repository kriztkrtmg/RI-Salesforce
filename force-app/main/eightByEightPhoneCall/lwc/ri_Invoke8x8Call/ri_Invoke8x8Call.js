// riskReviewCall.js
import { LightningElement, api, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import initiatePhoneCallToCustomer from "@salesforce/apex/RI_EightByEightCallController.initiatePhoneCallToCustomer";
import { getRecord } from "lightning/uiRecordApi";

const FIELDS = [
	"VRNA__Policy__c.VRNA__Account__r.Name",
	"VRNA__Policy__c.VRNA__Account__r.Normalized_Phone_Number__c",
	"VRNA__Policy__c.VRNA__Status__c"
];

export default class EightByEightCall extends LightningElement {
	@api recordId;
	@track isLoading = false;
	@track showConfirmation = false;
	@track contactNumber;
	@track accountName;
	@track policyStatus;
	@track callPurpose;
	@track errorMessage;

	callPurposeOptions = [
		{ label: "Quoting", value: "Quoting Call" },
		{ label: "Proposal", value: "Proposal Call" },
		{ label: "Risk Review", value: "Risk Review Call" },
		{ label: "Renewal Review", value: "Renewal Review Call" },
		{ label: "Cancellation", value: "Cancellation Call" },
		{ label: "Others", value: "Others Call" }
	];

	@wire(getRecord, { recordId: "$recordId", fields: FIELDS })
	policyRecord({ error, data }) {
		if (data) {
			this.contactNumber = data.fields.VRNA__Account__r.value.fields.Normalized_Phone_Number__c.value;
			this.accountName = data.fields.VRNA__Account__r.value.fields.Name.value;
			this.policyStatus = data.fields.VRNA__Status__c.value;
			this.prefillCallPurpose();
		} else if (error) {
			this.errorMessage = this.extractErrorMessage(error);
			this.showToast("Error loading policy data", this.errorMessage, "error");
		}
	}

	prefillCallPurpose() {
		const status = this.policyStatus?.toLowerCase() || "";

		if (status.includes("quoting")) {
			this.callPurpose = "Quoting Call";
		} else if (status.includes("proposal")) {
			this.callPurpose = "Proposal Call";
		} else if (status.includes("renewal")) {
			this.callPurpose = "Renewal Review Call";
		} else if (status.includes("cancel")) {
			this.callPurpose = "Cancellation Call";
		} else {
			this.callPurpose = "Others Call";
		}
	}

	handleCallClick() {
		this.showConfirmation = true;
	}

	handleCancel() {
		this.showConfirmation = false;
	}

	handleCallPurposeChange(event) {
		this.callPurpose = event.detail.value;
	}

	handleConfirm() {
		this.isLoading = true;

		initiatePhoneCallToCustomer({ recordId: this.recordId, callPurpose: this.callPurpose })
			.then(() => {
				this.showToast(
					"Call Initiated",
					"Call has been initiated. Please switch to your 8x8 app to proceed.",
					"success"
				);
			})
			.catch((error) => {
				this.errorMessage = this.extractErrorMessage(error);
				this.showToast(
					"Error",
					this.errorMessage,
					"error"
				);
			})
			.finally(() => {
				this.isLoading = false;
				this.showConfirmation = false;
			});
	}

	get phoneAvailable() {
		return this.contactNumber && this.contactNumber.trim() !== "";
	}

	extractErrorMessage(error) {
		if (Array.isArray(error?.body)) return error.body.map((e) => e.message).join(", ");
		if (error?.body?.message) return error.body.message;
		if (error?.message) return error.message;
		return error?.statusText || "Unknown error";
	}

	showToast(title, message, variant) {
		this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
	}
}
