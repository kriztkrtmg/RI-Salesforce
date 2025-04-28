import { LightningElement, api, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import initiatePhoneCallToCustomer from "@salesforce/apex/RI_EightByEightCallController.initiatePhoneCallToCustomer";
import getTaskInfo from "@salesforce/apex/RI_EightByEightCallController.getTaskInfo";
import { getRecord } from "lightning/uiRecordApi";

const POLICY_FIELDS = [
	"VRNA__Policy__c.VRNA__Account__r.Name",
	"VRNA__Policy__c.VRNA__Account__r.Normalized_Phone_Number__c",
	"VRNA__Policy__c.VRNA__Status__c"
];

// Define call purpose options as static constants
const POLICY_CALL_PURPOSES = [
	{ label: "Quoting", value: "Quoting Call" },
	{ label: "Proposal", value: "Proposal Call" },
	{ label: "Risk Review", value: "Risk Review Call" },
	{ label: "Renewal Review", value: "Renewal Review Call" },
	{ label: "Cancellation", value: "Cancellation Call" },
	{ label: "Others", value: "Others Call" }
];

const TASK_CALL_PURPOSES = [
	{ label: "Non Renewal Followup", value: "Non Renewal Followup Call" },
	{ label: "Renewal Followup", value: "Renewal Review Call" },
	{ label: "Save Cancellation", value: "Save Cancellation Call" },
	{ label: "Others", value: "Others Call" }
];

export default class EightByEightCall extends LightningElement {
	@api recordId;
	@api objectApiName;

	policyId;
	isLoading = false;
	showConfirmation = false;
	contactNumber;
	accountName;
	policyStatus;
	taskType;
	callPurpose;
	errorMessage;
	callPurposeOptions = [];

	async connectedCallback() {
		this.callPurposeOptions = this.objectApiName === "VRNA__Policy__c" ? POLICY_CALL_PURPOSES : TASK_CALL_PURPOSES;

		if (this.objectApiName === "VRNA__Policy__c") {
			this.policyId = this.recordId;
		} else {
			try {
				const taskInfo = await getTaskInfo({ taskId: this.recordId });
				this.policyId = taskInfo.policyId;
				this.taskType = taskInfo.taskType;
			} catch (error) {
				this.handleError(error, "Error retrieving policy ID");
			}
		}
	}

	@wire(getRecord, { recordId: "$policyId", fields: POLICY_FIELDS })
	handlePolicyData({ error, data }) {
		if (data) {
			this.processPolicyData(data);
		} else if (error) {
			this.handleError(error, "Error loading policy data");
		}
	}

	processPolicyData(data) {
		const accountData = data.fields.VRNA__Account__r.value.fields;
		this.contactNumber = accountData.Normalized_Phone_Number__c.value;
		this.accountName = accountData.Name.value;
		this.policyStatus = data.fields.VRNA__Status__c.value;
		this.prefillCallPurpose();
	}

	prefillCallPurpose() {
		const status =
			this.objectApiName === "VRNA__Policy__c"
				? this.policyStatus?.toLowerCase() || ""
				: this.taskType?.toLowerCase() || "";

		if (status === "quoting") {
			this.callPurpose = "Quoting Call";
		} else if (status === "proposal") {
			this.callPurpose = "Proposal Call";
		} else if (status === "renewal") {
			this.callPurpose = "Renewal Review Call";
		} else if (status === "cancelled") {
			this.callPurpose = "Cancellation Call";
		} else if (status === "save cancellation") {
			this.callPurpose = "Save Cancellation Call";
		} else if (status === "non renewal") {
			this.callPurpose = "Non Renewal Followup Call";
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

	async handleConfirm() {
		this.isLoading = true;

		try {
			await initiatePhoneCallToCustomer({
				recordId: this.policyId,
				callPurpose: this.callPurpose
			});

			this.showToast(
				"Call Initiated",
				"Call has been initiated. Please switch to your 8x8 app to proceed.",
				"success"
			);
		} catch (error) {
			this.handleError(error);
		} finally {
			this.isLoading = false;
			this.showConfirmation = false;
		}
	}

	get phoneAvailable() {
		return this.contactNumber && this.contactNumber.trim() !== "";
	}

	handleError(error, title = "Error") {
		this.errorMessage = this.extractErrorMessage(error);
		this.showToast(title, this.errorMessage, "error");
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
