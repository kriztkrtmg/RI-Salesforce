import { LightningElement, track, wire, api } from "lwc";
import { getPicklistValuesByRecordType } from "lightning/uiObjectInfoApi";
import POLICY_OBJECT from "@salesforce/schema/VRNA__Policy__c";
import ACCOUNT_OBJECT from "@salesforce/schema/Account";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getPolicyRecordTypeId from "@salesforce/apex/RI_QuickProposal.getPolicyRecordTypeIdForLOB";
import getAccountRecordTypeId from "@salesforce/apex/RI_QuickProposal.getAccountRecordTypeIdForLOB";
import { getRecord } from "lightning/uiRecordApi";
import getProposals from "@salesforce/apex/RI_QuickProposal.getProposals";
import NAME_FIELD from "@salesforce/schema/VRNA__Policy__c.Name";
import ACCOUNT_NAME_FIELD from "@salesforce/schema/Account.Name";
import createAccount from "@salesforce/apex/RI_QuickProposal.createAccount";
import createQuote from "@salesforce/apex/RI_QuickProposal.createQuote";
import prepareUploadRequest from "@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest";
import { refreshApex } from "@salesforce/apex";

export default class QuickProposal extends LightningElement {
	@api recordId;
	@track isCreatingNewAccount = false;
	@track selectedLOB = "";
	@track firstName = "";
	@track lastName = "";
	@track homePhone = "";
	@track mobilePhone = "";
	@track email = "";
	@track companyName = "";
	@track fein = "";
	@track businessStartDate = "";
	@track policyCoverageType = "";
	@track referralSource = "";
	@track effectiveDate = "";
	@track currentPremium = "";
	@track accountManager = "";
	@track policyCoverageOptions = [];
	@track referralSourceOptions = [];
	@track isPersonal = false;
	@track isCommercial = false;
	@track quoteDetails = [];
	@track error;
	@track selectedPolicyId = "";
	@track selectedAccountId = "";
	selectedPolicyName = "";
	@track selectedCarrierAccountId = "";
	selectedAccountManagerId = "";
	carrierName = "";
	@track premiumAmount = "";
	@track quotePremiumAmount = "";
	@track policyTerm = "";
	@track recommendedQuote = false;
	@track isDocumentUploadVisible = false;
	@track isAddQuote = false;
	@track policyRecordTypeId;
	@track accountRecordTypeId;
	addedQuotes = [];
	@track proposalPage = false;
	@track proposals = [];
	@track selectedProposal;
	accountId;
	isLoading = false;
	street;
	city;
	state;
	county;
	zip;
	@track fileData;
	@track fileName;
	@track fileExtension;
	uploadDocument;
	@track isSelectedPolicy;
	@track proposalExists = false;
	wiredProposal;
	wiredPolicyRecordType;
	wiredPolicyTypePicklistValues;
	@track selectedPartnerId = "";
	@track isSelectedPartner = false;

	quoteColumns = [
		{ label: "Carrier", fieldName: "carrierName" },
		{ label: "Premium", fieldName: "premiumAmount" },
		{ label: "Term", fieldName: "policyTerm" },
		{ label: "File", fieldName: "fileName" },
		{ label: "Recommended?", fieldName: "recommendedQuote" }
	];

	proposalColumns = [
		{ label: "Carrier", fieldName: "CarrierName" },
		{ label: "Premium", fieldName: "Premium__c" },
		{ label: "Status", fieldName: "Status__c" }
	];

	@wire(getRecord, { recordId: "$selectedPolicyId", fields: [NAME_FIELD] })
	wiredPolicy({ error, data }) {
		if (data) {
			this.selectedPolicyName = data.fields.Name.value;
		} else if (error) {
			this.showToast("Error", error.body.message, "error");
		}
	}

	connectedCallback() {
		if (this.recordId) {
			this.selectedPolicyId = this.recordId;
		}
	}

	// Wire to get carrier account name by account ID
	@wire(getRecord, { recordId: "$selectedCarrierAccountId", fields: [ACCOUNT_NAME_FIELD] })
	wiredCarrierAccount({ error, data }) {
		if (data) {
			this.carrierName = data.fields.Name.value;
			console.log("this.carrierName:", this.carrierName);
		} else if (error) {
			this.showToast("Error", error.body.message, "error");
		}
	}

	get lobOptions() {
		return [
			{ label: "Personal", value: "Personal" },
			{ label: "Commercial", value: "Commercial" }
		];
	}

	@wire(getPolicyRecordTypeId, { lob: "$selectedLOB", selectedAccountId: "$selectedAccountId" })
	wiredPolicyRecordTypeId(wireResult) {
		const { data, error } = wireResult;
		this.wiredPolicyRecordType = wireResult;
		if (data) {
			this.policyRecordTypeId = data;
		} else if (error) {
			this.error = error.body.message;
		}
	}

	@wire(getAccountRecordTypeId, { lob: "$selectedLOB" })
	wiredAccountRecordTypeId({ error, data }) {
		if (data) {
			this.accountRecordTypeId = data;
		} else if (error) {
			this.error = error.body.message;
		}
	}

	@wire(getProposals, { policyId: "$selectedPolicyId" })
	wiredProposedCarriers(wireResult) {
		this.isLoading = true;
		const { data, error } = wireResult;
		this.wiredProposal = wireResult;
		if (data && data.length > 0) {
			this.proposalExists = true;
			this.proposals = data.map((record) => ({
				CarrierName: record.Carrier_Name__r.Name,
				Premium__c: record.Premium__c,
				Status__c: record.Status__c,
				Id: record.Id,
				selected: false
			}));
		} else if (error) {
			this.error = error;
			this.proposalExists = false;
			this.proposals = [];
		}
		this.isLoading = false;
	}

	handleProposalRowSelection(event) {
		const selectedRows = event.detail.selectedRows; // This contains the selected rows
		if (selectedRows.length > 0) {
			this.selectedProposal = selectedRows; // Store the selected proposals
			console.log("selectedProposal:", this.selectedProposal);
		} else {
			this.selectedProposal = null; // Reset if no rows are selected
		}
	}

	@wire(getPicklistValuesByRecordType, {
		objectApiName: POLICY_OBJECT,
		recordTypeId: "$policyRecordTypeId"
	})
	wiredPicklistValues(wireResult) {
		const { data, error } = wireResult;
		this.wiredPolicyTypePicklistValues = wireResult;
		if (data) {
			const policyTypeField = data.picklistFieldValues?.VRNA__Policy_Type__c;
			if (policyTypeField && policyTypeField.values) {
				this.policyCoverageOptions = policyTypeField.values.map((item) => ({
					label: item.label,
					value: item.value
				}));
			}
		} else if (error) {
			console.error("Error fetching picklist values:", error);
		}
	}

	@wire(getPicklistValuesByRecordType, {
		objectApiName: ACCOUNT_OBJECT,
		recordTypeId: "$accountRecordTypeId"
	})
	wiredReferralSourcePicklistValues({ error, data }) {
		if (data) {
			const referralSourceField = data.picklistFieldValues?.VRNA__Referral_Source__c;
			if (referralSourceField && referralSourceField.values) {
				this.referralSourceOptions = referralSourceField.values.map((item) => ({
					label: item.label,
					value: item.value
				}));
			}
		} else if (error) {
			console.error("Error fetching picklist values:", error);
		}
	}

	handleLOBChange(event) {
		this.selectedLOB = event.detail.value;
		this.toggleLOBFields();
	}

	toggleLOBFields() {
		this.policyCoverageType = "";
		this.selectedAccountId = "";
		if (this.selectedLOB === "Personal") {
			this.isPersonal = true;
			this.isCommercial = false;
		} else if (this.selectedLOB === "Commercial") {
			this.isPersonal = false;
			this.isCommercial = true;
		}
	}

	handlePolicySelectChange(event) {
		this.isLoading = true;
		this.selectedPolicyId = event.detail.recordId;
		this.selectedAccountId = null;
		if (this.selectedPolicyId) {
			this.isSelectedPolicy = true;
		} else {
			this.isSelectedPolicy = false;
		}
		this.isLoading = false;
	}

	handlePartnerSelectChange(event) {
		this.isLoading = true;
		this.selectedPartnerId = event.detail.recordId;
		this.selectedAccountId = null;
		if (this.selectedPartnerId) {
			this.isSelectedPartner = true;
		} else {
			this.isSelectedPartner = false;
		}
		this.isLoading = false;
	}

	handleAccountSelectChange(event) {
		this.isLoading = true;
		this.selectedAccountId = event.detail.recordId;
		console.log("this.selectedAccountId:", this.selectedAccountId);
		if (this.selectedAccountId) {
			this.isSelectedAccount = true;
			Promise.resolve().then(() => {
				refreshApex(this.wiredPolicyRecordType);
				refreshApex(this.wiredPolicyTypePicklistValues);
			});
		} else {
			this.isSelectedAccount = false;
		}
		this.isLoading = false;
	}

	handleAccountManagerSelectChange(event) {
		this.selectedAccountManagerId = event.detail.recordId;
	}

	handleCarrierSelectChange(event) {
		this.selectedCarrierAccountId = event.detail.recordId;
	}

	handleAddQuotes() {
		this.resetAll();
		this.isCreatingNewAccount = false;
		this.selectedAccountId = null;
		if (this.selectedPolicyId) {
			this.isAddQuote = true;
		} else {
			this.showToast("Error", "Please select a policy", "error");
		}
	}

	handleSendProposalWithSelectedPolicy() {
		this.isCreatingNewAccount = false;
		if (this.selectedPolicyId) {
			this.isAddQuote = false;
			this.proposalPage = true;
		} else {
			this.showToast("Error", "Please select a policy", "error");
		}
	}

	handleFieldChange(event) {
		const field = event.target.name;
		const value = event.target.value;

		// Use field names to update specific properties
		if (field === "quotePremiumAmount") {
			this.quotePremiumAmount = value;
		} else if (field === "policyTerm") {
			this.policyTerm = value;
		} else if (field === "recommendedQuote") {
			this.recommendedQuote = event.target.checked;
		} else if (field === "firstName") {
			this.firstName = value;
		} else if (field === "lastName") {
			this.lastName = value;
		} else if (field === "homePhone") {
			this.homePhone = value;
		} else if (field === "mobilePhone") {
			this.mobilePhone = value;
		} else if (field === "email") {
			this.email = value;
		} else if (field === "companyName") {
			this.companyName = value;
		} else if (field === "fein") {
			this.fein = value;
		} else if (field === "businessStartDate") {
			this.businessStartDate = value;
		} else if (field === "businessPhone") {
			this.businessPhone = value;
		} else if (field === "policyCoverageType") {
			this.policyCoverageType = value;
		} else if (field === "effectiveDate") {
			this.effectiveDate = value;
		} else if (field === "selectedAccountManagerId") {
			this.selectedAccountManagerId = value;
		} else if (field === "currentPremium") {
			this.currentPremium = value;
		} else if (field === "referralSource") {
			this.referralSource = value;
			if (this.referralSource === "Referral Partner") {
				this.isSelectedPartner = true;
			} else {
				this.isSelectedPartner = false;
			}
		}
	}

	addressInputChange(event) {
		this.street = event.target.street;
		this.city = event.target.city;
		this.state = event.target.province;
		this.county = event.target.county;
		this.zip = event.target.postalCode;
	}

	handleAddQuote() {
		if (this.addedQuotes.length > 0) {
			this.addedQuotes = [];
		}
	}

	toggleCreateNewAccount() {
		this.isCreatingNewAccount = !this.isCreatingNewAccount;
		this.isAddQuote = false;
		this.selectedLOB = "";
		this.isPersonal = false;
		this.isCommercial = false;
		this.selectedAccountId = "";
	}

	validateFields() {
		let isValid = true;
		let missingFields = [];

		// Reset the error messages for all fields before validation
		this.resetFieldErrors();

		if (!this.selectedAccountId) {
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
			if (!this.referralSource) {
				isValid = false;
				missingFields.push("Referral Partner");
				this.showErrorMessage("referralSource", "Referral Source is required");
			}

			// Commercial validation
			if (this.isCommercial) {
				if (!this.companyName) {
					isValid = false;
					missingFields.push("Company Name");
					this.showErrorMessage("companyName", "Company Name is required");
				}
				if (!this.fein) {
					isValid = false;
					missingFields.push("FEIN/SS");
					this.showErrorMessage("fein", "FEIN/SS is required");
				}
				if (!this.businessStartDate) {
					isValid = false;
					missingFields.push("Business Start Date");
					this.showErrorMessage("businessStartDate", "Business Start Date is required");
				}
			}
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

	validateQuote() {
		let isValid = true;
		let missingFields = [];

		if (!this.quotePremiumAmount) {
			isValid = false;
			missingFields.push("Premium Amount");
		}
		if (!this.selectedCarrierAccountId) {
			isValid = false;
			missingFields.push("Carrier Name");
		}

		if (!isValid) {
			this.showToast("Error", `Please fill in the following fields: ${missingFields.join(", ")}`, "error");
		}

		return isValid;
	}

	handleAddMore() {
		this.isLoading = true;
		if (this.validateQuote()) {
			// Create the new quote detail object
			const displayQuoteDetail = {
				carrierName: this.carrierName,
				premiumAmount: this.quotePremiumAmount,
				policyTerm: this.policyTerm,
				recommendedQuote: this.recommendedQuote,
				fileName: this.fileName
			};

			const createQuoteData = {
				Carrier_Name__c: this.selectedCarrierAccountId,
				Premium__c: this.quotePremiumAmount,
				Policy_Term__c: this.policyTerm,
				Competitive_Quote_Flag__c: this.recommendedQuote,
				Policy__c: this.selectedPolicyId
			};

			console.log("createQuoteData:", createQuoteData.Carrier_Name__c);
			createQuote({ quoteData: createQuoteData })
				.then((result) => {
					refreshApex(this.wiredProposal);
					this.quoteDetails = [...this.quoteDetails, displayQuoteDetail];
					if (this.fileData) {
						const file = this.fileData;
						prepareUploadRequest({
							fileName: this.fileName,
							fileExtension: this.fileExtension,
							recordId: result,
							documentType: "OTH",
							notes: "Notes",
							customDocumentTypeName: null
						})
							.then((uploadRequest) => {
								this.uploadDocument.handleFileUpload(file, uploadRequest);
							})
							.catch((error) => {
								this.showToast("Error", error.body.message, "error");
							});
					}

					this.showToast("Success", `Quote created successfully: ${result}`, "success");
					this.resetQuoteDetailsForm();
				})
				.catch((error) => {
					this.showToast("Error", error.body.message, "error");
				});

			// Reset the form after adding a new quote
			this.resetQuoteDetailsForm();
		} else {
			// Show error toast if validation fails
			this.showToast("Error", "Please fill in all required fields correctly.", "error");
		}
		this.isLoading = false;
	}

	handleCreateAccount() {
		if (this.validateFields()) {
			const accountData = {};
			this.isLoading = true;
			console.log("this.isLoading:", this.isLoading);

			accountData.VRNA__First_Name__c = this.firstName;
			accountData.VRNA__Last_Name__c = this.lastName;
			accountData.Phone = this.homePhone;
			accountData.VRNA__Cell_Phone__c = this.mobilePhone;
			accountData.VRNA__Email__c = this.email;
			accountData.Name = this.firstName + " " + this.lastName;

			if (this.isCommercial) {
				accountData.Name = this.companyName;
				accountData.VRNA__Federal_TaxID__c = this.fein;
				accountData.VRNA__Date_Business_Started__c = this.businessStartDate;
			}

			accountData.VRNA__Account_Manager__c = this.selectedAccountManagerId;
			accountData.Lob = this.selectedLOB;
			accountData.VRNA__Effective_Date__c = this.effectiveDate;
			accountData.VRNA__Policy_Type__c = this.policyCoverageType;
			accountData.VRNA__Referral_Source__c = this.referralSource;
			accountData.VRNA__Target_Premium__c = this.currentPremium;
			accountData.ShippingStreet = this.street;
			accountData.ShippingCity = this.city;
			accountData.ShippingStateCode = this.state;
			accountData.ShippingPostalCode = this.zip;
			accountData.Mailing_County__c = this.county;
			accountData.AccountId = this.selectedAccountId;
			accountData.Partner__c = this.selectedPartnerId;

			console.log("accountData:", accountData);

			createAccount({ accountData })
				.then((result) => {
					this.selectedPolicyId = result;
					this.isSelectedPolicy = true;
					this.selectedAccountId = "";
					this.isSelectedAccount = false;
					this.showToast("Success", "Record created successfully", "success");
					this.resetAll();
					console.log("this.selectedPolicyId:", this.selectedPolicyId);
					this.handleAddQuotes();
				})
				.catch((error) => {
					this.showToast("Error", error.body.message, "error");
				})
				.finally(() => {
					this.isLoading = false;
				});
		}
	}

	cancleQuote() {
		this.isAddQuote = false;
		this.isCreatingNewAccount = false;
		this.proposalPage = false;
		this.selectedAccountId = null;
		this.quoteDetails = [];
		this.resetAll();
	}

	handleHome() {
		this.isAddQuote = false;
		this.isCreatingNewAccount = false;
		this.proposalPage = false;
		this.selectedAccountId = "";
		this.selectedPolicyId = "";
		this.quoteDetails = [];
		this.isSelectedPolicy = false;
		this.isSelectedAccount = false;
		this.selectedProposal = false;
		this.selectedLOB = "";
		this.resetAll();
		const recordPicker = this.template.querySelector("lightning-record-picker");
		if (recordPicker) {
			recordPicker.clearSelection();
		}
	}

	resetAll() {
		this.quoteDetails = [];
		this.selectedProposal = false;
		refreshApex(this.wiredProposal);
		this.resetAccountFields();
		this.resetQuoteDetailsForm();
	}

	cancleProposal() {
		if (this.quoteDetails.length > 0) {
			this.isAddQuote = true;
		} else {
			this.isContinueWithSelectedPolicy = false;
		}
		this.isCreatingNewAccount = false;
		this.proposalPage = false;
	}

	resetQuoteDetailsForm() {
		this.quotePremiumAmount = "";
		this.policyTerm = "";
		this.recommendedQuote = false;
		this.selectedCarrierAccountId = "";
		this.fileName = "";
		this.fileData = null;
		this.selectedAccountId = "";
	}

	resetAccountFields() {
		this.firstName = "";
		this.lastName = "";
		this.homePhone = "";
		this.mobilePhone = "";
		this.email = "";
		this.companyName = "";
		this.fein = "";
		this.businessStartDate = "";
		this.businessPhone = "";
		this.selectedAccountManagerId = "";
		this.effectiveDate = "";
		this.policyCoverageType = "";
		this.referralSource = "";
		this.currentPremium = "";
		this.street = "";
		this.city = "";
		this.state = "";
		this.zip = "";
		this.county = "";
		this.selectedAccountId = "";
		this.selectedPartnerId = "";
	}

	handleProposalPage() {
		if (this.carrierName && this.quotePremiumAmount) {
			this.handleAddMore();
		}
		this.proposalPage = true;
		this.isCreatingNewAccount = false;
		this.isAddQuote = false;
		this.resetQuoteDetailsForm();
		this.quoteDetails = [];
		this.clearAccountForm();
	}

	handleFileChange(event) {
		const file = event.target.files[0];
		if (file) {
			this.fileName = file.name;
			this.fileData = file;
			this.fileExtension = file.name.split(".").pop();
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
}