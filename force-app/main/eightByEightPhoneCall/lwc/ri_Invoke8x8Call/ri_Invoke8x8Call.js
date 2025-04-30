import { LightningElement, api, wire, track } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import initiatePhoneCallToCustomer from "@salesforce/apex/RI_EightByEightCallController.initiatePhoneCallToCustomer";
import getTaskInfo from "@salesforce/apex/RI_EightByEightCallController.getTaskInfo";
import { getRecord } from "lightning/uiRecordApi";

const OBJECT_TYPES = {
	ACCOUNT: "Account",
	POLICY: "VRNA__Policy__c",
	TASK: "Task"
};

const FIELD_MAPPINGS = {
	ACCOUNT: ["Account.Name", "Account.Normalized_Phone_Number__c"],
	POLICY: [
		"VRNA__Policy__c.VRNA__Account__r.Name",
		"VRNA__Policy__c.VRNA__Account__r.Normalized_Phone_Number__c",
		"VRNA__Policy__c.VRNA__Status__c"
	]
};

const CALL_PURPOSES = {
	ACCOUNT: [{ label: "Others", value: "Others Call" }],
	POLICY: [
		{ label: "Quoting", value: "Quoting Call" },
		{ label: "Proposal", value: "Proposal Call" },
		{ label: "Risk Review", value: "Risk Review Call" },
		{ label: "Renewal Review", value: "Renewal Review Call" },
		{ label: "Cancellation", value: "Cancellation Call" },
		{ label: "Others", value: "Others Call" }
	],
	TASK: [{ label: "Others", value: "Others Call" }]
};

export default class RI_Invoke8x8Call extends LightningElement {
	@api recordId;
	@api objectApiName;

	@track accountId;
	@track policyId;
	@track taskId;
	
	@track contactNumber;
	@track accountName;
	@track policyStatus;
	@track callPurpose;
	@track errorMessage;
	@track taskType;
	@track callPurposeOptions = [];

	@track isValidForCall = true;
	@track isLoading = false;
	@track showConfirmation = false;

	connectedCallback() {
		try {
			this.initializeComponent().then(() => {
				if (this.taskId) {
					this.fetchTaskInfo();
				}
			});
		} catch (error) {
			this.handleError(error, "Error initializing component");
		}
	}

	async initializeComponent() {
		switch (this.objectApiName) {
			case OBJECT_TYPES.ACCOUNT:
				this.accountId = this.recordId;
				this.callPurposeOptions = CALL_PURPOSES.ACCOUNT;
				break;

			case OBJECT_TYPES.POLICY:
				this.policyId = this.recordId;
				this.callPurposeOptions = CALL_PURPOSES.POLICY;
				break;

			case OBJECT_TYPES.TASK:
				this.isValidForCall = false;
				this.taskId = this.recordId;
				this.callPurposeOptions = CALL_PURPOSES.TASK;
				break;

			default:
				this.isValidForCall = false;
		}
	}

	fetchTaskInfo() {
		getTaskInfo({ taskId: this.taskId })
			.then((data) => {
				this.taskType = data.taskType;
				this.callPurposeOptions = [
					...this.callPurposeOptions,
					{ label: this.taskType, value: this.taskType + " Call" }
				];
				if (data.whatType === OBJECT_TYPES.POLICY) {
					this.policyId = data.whatId;
					this.isValidForCall = true;
				} else if (data.whatType === OBJECT_TYPES.ACCOUNT) {
					this.accountId = data.whatId;
					this.isValidForCall = data.isValidForCall;
				} else {
					this.isValidForCall = false;
				}

				this.prefillCallPurpose();
			})
			.catch((error) => {
				this.handleError(error, "Error retrieving task information");
			});
	}

	@wire(getRecord, { recordId: "$accountId", fields: FIELD_MAPPINGS.ACCOUNT })
	handleAccountRecord({ error, data }) {
		if (data) {
			this.contactNumber = data.fields.Normalized_Phone_Number__c?.value || "";
			this.accountName = data.fields.Name?.value || "";
			this.prefillCallPurpose();
		} else if (error) {
			this.handleError(error, "Error loading account data");
		}
	}

	@wire(getRecord, { recordId: "$policyId", fields: FIELD_MAPPINGS.POLICY })
	handlePolicyRecord({ error, data }) {
		if (data) {
			const accountData = data.fields.VRNA__Account__r?.value?.fields || {};
			this.contactNumber = accountData.Normalized_Phone_Number__c?.value || "";
			this.accountName = accountData.Name?.value || "";
			this.policyStatus = data.fields.VRNA__Status__c?.value || "";
			this.prefillCallPurpose();
		} else if (error) {
			this.handleError(error, "Error loading policy data");
		}
	}

	prefillCallPurpose() {
		if (this.objectApiName === OBJECT_TYPES.POLICY && this.policyStatus) {
			const status = this.policyStatus.toLowerCase();
			const statusMap = [
				{ keyword: "quoting", purpose: "Quoting Call" },
				{ keyword: "proposal", purpose: "Proposal Call" },
				{ keyword: "renewal", purpose: "Renewal Review Call" },
				{ keyword: "cancel", purpose: "Cancellation Call" }
			];

			const match = statusMap.find(({ keyword }) => status.includes(keyword));
			this.callPurpose = match?.purpose || "Others Call";
		} else if (this.objectApiName === OBJECT_TYPES.TASK && this.taskType) {
			this.callPurpose = `${this.taskType} Call`;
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
		if (!this.callPurpose) {
			this.showToast("Error", "Please select a call purpose", "error");
		}

		this.isLoading = true;
		try {
			await initiatePhoneCallToCustomer({
				recordId: this.recordId,
				callPurpose: this.callPurpose
			});

			this.showToast(
				"Call Initiated",
				"Call has been initiated. Please switch to your 8x8 app to proceed.",
				"success"
			);
		} catch (error) {
			this.handleError(error, "Error initiating call");
		} finally {
			this.isLoading = false;
			this.showConfirmation = false;
		}
	}

	get phoneAvailable() {
		return Boolean(this.contactNumber?.trim());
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
