import { LightningElement, api, wire, track } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import initiatePhoneCallToCustomer from "@salesforce/apex/RI_EightByEightCallController.initiatePhoneCallToCustomer";
import getTaskInfo from "@salesforce/apex/RI_EightByEightCallController.getTaskInfo";
import { getRecord, getFieldValue } from "lightning/uiRecordApi";
import { refreshApex } from "@salesforce/apex";
import getRecentCallLogsById from '@salesforce/apex/RI_CallLogController.getRecentCallLogsById';

// Constants for better organization and maintainability
const OBJECT_TYPES = {
	ACCOUNT: "Account",
	POLICY: "VRNA__Policy__c",
	TASK: "Task",
	PARTNER: "Partner__c"
};

// Field definitions for wired getRecord calls
const ACCOUNT_FIELDS = {
	NAME: "Account.Name",
	NORMALIZED_PHONE: "Account.Normalized_Phone_Number__c"
};

const POLICY_FIELDS = {
	ACCOUNT_NAME: "VRNA__Policy__c.VRNA__Account__r.Name",
	ACCOUNT_NORMALIZED_PHONE: "VRNA__Policy__c.VRNA__Account__r.Normalized_Phone_Number__c",
	STATUS: "VRNA__Policy__c.VRNA__Status__c"
};

const PARTNER_FIELDS = {
	NAME: "Partner__c.Name",
	PHONE: "Partner__c.Phone__c"
};

// Define field mappings for wired getRecord
const FIELD_MAPPINGS = {
	ACCOUNT: [ACCOUNT_FIELDS.NAME, ACCOUNT_FIELDS.NORMALIZED_PHONE],
	POLICY: [POLICY_FIELDS.ACCOUNT_NAME, POLICY_FIELDS.ACCOUNT_NORMALIZED_PHONE, POLICY_FIELDS.STATUS],
	PARTNER: [PARTNER_FIELDS.NAME, PARTNER_FIELDS.PHONE]
};

// Call purpose options by object type
const CALL_PURPOSES = {
	ACCOUNT: [
		{ label: "General Inquiry", value: "General Inquiry Call" },
		{ label: "Account Update", value: "Account Update Call" },
		{ label: "Others", value: "Others" }
	],
	PARTNER: [
		{ label: "General Inquiry", value: "General Inquiry Call" },
		{ label: "Follow-up", value: "Follow-up Call" },
		{ label: "Others", value: "Others" }
	],
	POLICY: [
		{ label: "Quoting", value: "Quoting Call" },
		{ label: "Proposal", value: "Proposal Call" },
		{ label: "Policy Review", value: "Risk Review Call" },
		{ label: "Renewal Review", value: "Renewal Review Call" },
		{ label: "Cancellation", value: "Cancellation Call" },
		{ label: "Follow-up", value: "Follow-up Call" },
		{ label: "Others", value: "Others" }
	],
	TASK: [
		{ label: "Follow-up", value: "Follow-up Call" },
		{ label: "Others", value: "Others" }
	]
};

// Status to call purpose mapping
const STATUS_CALL_PURPOSE_MAP = [
	{ keyword: "quoting", purpose: "Quoting Call" },
	{ keyword: "proposal", purpose: "Proposal Call" },
	{ keyword: "renewal", purpose: "Renewal Review Call" },
	{ keyword: "cancel", purpose: "Cancellation Call" },
	{ keyword: "new", purpose: "Follow-up Call" }
];

/**
 * Component for initiating 8x8 calls to customers
 * @module RiCall
 */
export default class RiCall extends LightningElement {
	@api recordId;
	@api objectApiName;

	// Internal record tracking
	@track accountId;
	@track policyId;
	@track taskId;
	@track partnerId;

	// Contact or other information
	@track accountName;
	@track contactNumber;
	@track policyStatus;
	@track taskType;

	// Call details
	@track callPurpose = null;
	@track callPurposeOptions = [];

	// UI state
	@track isLoading = true;
	@track isValidForCall = true;
	@track showDetails = false;
	@track errorMessage;

	// Wire adaptor results for refreshing
	_accountWiredResult;
	_policyWiredResult;
	_taskWiredResult;

	recentCalls = [];
	isRecentCallsLoaded = false;

	/**
	 * Initial component setup
	 */
	connectedCallback() {
		this.initializeComponent();
	}

	/**
	 * Initialize component based on object type
	 */
	initializeComponent() {
		Promise.resolve()
			.then(() => {
				// Set up component based on object type
				switch (this.objectApiName) {
					case OBJECT_TYPES.ACCOUNT:
						this.setupForAccount();
						break;
					case OBJECT_TYPES.POLICY:
						this.setupForPolicy();
						break;
					case OBJECT_TYPES.TASK:
						this.setupForTask();
						break;
					case OBJECT_TYPES.PARTNER:
						this.setupForPartner();
						break;
					default:
						this.handleUnsupportedObject();
				}
			})
			.catch((error) => {
				this.handleError(error, "Error initializing component");
			})
			.finally(() => {
				this.isLoading = false;
			});
	}

	setupForAccount() {
		this.accountId = this.recordId;
		this.callPurposeOptions = CALL_PURPOSES.ACCOUNT;
		this.callPurpose = "General Inquiry Call"; // Default
	}

	setupForPolicy() {
		this.policyId = this.recordId;
		this.callPurposeOptions = CALL_PURPOSES.POLICY;
		// Default call purpose will be set after policy data loads
	}

	setupForTask() {
		this.taskId = this.recordId;
		this.callPurposeOptions = CALL_PURPOSES.TASK;
		this.fetchTaskInfo();
	}

	setupForPartner() {
		this.partnerId = this.recordId;
		this.callPurposeOptions = CALL_PURPOSES.PARTNER;
		this.callPurpose = "General Inquiry Call";
	}

	handleUnsupportedObject() {
		this.isValidForCall = false;
	}

	fetchTaskInfo() {
		getTaskInfo({ taskId: this.taskId })
			.then((data) => {
				this._taskWiredResult = data;
				this.processTaskInfo(data);
			})
			.catch((error) => {
				this.handleError(error, "Error retrieving task information");
			})
			.finally(() => {});
	}

	processTaskInfo(data) {
		this.taskType = data.taskType;

		// Add task type as a call purpose option if not already present
		if (this.taskType && !this.callPurposeOptions.some((option) => option.value === this.taskType + " Call")) {
			this.callPurposeOptions = [
				...this.callPurposeOptions,
				{ label: this.taskType, value: this.taskType + " Call" }
			];
		}
		// Set related record IDs based on task's WhatId
		if (data.whatType === OBJECT_TYPES.POLICY) {
			this.policyId = data.whatId;
		} else if (data.whatType === OBJECT_TYPES.ACCOUNT) {
			this.accountId = data.whatId;
			this.isValidForCall = Boolean(data.isValidForCall);
		} else {
			this.isValidForCall = false;
		}

		this.callPurpose = this.taskType ? `${this.taskType} Call` : "Follow-up Call";
	}

	@wire(getRecord, { recordId: "$accountId", fields: FIELD_MAPPINGS.ACCOUNT })
	wiredAccountRecord(result) {
		this._accountWiredResult = result;
		const { data, error } = result;

		if (data) {
			this.processAccountData(data);
		} else if (error) {
			this.handleError(error, "Error loading account data");
		}
	}

	processAccountData(data) {
		this.accountName = getFieldValue(data, ACCOUNT_FIELDS.NAME) || "Customer";
		this.contactNumber = getFieldValue(data, ACCOUNT_FIELDS.NORMALIZED_PHONE);

		// Set default call purpose if not already set
		if (!this.callPurpose && this.objectApiName === OBJECT_TYPES.ACCOUNT) {
			this.callPurpose = "General Inquiry Call";
		}
	}

	@wire(getRecord, { recordId: "$policyId", fields: FIELD_MAPPINGS.POLICY })
	wiredPolicyRecord(result) {
		this._policyWiredResult = result;
		const { data, error } = result;

		if (data) {
			this.processPolicyData(data);
		} else if (error) {
			this.handleError(error, "Error loading policy data");
		}
	}

	@wire(getRecord, { recordId: "$partnerId", fields: FIELD_MAPPINGS.PARTNER })
	wiredPartnerRecord({ data, error }) {
		if (data) {
			this.processPartnerData(data);
		} else if (error) {
			this.handleError(error, "Error loading partner data");
		}
	}

	processPartnerData(data) {
		this.accountName = getFieldValue(data, PARTNER_FIELDS.NAME) || "Partner";
		this.contactNumber = getFieldValue(data, PARTNER_FIELDS.PHONE);
	}

	processPolicyData(data) {
		// Extract account information from policy
		this.accountName = getFieldValue(data, POLICY_FIELDS.ACCOUNT_NAME) || "Customer";
		this.contactNumber = getFieldValue(data, POLICY_FIELDS.ACCOUNT_NORMALIZED_PHONE);
		this.policyStatus = getFieldValue(data, POLICY_FIELDS.STATUS);

		// Set call purpose based on policy status if appropriate
		if (!this.callPurpose && this.objectApiName === OBJECT_TYPES.POLICY) {
			this.setCallPurposeFromPolicyStatus();
		}
	}

	setCallPurposeFromPolicyStatus() {
		if (!this.policyStatus) {
			this.callPurpose = "Others";
			return;
		}

		const status = this.policyStatus.toLowerCase();
		
		// Special case: Policy Review status should map to Policy Review (Risk Review Call)
		if (status === "policy review") {
			this.callPurpose = "Risk Review Call";
			return;
		}

		for (const { keyword, purpose } of STATUS_CALL_PURPOSE_MAP) {
			if (status.includes(keyword)) {
				this.callPurpose = purpose;
				return;
			}
		}

		this.callPurpose = "Others";
	}

	handleRefresh() {
		this.isLoading = true;

		// Create promises for each refresh operation
		const refreshPromises = [];

		// Refresh account data if available
		if (this._accountWiredResult) {
			refreshPromises.push(refreshApex(this._accountWiredResult));
		}

		// Refresh policy data if available
		if (this._policyWiredResult) {
			refreshPromises.push(refreshApex(this._policyWiredResult));
		}

		// Refresh task data if available
		if (this.taskId) {
			refreshPromises.push(this.fetchTaskInfo());
		}

		// Wait for all refresh operations to complete
		Promise.all(refreshPromises)
			.then(() => {
				this.showToast("Refresh Complete", "", "success");
			})
			.catch((error) => {
				this.handleError(error, "Error refreshing data");
			})
			.finally(() => {
				this.isLoading = false;
			});
	}

	handleCallClick() {
		this.showDetails = true;
	}

	handleCancel() {
		this.showDetails = false;
		this.callPurpose = null;
	}

	handleCallPurposeChange(event) {
		this.callPurpose = event.detail.value;
	}

	async handleConfirm() {
		this.isLoading = true;
		try {
			await initiatePhoneCallToCustomer({
				recordId: this.recordId,
				callPurpose: this.callPurpose
			});

			this.showToast(
				"Call Initiated",
				`Call to ${this.accountName} has been initiated. Please switch to your 8x8 app to proceed.`,
				"success"
			);
		} catch (error) {
			this.handleError(error, "Error initiating call");
		} finally {
			this.isLoading = false;
			this.showDetails = false;
			// Fire event to close parent modal always
			this.dispatchEvent(new CustomEvent('closeparentmodal', { bubbles: true, composed: true }));
		}
	}

	get formattedPhoneNumber() {
		// Basic US phone format - adjust as needed
		const raw = this.contactNumber || '';
		const cleaned = raw.replace(/\D/g, '');
		if (cleaned.length === 10) {
			return `(${cleaned.slice(0, 3)}) ${cleaned.slice(3, 6)}-${cleaned.slice(6)}`;
		}
		return this.contactNumber;
	}

	get phoneAvailable() {
		return Boolean(this.contactNumber?.trim());
	}

	get isCallDisabled() {
		return !this.phoneAvailable;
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

	get callButtonLabel() {
		return this.accountName ? `Call ${this.accountName}` : 'Call';
	}

	get disableCallButton() {
		return this.isCallDisabled || this.showDetails;
	}

	get isCallButtonDisabled() {
		return !this.callPurpose;
	}

	@wire(getRecentCallLogsById, { relatedId: '$recordId' })
	wiredRecentCalls({ error, data }) {		
		if (data) {
			this.recentCalls = data.map(call => {
				return {
					...call,
					callLog: call.Call_Log__r ,
					agentNames: call.Call_Log__r?.Agent_Names__c ,
					callReason: call.Call_Log__r?.Call_Reason__c ,
					callOutcome: call.Call_Log__r?.Outcome__c ,
					linkName: `/lightning/r/${call.Call_Log__c}/view`,
					formattedDate: call.CreatedDate
						? new Date(call.CreatedDate).toLocaleString('en-US', {
							month: 'short',
							day: 'numeric',
							year: 'numeric',
							hour: '2-digit',
							minute: '2-digit'
						})
						: '',
					summary: call.Call_Log__r?.Summary__c 
				};
			});
			this.isRecentCallsLoaded = this.recentCalls.length > 0;
		} else if (error) {
			console.log('@@Recent calls error: ', JSON.stringify(error));
			this.recentCalls = [];
			this.isRecentCallsLoaded = false;
		}
	}

	get recentCallsAvailable() {
		return this.recentCalls.length > 0;
	}
}
