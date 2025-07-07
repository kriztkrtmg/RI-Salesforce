import { LightningElement, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getPicklistValues } from "lightning/uiObjectInfoApi";
import getPolicyRecordTypeId from "@salesforce/apex/RI_QuickProposal.getPolicyRecordTypeId";
import createAccountOrPolicy from "@salesforce/apex/RI_QuickProposal.createAccountOrPolicy";
import getAccountRecordTypeId from "@salesforce/apex/RI_QuickProposal.getAccountRecordTypeIdForLOB";
import POLICY_TYPE_FIELD from "@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c";
import REFFERAL_TYPE_FIELD from "@salesforce/schema/Account.VRNA__Referral_Source__c";

export default class Ri_NewBusinessFlow_Commercial_Form extends LightningElement {
	@track Is_Quoting_Property__c = true;
	esignImageUrl = "https://s3.us-east-1.amazonaws.com/ri.sage-image/new_business/esign_sample.png";
	@track policyCoverageOptions = [];
	@track referralSourceOptions = [];
	@track policyRecordTypeId;
	fullAccountName = "";
	@track policyType = "";
	@track accountRecordTypeId; // Add accountRecordTypeId to wire the referral source picklist
	isLoading = false;
	isSaved = false;
	policyId = "";
	@track showNewBusinessFlow = false;
	@track mapMarkers = [];
	@track coverageMapMarkers = [];
	@track formData = {
        companyName: '',
        fein: '',
        businessStartDate: '',
        firstName: '',
        lastName: '',
        businessPhone: '',
        mobilePhone: '',
        email: '',
        policyCoverageType: '',
        effectiveDate: '',
        howDidCustomerFindUs: '',
		street: '',
        city: '',
        state: '',
        zip: '',
		selectedCustomerId : '',
		selectedPartnerId : ''
    };
    @track isSelectedPartner = false;
    @track isSelectedCustomer = false;
	@track coverageState;
    @track coverageCity;
    @track coverageZip;
    @track coverageAddress;
	@track department = "Commercial";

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

	partnerFilterCriteria = {
		criteria: [
			{
				field: "Partner__c.sClaim_Status__c",
				operator: "eq",
				value: "Claimed"
			}
		],
		filterLogic: "1"
	};

	@wire(getPolicyRecordTypeId, { lob: "Commercial", selectedAccountId: null })
	wiredPolicyRecordTypeId(wireResult) {
		const { data, error } = wireResult;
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
		}
	}

	handleFieldChange(event) {
        const { name, value } = event.target;
        this.formData[name] = value;
        if (name === 'howDidCustomerFindUs') {
            this.isSelectedPartner = value === 'Referral Partner';
            this.isSelectedCustomer = value === 'Customer Referral';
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

	// Method to reset the error messages for all fields
	resetFieldErrors() {
		// Reset lightning-input fields
		const fields = this.template.querySelectorAll("lightning-input");
		fields.forEach((field) => {
			field.setCustomValidity("");
			field.reportValidity(); // Reset field validity
		});

		// Reset lightning-combobox fields
        const comboBoxes = this.template.querySelectorAll('lightning-combobox');
        comboBoxes.forEach((combo) => {
            combo.setCustomValidity('');
            combo.reportValidity(); // Reset combobox validity
        });

        // Reset lightning-record-picker
        const recordPickers = this.template.querySelectorAll('lightning-record-picker, c-record-picker');
        recordPickers.forEach((picker) => {
            if (typeof picker.setCustomValidity === 'function') {  // Ensure method exists to avoid runtime error
            picker.setCustomValidity('');
            picker.reportValidity(); // Reset picker validity
            }
        });
	}

	// Method to show error message next to the field
	showErrorMessage(fieldName, message) {
		const inputField = this.template.querySelector(`[data-id ="${fieldName}"]`);
		if (inputField) {
			inputField.setCustomValidity(message);
			inputField.reportValidity(); // Trigger display of error message
		}
	}

	handleCoverageAddressToggle(event) {
        this.Is_Quoting_Property__c = event.target.checked;
        if (this.Is_Quoting_Property__c) {
            this.coverageStreet = '';
            this.coverageCity = '';
            this.coverageState = '';
            this.coveragePostalCode = '';
            this.coverageCountry = '';
            this.coverageMapMarkers = [];
        }
    }

    handleCoverageAddressChange(event) {
        const address = event.detail;
        this.coverageStreet = address.street;
        this.coverageCity = address.city;
        this.coverageState = address.province;
        this.coveragePostalCode = address.postalCode;
        this.coverageCountry = address.country;

        if (address.street && address.city) {
            this.coverageMapMarkers = [{
                location: {
                    Street: address.street,
                    City: address.city,
                    State: address.province,
                    PostalCode: address.postalCode,
                    Country: address.country
                },
                title: 'Coverage Location',
                description: 'Selected coverage address'
            }];
        } else {
            this.coverageMapMarkers = [];
        }
    }

	validateFields() {
		let isValid = true;
		let missingFields = [];
		// Reset the error messages for all fields before validation
		this.resetFieldErrors();
		// Personal validation
		if (!this.formData.firstName) {
			isValid = false;
			missingFields.push("First Name");
			this.showErrorMessage("firstName", "First Name is required");
		}
		if (!this.formData.lastName) {
			isValid = false;
			missingFields.push("Last Name");
			this.showErrorMessage("lastName", "Last Name is required");
		}
		if (!this.formData.email) {
			isValid = false;
			missingFields.push("Email");
			this.showErrorMessage("email", "Email is required");
		}
		if (!this.formData.businessPhone) {
			isValid = false;
			missingFields.push("Phone");
			this.showErrorMessage("businessPhone", "Phone is required");
		}
		if (!this.formData.howDidCustomerFindUs) {
			isValid = false;
			missingFields.push("Referral Source");
			this.showErrorMessage("howDidCustomerFindUs", "Referral Source is required");
		} else {
			if (this.formData.howDidCustomerFindUs === "Referral Partner" && !this.selectedPartnerId) {
				isValid = false;
				missingFields.push("Referral Partner");
				this.showErrorMessage("selectedPartnerId", "Referral Partner is required");
			} else if (this.formData.howDidCustomerFindUs === "Customer Referral" && !this.selectedCustomerId) {
				isValid = false;
				missingFields.push("Customer Name");
				this.showErrorMessage("selectedCustomerId", "Customer Name is required");
			}
		}
		if (!this.street) {
			isValid = false;
			missingFields.push("Street");
		}
		if (!this.city) {
			isValid = false;
			missingFields.push("City");
		}
		if (!this.state) {
			isValid = false;
			missingFields.push("State");
		}
		if (!this.zip) {
			isValid = false;
			missingFields.push("Zip Code");
		}
		if (!this.country) {
			isValid = false;
			missingFields.push("Country");
		}
		if (!this.formData.companyName) {
			isValid = false;
			missingFields.push("Company Name");
			this.showErrorMessage("companyName", "Company Name is required");
		}

		if (!this.Is_Quoting_Property__c) {
			if (!this.coverageStreet) {
				isValid = false;
				missingFields.push("Coverage Street");
			}
			if (!this.coverageCity) {
				isValid = false;
				missingFields.push("Coverage City");
			}
			if (!this.coverageState) {
				isValid = false;
				missingFields.push("Coverage State");
			}
			if (!this.coveragePostalCode) {
				isValid = false;
				missingFields.push("Coverage Postal Code");
			}
			if (!this.coverageCountry) {
				isValid = false;
				missingFields.push("Coverage Country");
			}
		}

		// Common validation
		if (!this.formData.policyCoverageType) {
			isValid = false;
			missingFields.push("Policy Coverage Type");
			this.showErrorMessage("policyCoverageType", "Policy Coverage Type is required");
		}

		// If validation fails, show a toast and return false
		if (!isValid) {
			this.showToast("Error", `Please fill in the following fields: ${missingFields.join(", ")}`, "error");
			return false;
		}
		return true;
	}

	// Handles the save button click (e.g., to create an account or policy)
	handleCreateAccountOrPolicy() {
		if (this.validateFields()) {
			const accountData = {};
			this.isLoading = true;
			accountData.VRNA__First_Name__c = this.formData.firstName;
			accountData.VRNA__Last_Name__c = this.formData.lastName;
			accountData.Phone = this.formData.businessPhone;
			accountData.VRNA__Cell_Phone__c = this.formData.mobilePhone;
			accountData.VRNA__Email__c = this.formData.email;
			accountData.Name = this.formData.companyName;
			accountData.VRNA__Federal_TaxID__c = this.formData.fein;
			accountData.VRNA__Date_Business_Started__c = this.formData.businessStartDate;
			accountData.VRNA__Effective_Date__c = this.formData.effectiveDate;
			accountData.VRNA__Policy_Type__c = this.formData.policyCoverageType;
			accountData.VRNA__Referral_Source__c = this.formData.howDidCustomerFindUs;
			accountData.Partner__c = this.formData.selectedPartnerId;
			accountData.Customer_Name__c = this.formData.selectedCustomerId;
			accountData.BillingStreet = this.street;
            accountData.BillingCity = this.city;
            accountData.BillingStateCode = this.state;
            accountData.BillingPostalCode = this.zip;
            accountData.BillingCountry = this.country;
			accountData.Mailing_County__c = this.county;
			accountData.AccountId = this.selectedAccountId;
			accountData.Lob = "Commercial";
			accountData.Creation_Source__c = "New Business Flow";
			this.effectiveDate = accountData.VRNA__Effective_Date__c;
			this.fullAccountName = accountData.Name;
			this.policyType = accountData.VRNA__Policy_Type__c;
			this.department = accountData.Lob;
			// Address mapping logic
			if (this.Is_Quoting_Property__c) {
				// When checkbox is checked (default) - use main address for both billing and shipping
				accountData.ShippingStreet = this.street;
				accountData.ShippingCity = this.city;
				accountData.ShippingStateCode = this.state;
				accountData.ShippingPostalCode = this.zip;
				accountData.ShippingCountry = this.country;
			} else {
				// When checkbox is unchecked - main address goes to billing, coverage address to shipping
				accountData.ShippingStreet = this.coverageStreet;
				accountData.ShippingCity = this.coverageCity;
				accountData.ShippingStateCode = this.coverageState;
				accountData.ShippingPostalCode = this.coveragePostalCode;
				accountData.ShippingCountry = this.coverageCountry;
			}

			createAccountOrPolicy({ accountData })
				.then((result) => {
					this.policyId = result;
					this.isSaved = true;
					this.showToast("Success", "Account and Policy created successfully", "success");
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

	showToast(title, message, variant) {
		const event = new ShowToastEvent({
			title: title,
			message: message,
			variant: variant
		});
		this.dispatchEvent(event);
	}

	handleBackClick() {
		this.showNewBusinessFlow = true;
	}
}
