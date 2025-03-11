import { LightningElement, track, wire, api } from "lwc";
import { getPicklistValues } from "lightning/uiObjectInfoApi";
import getPolicyRecordTypeId from "@salesforce/apex/RI_QuickProposal.getPolicyRecordTypeId";
import createAccountOrPolicy from '@salesforce/apex/RI_QuickProposal.createAccountOrPolicy';
import getAccountRecordTypeId from "@salesforce/apex/RI_QuickProposal.getAccountRecordTypeIdForLOB";
import POLICY_TYPE_FIELD from "@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c";
import REFFERAL_TYPE_FIELD from "@salesforce/schema/Account.VRNA__Referral_Source__c";

export default class Ri_NewBusinessFlow_Commercial_Form extends LightningElement {
    @track policyCoverageOptions = [];
    @track referralSourceOptions = [];
    @track policyRecordTypeId;
    @track accountRecordTypeId; // Add accountRecordTypeId to wire the referral source picklist
    // Define properties to hold form field values
    @track firstName = '';
    @track lastName = '';
    @track homePhone = '';
    @track mobilePhone = '';
    @track email = '';
    @track companyName = "";
    @track fein = "";
    @track businessStartDate = "";
    @track policyCoverageType = '';
    @track effectiveDate = '';
    @track howDidCustomerFindUs = '';
    @track selectedCustomerId = '';
    @track customerFilterCriteria = {}; // This would be the filter criteria for the customer record picker
    @track referralFilterCriteria = {};
    @track isSelectedCustomer = false; // Show/hide the customer picker based on certain conditions
    @track isSelectedPartner = false; // Add isSelectedPartner to track referral source logic
    @track isOthersSelected = false; // Show/hide the "Specify Others" field if true
    @track street;
    @track city;
    @track province;
    @track county;
    @track postalCode;
    @track isLoading;

    @wire(getPolicyRecordTypeId, { lob: "Commercial", selectedAccountId: null })
    wiredPolicyRecordTypeId(wireResult) {
        const { data, error } = wireResult;
        this.wiredPolicyRecordType = wireResult;
        if (data) {
            this.policyRecordTypeId = data;
        } else if (error) {
            this.error = error.body.message;
        }
    }

    @wire(getAccountRecordTypeId, { lob: "Commercial" }) // Wire for Account record type ID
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
        } else if (field === "mobilePhone") {
            this.mobilePhone = value;
        } else if (field === "policyCoverageType") {
            this.policyCoverageType = value;
        } else if (field === "effectiveDate") {
            this.effectiveDate = value;
        } else if (field === "companyName") {
            this.companyName = value;
        } else if (field === "fein") {
            this.fein = value;
        } else if (field === "businessStartDate") {
            this.businessStartDate = value;
        } else if (field === "homePhone") {
            this.businessPhone = value;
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
        this.selectedCustomerId = event.detail.value;
        this.isSelectedCustomer = Boolean(this.selectedCustomerId);
    }

    // Handles the referral record selection change
    handleReferralSelectChange(event) {
        this.selectedReferralId = event.detail.value;
        this.isSelectedPartner = Boolean(this.selectedPartnerId);
    }

    // Method to reset the error messages for all fields
	resetFieldErrors() {
		const fields = this.template.querySelectorAll("lightning-input");
		fields.forEach((field) => {
			field.setCustomValidity("");
			field.reportValidity(); // Reset field validity
		});
	}

    // Method to show error message next to the field
	showErrorMessage(fieldName, message) {
		const inputField = this.template.querySelector(`[name=${fieldName}]`);
		if (inputField) {
			inputField.setCustomValidity(message);
			inputField.reportValidity(); // Trigger display of error message
		}
	}

    validateFields() {
        let isValid = true;
        let missingFields = [];
        // Reset the error messages for all fields before validation
        this.resetFieldErrors();
        console.log('validate gardai');
        if (!this.selectedAccountId) {
            // Personal validation
            if (!this.firstName) {
                isValid = false;
                console.log('a');
                missingFields.push("First Name");
                this.showErrorMessage("firstName", "First Name is required");
            }
            if (!this.lastName) {
                isValid = false;
                console.log('b');
                missingFields.push("Last Name");
                this.showErrorMessage("lastName", "Last Name is required");
            }
            if (!this.email) {
                isValid = false;
                console.log('c');
                missingFields.push("Email");
                this.showErrorMessage("email", "Email is required");
            }
            if (!this.homePhone) {
                isValid = false;
                console.log('d');
                missingFields.push("Phone");
                this.showErrorMessage("homePhone", "Phone is required");
            }
            if (!this.howDidCustomerFindUs) {
                isValid = false;
                console.log('e');
                missingFields.push("Referral Source");
                this.showErrorMessage("howDidCustomerFindUs", "Referral Source is required");
            } else {
                if (this.howDidCustomerFindUs === "Referral Partner" && !this.selectedPartnerId) {
                    isValid = false;
                    console.log('f');
                    missingFields.push("Referral Partner");
                    this.showErrorMessage("selectedPartnerId", "Referral Partner is required");
                } else if (this.howDidCustomerFindUs === "Customer Referral" && !this.selectedCustomerId) {
                    isValid = false;
                    console.log('g');
                    missingFields.push("Customer Name");
                    this.showErrorMessage("selectedCustomerId", "Customer Name is required");
                }
            }
            if (!this.street) {
                isValid = false;
                console.log('h');
                missingFields.push("Street");
                this.showErrorMessage("street", "Street is required");
            }
            if (!this.city) {
                isValid = false;
                console.log('i');
                missingFields.push("City");
                this.showErrorMessage("city", "City is required");
            }
            if (!this.province) {
                isValid = false;
                console.log('j');
                missingFields.push("State");
                this.showErrorMessage("province", "State/Province is required");
            }
            if (!this.postalCode) {
                isValid = false;
                console.log('k');
                missingFields.push("Zip Code");
                this.showErrorMessage("postalCode", "Zip Code is required");
            }
            if (!this.companyName) {
                isValid = false;
                console.log('l');
                missingFields.push("Company Name");
                this.showErrorMessage("companyName", "Company Name is required");
            }
            // Common validation
            if (!this.policyCoverageType) {
                isValid = false;
                console.log('m');
                missingFields.push("Policy Coverage Type");
                this.showErrorMessage("policyCoverageType", "Policy Coverage Type is required");
            }
            if (!this.effectiveDate) {
                isValid = false;
                console.log('n');
                missingFields.push("Effective Date");
                this.showErrorMessage("effectiveDate", "Effective Date is required");
            }
        }

        
        // If validation fails, show a toast and return false
        console.log('hahahahhaha sakkyo');
        if (!isValid) {
            this.showToast("Error", `Please fill in the following fields: ${missingFields.join(", ")}`, "error");
            console.log('laaaaaaaaaa');
            return false;
        }
        console.log('done');
        return true;
        
    }

    // Handles the save button click (e.g., to create an account or policy)
    handleCreateAccountOrPolicy() {
        console.log('account ra policy banaudai');
        if (this.validateFields()) {
            console.log('validate bhayo');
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
            accountData.ShippingStateCode = this.province;
            accountData.ShippingPostalCode = this.postalCode;
            accountData.Mailing_County__c = this.county;
            accountData.AccountId = this.selectedAccountId;
            accountData.Partner__c = this.selectedPartnerId;
            accountData.Customer_Name__c = this.selectedCustomerId;

            createAccountOrPolicy({ accountData })
                .then((result) => {
                    this.showToast("Success", "Account and Policy created successfully", "success");
                    console.log('banyoo');
                })
                .catch((error) => {
                    this.showToast("Error", error.body.message, "error");
                })
                .finally(() => {
                    this.isLoading = false;
                });
        }
    }

    // Handles changes in the address component (optional)
    addressInputChange(event) {
        const field = event.target.name;
        const value = event.target.value; // Correct the assignment to field value
        if (field === "street") {
            this.street = value;
        } else if (field === "city") {
            this.city = value;
        } else if (field === "province") {
            this.province = value;
        } else if (field === "postcalCode") {
            this.postalCode = value;
        } else if (field === "country") {
            this.country = value;
        }
    }
}