import { api, LightningElement, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getPicklistValues } from "lightning/uiObjectInfoApi";
import getPolicyRecordTypeId from "@salesforce/apex/RI_QuickProposal.getPolicyRecordTypeId";
import getAccountRecordTypeId from "@salesforce/apex/RI_QuickProposal.getAccountRecordTypeIdForLOB";
import createAccountOrPolicy from "@salesforce/apex/RI_QuickProposal.createAccountOrPolicy";
import createOutreach from "@salesforce/apex/RI_OutreachFormService.createOutreach";
import POLICY_TYPE_FIELD from "@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c";
import { getRecord } from "lightning/uiRecordApi";
import REFFERAL_TYPE_FIELD from "@salesforce/schema/Account.VRNA__Referral_Source__c";
import getPoliciesByAccountId from "@salesforce/apex/RI_PolicySelector.getPoliciesByAccountId";

export default class Ri_NewBusinessFlow_Personal_Form extends LightningElement {
	@track policyCoverageOptions = [];
	@track referralSourceOptions = [];
	@track policyRecordTypeId;
	@track accountRecordTypeId; // Add accountRecordTypeId to wire the referral source picklist
	// Define properties to hold form field values
	@track firstName = "";
	@track lastName = "";
	@track homePhone = "";
	@track mobilePhone = "";
	@track email = "";
	@track policyCoverageType = "";
	@track effectiveDate = "";
	@track howDidCustomerFindUs = "";
	@track selectedCustomerId = "";
	@track isSelectedCustomer = false; // Show/hide the customer picker based on certain conditions
	@track isSelectedPartner = false; // Add isSelectedPartner to track referral source logic
	@track isOthersSelected = false; // Show/hide the "Specify Others" field if true
	@track street;
	@track city;
	@track state;
	@track county;
	@track zip;
	@track country;
	isLoading = false;
	@track showNewBusinessFlow = false;
	@track isSaved = false;
	policyId = "";
	@api recordId;
	@track account;
	@track selectedAccountId = "";
	@track existingPolicies = "";
	@track showOutreachSucess = false;
	@track mapMarkers = [];
	selectedPartnerId = "";
	isOutreach = false;
	@track policyType = "";
	@track productType = "";
	policyType = "";
	emailParameter = "";

	customerFilterCriteria = {
		criteria: [
			{
				fieldPath: "Type",
				operator: "eq",
				value: "Customer"
			},
			{
				fieldPath: "Type",
				operator: "eq",
				value: "Former Customer"
			}
		],
		filterLogic: "1 OR 2"
	};

	@wire(getPolicyRecordTypeId, { lob: "Personal", selectedAccountId: null })
	wiredPolicyRecordTypeId(wireResult) {
		const { data, error } = wireResult;
		this.wiredPolicyRecordType = wireResult;
		if (data) {
			this.policyRecordTypeId = data;
		} else if (error) {
			this.error = error.body.message;
		}
	}

	@wire(getAccountRecordTypeId, { lob: "Personal" }) // Wire for Account record type ID
	wiredAccountRecordTypeId(wireResult) {
		const { data, error } = wireResult;
		if (data) {
			this.accountRecordTypeId = data;
		} else if (error) {
			this.error = error.body.message;
		}
	}

	@wire(getPicklistValues, {
		recordTypeId: "$policyRecordTypeId",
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
			console.log("Policy Coverage Options:", this.policyCoverageOptions);
		}
	}

	@wire(getPicklistValues, {
		recordTypeId: "$accountRecordTypeId",
		fieldApiName: REFFERAL_TYPE_FIELD
	})
	wiredReferralSourcePicklistValues({ data, error }) {
		if (error) {
			console.error("Error fetching picklist values for referralSourceField:", error);
			return;
		}
		if (data) {
			this.referralSourceOptions = data.values.map((item) => ({
				label: item.label,
				value: item.value
			}));
			console.log("Referral Source Options:", this.referralSourceOptions);
		}
	}

	handleFieldChange(event) {
		const field = event.target.name;
		const value = event.target.value; // Correct the assignment to field value
		if (field === "firstName") {
			this.firstName = value;
		} else if (field === "lastName") {
			this.lastName = value;
		} else if (field === "email") {
			this.email = value;
		} else if (field === "homePhone") {
			this.homePhone = value;
		} else if (field === "mobilePhone") {
			this.mobilePhone = value;
		} else if (field === "policyCoverageType") {
			this.policyCoverageType = value;
		} else if (field === "effectiveDate") {
			this.effectiveDate = value;
		} else if (field === "howDidCustomerFindUs") {
			this.howDidCustomerFindUs = value;
			if (this.howDidCustomerFindUs === "Referral Partner") {
				this.isSelectedPartner = true;
				this.isSelectedCustomer = false;
			} else if (this.howDidCustomerFindUs === "Customer Referral") {
				this.isSelectedCustomer = true;
				this.isSelectedPartner = false;
			} else {
				this.isSelectedCustomer = false;
				this.isSelectedPartner = false;
			}
		}
	}

	// Handles the customer record selection change
	handleCustomerSelectChange(event) {
		this.selectedCustomerId = event.detail.recordId;
	}

	// Handles the referral record selection change
	handleReferralSelectChange(event) {
		this.selectedPartnerId = event.detail.recordId;
	}

	validateFields() {
		let isValid = true;
		let missingFields = [];
		this.resetFieldErrors();
		// Reset the error messages for all fields before validation
		// Personal validation
		if (!this.firstName) {
			isValid = false;
			missingFields.push("First Name");
			this.showErrorMessage("firstName", "First Name is required");
		}
		if (!this.lastName) {
			isValid = false;
			missingFields.push("Last Name");
			this.showErrorMessage("lastName", "Last Name is required");
		}
		if (!this.email) {
			isValid = false;
			missingFields.push("Email");
			this.showErrorMessage("email", "Email is required");
		}
		if (!this.homePhone) {
			isValid = false;
			missingFields.push("Phone");
			this.showErrorMessage("homePhone", "Phone is required");
		}
		if (!this.howDidCustomerFindUs) {
			isValid = false;
			missingFields.push("Referral Source");
			this.showErrorMessage("howDidCustomerFindUs", "Referral Source is required");
		} else {
			if (this.howDidCustomerFindUs === "Referral Partner" && !this.selectedPartnerId) {
				isValid = false;
				missingFields.push("Referral Partner");
				this.showErrorMessage("selectedPartnerId", "Referral Partner is required");
			} else if (this.howDidCustomerFindUs === "Customer Referral" && !this.selectedCustomerId) {
				isValid = false;
				missingFields.push("Customer Name");
				this.showErrorMessage("selectedCustomerId", "Customer Name is required");
			}
		}
		if (!this.street) {
			isValid = false;
			missingFields.push("Street");
			this.showErrorMessage("street", "Street is required");
		}
		if (!this.city) {
			isValid = false;
			missingFields.push("City");
			this.showErrorMessage("city", "City is required");
		}
		if (!this.state) {
			isValid = false;
			missingFields.push("State");
			this.showErrorMessage("state", "State is required");
		}
		if (!this.zip) {
			isValid = false;
			missingFields.push("Zip Code");
			this.showErrorMessage("zip", "Zip Code is required");
		}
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
			accountData.VRNA__First_Name__c = this.firstName;
			accountData.VRNA__Last_Name__c = this.lastName;
			accountData.Phone = this.homePhone;
			accountData.VRNA__Cell_Phone__c = this.mobilePhone;
			accountData.VRNA__Email__c = this.email;
			accountData.Name = this.firstName + " " + this.lastName;
			accountData.VRNA__Effective_Date__c = this.effectiveDate;
			accountData.VRNA__Policy_Type__c = this.policyCoverageType;
			accountData.VRNA__Referral_Source__c = this.howDidCustomerFindUs;
			accountData.ShippingStreet = this.street;
			accountData.ShippingCity = this.city;
			accountData.ShippingStateCode = this.state;
			accountData.ShippingPostalCode = this.zip;
			accountData.Mailing_County__c = this.county;
			accountData.AccountId = this.selectedAccountId;
			accountData.Partner__c = this.selectedPartnerId;
			accountData.Customer_Name__c = this.selectedCustomerId;
			accountData.Lob = "Personal";

			createAccountOrPolicy({ accountData })
            .then((result) => {
                this.policyId = result;

                // Check if outreach should be sent
                if (this.isOutreach) {
                    this.handleOutreach();
                } else {
					this.showToast("Success", "Account and Policy created successfully", "success");
					this.isSaved = true;
				}

				this.policyType = this.policyCoverageType;
				this.emailParameter = this.email;
				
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

	handleSendOutreach() {
		// Check if the policy coverage type is valid for outreach
		if (this.policyCoverageType === 'Personal Auto' || this.policyCoverageType === 'Homeowners') {
			this.isOutreach = true;
			this.productType = this.policyCoverageType === 'Personal Auto' ? 'AUTO' : 'HOME';
			this.handleCreateAccountOrPolicy(); // Proceed to create the account/policy and send outreach
		} else {
			this.showToast("Error", "Outreach cannot be sent for the selected policy coverage type: " + this.policyCoverageType, "error");
		}
	}

	handleOutreach() {
        createOutreach({
            productType: this.productType,
            insuranceType: "Personal",
            policyId: this.policyId
        })
            .then(() => {
                this.showOutreachSucess = true;
                this.showToast("Success", "Outreach sent successfully", "success");
            })
            .catch((error) => {
                console.error("Error creating Outreach", error.body.message);
                this.showToast("Error", "Error creating outreach", "error");
            });
    }

	// Handles changes in the address component (optional)
	addressInputChange(event) {
		this.street = event.target.street;
		this.city = event.target.city;
		this.state = event.target.province;
		this.county = event.target.county;
		this.zip = event.target.postalCode;
		this.country = event.target.country;

		if (this.street && this.city && this.country && this.state && this.zip) {
			// Format address for the map
			const fullAddress = `${this.street}, ${this.city}, ${this.state}, ${this.zip}, ${this.country}`;

			// Assign the marker
			this.mapMarkers = [
				{
					location: {
						Street: this.street,
						City: this.city,
						State: this.state,
						PostalCode: this.zip,
						Country: this.country
					},
					title: "Selected Location",
					description: fullAddress
				}
			];
			console.log("this.mapMarkers", this.mapMarkers);
		}
	}

	resetAccountFields() {
		this.firstName = "";
		this.lastName = "";
		this.homePhone = "";
		this.mobilePhone = "";
		this.email = "";
		this.effectiveDate = "";
		this.policyCoverageType = "";
		this.referralSource = "";
		this.street = "";
		this.city = "";
		this.state = "";
		this.zip = "";
		this.county = "";
		this.selectedPartnerId = "";
		this.selectedCustomerId = "";
		this.isSelectedCustomer = false;
		this.isSelectedPartner = false;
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
		this.showNewBusinessFlow = true;
	}
}
