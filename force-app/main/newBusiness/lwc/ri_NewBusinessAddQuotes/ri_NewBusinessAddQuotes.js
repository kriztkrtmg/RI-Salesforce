import { LightningElement, api, track, wire } from 'lwc';
import { getPicklistValues } from "lightning/uiObjectInfoApi";
import { getObjectInfo } from "lightning/uiObjectInfoApi";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getRecord } from 'lightning/uiRecordApi';
import ACCOUNT_NAME_FIELD from '@salesforce/schema/Account.Name';
import PROPOSAL_STATUS_TYPE_FIELD from "@salesforce/schema/Proposed_Carrier__c.Status__c";
import createQuote from "@salesforce/apex/RI_QuickProposal.createQuote";
import createCoverages from "@salesforce/apex/RI_QuickProposal.createCoverages";
import PROPOSAL_OBJECT from "@salesforce/schema/Proposed_Carrier__c";
import prepareUploadRequest from "@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest";

export default class Ri_NewBusinessAddAuotes extends LightningElement {
	exploreMarketsImageUrl = "https://s3.us-east-1.amazonaws.com/ri.sage-image/new_business/explore_markets_sample.png"

       // Public properties
	   @api policyId;
	   @api selectedAccountId;
	   
	   // Tracked properties
	   @track quotePremiumAmount = "";
	   @track carrierName = '';
	   @track policyTerm = "";
	   @track comments = "";
	   @track proposalStatusOptions = [];
	   @track proposalRecordTypeId;
	   @track proposalStatus = "";
	   @track selectedCarrierAccountId = "";
	   @track fileName = "";
	   @track fileData;
	   @track fileExtension = "";
	   @track isQuoteAdded = true;
	   @track isFinish = false;
	   @track coverageDetail = [];
	   @track quoteDetails = [];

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

	@wire(getRecord, { 
		recordId: '$selectedCarrierAccountId', 
		fields: [ACCOUNT_NAME_FIELD] 
	})
	wiredCarrierAccount({ error, data }) {
		if (data) {
			this.carrierName = data.fields.Name.value;
		} else if (error) {
			console.error('Error loading carrier account', error);
			this.showToast('Error', 'Failed to load carrier details', 'error');
		}
	}
	   
	   // Wire properties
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
		   } else if (error) {
			   console.error("Error fetching picklist values for proposalStatusOptions:", error);
			   this.error = error;
			   this.proposalStatusOptions = [];
		   }
	   }
   
	   // Columns for quote details table
	   quoteColumns = [
		   { label: "Issuing Carrier", fieldName: "carrierName" },
		   { label: "Premium", fieldName: "premiumAmount" },
		   { label: "Term (in months)", fieldName: "policyTerm" },
		   { label: "Status", fieldName: "proposalStatus" },
		   { label: "File", fieldName: "fileName" }
	   ];
   
	   // Carrier account filter criteria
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
   
	   // Event handlers
	   handleFieldChange(event) {
		   const field = event.target.name;
		   const value = event.target.value;
		   
		   if (field === "quotePremiumAmount") {
			   this.quotePremiumAmount = value;
		   } else if (field === "policyTerm") {
			   this.policyTerm = value;
		   } else if (field === "comments") {
			   this.comments = value;
		   } else if (field === "proposalStatus") {
			   this.proposalStatus = event.detail.value;
		   }
	   }
   
	   handleFileChange(event) {
		   const file = event.target.files[0];
		   if (file) {
			   this.fileName = file.name;
			   this.fileData = file;
			   this.fileExtension = file.name.split(".").pop();
		   }
	   }
   
	   handleCarrierSelectChange(event) {
		   this.selectedCarrierAccountId = event.detail.recordId; 
		   this.isQuoteAdded = !this.selectedCarrierAccountId;
		   this.carrierName = ''; 
	   }
   
	   handleCoverageAdd() {
		   if (this.validateQuote()) {
			   // Fire event to parent to handle coverage modal
			   this.dispatchEvent(new CustomEvent('opencoverage'));
		   }
	   }
   
	   handleAddMore() {
		   if (this.validateQuote()) {
			   this.createQuoteRecord();
		   }
	   }
   
	   handleProposalPage() {
		   if (this.validateQuote()) {
			   this.createQuoteRecord();
			   this.isFinish = true;
			   this.dispatchEvent(new CustomEvent('finish'));
		   }
	   }
   
	   // Helper methods
	   validateQuote() {
		   let isValid = true;
		   let missingFields = [];
		   
		   if (!this.quotePremiumAmount) {
			   isValid = false;
			   missingFields.push("Premium");
		   }
		   if (!this.selectedCarrierAccountId) {
			   isValid = false;
			   missingFields.push("Issuing Carrier");
		   }
		   if (!this.policyTerm) {
			   isValid = false;
			   missingFields.push("Term");
		   }
		   if (!this.proposalStatus) {
			   isValid = false;
			   missingFields.push("Proposal Status");
		   }
		   
		   if (!isValid) {
			   this.showToast("Error", `Please fill in: ${missingFields.join(", ")}`, "error");
		   }
		   
		   return isValid;
	   }
   
	   async createQuoteRecord() {
		   try {
			   this.isLoading = true;
			   
			   const createQuoteData = {
				   Carrier_Name__c: this.selectedCarrierAccountId,
				   Premium__c: this.quotePremiumAmount,
				   Policy_Term__c: this.policyTerm,
				   Comments__c: this.comments,
				   Policy__c: this.policyId,
				   Status__c: this.proposalStatus
			   };
   
			   const result = await createQuote({ quoteData: createQuoteData });
			   
			   // Add to display
			   this.quoteDetails = [...this.quoteDetails, {
				   carrierName: this.carrierName,
				   premiumAmount: "$" + this.quotePremiumAmount,
				   policyTerm: this.policyTerm,
				   fileName: this.fileName,
				   proposalStatus: this.proposalStatus
			   }];
   
			   // Handle file upload if present
			   if (this.fileData) {
				   await this.handleFileUpload(result);
			   }
   
			   // Handle coverages if present
			   if (this.coverageDetail.length > 0) {
				   await createCoverages({ 
					   coverages: this.coverageDetail, 
					   quoteId: result 
				   });
			   }
   
			   this.showToast("Success", "Quote created successfully", "success");
			   this.resetQuoteForm();
   
		   } catch (error) {
			   console.error('Error creating quote:', error);
			   this.showToast("Error", error.body?.message || 'Error creating quote', "error");
		   } finally {
			   this.isLoading = false;
		   }
	   }
   
	   async handleFileUpload(quoteId) {
		   try {
			   const uploadFileRequestMeta = await prepareUploadRequest({
				   fileName: this.fileName,
				   fileExtension: this.fileExtension,
				   recordId: quoteId,
				   documentType: "QUOTE",
				   comments: this.comments,
				   customDocumentTypeName: "Custom"
			   });
   
			   const formData = new FormData();
			   formData.append("file", this.fileData);
			   formData.append("uploadFileRequestMeta", uploadFileRequestMeta);
   
			   const response = await fetch(uploadFileRequestMeta.uploadUrl, {
				   method: "POST",
				   body: formData
			   });
   
			   if (!response.ok) {
				   throw new Error('File upload failed');
			   }
   
		   } catch (error) {
			   console.error('Error uploading file:', error);
			   this.showToast("Error", "File upload failed", "error");
		   }
	   }
   
	   resetQuoteForm() {
		   this.quotePremiumAmount = "";
		   this.policyTerm = "";
		   this.comments = "";
		   this.selectedCarrierAccountId = "";
		   this.fileName = "";
		   this.fileData = null;
		   this.fileExtension = "";
		   this.proposalStatus = "";
		   
		   // Clear the file input
		   const fileInput = this.template.querySelector('lightning-input[type="file"]');
		   if (fileInput) {
			   fileInput.value = null;
		   }
		   
		   // Clear the record picker
		   const recordPicker = this.template.querySelector('lightning-record-picker');
		   if (recordPicker) {
			   recordPicker.value = null;
		   }
	   }
   
	   showToast(title, message, variant) {
		   this.dispatchEvent(new ShowToastEvent({
			   title,
			   message,
			   variant
		   }));
	   }
   
	   // Event to handle coverage data from parent
	   @api
	   handleCoverageData(coverageData) {
		   this.coverageDetail = coverageData;
	   }
   }