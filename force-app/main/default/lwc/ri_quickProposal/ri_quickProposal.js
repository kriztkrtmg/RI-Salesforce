import { LightningElement, track, wire, api } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { NavigationMixin } from "lightning/navigation";
import { getRecord, getRecordNotifyChange } from "lightning/uiRecordApi";
import { getObjectInfo, getPicklistValues } from "lightning/uiObjectInfoApi";
import { refreshApex } from "@salesforce/apex";
import LightningConfirm from "lightning/confirm";
import USER_ID from '@salesforce/user/Id';  // Get current user's ID

// Delay in milliseconds to wait for backend triggers to complete
const TRIGGER_PROCESSING_DELAY = 2000;

// Apex Controllers
import createTemplate from "@salesforce/apex/RI_DocuSealTemplateController.createTemplate";
import deleteCoverage from "@salesforce/apex/RI_QuickProposal.deleteCoverage";
import deleteDocument from "@salesforce/apex/RI_VDocAPIService.deleteDocument";
import deleteProposal from "@salesforce/apex/RI_QuickProposal.deleteProposal";
import fetchPDF from "@salesforce/apex/RI_DocuSealSubmissionController.fetchPDF";
import generateEmailPreview from "@salesforce/apex/RI_ProposalEmailHelper.generateEmailPreview";
// Moved to ri_proposalPreviewModal — kept for reference
// import generateHtmlContentForProposalPages from "@salesforce/apex/RI_ProposalVisualForcePageHelper.generateHtmlContentForProposalPages";
import generatePagePreview from "@salesforce/apex/RI_ProposalVisualForcePageHelper.generatePagePreview";
import getAccountRecordTypeId from "@salesforce/apex/RI_QuickProposal.getAccountRecordTypeIdForLOB";
import getContactsForRecord from "@salesforce/apex/RI_EmailController.getContactsForRecord";
import getCoverages from "@salesforce/apex/RI_QuickProposal.getCoverages";
import getPolicyRecordTypeId from "@salesforce/apex/RI_QuickProposal.getPolicyRecordTypeId";
import getProposals from "@salesforce/apex/RI_QuickProposal.getProposals";
import getSelectedDocIds from "@salesforce/apex/RI_QuickProposal.getSelectedDocIds";
import getSynergyToken from "@salesforce/apex/RI_DocumentUploadController.getSynergyToken";
import getSynergyVDocsBaseUrl from "@salesforce/apex/RI_SynergyHttpService.getSynergyVDocsBaseUrl";
import getUploadUrl from "@salesforce/apex/RI_DocumentUploadController.getUploadUrl";
import getUploadedDocuments from "@salesforce/apex/RI_DocumentUploadController.searchDocuments";
import prepareUploadRequest from "@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest";
import sendEmailWithFiles from "@salesforce/apex/RI_EmailController.sendEmailWithFiles";
import updateProposal from "@salesforce/apex/RI_QuickProposal.updateProposal";
import createAccountOrPolicy from "@salesforce/apex/RI_QuickProposal.createAccountOrPolicy";
import createOrUpdateCoverages from "@salesforce/apex/RI_QuickProposal.createOrUpdateCoverages";
import createQuote from "@salesforce/apex/RI_QuickProposal.createQuote";

// Schema Fields
import NAME_FIELD from "@salesforce/schema/VRNA__Policy__c.Name";
import PRIMARY_PRODUCER_EMAIL_FIELD from "@salesforce/schema/VRNA__Policy__c.VRNA__Primary_Producer__r.Email";
import ACCOUNT_MANAGER_EMAIL_FIELD from "@salesforce/schema/VRNA__Policy__c.VRNA__Account_Manager__r.Email";
import ACCOUNT_NAME_FIELD from "@salesforce/schema/Account.Name";
import POLICY_TYPE_FIELD from "@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c";
import REFFERAL_TYPE_FIELD from "@salesforce/schema/Account.VRNA__Referral_Source__c";
import COVERAGE_OPTION_FIELD from "@salesforce/schema/Proposed_Coverage__c.Option__c";
import COVERAGE_TYPE_FIELD from "@salesforce/schema/Proposed_Coverage__c.Coverage_Type__c";
import PROPOSAL_STATUS_TYPE_FIELD from "@salesforce/schema/Proposed_Carrier__c.Status__c";

// Schema Objects
import PROPOSED_COVERAGE_OBJECT from "@salesforce/schema/Proposed_Coverage__c";
import PROPOSAL_OBJECT from "@salesforce/schema/Proposed_Carrier__c";

// Custom Permissions
//import hasPermission from "@salesforce/customPermission/RNG_Beta_User_Visibility";

export default class QuickProposal extends NavigationMixin(LightningElement) {
	@api recordId;
	@track isOpenedInRecord = false;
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
	@track selectedBillingCompanyAccountId = "";
	selectedAccountManagerId = "";
	carrierName = "";
	@track premiumAmount = "";
	@track quotePremiumAmount = "";
	@track policyTerm = "";
	@track comments = "";
	@track recommendedQuote = false;
	@track isDocumentUploadVisible = false;
	@track isAddQuote = false;
	@track isQuoteAdded = true;
	@track policyRecordTypeId;
	@track accountRecordTypeId;
	@track proposalRecordTypeId;
	addedQuotes = [];
	@track proposalPage = false;
	@track proposals = [];
	@track selectedProposal = [];
	accountId;
	isLoading = false;
	@track isSuccess = false;
	@track isError = false;
	street;
	city;
	state;
	county;
	zip;
	fileData;
	@track fileName;
	fileExtension;
	uploadDocument;
	@track isSelectedPolicy;
	@track proposalExists = false;
	wiredProposal;
	wiredContact;
	wiredPolicyRecordType;
	@track selectedPartnerId = "";
	@track selectedCustomerId = "";
	@track isSelectedPartner = false;
	@track isSelectedCustomer = false;
	@track isPreviewModalOpen = false;
	@track previewProposalPages = false;
	@track isDisabledPreview = true;
	@track isDisabledSend = false;
	@track emailBodyHtml = "";
	@track emailBodyPlain = "";
	contacts = [];
	@track selectedContactId = "";
	@track subject = "";
	isProposalWon = false;
	docIds = [];
	base64Files = [];
	isCoveragePreviewModalOpen = false;
	@track proposedCoverageRecordTypeId = "";
	@track coverageTypeOptions = [];
	@track coverageOptions = [];
	coverageTypePicklistData;
	@track proposalStatusOptions = [];
	@track proposalStatus = "";
	@track coverageType = "";
	@track coverageValue = "";
	@track coverageDetail = [];
	@track additionalParams = [];
	@track introductoryComment = "";
	@track recommendationText = "";
	@track isEditModalOpen = false;
	@track currentProposal = "";
	@track selectedCoverageOption = "Coverage";
	proposalId = "";
	@track proposalEditCarrier = "";
	@track proposalEditBillingCompany = "";
	templateName;
	proposalHtmlContent;
	templateResponse = "";
	toEmailAddress = "";
	replyToEmailAddress = "";
	// Tracked slides array
	@track slides = [];
	selectedSlidesArray = [];
	// Map of policyId -> [proposalIds] passed to ri_proposalPreviewModal
	@track previewPoliciesAndProposals = null;
	// Map of policyId -> [proposalIds] passed to ri_proposalEmailSendModal (triggers email/PDF flow)
	@track emailSendPoliciesAndProposals = null;
	selectedCoverageRowId = null;
	documentType = "QUOTE";
	docId = "";
	isEditCoveragePreviewModalOpen = false;
	wiredCoverage;
	wiredDocumentsResult;
	@track uploadedDocuments = [];
	@api isNewBusinessFlow = false;
	@track successMessage;
	@track errorMessage;
	@track editModalErrorMessage;
	messageTimeoutId = null;
	editModalMessageTimeoutId = null;
	hasPendingPolicyChanges = false;
	policyRefreshTimeoutId = null;

	/*get hasPermission() {
		return true;
	}*/

	quoteColumns = [
		{ label: "Issuing Carrier", fieldName: "carrierName" },
		{ label: "Premium", fieldName: "premiumAmount" },
		{ label: "Term (in months)", fieldName: "policyTerm" },
		{ label: "Status", fieldName: "proposalStatus" },
		{ label: "File", fieldName: "fileName" }
	];
	proposalColumns = [
		{
			label: "Issuing Carrier",
			fieldName: "IssuingCarrierUrl",
			type: "url",
			typeAttributes: {
				label: { fieldName: "CarrierName" },
				target: "_self"
			}
		},
		{
			label: "Billing Company",
			fieldName: "BillingCompanyUrl",
			type: "url",
			typeAttributes: {
				label: { fieldName: "BillingCompanyName" },
				target: "_self"
			}
		},
		{ label: "Premium", fieldName: "Premium__c" },
		{ label: "Term (in months)", fieldName: "Policy_Term__c" },
		{ label: "Status", fieldName: "Status__c" },
		{ label: "Comments", fieldName: "Comments__c" },
		{
			type: "action",
			typeAttributes: {
				rowActions: [
					{ label: "Edit", iconName: "utility:edit", name: "edit" },
					{ label: "Delete", iconName: "utility:delete", name: "delete" }
				]
			}
		}
	];
	coverageColumns = [
		{ label: "Coverage Type", fieldName: "Coverage_Type__c" },
		{ label: "Coverage Value", fieldName: "Coverage_Value__c" },
		{
			label: "Action",
			type: "action",
			typeAttributes: {
				rowActions: [{ label: "Remove", iconName: "utility:delete", name: "remove" }]
			}
		}
	];

	coverageColumnsEdit = [
		{
			label: "Option",
			fieldName: "Option__c",
			type: "text"
		},
		{
			label: "Coverage Type",
			fieldName: "Coverage_Type__c",
			type: "text"
		},
		{
			label: "Coverage Value",
			fieldName: "Coverage_Value__c",
			type: "text"
		},
		{
			type: "action",
			typeAttributes: {
				rowActions: [
					{ label: "Edit", name: "edit" },
					{ label: "Delete", name: "delete" }
				]
			}
		}
	];

	carrierAccountFilterCriteria = {
		criteria: [
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Carrier_Broker_Billing_Company"
			},
			{
				fieldPath: "VRNA__Issuing_Carrier__c",
				operator: "eq",
				value: true
			}
		],
		filterLogic: "1 AND 2"
	};

	billingCompanyAccountFilterCriteria = {
		criteria: [
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Carrier_Broker_Billing_Company"
			},
			{
				fieldPath: "VRNA__Billing_Company__c",
				operator: "eq",
				value: true
			},
			{
				fieldPath: "VRNA__MGA_Broker_Checkbox__c",
				operator: "eq",
				value: true
			}
		],
		filterLogic: "1 AND (2 OR 3)"
	};

	policyFilterCriteria = {
		criteria: [
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Remarket_PL"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Renewal Prep"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Policy Review"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Quoting"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Proposal"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Pending"
			},
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Remarket_P_C"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Renewal Prep"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Policy Review"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Quoting"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Submission to Carrier(s)"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Proposal"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Pending"
			},
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Prospective_PL"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Pre-Qualification"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Quoting"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Proposal"
			},
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Prospective_P_C"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Pre-Qualification"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Quoting"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Submission to Carrier(s)"
			},
			{
				fieldPath: "VRNA__Status__c",
				operator: "eq",
				value: "Proposal"
			}
		],
		filterLogic:
			"1 AND (2 OR 3 OR 4 OR 5 OR 6) OR 7 AND (8 OR 9 OR 10 OR 11 OR 12 OR 13) OR 14 AND (15 OR 16 OR 17) OR 18 AND (19 OR 20 OR 21 OR 22)"
	};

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

	accountManagerFilterCriteria = {
		criteria: [
			{
				fieldPath: "VRNA__Account_Manager__c",
				operator: "eq",
				value: true
			}
		],
		filterLogic: "1"
	};

	@wire(getRecord, {
		recordId: "$selectedPolicyId",
		fields: [NAME_FIELD, PRIMARY_PRODUCER_EMAIL_FIELD, ACCOUNT_MANAGER_EMAIL_FIELD]
	})
	wiredPolicy({ error, data }) {
		if (data) {
			this.selectedPolicyName = data.fields.Name.value;

			this.replyToEmailAddress =
				data.fields?.VRNA__Primary_Producer__r?.value?.fields?.Email?.value ||
				data.fields?.VRNA__Account_Manager__r?.value?.fields?.Email?.value;
		} else if (error) {
			this.showToast("Error", error.body.message, "error");
		}
	}

	@api
	get proposalLoadingMessage() {
		return `Almost there! Your details are being processed.`;
	}

	connectedCallback() {
		if (this.recordId) {
			this.selectedPolicyId = this.recordId;
			this.isOpenedInRecord = true;
			this.updatePolicyField();
		} else {
			this.selectedPolicyId = "";
			this.templateResponse = "";
			this.pdfFileName = "";
			this.isOpenedInRecord = false;
			this.updatePolicyField();
		}
	}
	@wire(getRecord, { recordId: "$selectedCarrierAccountId", fields: [ACCOUNT_NAME_FIELD] })
	wiredCarrierAccount({ error, data }) {
		if (data) {
			this.carrierName = data.fields.Name.value;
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
		let isProposalWon = false;
		try {
			const { data, error } = wireResult;
			this.wiredProposal = wireResult;
			if (data && data.length > 0) {
				this.proposalExists = true;
				this.proposals = data.map((record) => {
					if (record.Status__c === "Won") {
						isProposalWon = true;
					}
					return {
						Name: record.Name,
						IssuingCarrierUrl: record.Carrier_Name__c ? `/lightning/r/${record.Carrier_Name__c}/view` : null,
						CarrierName: record.Carrier_Name__r ? record.Carrier_Name__r.Name : "N/A",
						BillingCompanyUrl: record.Billing_Company__c ? `/lightning/r/${record.Billing_Company__c}/view` : null,
						BillingCompanyName: record.Billing_Company__r ? record.Billing_Company__r.Name : "N/A",
						Premium__c: "$" + record.Premium__c,
						Status__c: record.Status__c,
						Comments__c: record.Comments__c,
						Policy_Term__c: record.Policy_Term__c,
						Id: record.Id,
						CarrierShortName:
							record.Carrier_Name__r && record.Carrier_Name__r.Carrier_Short_Name__c
								? record.Carrier_Name__r.Carrier_Short_Name__c
								: (record.Carrier_Name__r && record.Carrier_Name__r.Name ? record.Carrier_Name__r.Name : "N/A"),
						Carrier_Name__c: record.Carrier_Name__c,
						Billing_Company__c: record.Billing_Company__c,
						Policy__c: record.Policy__c,
						selected: false
					};
				});
			} else if (error) {
				this.error = error;
				this.proposalExists = false;
				this.proposals = [];
			} else {
				if (this.recordId && this.isNewBusinessFlow) {
                    this.isAddQuote = true;
                }
				this.proposalExists = false;
				this.proposals = [];
			}
		} finally {
			this.isProposalWon = isProposalWon;
			this.isLoading = false;
		}
	}

	/**
	 * This wire method is used to fetch the coverages based on the proposal ID.
	 * It retrieves the coverage details by calling the getCoverages Apex method.
	 * The wire result is processed to handle loading, success, and error scenarios.
	 * - If an error occurs, it logs the error and updates the error property.
	 * - If data is successfully fetched, it maps and processes the coverage details.
	 * - If no data is returned, it sets an appropriate error message.
	 */
	@wire(getCoverages, { quoteId: "$proposalId" })
	wiredGetCoverages(wireResult) {
		this.isLoading = true;
		console.log("proposalId coverage: " + this.proposalId);
		this.wiredCoverage = wireResult;

		// Handling the wire result
		const { data, error } = wireResult;

		if (error) {
			// Log the error and set it in the error property
			this.coverageDetail = [];
			console.error("Error fetching coverages:", error);
			this.error = error;
		} else if (data && data.length > 0) {
			// Successfully fetched data, process it
			this.coverageDetail = data.map((record) => {
				return {
					Coverage_Type__c: record.Coverage_Type__c,
					Coverage_Value__c: record.Coverage_Value__c,
					Option__c: record.Option__c,
					Id: record.Id
				};
			});
		} else {
			this.coverageDetail = [];
			// No coverage data found
			this.error = "No coverages found for the provided proposal ID.";
		}

		// Set loading to false at the end
		this.isLoading = false;
	}

	/**
	 * This wire method is used to fetch the uploaded documents based on the proposal ID and document type.
	 * It calls the getUploadedDocuments Apex method with the provided proposalId, documentType, and a null keyword.
	 * The result is processed to handle success and error scenarios.
	 * - If data is successfully retrieved and contains documents, it logs the data and extracts the first document's file name and docId.
	 * - If no documents are found, it logs a message and sets the fileName and docId to null.
	 * - If an error occurs during the retrieval, it logs the error and updates the error, fileName, and docId properties.
	 * - If any unexpected error occurs, it is caught in the catch block and logged.
	 * Finally, the loading state is set to false when the process finishes.
	 */
	@wire(getUploadedDocuments, {
		recordId: "$proposalId",
		genCode: "$documentType",
		keyword: null
	})
	wiredDocuments(result) {
		this.wiredDocumentsResult = result;
		this.isLoading = true;

		try {
			const { data, error } = result;

			if (data) {
				this.uploadedDocuments = data;
				if (data.length > 0) {
					const firstDoc = data[0];
					this.fileName = firstDoc.fileName;
					this.docId = firstDoc.docId;
					this.error = undefined;
				} else {
					console.log("No documents found");
					this.fileName = null;
					this.docId = null;
				}
			} else if (error) {
				console.error("No document found");
				this.error = error;
				this.fileName = null;
				this.docId = null;
				this.uploadedDocuments = [];
			}
		} catch (e) {
			console.error("Unexpected error in wiredDocuments:", e);
			this.error = e;
			this.fileName = null;
			this.docId = null;
			this.uploadedDocuments = [];
		} finally {
			this.isLoading = false;
		}
	}

	@wire(getContactsForRecord, { recordId: "$selectedPolicyId" })
	wiredGetContactsForRecord(wireResult) {
		this.isLoading = true;
		const { data, error } = wireResult;
		this.wiredContact = wireResult;
		if (data && data.length > 0) {
			this.contacts = data.map((contact) => ({
				label: `${contact.Name} - ${contact.Email}`,
				value: contact.Id,
				email: contact.Email
			}));
			this.selectedContactId = this.contacts[0].value;
			this.toEmailAddress = this.contacts[0].email;
		} else if (error) {
			this.contacts = [];
			this.error = error;
			this.selectedContactId = "";
			this.toEmailAddress = "";
			this.isDisabledSend = true;
		}
		this.isLoading = false;
	}
	handleProposalRowSelection(event) {
		const selectedRows = event.detail.selectedRows; // This contains the selected rows
		if (selectedRows.length > 0) {
			this.selectedProposal = selectedRows;
			this.isDisabledPreview = false;
			this.templateResponse = "";
			this.slides = [];
			this.previewPoliciesAndProposals = null;
			this.pdfFileName = "";
			this.proposalHtmlContent = "";
		} else {
			this.isDisabledPreview = true;
			this.selectedProposal = null; // Reset if no rows are selected
			this.templateResponse = "";
			this.pdfFileName = "";
			this.slides = [];
			this.previewPoliciesAndProposals = null;
		}
		this.dispatchStatusChangeEvent();

	}
	handleProposalRowAction(event) {
		const actionName = event.detail.action.name;
		const row = event.detail.row;
		switch (actionName) {
			case "edit":
				this.proposalId = row.Id;
				if (this.proposalId) {
					refreshApex(this.wiredCoverage);
					refreshApex(this.wiredDocumentsResult);
				}
				this.openEditModal(row);
				break;
			case "delete":
				this.handleDeleteProposal({ detail: { row } });
				break;
			default:
		}
	}
	// Open edit modal
	openEditModal(proposal) {
		this.currentProposal = { ...proposal };
		this.isEditModalOpen = true;
		this.proposalEditPremium = this.currentProposal.Premium__c;
		this.proposalEditComments = this.currentProposal.Comments__c;
		// Keep both the bound value and the internal edit value in sync
		this.proposalEditPolicyTerm = this.currentProposal.Policy_Term__c;
		this.proposalEditTerm = this.currentProposal.Policy_Term__c;
		this.proposalEditStatus = this.currentProposal.Status__c;
		this.proposalEditCarrier = this.currentProposal.Carrier_Name__c;
		this.proposalEditBillingCompany = this.currentProposal.Billing_Company__c;
		// Clear any previous edit modal errors
		this.clearEditModalError();
	}
	// Close edit modal
	closeEditModal() {
		// Wait for any pending policy changes before closing
		this.waitForPendingChanges(() => {
			// Notify that policy data may have changed
			const policyId = this.recordId || this.selectedPolicyId;
			if (policyId) {
				this.notifyPolicyRecordChange(policyId);
			}
		});
		
		this.isEditModalOpen = false;
		this.currentProposal = {};
		this.proposalId = null;
		this.clearEditModalError();
	}

	/**
	 * Shows an error message within the edit modal.
	 * The message will auto-clear after 5 seconds.
	 * @param {string} message - The error message to display
	 */
	showEditModalError(message) {
		// Clear any existing timeout
		if (this.editModalMessageTimeoutId) {
			clearTimeout(this.editModalMessageTimeoutId);
			this.editModalMessageTimeoutId = null;
		}
		
		this.editModalErrorMessage = message;
		
		// Clear error message after 5 seconds
		this.editModalMessageTimeoutId = setTimeout(() => {
			this.editModalErrorMessage = null;
			this.editModalMessageTimeoutId = null;
		}, 5000);
	}

	/**
	 * Clears the edit modal error message and any pending timeout.
	 */
	clearEditModalError() {
		if (this.editModalMessageTimeoutId) {
			clearTimeout(this.editModalMessageTimeoutId);
			this.editModalMessageTimeoutId = null;
		}
		this.editModalErrorMessage = null;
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

	// Fetch Object Metadata to get Record Type ID
	@wire(getObjectInfo, { objectApiName: PROPOSED_COVERAGE_OBJECT })
	proposalCoverageResults({ error, data }) {
		if (data) {
			this.proposedCoverageRecordTypeId = data.defaultRecordTypeId;
			this.error = undefined;
		} else if (error) {
			console.error("Error fetching object info for PROPOSED_COVERAGE_OBJECT:", error);
			this.error = error;
			this.proposedCoverageRecordTypeId = "";
		}
	}

	handleCoverageRowAction(event) {
		const actionName = event.detail.action.name;
		const row = event.detail.row;

		if (actionName === "remove") {
			this.coverageDetail = this.coverageDetail.filter((item) => item.id !== row.id);
		}
	}

	// Fetch Object Metadata to get Record Type ID
	@wire(getObjectInfo, { objectApiName: PROPOSAL_OBJECT })
	proposalTypeResults({ error, data }) {
		if (data) {
			this.proposalRecordTypeId = data.defaultRecordTypeId;
			this.error = undefined;
		} else if (error) {
			console.error("Error fetching object info for PROPOSAL_OBJECT:", error);
			this.error = error;
			this.proposalRecordTypeId = "";
		}
	}
	// Fetch Picklist Values for Coverage_Type__c
	@wire(getPicklistValues, {
		recordTypeId: "$proposedCoverageRecordTypeId",
		fieldApiName: COVERAGE_OPTION_FIELD
	})
	coverageOptionPickListResults({ error, data }) {
		if (data) {
			this.coverageOptions = data.values.map((item) => ({
				label: item.label,
				value: item.value
			}));
			this.error = undefined;
		} else if (error) {
			console.error("Error fetching picklist values for coverageOptions:", error);
			this.error = error;
			this.coverageOptions = [];
		}
	}

	@wire(getPicklistValues, {
		recordTypeId: "$proposedCoverageRecordTypeId",
		fieldApiName: COVERAGE_TYPE_FIELD
	})
	coverageTypePickListResults({ error, data }) {
		if (data) {
			// Set picklist values and filter based on the selected coverage option
			this.coverageTypePicklistData = data;
			this.setCoverageTypeOptions(this.selectedCoverageOption);
		} else if (error) {
			console.error("Error fetching picklist values for coverageTypeOptions:", error);
			this.error = error;
			this.coverageTypeOptions = [];
		}
	}

	@wire(getPicklistValues, {
		recordTypeId: "$proposalRecordTypeId",
		fieldApiName: PROPOSAL_STATUS_TYPE_FIELD
	})
	proposalStatusPickListResults({ error, data }) {
		if (data) {
			this.proposalStatusOptions = data.values.map((item) => ({
				label: item.label,
				value: item.value
			}));
			this.error = undefined;
		} else if (error) {
			console.error("Error fetching picklist values for proposalStatusOptions:", error);
			this.error = error;
			this.proposalStatusOptions = [];
		}
	}

	handleLOBChange(event) {
		this.selectedLOB = event.detail.value;
		this.selectedAccountId = null;
		Promise.resolve().then(() => {
			refreshApex(this.wiredPolicyRecordType);
		});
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
		this.selectedPolicyId = event.detail.recordId;
		this.updatePolicyField();
	}
	updatePolicyField() {
		this.isLoading = true;
		this.selectedAccountId = null;
		this.isDisabledPreview = true;
		this.selectedContactId = "";
		this.contacts = [];
		this.subject = "";
		this.isProposalWon = false;
		this.displayQuoteDetail = [];
		this.resetQuoteDetailsForm();
		refreshApex(this.wiredProposal);
		refreshApex(this.wiredContact);
		if (this.selectedPolicyId) {
			this.isSelectedPolicy = true;
		} else {
			this.isSelectedPolicy = false;
		}
		this.isLoading = false;
	}
	handlePartnerSelectChange(event) {
		this.selectedPartnerId = event.detail.recordId;
	}
	
	partnerFilterCriteria = {
		criteria: [
			{
				fieldPath: "Claim_Status__c",
				operator: "eq",
				value: "Claimed"
			}
		],
		filterLogic: "1"
	};


	handleCustomerSelectChange(event) {
		this.selectedCustomerId = event.detail.recordId;
	}

	handleAccountSelectChange(event) {
		this.isLoading = true;
		this.selectedAccountId = event.detail.recordId;
		if (this.selectedAccountId) {
			this.isSelectedAccount = true;
			Promise.resolve().then(() => {
				refreshApex(this.wiredPolicyRecordType);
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
		if (this.selectedCarrierAccountId && this.selectedCarrierAccountId != null) {
			this.isQuoteAdded = false;
		} else {
			this.isQuoteAdded = true;
		}
	}
	handleBillingCompanySelectChange(event) {
		this.selectedBillingCompanyAccountId = event.detail.recordId;
	}

	// Handle carrier selection in edit modal
	handleCarrierEditChange(event) {
		this.proposalEditCarrier = event.detail.recordId;
	}

	// Handle billing company selection in edit modal
	handleBillingCompanyEditChange(event) {
		this.proposalEditBillingCompany = event.detail.recordId;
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

	/* Old handlePreviewProposalWrapper — replaced by ri_proposalEmailSendModal
	handlePreviewProposalWrapper() {
		this.handlePreviewProposal();
		this.handlePreviewPDF();
	}
	*/

	/**
	 * Builds the policiesAndProposals map and passes it to ri_proposalPreviewModal.
	 * For the single-policy flow, the map has one entry: { selectedPolicyId: [proposalIds] }
	 */
	handlePreviewProposalPages() {
		if (this.selectedProposal.length > 0) {
			const proposalIds = this.selectedProposal.map((p) => p.Id);
			const policyId = this.selectedPolicyId;
			// Build the map structure expected by ri_proposalPreviewModal
			this.previewPoliciesAndProposals = { [policyId]: proposalIds };
		}
	}

	/**
	 * Handles the 'previewcomplete' event from ri_proposalPreviewModal.
	 * Receives selectedSlides and triggers the email/send modal.
	 */
	handlePreviewComplete(event) {
		this.selectedSlidesArray = event.detail.selectedSlides || [];
		this.previewPoliciesAndProposals = null;
		// Trigger the email/send modal by setting policiesAndProposals
		const policiesAndProposals = { [this.selectedPolicyId]: this.selectedProposal.map((p) => p.Id) };
		this.emailSendPoliciesAndProposals = policiesAndProposals;
	}

	/**
	 * Handles the 'previewclose' event from ri_proposalPreviewModal.
	 * Resets the preview state without proceeding.
	 */
	handlePreviewModalClose() {
		this.previewPoliciesAndProposals = null;
	}

	/**
	 * Handles the 'loadingchange' event from ri_proposalPreviewModal.
	 * Toggles the parent's full-page loading overlay (c-loading-status).
	 */
	handlePreviewLoadingChange(event) {
		this.isLoading = event.detail.isLoading;
	}

	/**
	 * Handles 'sendsuccess' event from ri_proposalEmailSendModal.
	 */
	handleEmailSendSuccess() {
		this.emailSendPoliciesAndProposals = null;
		this.handleCloseModal();
	}

	/**
	 * Handles 'close' event from ri_proposalEmailSendModal.
	 */
	handleEmailSendClose() {
		this.emailSendPoliciesAndProposals = null;
	}

	/**
	 * Handles 'loadingchange' from ri_proposalEmailSendModal.
	 */
	handleEmailSendLoadingChange(event) {
		this.isLoading = event.detail.isLoading;
	}

	/* Old handlePreviewProposalPages — kept commented for reference
	async handlePreviewProposalPages() {
		this.isLoading = true;

		if (this.slides.length > 0) {
			this.isLoading = false;
			this.previewProposalPages = true;
			return;
		}

		if (this.selectedProposal.length > 0) {
			let proposalPreviewDetails = new Map();
			let pagesMaps = new Map();

			try {
				const result = await generateHtmlContentForProposalPages({
					selectedProposals: this.selectedProposal,
					policyId: this.selectedPolicyId,
					contactId: this.selectedContactId
				});
				if (!result) {
					throw new Error("Failed to generate preview content.");
				}
				pagesMaps = new Map(Object.entries(result));
			} catch (error) {
				this.isLoading = false;
				console.error("Error in createTemplate:", error);
				this.showToast("Error", error.body?.message || error.message || "An error occurred.", "error");
				return;
			}

			const templatePromises = [];

			pagesMaps.forEach((value, key) => {
				const templatePromise = createTemplate({
					templateName: key,
					htmlContent: value,
					folderName: "Renegade Proposals Preview Page",
					additionalConfig: null
				})
					.then((templateResult) => {
						const parsedResult = JSON.parse(templateResult);

						if (parsedResult.documents && parsedResult.documents.length > 0) {
							proposalPreviewDetails.set(parsedResult.name, parsedResult.documents[0].preview_image_url);
						} else {
							throw new Error("No documents found in the template result.");
						}
					})
					.catch((error) => {
						this.isLoading = false;
						console.error("Error creating template:", error);
						this.showToast("Error", error.body?.message || error.message || "An error occurred.", "error");
						return null;
					});

				templatePromises.push(templatePromise);
			});

			Promise.all(templatePromises)
				.catch((error) => {
					this.isLoading = false;
					console.error("Error in processing templates:", error);
					this.showToast("Error", error.body?.message || error.message || "An error occurred.", "error");
				})
				.finally(() => {
					if (proposalPreviewDetails.size > 0) {
						this.slides = [];
						proposalPreviewDetails.forEach((value, key) => {
							this.slides.push({
								image: value,
								imageId: key
							});
						});
						this.isLoading = false;
						this.previewProposalPages = true;
					} else {
						this.isLoading = false;
						this.handlePreviewProposalWrapper();
						console.warn("proposalPreviewDetails is empty, no slides added.");
					}
				});
		}
	}
	*/

	handlePreviewProposal() {
		this.isLoading = true;
		if (this.selectedProposal.length > 0) {
			this.isPreviewModalOpen = true;
			// Initialize docIds as an empty list
			this.docIds = [];
			// Fetch docIds based on selected proposals
			getSelectedDocIds({
				quoteDetails: this.selectedProposal
			})
				.then((result) => {
					this.docIds = result;
				})
				.catch((error) => {
					console.warn("No Doc IDs found for the selected proposal, continuing without Doc IDs:", error);
				})
				.finally(() => {
					// Generate email preview regardless of the docIds result
					// Build policiesAndProposals map — use previewPoliciesAndProposals if available (multi-policy),
					// otherwise fall back to single-policy map from selectedPolicyId
					const policiesAndProposals = this.previewPoliciesAndProposals || {
						[this.selectedPolicyId]: this.selectedProposal.map((p) => p.Id)
					};
					generateEmailPreview({
						selectedProposals: this.selectedProposal,
						additionalParams: this.additionalParams,
						policiesAndProposals: policiesAndProposals,
						contactId: this.selectedContactId,
						docIds: this.docIds
					})
						.then((result) => {
							this.isDisabledSend = false;
							this.emailBodyHtml = result.body;
							this.emailBodyPlain = result.plainBody;
							this.subject = result.subject;
							this.renderEmailBodyPreview();
						})
						.catch((error) => {
							this.isDisabledSend = true;
							this.showToast("Error", "No contact found for the selected account.", "error");
							console.error("Error generating email preview:", error);
						})
						.finally(() => {
							this.isLoading = false;
						});
				});
		} else {
			this.showToast("Error", "No proposals selected.", "error");
			this.isLoading = false;
		}
	}
	handleCoverageAdd() {
		if (this.validateQuote()) {
			this.isCoveragePreviewModalOpen = true;
		}
	}
	handleCloseModal() {
		// Wait for any pending policy changes before closing
		this.waitForPendingChanges(() => {
			// Notify that policy data may have changed
			const policyId = this.recordId || this.selectedPolicyId;
			if (policyId) {
				this.notifyPolicyRecordChange(policyId);
			}
		});
		
		// Close the modal and reset its state
		this.isPreviewModalOpen = false;
		this.previewProposalPages = false;
		this.previewPoliciesAndProposals = null;
		this.emailSendPoliciesAndProposals = null;
		this.isCoveragePreviewModalOpen = false;
		this.resetCoverageDetail();
	}
	async handleSendProposal() {
		try {
			this.isLoading = true;
			// Check if the proposal is already won
			if (this.isProposalWon) {
				this.showToast("Failed to send email", "The selected policy already has one proposal won.", "error");
				this.isLoading = false;
				return;
			}
			try {
				if (!this.templateResponse) {
					await this.handleGenerateProposalPDF();
				}

				await this.handleAttachPDF();

				if (this.pdfBase64) {
					this.base64Files = [
						{
							fileName: this.pdfFileName,
							base64String: this.pdfBase64
						}
					];
				}

				// For single-policy, selectedPolicyId is the whatId.
				// For multi-policy (ri_quickCreateProposal), whatId should be the oldest policy (by CreatedDate)
				// — the Apex email helper already uses the oldest policy for template merge fields.
				await sendEmailWithFiles({ request: {
					toAddress: null,
					fromAddress: "donotreply@renegadeinsurance.com",
					bccAddress: null,
					ccAddress: null,
					subject: this.subject,
					body: this.emailBodyHtml,
					templateId: null,
					whatId: this.selectedPolicyId,
					contactId: this.selectedContactId,
					replyTo: this.replyToEmailAddress,
					base64Files: this.base64Files
				}})
					.then(() => {
						this.showToast("Success", "Proposal sent successfully!", "success");
						//Log the success to the RI_Log__c
						const logs = this.selectedProposal.map((proposal) => ({
							action: 'Proposal Sent',
							description: 'Proposal sent to the customer: ' + JSON.stringify(proposal),
							sObjectType: 'VRNA__Policy__c',
							status: 'Success',
							recordId: this.selectedPolicyId,
							numberOfRecords: 1,
							ownerId: USER_ID,
							user: USER_ID,
							account: this.selectedAccountId,
							contact: this.selectedContactId,
							policy: this.selectedPolicyId,
							proposedCarrier: proposal.Id
						}));
						
						this.refs.logger.log({ tasks: logs });

					})
					.catch((error) => {
						console.error("Error sending email:", error);
						this.showToast("Error", error.body.message, "error");
					});
			} catch (error) {
				console.error("Error sending email:", error);
			}
		} catch (error) {
			console.error("Error while sending proposal:", error.message);
			this.showToast("Error", `Error sending proposal: ${error.message || "Unknown error"}`, "error");
		} finally {
			this.isLoading = false;
			this.handleCloseModal(); // Close the modal after the process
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
		} else if (field === "comments") {
			this.comments = value;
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
		} else if (field === "selectedContactId") {
			this.selectedContactId = value;
			this.handlePreviewProposal();
			this.toEmailAddress = this.contacts.find((contact) => contact.value === this.selectedContactId).email;
		} else if (field === "currentPremium") {
			this.currentPremium = value;
		} else if (field === "subject") {
			this.subject = value;
		} else if (field === "referralSource") {
			this.referralSource = value;
			if (this.referralSource === "Referral Partner") {
				this.isSelectedPartner = true;
				this.isSelectedCustomer = false;
			} else if (this.referralSource === "Customer Referral") {
				this.isSelectedCustomer = true;
				this.isSelectedPartner = false;
			} else {
				this.isSelectedCustomer = false;
				this.isSelectedPartner = false;
			}
		} else if (field === "coverageType") {
			this.coverageType = value;
		} else if (field === "coverageValue") {
			this.coverageValue = value;
		} else if (field === "introductoryComment") {
			this.introductoryComment = value.replace(/^<p>|<\/p>$/g, "");
			this.additionalParams = [
				{ introductoryComment: this.introductoryComment },
				{ recommendationText: this.recommendationText }
			];
			this.handlePreviewProposal();
		} else if (field === "recommendationText") {
			this.recommendationText = value.replace(/^<p>|<\/p>$/g, "");
			this.additionalParams = [
				{ introductoryComment: this.introductoryComment },
				{ recommendationText: this.recommendationText }
			];
			this.handlePreviewProposal();
		} else if (field === "proposalEditPremium") {
			this.proposalEditPremium = value;
		} else if (field === "proposalEditTerm") {
			this.proposalEditTerm = value;
		} else if (field === "proposalEditComments") {
			this.proposalEditComments = value;
		} else if (field === "proposalEditStatus") {
			this.proposalEditStatus = value;
		} else if (field === "selectedCoverageOption") {
			this.selectedCoverageOption = event.detail.value;
			this.setCoverageTypeOptions(this.selectedCoverageOption);
		} else if (field === "proposalStatus") {
			this.proposalStatus = event.detail.value;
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
				missingFields.push("Referral Source");
				this.showErrorMessage("referralSource", "Referral Source is required");
			} else {
				if (this.referralSource === "Referral Partner" && !this.selectedPartnerId) {
					isValid = false;
					missingFields.push("Referral Partner");
					this.showErrorMessage("selectedPartnerId", "Referral Partner is required");
				} else if (this.referralSource === "Customer Referral" && !this.selectedCustomerId) {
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
			// Commercial validation
			if (this.isCommercial) {
				if (!this.companyName) {
					isValid = false;
					missingFields.push("Company Name");
					this.showErrorMessage("companyName", "Company Name is required");
				}
			}
		}
		// Common validation
		if (!this.policyCoverageType) {
			isValid = false;
			missingFields.push("Policy Coverage Type");
			this.showErrorMessage("policyCoverageType", "Policy Coverage Type is required");
		}
		// if (!this.effectiveDate) {
		// 	isValid = false;
		// 	missingFields.push("Effective Date");
		// 	this.showErrorMessage("effectiveDate", "Effective Date is required");
		// }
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
		const inputField = this.template.querySelector(`[data-id="${fieldName}"]`);
		if (inputField) {
			inputField.setCustomValidity(message);
			inputField.reportValidity(); // Trigger display of error message
		}
	}

	validateQuote() {
		let isValid = true;
		let requiredFields = [];
		let invalidFields = [];

		// Check required and NaN for Premium
		if (!this.quotePremiumAmount) {
			isValid = false;
			requiredFields.push("Premium");
			this.showErrorMessage("quotePremiumAmount", "Premium Amount is required");
		} else if (isNaN(this.quotePremiumAmount)) {
			isValid = false;
			invalidFields.push("Premium must be a valid number.");
			this.showErrorMessage("quotePremiumAmount", "Premium must be a valid number.");
		}

		// Check required for Issuing Carrier
		if (!this.selectedCarrierAccountId) {
			isValid = false;
			requiredFields.push("Issuing Carrier");
			this.showErrorMessage("carrierPicker", "Carrier is required");
		}

		// Check required and NaN for Term
		if (!this.policyTerm) {
			isValid = false;
			requiredFields.push("Term");
			this.showErrorMessage("policyTerm", "Policy Term is required");
		} else if (isNaN(this.policyTerm)) {
			isValid = false;
			invalidFields.push("Term must be a valid number.");
			this.showErrorMessage("policyTerm", "Term must be a valid number.");
		}

		// Check required for Proposal Status
		if (!this.proposalStatus) {
			isValid = false;
			requiredFields.push("Proposal Status");
			this.showErrorMessage("proposalStatus", "Status is required");
		}

		// Build and show toast message
		if (!isValid) {
			let messages = [];
			if (requiredFields.length) {
				messages.push(`Please fill in the following required fields: ${requiredFields.join(", ")}.\n`);
			}
			if (invalidFields.length) {
				messages.push(...invalidFields);
			}
			this.showToast("Error", messages.join(" "), "error");
		}

		return isValid;
	}

	validateCoverage() {
		let isValid = true;
		let missingFields = [];
		if (!this.coverageType) {
			isValid = false;
			missingFields.push("Coverage Type");
		}
		if (!this.coverageValue) {
			isValid = false;
			missingFields.push("Coverage Value");
		}
		if (!isValid) {
			this.showToast("Error", `Please fill in the following fields: ${missingFields.join(", ")}`, "error");
		}
		return isValid;
	}
	async handleAddMore() {
		try {
			if (!this.validateQuote()) {
				return;
			}

			// Show a single continuous loader from quote creation
			// through file upload and coverage creation
			this.isLoading = true;

			const createQuoteData = {
				Carrier_Name__c: this.selectedCarrierAccountId,
				Billing_Company__c: this.selectedBillingCompanyAccountId,
				Premium__c: this.quotePremiumAmount,
				Policy_Term__c: this.policyTerm,
				Comments__c: this.comments,
				Competitive_Quote_Flag__c: this.recommendedQuote,
				Policy__c: this.selectedPolicyId,
				Status__c: this.proposalStatus
			};

			// 1) Create the quote
			const quoteId = await createQuote({ quoteData: createQuoteData });

			console.log("@@quoteId", quoteId);
			// 2) In parallel: upload document (if any) and create coverages (if any)
			const uploadPromise = this.fileData ? this.handleFileUpload(quoteId) : Promise.resolve();
			console.log("@@uploadPromise", uploadPromise);
			const coveragePromise =
				this.coverageDetail && this.coverageDetail.length
					? createOrUpdateCoverages({
							coverages: this.coverageDetail,
							quoteId: quoteId,
							action: "insert"
					  })
					: Promise.resolve();

			console.log("@@coveragePromise", coveragePromise);
			await Promise.all([uploadPromise, coveragePromise]);
			console.log("@@Promise.all");
			// 3) Final UI updates after everything completed
			this.showToast("Success", `Quote created for carrier: ${this.carrierName}`, "success");
			this.resetQuoteDetailsForm(); // Resets the form after processing
			this.refreshPolicyDetail();
			///await refreshApex(this.wiredProposal);
		} catch (error) {
			// Surface a useful error message but keep console detail
			console.error("Error in handleAddMore:", error);
			const message = error?.body?.message || error?.message || "An unexpected error occurred.";
			this.showToast("Error", message, "error");
		} finally {
			this.isLoading = false;
		}
	}

	handleFileUpload(id) {
		// Return a Promise so callers (like handleAddMore / reupload flows)
		// can await until the entire upload finishes.
		if (!this.fileData) {
			return Promise.resolve();
		}

		const file = this.fileData;
		this.isSuccess = false;
		this.isError = false;

		const documentUploadRequest = {
			fileName: this.fileName,
			fileExtension: this.fileExtension,
			recordId: id,
			documentType: this.documentType,
			comments: this.comments,
			customDocumentTypeName: "Custom"
		};

		return prepareUploadRequest({ documentUploadRequest })
			.then((uploadFileRequestMeta) => {
				return this.fileUpload(file, uploadFileRequestMeta);
			})
			.catch((error) => {
				this.isError = true;
				const message = error?.body?.message || error?.message || "Failed to prepare file upload";
				this.showToast("Error", message, "error");
				throw error;
			});
	}

	handleCoverageAddMore() {
		if (this.validateCoverage()) {
			const coverageDetail = {
				Coverage_Type__c: this.coverageType,
				Coverage_Value__c: this.coverageValue,
				Option__c: this.selectedCoverageOption,
				id: this.coverageDetail.length + 1
			};
			this.coverageDetail = [...this.coverageDetail, coverageDetail];
			this.resetCoverageDetail();
		}
	}

	handleSaveCoverage() {
		if (this.coverageType && this.coverageValue) {
			const coverageDetail = {
				Coverage_Type__c: this.coverageType,
				Coverage_Value__c: this.coverageValue,
				Option__c: this.selectedCoverageOption,
				id: this.coverageDetail.length + 1
			};
			this.coverageDetail = [...this.coverageDetail, coverageDetail];
		}
		this.resetCoverageDetail();
		this.handleCloseModal();
		this.showToast("Success", "Coverages saved successfully", "success");
	}

	resetCoverageDetail() {
		this.coverageType = "";
		this.coverageValue = "";
		this.selectedCoverageOption = "";
		refreshApex(this.wiredCoverage);
	}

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
			accountData.Customer_Name__c = this.selectedCustomerId;

			createAccountOrPolicy({ accountData })
				.then((result) => {
					this.selectedPolicyId = result;
					if (this.isSelectedAccount) {
						this.showToast("Success", "Policy created successfully", "success");
					} else {
						this.showToast("Success", "Account and Policy created successfully", "success");
					}
					this.isSelectedPolicy = true;
					this.selectedAccountId = "";
					this.isSelectedAccount = false;
					this.selectedLOB = "";
					this.resetAll();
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
	cancelQuote() {
		// Wait for any pending policy changes before closing
		this.waitForPendingChanges(() => {
			// Notify that policy data may have changed
			const policyId = this.recordId || this.selectedPolicyId;
			if (policyId) {
				this.notifyPolicyRecordChange(policyId);
			}
		});
		
		this.proposalId = "";
		this.isAddQuote = false;
		this.isCreatingNewAccount = false;
		this.proposalPage = false;
		this.selectedAccountId = null;
		this.quoteDetails = [];
		this.resetAll();
		this.isRecommended = false;
		this.emailBodyHtml = "";
		this.emailBodyPlain = "";
	}
	handleHome() {
		this.isAddQuote = false;
		this.isCreatingNewAccount = false;
		this.proposalPage = false;
		this.selectedAccountId = "";
		this.selectedPolicyId = "";
		this.templateResponse = "";
		this.pdfFileName = "";
		this.quoteDetails = [];
		this.isSelectedPolicy = false;
		this.isSelectedAccount = false;
		this.selectedProposal = "";
		this.selectedLOB = "";
		this.emailBodyHtml = "";
		this.emailBodyPlain = "";
		this.resetAll();
		const recordPicker = this.template.querySelector("lightning-record-picker");
		if (recordPicker) {
			recordPicker.clearSelection();
		}
		const billingCompanyPicker = this.template.querySelector("lightning-record-picker[data-id='billingCompanyPicker']");
		if (billingCompanyPicker) {
			billingCompanyPicker.clearSelection();
		}
	}
	resetAll() {
		this.quoteDetails = [];
		this.selectedProposal = "";
		refreshApex(this.wiredProposal);
		this.resetAccountFields();
		this.resetQuoteDetailsForm();
		this.selectedAccountId = "";
		this.emailBodyHtml = "";
		this.emailBodyPlain = "";
	}

	resetQuoteDetailsForm() {
		this.quotePremiumAmount = "";
		this.proposalId = "";
		this.isEditModalOpen = false;
		this.policyTerm = "";
		this.comments = "";
		this.recommendedQuote = false;
		this.selectedCarrierAccountId = "";
		this.selectedBillingCompanyAccountId = "";
		this.selectedAccountId = "";
		this.isRecommended = false;
		this.emailBodyHtml = "";
		this.emailBodyPlain = "";
		this.fileName = "";
		this.isQuoteAdded = true;
		this.fileData = null;
		this.fileExtension = "";
		this.proposalStatus = "";
		const recordPicker = this.template.querySelector("lightning-record-picker[data-id='carrierPicker']");
		if (recordPicker) {
			recordPicker.clearSelection();
		}
		const billingCompanyPicker = this.template.querySelector("lightning-record-picker[data-id='billingCompanyPicker']");
		if (billingCompanyPicker) {
			billingCompanyPicker.clearSelection();
		}
		this.coverageDetail = [];
		this.resetCoverageDetail();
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
		this.selectedPartnerId = "";
		this.selectedCustomerId = "";
		this.isSelectedCustomer = false;
		this.isSelectedPartner = false;
		this.emailBodyHtml = "";
		this.emailBodyPlain = "";
		const recordPicker = this.template.querySelector("lightning-record-picker[data-id='accountManagerPicker']");
		if (recordPicker) {
			recordPicker.clearSelection();
		}
		const billingCompanyPicker = this.template.querySelector("lightning-record-picker[data-id='billingCompanyPicker']");
		if (billingCompanyPicker) {
			billingCompanyPicker.clearSelection();
		}
	}

	handleProposalPage() {
		if (this.validateQuote()) {
			const status = this.proposalStatus;
			this.handleAddMore();
			this.proposalPage = true;
			this.isDisabledPreview = true;
			this.isCreatingNewAccount = false;
			this.isAddQuote = false;
			this.quoteDetails = [];
			this.refreshPolicyDetail(status);
		}
	}

	/**
	 * Handles row-level actions (edit or delete) from the coverage data table.
	 * - For "edit": sets the selected row's coverage values (type, option, and value),
	 *   opens the preview modal, and sets the available options for the selected type.
	 * - For "delete": invokes the method to handle deletion of the selected coverage.
	 * Stores the selected row's ID for reference in subsequent operations.
	 */
	handleCoveragEditRowAction(event) {
		const actionName = event.detail.action.name;
		const row = event.detail.row;
		this.selectedCoverageRowId = row.Id;

		if (actionName === "edit") {
			this.selectedCoverageOption = row.Option__c;
			this.coverageType = row.Coverage_Type__c;
			this.coverageValue = row.Coverage_Value__c;
			this.isEditCoveragePreviewModalOpen = true;
			this.isEditModalOpen = false;
			this.setCoverageTypeOptions(this.selectedCoverageOption);
		} else if (actionName === "delete") {
			this.handleDeleteCoverage();
		}
	}

	handleCloseCoverageEditModal() {
		this.isEditCoveragePreviewModalOpen = false;
		this.isEditModalOpen = true;
		this.selectedCoverageOption = null;
		this.coverageType = null;
		this.coverageValue = null;
		this.selectedCoverageRowId = null;
		refreshApex(this.wiredCoverage);
	}

	/**
	 * Handles the update operation for an edited coverage row.
	 * - Constructs a coverage object from the selected values and sends it to the Apex method `createOrUpdateCoverages` with "update" action.
	 * - Upon successful update, updates the local `coverageDetail` list without making another server call.
	 * - Closes the coverage edit modal after the update.
	 * - Logs and handles any errors during the update process.
	 * - Manages the loading state throughout the process.
	 */
	handleEditCoverage() {
		this.isLoading = true;

		const coverageList = [
			{
				Id: this.selectedCoverageRowId,
				Option__c: this.selectedCoverageOption,
				Coverage_Type__c: this.coverageType,
				Coverage_Value__c: this.coverageValue
			}
		];

		console.log("coverageList:", JSON.stringify(coverageList));

		createOrUpdateCoverages({
			coverages: coverageList,
			quoteId: this.proposalId,
			action: "update"
		})
			.then(() => {
				// Update local coverageDetail list without refetching
				this.coverageDetail = this.coverageDetail.map((item) => {
					if (item.Id === this.selectedCoverageRowId) {
						return {
							...item,
							Option__c: this.selectedCoverageOption,
							Coverage_Type__c: this.coverageType,
							Coverage_Value__c: this.coverageValue
						};
					}
					return item;
				});

				this.handleCloseCoverageEditModal();
			})
			.catch((error) => {
				console.error("Error updating coverage:", error);
			})
			.finally(() => {
				this.isLoading = false;
			});
	}

	handleFileChange(event) {
		const file = event.target.files[0];
		console.log("file:", file);
		if (file) {
			this.fileName = file.name;
			this.fileData = file;
			this.fileExtension = file.name.split(".").pop();
		}
	}

	/**
	 * Handles the re-upload of a file when the user selects a new one.
	 * - Extracts the selected file and sets relevant properties like fileName, fileData, and fileExtension.
	 * - If a document already exists (`docId` is present), it deletes the existing document before uploading the new one.
	 * - Calls the `handleFileUpload` method to initiate the upload of the new file using the current proposal ID.
	 */
	async handleFileReupload(event) {
		const file = event.target.files[0];
		if (!file) {
			return;
		}

		this.fileName = file.name;
		this.fileData = file;
		this.fileExtension = file.name.split(".").pop();

		if (!this.fileData) {
			return;
		}

		try {
			// Single continuous loading state for delete + upload in edit modal
			this.isLoading = true;

			if (this.docId) {
				await this.handleDeleteDocument();
			}

			await this.handleFileUpload(this.proposalId);
		} catch (error) {
			console.error("Error in handleFileReupload:", error);
			const message = error?.body?.message || error?.message || "Failed to re-upload document";
			this.showToast("Error", message, "error");
		} finally {
			this.isLoading = false;
		}
	}

	/**
	 * Deletes the currently uploaded document using the Apex method `deleteDocument`.
	 * - Sends the current `docId` to the server to perform the deletion.
	 * - On success, logs a confirmation message.
	 * - On failure, captures the error and displays an error toast to the user.
	 */
	handleDeleteDocument() {
		// Return the promise so callers can await deletion if needed
		return deleteDocument({ docId: this.docId })
			.then(() => {
				console.log("Document deleted");
			})
			.catch((error) => {
				this.error = error;
				this.showToast("Error", "Error deleting document", "error");
				throw error;
			});
	}

	/**
	 * Handles the file upload process to an external service using metadata and a secure token.
	 *
	 * - Validates input: Ensures both `file` and `uploadFileRequestMeta` are present.
	 * - Retrieves a Synergy token and the upload URL via asynchronous calls (`getSynergyToken` and `getUploadUrl`).
	 * - Constructs a POST request using `FormData` and includes authorization headers.
	 * - Sends the request using `fetch` and handles various response scenarios:
	 *   - On failure (non-200 HTTP), throws an error.
	 *   - On unexpected result content, also throws an error.
	 * - If the upload is successful, does nothing further (can be extended for additional logic).
	 * - If an error occurs at any stage, sets the error state and shows a toast notification.
	 * - Refreshes the Apex wire result (`wiredDocumentsResult`) and resets loading state when done.
	 */
	fileUpload(file, uploadFileRequestMeta) {
		if (!file || !uploadFileRequestMeta) {
			console.error("File or meta data is missing");
			this.showToast("Error", "File or meta data is missing", "error");
			this.isError = true;
			return Promise.reject(new Error("File or meta data is missing"));
		}

		this.isSuccess = false;
		this.isError = false;

		const tokenPromise = getSynergyToken();
		const urlPromise = getUploadUrl();

		// Chain the promises using then, catch, and finally
		return Promise.all([tokenPromise, urlPromise])
			.then(([token, url]) => {
				console.debug("Got Synergy Token: ", token != null);

				const myHeaders = new Headers();
				myHeaders.append("Authorization", "Bearer " + token);
				const formData = new FormData();
				formData.append("file", file);
				formData.append("uploadFileRequestMeta", uploadFileRequestMeta);

				const requestOptions = {
					method: "POST",
					headers: myHeaders,
					body: formData,
					redirect: "follow"
				};

				console.debug("About to make fetch request to:", url);
				return fetch(url, requestOptions); // Return fetch promise
			})
			.then((response) => {
				console.debug("Fetch request completed");
				console.debug("Response:", response);

				// Response status and success status checking
				if (!response.ok) {
					this.isError = true;
					throw new Error(`Upload Failed HTTP status : ${response.status}`);
				} else {
					return response.json(); // Return the result JSON to chain the next `.then`
				}
			})
			.then((result) => {
				if (result && !Object.values(result).includes("Successfully linked file")) {
					console.debug("uploadFileRequestMeta :", uploadFileRequestMeta);
					console.debug("Error uploading the result is: ", result);
					this.isError = true;
					throw new Error(`Upload Failed due to error result: ${result}`);
				}
				// Upload succeeded
				this.isSuccess = true;
				this.showToast("Success", `Document "${this.fileName}" uploaded successfully`, "success");
			})
			.catch((error) => {
				console.error("Error during file upload:", error);
				this.isError = true;
				this.showToast("Error", "File upload failed: " + error.message, "error");
			})
			.finally(() => {
				refreshApex(this.wiredDocumentsResult);
			});
	}

	async handleGenerateProposalPDF() {
		try {
			if (!this.templateResponse) {
				await this.createTemplate();

				await createTemplate({
					templateName: this.selectedPolicyName,
					htmlContent: this.proposalHtmlContent,
					folderName: "Renegade Proposals",
					additionalConfig: {
						html_footer: `<html><body>
										<p>
										  <span class="pageNumber" 
												style="margin-left: 15px; 
													   margin-bottom: 200px; 
													   background-color: #fff; 
													   font-size: 14px;">
										  </span>
										</p>
									  </body></html>`
					}
				})
					.then((templateResult) => {
						console.log("Template created.");
						const parsedResult = JSON.parse(templateResult);

						if (parsedResult.documents && parsedResult.documents.length > 0) {
							this.templateResponse = parsedResult.documents[0].url;
							this.pdfFileName = parsedResult.documents[0].filename;
						} else {
							throw new Error("No documents found in the template result.");
						}
					})
					.catch((error) => {
						console.error("Error sending email:", error);
					});
			}
		} catch (error) {
			console.error("Error while generating proposal PDF:", error.message);
		}
	}

	async downloadVdocs() {
		const url = await getSynergyVDocsBaseUrl();
		const downloadUrl = `${url}/download-multiple`;
		const token = await getSynergyToken();
		const headers = {
			Authorization: `Bearer ${token}`,
			"Content-Type": "application/json"
		};
		const body = JSON.stringify({
			docIds: this.docIds
		});
		const response = await fetch(downloadUrl, {
			method: "POST",
			headers,
			body
		});
		if (!response.ok) {
			throw new Error(`HTTP error! Status: ${response.status}`);
		}
		// Get byte[] (binary data)
		const byteArray = await response.arrayBuffer();
		const currentDate = new Date().toISOString();
		// Assign a default name with .zip extension
		const fileName = `proposal_document_${currentDate}.zip`;
		return { byteArray, fileName };
	}
	async handlePreviewPDF() {
		try {
			if (this.selectedProposal.length > 0) {
				// Open the generated PDF URL in a new tab
				this.showToast(
					"Success",
					"The proposal PDF will download shortly in a new tab or in your browser's download directory.",
					"success"
				);
				if (!this.templateResponse) {
					await this.handleGenerateProposalPDF();
				}
				if (this.templateResponse) {
					//Log the success to the RI_Log__c
					const logs = this.selectedProposal.map((proposal) => ({
						action: 'Proposal Previewed',
						description: 'Proposal document previewed: ' + JSON.stringify(proposal),
						sObjectType: 'VRNA__Policy__c',
						status: 'Success',
						recordId: this.selectedPolicyId,
						numberOfRecords: 1,
						ownerId: USER_ID,
						user: USER_ID,
						account: this.selectedAccountId,
						contact: this.selectedContactId,
						policy: this.selectedPolicyId,
						proposedCarrier: proposal.Id
					}));
					
					this.refs.logger.log({ tasks: logs });
					
					window.open(this.templateResponse, "_blank");
				} else {
					this.showToast("Error", "Failed generating PDF preview.", "error");
				}
			} else {
				this.showToast("Error", "No proposals selected.", "error");
			}
		} catch (error) {
			console.error("Error in handlePreviewPDF:", error);
			this.showToast("Error", error?.message || "An unknown error occurred.", "error");
		}
	}

	async createTemplate() {
		try {
			console.log("Generating preview...");
			// Generate preview
			// Build policiesAndProposals map for generatePagePreview
			const policiesAndProposals = this.previewPoliciesAndProposals || {
				[this.selectedPolicyId]: this.selectedProposal.map((p) => p.Id)
			};
			const result = await generatePagePreview({
				policiesAndProposals: policiesAndProposals,
				additionalParams: this.additionalParams,
				contactId: this.selectedContactId,
				docIds: this.docIds,
				selectedPageSections: this.selectedSlidesArray
			});
			if (!result) {
				throw new Error("Failed to generate preview content.");
			}
			// Handle the result
			this.proposalHtmlContent = result;
			console.log("Preview content generated.");
		} catch (error) {
			console.error("Error in createTemplate:", error);
			this.showToast("Error", error.body?.message || error.message || "An error occurred.", "error");
		}
	}

	setCoverageTypeOptions(selectedOption) {
		if (this.coverageTypePicklistData && selectedOption) {
			const controllerValueIndex = this.coverageTypePicklistData.controllerValues[this.selectedCoverageOption];

			// Filter dependent picklist values based on selected option
			this.coverageTypeOptions = this.coverageTypePicklistData.values
				.filter((item) => item.validFor.includes(controllerValueIndex))
				.map((item) => ({
					label: item.label,
					value: item.value
				}));
		}
	}

	async handleAttachPDF() {
		try {
			if (this.templateResponse) {
				console.log("Downloading PDF...");

				this.pdfBase64 = await fetchPDF({ url: this.templateResponse });

				console.log("Response for PDF...");
			} else {
				console.error("No template response found.");
			}
		} catch (error) {
			console.error("Error fetching PDF:", error);
		}
	}

	showToast(title, message, variant) {
		// If in new business flow, set internal messages instead of toast
		if (this.isNewBusinessFlow) {
			// Clear any existing timeout
			if (this.messageTimeoutId) {
				clearTimeout(this.messageTimeoutId);
				this.messageTimeoutId = null;
			}
			
		if (variant === 'success') {
			this.successMessage = message;
			this.errorMessage = null;
			// Clear success message after 3 seconds
			this.messageTimeoutId = setTimeout(() => {
				this.successMessage = null;
				this.messageTimeoutId = null;
			}, 3000);
		} else if (variant === 'error') {
			this.errorMessage = message;
			this.successMessage = null;
			// Error messages are sticky - they don't auto-clear
			// User must manually clear them
		}
		} else {
			// Use toast for other contexts
			const event = new ShowToastEvent({
				title: title,
				message: message,
				variant: variant
			});
			this.dispatchEvent(event);
		}
	}

	renderEmailBodyPreview() {
		const div = this.template.querySelector(".email-preview");
		if (div) {
			div.innerHTML = this.emailBodyHtml;
		}
	}

	/**
	 * Handles the deletion of a proposal after user confirmation.
	 * - Displays a confirmation dialog using `LightningConfirm`.
	 * - If the user confirms, retrieves the selected row from the event.
	 * - Calls the `deleteProposal` Apex method with the selected proposal ID.
	 * - On successful deletion:
	 *   - Removes the proposal from the local `proposals` list.
	 *   - Displays a success toast notification.
	 * - On error:
	 *   - Logs the error and shows an error toast with the message from the server response.
	 */
	async handleDeleteProposal(event) {
		const result = await LightningConfirm.open({
			message: "Do you want to delete this quote?",
			variant: "header",
			label: "Confirm"
		});

		if (!result) {
			return;
		}
		const row = event.detail.row;
		deleteProposal({ proposalId: row.Id })
			.then(() => {
				// Remove the deleted proposal from the list
				this.proposals = this.proposals.filter((proposal) => proposal.Id !== row.Id);
				// Show success toast
				this.showToast("Success", "Proposal deleted successfully", "success");
				// Schedule policy refresh to allow backend triggers to complete
				this.schedulePolicyRefresh(row.Status__c);
			})
			.catch((error) => {
				console.error("Error during deleting proposal:", error);
				this.showToast("Error", "Error deleting proposal: " + error.body.message, "error");
			});
	}

	/**
	 * Handles the deletion of a selected coverage entry after user confirmation.
	 * - Opens a confirmation modal using `LightningConfirm`.
	 * - If the user cancels, the operation is aborted.
	 * - If confirmed, it calls the `deleteCoverage` Apex method with the selected coverage ID.
	 * - On successful deletion:
	 *   - Removes the coverage from the local `coverageDetail` list.
	 *   - Displays a success toast to notify the user.
	 * - On error:
	 *   - Logs the error and displays an error toast with the server-provided message.
	 */
	async handleDeleteCoverage() {
		console.log("Delete Coverage", this.selectedCoverageRowId);

		const result = await LightningConfirm.open({
			message: "Do you want to delete this coverage?",
			variant: "header",
			label: "Confirm"
		});

		if (!result) {
			return;
		}

		deleteCoverage({ coverageId: this.selectedCoverageRowId })
			.then(() => {
				// Remove the deleted proposal from the list
				this.coverageDetail = this.coverageDetail.filter(
					(coverage) => coverage.Id !== this.selectedCoverageRowId
				);
				// Show success toast
				this.showToast("Success", "Coverage deleted successfully", "success");
			})
			.catch((error) => {
				console.error("Error during deleting coverage:", error);
				this.showToast("Error", "Error deleting coverage: " + error.body.message, "error");
			});
	}
	/**
	 * Handles editing and updating of a proposal record.
	 * - Prepares an `editRecord` object using values entered in the edit form.
	 *   - Strips the dollar sign from the premium value before sending to the server.
	 * - Calls the `updateProposal` Apex method with the updated data.
	 * - On successful update:
	 *   - Updates the local `proposals` list by matching the returned ID and merging updated values.
	 *   - Reapplies the dollar sign formatting to the premium field for display.
	 *   - Shows a success toast, closes the edit modal, and refreshes policy and wire data.
	 * - On failure:
	 *   - Logs the error and displays a toast with a detailed message if available.
	 *   - Resets the loading state.
	 */
	handleEditProposal() {
		// Clear any previous field-level errors and edit modal errors
		this.resetFieldErrors();
		this.clearEditModalError();

		// Validate edit fields individually similar to new proposal flow
		if (!this.validateEditProposal()) {
			return;
		}

		this.isLoading = true;

		// Normalize premium by stripping any currency symbol/commas before sending to Apex
		const normalizedPremium =
			this.proposalEditPremium !== undefined && this.proposalEditPremium !== null
				? String(this.proposalEditPremium).replace(/[$,]/g, "").trim()
				: this.proposalEditPremium;

		const editRecord = {
			Id: this.proposalId,
			Premium__c: normalizedPremium,
			Policy_Term__c: this.proposalEditTerm,
			Comments__c: this.proposalEditComments,
			Status__c: this.proposalEditStatus,
			Carrier_Name__c: this.proposalEditCarrier,
			Billing_Company__c: this.proposalEditBillingCompany
		};

		updateProposal({ quoteData: editRecord })
			.then((result) => {
				this.proposals = this.proposals.map((proposal) =>
					proposal.Id === result
						? { ...proposal, ...editRecord, Premium__c: "$" + editRecord.Premium__c }
						: proposal
				);

				this.showToast("Success", "Proposal updated successfully", "success");
				refreshApex(this.wiredProposal);
				this.refreshPolicyDetail();
				this.closeEditModal();
				this.isLoading = false;
			})
			.catch((error) => {
				this.isLoading = false;
				console.error("Error during updating proposal:", error);

				// Show error message within the edit modal
				if (error.body && error.body.message) {
					this.showEditModalError(`Error updating proposal: ${error.body.message}`);
				} else {
					this.showEditModalError("An unknown error occurred while updating the proposal.");
				}
			});
	}

	validateEditProposal() {
		let isValid = true;
		let requiredFields = [];
		let invalidFields = [];

		// Sanitize premium to ignore currency symbols like '$' and commas
		const sanitizedEditPremium =
			this.proposalEditPremium !== undefined && this.proposalEditPremium !== null
				? String(this.proposalEditPremium).replace(/[$,]/g, "").trim()
				: this.proposalEditPremium;

		// Premium (edit)
		const premiumEmpty =
			sanitizedEditPremium === "" || sanitizedEditPremium === null || sanitizedEditPremium === undefined;
		if (premiumEmpty) {
			isValid = false;
			requiredFields.push("Premium");
			this.showErrorMessage("proposalEditPremium", "Premium Amount is required");
		} else if (isNaN(sanitizedEditPremium)) {
			isValid = false;
			invalidFields.push("Premium must be a valid number.");
			this.showErrorMessage("proposalEditPremium", "Premium must be a valid number.");
		}

		// Issuing Carrier (edit)
		if (!this.proposalEditCarrier) {
			isValid = false;
			requiredFields.push("Issuing Carrier");
			this.showErrorMessage("proposalEditCarrier", "Carrier is required");
		}

		// Term (edit)
		const termEmpty =
			this.proposalEditTerm === "" || this.proposalEditTerm === null || this.proposalEditTerm === undefined;
		if (termEmpty) {
			isValid = false;
			requiredFields.push("Term");
			this.showErrorMessage("proposalEditPolicyTerm", "Policy Term is required");
		} else if (isNaN(this.proposalEditTerm)) {
			isValid = false;
			invalidFields.push("Term must be a valid number.");
			this.showErrorMessage("proposalEditPolicyTerm", "Term must be a valid number.");
		}

		// Proposal Status (edit)
		const statusEmpty =
			this.proposalEditStatus === "" ||
			this.proposalEditStatus === null ||
			this.proposalEditStatus === undefined;
		if (statusEmpty) {
			isValid = false;
			requiredFields.push("Proposal Status");
			this.showErrorMessage("proposalEditStatus", "Status is required");
		}

		// Build and show error message in the edit modal
		if (!isValid) {
			let messages = [];
			if (requiredFields.length) {
				messages.push(`Please fill in the following required fields: ${requiredFields.join(", ")}.`);
			}
			if (invalidFields.length) {
				messages.push(...invalidFields);
			}
			this.showEditModalError(messages.join(" "));
		}

		return isValid;
	}

	handleEmailClick() {
		console.log("Outlook opening.");
		const emailLauncher = this.template.querySelector("c-ri-_-outlook-launcher");
		emailLauncher.subject = this.subject;
		emailLauncher.body = this.emailBodyPlain;
		emailLauncher.to = [this.toEmailAddress];
		// TODO: Add recipients
		emailLauncher.launchOutlookEmail();
	}

	/**
	 * Refreshes the policy detail view by navigating to the current record page.
	 * - Checks if `recordId` is available; if not, exits early.
	 * - Uses `NavigationMixin.Navigate` to navigate to the record view page of the `VRNA__Policy__c` object.
	 * - This effectively refreshes the record detail tab in Lightning Experience.
	 * - Any error encountered during navigation is logged and displayed via a toast notification.
	 * @param {string} status - Optional proposal status that triggered the refresh
	 */
	refreshPolicyDetail(status) {
		const policyId = this.recordId || this.selectedPolicyId;
		
		// If status is provided, use the scheduled refresh mechanism to allow backend flows/triggers to complete
		if (status) {
			this.schedulePolicyRefresh(status);
		} else {
			// Immediate refresh for proposals
			refreshApex(this.wiredProposal);
			
			// Schedule policy record refresh to allow backend flows/triggers to complete
			if (policyId) {
				setTimeout(() => {
					this.notifyPolicyRecordChange(policyId);
					
					// Refresh the wired policy record if it exists
					if (this.wiredPolicy) {
						refreshApex(this.wiredPolicy);
					}
				}, TRIGGER_PROCESSING_DELAY);
			}
		}
	}

	dispatchStatusChangeEvent() {
		this.dispatchEvent(new CustomEvent('notify', {
            detail: this.selectedProposal
        }));
	}

	@api
	getAllQuotes() { // this is used to get all the quotes for the new business flow landing page
		return this.proposals;
	}

	clearMessages() {
		// Clear any existing timeout
		if (this.messageTimeoutId) {
			clearTimeout(this.messageTimeoutId);
			this.messageTimeoutId = null;
		}
		this.successMessage = null;
		this.errorMessage = null;
	}

	/**
	 * Notifies LDS that the policy record has changed after backend triggers complete.
	 * This ensures that all components displaying policy data are refreshed.
	 * @param {string} policyId - The ID of the policy record to refresh
	 */
	notifyPolicyRecordChange(policyId) {
		if (policyId) {
			getRecordNotifyChange([{ recordId: policyId }]);
		}
	}

	/**
	 * Schedules a delayed refresh of policy data to allow backend triggers to complete.
	 * This method sets a flag indicating pending changes and schedules the refresh.
	 * @param {string} status - The proposal status that triggered the change
	 */
	schedulePolicyRefresh(status) {
		this.hasPendingPolicyChanges = true;
		
		// Clear any existing timeout to avoid multiple refreshes
		if (this.policyRefreshTimeoutId) {
			clearTimeout(this.policyRefreshTimeoutId);
		}
		
		const policyId = this.recordId || this.selectedPolicyId;
		
		this.policyRefreshTimeoutId = setTimeout(() => {
			// Notify LDS cache that the policy record has changed
			this.notifyPolicyRecordChange(policyId);
			
			// Refresh the wired policy record if it exists
			if (this.wiredPolicy) {
				refreshApex(this.wiredPolicy);
			}
			
			// Refresh the proposals wire
			refreshApex(this.wiredProposal);
			
			// Broadcast to sibling components
			this.refreshPolicyStatusCounts();
			
			// Dispatch event to parent components
			this.dispatchPolicyRefreshEvent(status);
			
			this.hasPendingPolicyChanges = false;
			this.policyRefreshTimeoutId = null;
		}, TRIGGER_PROCESSING_DELAY);
	}

	/**
	 * Dispatches a custom event to notify parent components that policy data has changed.
	 * This allows parent components to refresh their views accordingly.
	 * @param {string} status - The proposal status that triggered the change
	 */
	dispatchPolicyRefreshEvent(status) {
		const policyId = this.recordId || this.selectedPolicyId;
		this.dispatchEvent(new CustomEvent('policyrefresh', {
			detail: {
				policyId: policyId,
				status: status,
				timestamp: Date.now()
			},
			bubbles: true,
			composed: true
		}));
	}

	/**
	 * Waits for any pending policy changes to be processed before executing a callback.
	 * If there are no pending changes, the callback is executed immediately.
	 * @param {Function} callback - The function to execute after changes are processed
	 */
	waitForPendingChanges(callback) {
		if (this.hasPendingPolicyChanges) {
			// Wait for the scheduled refresh to complete, then execute callback
			const checkInterval = setInterval(() => {
				if (!this.hasPendingPolicyChanges) {
					clearInterval(checkInterval);
					if (callback) callback();
				}
			}, 100);
			
			// Safety timeout to prevent infinite waiting
			setTimeout(() => {
				clearInterval(checkInterval);
				if (callback) callback();
			}, TRIGGER_PROCESSING_DELAY + 1000);
		} else {
			if (callback) callback();
		}
	}
}