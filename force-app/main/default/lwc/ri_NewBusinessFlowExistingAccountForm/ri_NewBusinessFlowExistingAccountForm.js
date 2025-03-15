import { api, LightningElement, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getPicklistValues } from "lightning/uiObjectInfoApi";
import getPolicyRecordTypeId from "@salesforce/apex/RI_QuickProposal.getPolicyRecordTypeId";
import createAccountOrPolicy from "@salesforce/apex/RI_QuickProposal.createAccountOrPolicy";
import POLICY_TYPE_FIELD from "@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c";
import { getRecord } from "lightning/uiRecordApi";
import getPoliciesByAccountId from "@salesforce/apex/RI_PolicySelector.getPoliciesByAccountId";
const FIELDS = [
	"Account.Phone",
	"Account.ShippingStreet",
	"Account.ShippingCity",
	"Account.ShippingState",
	"Account.ShippingPostalCode",
	"Account.VRNA__Email__c",
	"Account.Record_Type_Initial__c"
];

export default class Ri_NewBusinessFlowExistingAccountForm extends LightningElement {
	@track policyCoverageOptions = [];
	@track policyRecordTypeId;
	@track policyCoverageType = "";
	@track effectiveDate = "";
	@track isLoading = false;
	policyId = "";
	@api recordId;
	@track account;
	@track selectedAccountId = "";
	@track existingPolicies = "";
	@track phone = "";
	@track address = "";
	@track email = "";
	@track customerType = "";
	@track showNewBusinessFlow = false;
	@track showOutreachSucess = false;
	isOutreach = false;
	@track policyType = "";

	connectedCallback() {
		// Ensure selectedAccountId is set initially from the recordId
		if (!this.selectedAccountId) {
			this.selectedAccountId = this.recordId;
		}
	}

	@wire(getPolicyRecordTypeId, { lob: null, selectedAccountId: "$selectedAccountId" })
	wiredPolicyRecordTypeId({ data, error }) {
		if (data) {
			this.policyRecordTypeId = data;
		} else if (error) {
			this.error = error.body?.message || "Unknown error";
		}
	}

	@wire(getPicklistValues, {
		recordTypeId: "$policyRecordTypeId",
		fieldApiName: POLICY_TYPE_FIELD
	})
	wiredPicklistValues(result) {
		try {
			if (!this.policyRecordTypeId) {
				console.warn("Skipping picklist fetch as policyRecordTypeId is undefined.");
				return;
			}

			if (!result || (result.data === undefined && result.error === undefined)) {
				console.warn("Wire service returned an empty response.");
				return;
			}

			if (result.error) {
				console.error("Error fetching picklist values for policyCoverageOptions:", result.error);
				return;
			}

			const { data } = result;

			if (data?.values?.length) {
				this.policyCoverageOptions = data.values.map((item) => ({
					label: item.label,
					value: item.value
				}));
			} else {
				console.warn("No valid picklist values found for policyCoverageOptions.");
			}
		} catch (error) {
			console.error("Unexpected error in wiredPicklistValues:", error);
		}
	}

	handleFieldChange(event) {
		const { name, value } = event.target;
		if (name === "policyCoverageType") {
			this.policyCoverageType = value;
			this.policyType = value;
		} else if (name === "effectiveDate") {
			this.effectiveDate = value;
		} else if (name === "selectedAccountId") {
			this.selectedAccountId = event.detail.recordId;
			if (!this.selectedAccountId) {
				this.account = null;
			}
		}
	}

	validateFields() {
		let isValid = true;
		let missingFields = [];
		this.resetFieldErrors();

		if (!this.policyCoverageType) {
			isValid = false;
			missingFields.push("Policy Coverage Type");
			this.showErrorMessage("policyCoverageType", "Policy Coverage Type is required");
		}
		if (!this.effectiveDate) {
			isValid = false;
			missingFields.push("Effective Date");
			this.showErrorMessage("effectiveDate", "Effective Date is required");
		}
		if (!this.selectedAccountId) {
			isValid = false;
			missingFields.push("Account");
			this.showErrorMessage("recordId", "Account is required");
		}
		if (!isValid) {
			this.showToast("Error", `Please fill in the following fields: ${missingFields.join(", ")}`, "error");
			return false;
		}
		return true;
	}

	@api
	handleCreateAccountOrPolicy() {
		if (this.validateFields()) {
			const accountData = {
				VRNA__Effective_Date__c: this.effectiveDate,
				VRNA__Policy_Type__c: this.policyCoverageType,
				AccountId: this.recordId
			};

			this.isLoading = true;

			createAccountOrPolicy({ accountData })
				.then((result) => {
					this.policyId = result;
					if (this.isOutreach) {
						this.showOutreachSucess = true;
						this.showToast("Success", "Outreach sent successfully", "success");
						this.resetAccountFields();
						return;
					}
					this.isSaved = true;
					this.showToast("Success", "Policy created successfully", "success");
					this.resetAccountFields();
				})
				.catch((error) => {
					this.showToast("Error", error.body?.message || "Error creating policy", "error");
				})
				.finally(() => {
					this.isLoading = false;
				});
		}
	}

	@wire(getRecord, { recordId: "$selectedAccountId", fields: FIELDS })
	wiredAccount({ error, data }) {
		if (data) {
			this.account = data.fields;
			this.phone = this.account?.Phone?.value || "N/A";
			this.email = this.account?.VRNA__Email__c?.value || "N/A";
			this.customerType = this.account?.Record_Type_Initial__c?.value || "N/A";
			const shippingAddress = this.account?.ShippingAddress?.value;
			this.address = shippingAddress
				? `${shippingAddress.street}, ${shippingAddress.city}, ${shippingAddress.state}, ${shippingAddress.postalCode}, ${shippingAddress.country}`
				: "N/A";
		} else if (error) {
			console.error("Error retrieving account:", error);
			this.account = undefined;
		}
	}

	@wire(getPoliciesByAccountId, { accountId: "$selectedAccountId" })
	wiredPolicies({ data, error }) {
		if (data) {
			let policySet = new Set();
			data.forEach((policy) => {
				if (policy.VRNA__Policy_Type__c) {
					policySet.add(policy.VRNA__Policy_Type__c);
				}
			});

			this.existingPolicies = Array.from(policySet).join(", ");
		} else if (error) {
			console.error("Error fetching policies:", error);
			this.existingPolicies = "N/A";
		} else {
			this.existingPolicies = "N/A";
		}
	}

	resetAccountFields() {
		this.effectiveDate = "";
		this.policyCoverageType = "";
	}

	handleSendOutreach() {
		this.isOutreach = true;
		this.handleCreateAccountOrPolicy();
	}

	showErrorMessage(fieldName, message) {
		const inputField = this.template.querySelector(`[name=${fieldName}]`);
		if (inputField) {
			inputField.setCustomValidity(message);
			inputField.reportValidity();
		}
	}

	showToast(title, message, variant) {
		this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
	}

	resetFieldErrors() {
		this.template.querySelectorAll("lightning-input").forEach((field) => {
			field.setCustomValidity("");
			field.reportValidity();
		});
	}

	handleBackClick() {
		this.showNewBusinessFlow = true;
	}
}
