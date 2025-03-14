import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getPolicyRecordTypeId from "@salesforce/apex/RI_QuickProposal.getPolicyRecordTypeId";
import createAccountOrPolicy from "@salesforce/apex/RI_QuickProposal.createAccountOrPolicy";
import POLICY_TYPE_FIELD from "@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c";
import { getPicklistValues } from "lightning/uiObjectInfoApi";
import getAccountRecordTypeId from "@salesforce/apex/RI_QuickProposal.getAccountRecordTypeIdForLOB";


export default class Ri_NewBusinessFlowExistingAccountForm extends LightningElement {
	@track policyCoverageOptions = [];
	@track policyRecordTypeId;
	@track policyCoverageType = "";
	@track effectiveDate = "";
	@track isLoading = false;
	policyId = "";
    @api recordId;


	@wire(getPolicyRecordTypeId, { lob: null, selectedAccountId: "$recordId"})
		wiredPolicyRecordTypeId(wireResult) {
			const { data, error } = wireResult;
			this.wiredPolicyRecordType = wireResult;
			if (data) {
				this.policyRecordTypeId = data;
			} else if (error) {
				this.error = error.body.message;
			}
		}
	
		@wire(getPicklistValues, {
			policyRecordTypeId: "$policyRecordTypeId",
			fieldApiName: POLICY_TYPE_FIELD
		})
		wiredPicklistValues({ data, error }) {
			if (error) {
				console.error("Error fetching picklist values for policyCoverageOptions:", error);
				return;
			}
			if (data) {
				this.policyCoverageOptions = data.values.map((item) => ({
					label: item.label,
					value: item.value
				}));
			} else {
				console.warn("No picklist values found for the policyCoverageOptions.");
			}
		}
		

		handleFieldChange(event) {
			const field = event.target.name;
			const value = event.target.value; // Correct the assignment to field value
			
			if (field === "policyCoverageType") {
				this.policyCoverageType = value;
			} else if (field === "effectiveDate") {
				this.effectiveDate = value;

			}
		}

		validateFields() {
			let isValid = true;
			let missingFields = [];
			this.resetFieldErrors();

			// Common validation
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
					// If validation fails, show a toast and return false
					if (!isValid) {
						this.showToast("Error", `Please fill in the following fields: ${missingFields.join(", ")}`, "error");
						return false;
					}
					return true;
				}
			
				// Handles the save button click (e.g., to create an account or policy)
			
				
				@api
				handleCreateAccountOrPolicy() {
					if (this.validateFields()) {
						const accountData = {};
						this.isLoading = true;
						accountData.VRNA__Effective_Date__c = this.effectiveDate;
						accountData.VRNA__Policy_Type__c = this.policyCoverageType;
			
						createAccountOrPolicy({ accountData })
							.then((result) => {
								this.policyId = result;
								this.isSaved = true;
								this.showToast("Success", "Policy created successfully", "success");
								this.resetAccountFields();
							})
							.catch((error) => {
								this.showToast("Error", error.body.message, "error");
							})
							.finally(() => {
								this.isLoading = false;
							});
					}
				}
			
			
				resetAccountFields() {
	
					this.effectiveDate = "";
					this.policyCoverageType = "";
				}
			
				showErrorMessage(fieldName, message) {
					const inputField = this.template.querySelector(`[name=${fieldName}]`);
					if (inputField) {
						inputField.setCustomValidity(message);
						inputField.reportValidity(); // Trigger display of error message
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
				resetFieldErrors() {
					const fields = this.template.querySelectorAll("lightning-input");
					fields.forEach((field) => {
						field.setCustomValidity("");
						field.reportValidity(); // Reset field validity
					});
				}
			
				handleBackClick() {
					this.showNewBusinessFlow = true; // Show the component when Back is clicked
				}
			}