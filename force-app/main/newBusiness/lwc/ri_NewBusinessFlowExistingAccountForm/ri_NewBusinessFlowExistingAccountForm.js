import { api, LightningElement, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getPicklistValues } from "lightning/uiObjectInfoApi";
import getPolicyRecordTypeId from "@salesforce/apex/RI_QuickProposal.getPolicyRecordTypeId";
import getDepartmentForLobOrAccount from "@salesforce/apex/RI_QuickProposal.getDepartmentForLobOrAccount";
import createAccountOrPolicy from "@salesforce/apex/RI_QuickProposal.createAccountOrPolicy";
import createOutreach from "@salesforce/apex/RI_OutreachFormService.createOutreach";
import POLICY_TYPE_FIELD from "@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c";
import { getRecord } from "lightning/uiRecordApi";
import getPoliciesByAccountId from "@salesforce/apex/RI_PolicyLookupController.getPoliciesByAccountId";
import getLatestContactEmail from "@salesforce/apex/RI_OutreachFormService.getLatestContactEmail";
import lookupDetails from "@salesforce/apex/RI_Lookup_Service.lookupDetails";


const FIELDS = [
	"Account.Phone",
	"Account.ShippingStreet",
	"Account.ShippingCity",
	"Account.ShippingState",
	"Account.ShippingPostalCode",
    "Account.ShippingCountry",
	"Account.VRNA__Email__c",
	"Account.Record_Type_Initial__c",
    "Account.Name"
];

export default class Ri_NewBusinessFlowExistingAccountForm extends LightningElement {
    @track policyCoverageOptions = [];
    @track policyRecordTypeId;
    @track policyCoverageType = "";
    @track effectiveDate = "";
    @track departmentForLobOrAccount = "";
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
    isSaved = false;
    @track emailParameter = "";
    @track policyType = "";
    sendOutreachUrl = "https://s3.us-east-1.amazonaws.com/ri.sage-image/new_business/send_outreach_sample.png";
    fullAccountName = "";

    connectedCallback() {
        if (!this.selectedAccountId) {
            this.selectedAccountId = this.recordId;
        }
    }

    insuredAccountFilterCriteria = {
		criteria: [
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Individual_Account_Customer"
			},
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Individual_Account_Suspect_Prospect"
			},
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Business_Account_Customer"
			},
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Business_Account_Suspect_Prospect"
			}
		],
		filterLogic: "1 OR 2 OR 3 OR 4"
	};

    @wire(getPolicyRecordTypeId, { lob: null, selectedAccountId: "$selectedAccountId" })
    wiredPolicyRecordTypeId({ data, error }) {
        if (data) {
            this.policyRecordTypeId = data;
        } else if (error) {
            this.error = error.body?.message || "Unknown error";
        }
    }

    @wire(getDepartmentForLobOrAccount, { lob: null, selectedAccountId: "$selectedAccountId" })
    wiredDepartmentForLobOrAccount({ data, error }) {
        if (data) {
            this.departmentForLobOrAccount = data;
        } else if (error) {
            this.error = error.body.message || "Unknown error";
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

    @wire(getLatestContactEmail, { accountId: "$selectedAccountId" })
        wiredContactEmail({ data, error }) {
        if (data) {
        this.emailParameter = data;
        } else if (error) {
        console.error("Error fetching contact email:", error);
        this.emailParameter = "your name";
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

    handleCreateAccountOrPolicy() {
        if (this.validateFields()) {
            const accountData = {
                VRNA__Effective_Date__c: this.effectiveDate,
                VRNA__Policy_Type__c: this.policyCoverageType,
                AccountId: this.selectedAccountId,
                Creation_Source__c : "New Business Flow"
            };

            this.isLoading = true;

            createAccountOrPolicy({ accountData })
                .then((result) => {
                    this.policyId = result;
                    
                    this.handleLookupDetails(result);

                    if (this.isOutreach) {
                        this.handleOutreach();
                    } else {
                        this.isSaved = true;
                        this.showToast("Success", "Policy created successfully", "success");
                    }
                })
                .catch((error) => {
                    this.showToast("Error", error.body?.message || "Error creating policy", "error");
                })
                .finally(() => {
                    this.isLoading = false;
                });
        }
    }

    handleLookupDetails(policyId) {
        if (!policyId) {
            return;
        }

        lookupDetails({ policyId: policyId }).then((isLookupSuccess) => {
            console.log("isLookupSuccess", isLookupSuccess);
        }).catch((error) => {
            console.error("Error looking up details", error);
        });
    }

    handleSendOutreach() {
        // First validate the required fields
    if (!this.validateFields()) {
        return; // Stop execution if validation fails
    }

    // Only proceed with outreach if validation passes
        if (this.departmentForLobOrAccount === 'Personal' &&
            (this.policyCoverageType === 'Personal Auto' || this.policyCoverageType === 'Homeowners')) {
                this.isOutreach = true;
                this.productType = this.policyCoverageType === 'Personal Auto' ? 'AUTO' : 'HOME';
                this.handleCreateAccountOrPolicy();
            } else {
                this.showToast("Oops! No Forms Available", "It looks like there are no intake forms available for the selected policy type at this time.", "warning");
            }
        }

    handleOutreach() {
        createOutreach({
            insuranceType: this.departmentForLobOrAccount,
            productType: this.productType,
            policyId: this.policyId
        })
        .then(() => {
            this.showOutreachSucess = true;
            this.showToast("Success", "Outreach sent successfully", "success");
        })
        .catch((error) => {
            console.error('Error creating Outreach', error.body.message);
            this.showToast("Error", "Error creating outreach", "error");
        });
    }

    @wire(getRecord, { recordId: "$selectedAccountId", fields: FIELDS })
    wiredAccount({ error, data }) {
        if (data) {
            this.account = data.fields;
            this.phone = this.account?.Phone?.value || "N/A";
            this.email = this.account?.VRNA__Email__c?.value || "N/A";
            this.customerType = this.account?.Record_Type_Initial__c?.value || "N/A";
            const street = this.account?.ShippingStreet?.value;
            const city = this.account?.ShippingCity?.value;
            const state = this.account?.ShippingState?.value;
            const postalCode = this.account?.ShippingPostalCode?.value;
            const country = this.account?.ShippingCountry?.value;
            this.fullAccountName = this.account?.Name?.value || "";
    
            this.address = street || city || state || postalCode || country
                ? `${street || ""}, ${city || ""}, ${state || ""}, ${postalCode || ""}, ${country || ""}`.replace(/(, )+/g, ", ").replace(/^, |, $/g, "")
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

    showErrorMessage(fieldName, message) {
        const inputField = this.template.querySelector(`[ data-id ="${fieldName}"]`);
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

