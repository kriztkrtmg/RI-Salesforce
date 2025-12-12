/**
 * @description       : Document Request Page component
 * @author            : Sumee
 * @group             : Document Management
 * @last modified on  : 11-10-2025
 * @last modified by  : Arijeet
**/
import { LightningElement, api, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getDocumentMapperForCustomer from "@salesforce/apex/RI_DocumentMapperController.getDocumentMapperForCustomer";
import saveDocumentRequest from "@salesforce/apex/RI_DocumentRequestHandler.saveDocumentRequest";
import getPolicyIdFromUnderwritingSubmission from "@salesforce/apex/RI_DocumentRequestHandler.getPolicyIdFromUnderwritingSubmission";
import getPolicyDataForDocumentRequest from "@salesforce/apex/RI_DocumentRequestHandler.getPolicyDataForDocumentRequest";
import { CloseActionScreenEvent } from "lightning/actions";
import { getRecord } from "lightning/uiRecordApi";

export default class DocumentRequestForm extends LightningElement {
	@api recordId; // Record ID passed from the record page
	@api
	get preselectedGenCodes() {
		return this._preselectedGenCodes || [];
	}
	set preselectedGenCodes(value) {
		this._preselectedGenCodes = Array.isArray(value) ? value : [];
		this.applyPreselection();
	}

	@track isModalOpen = false;
	@track documentTypeOptions = [];
	@track documentType = [];
	@track otherDocuments = "";
	@track errorMessage = "";
	@track departmentType = "";
	@track policyType = "";
	@track isDcoumentSendDisabled = false;

	_preselectedGenCodes = [];

	@wire(getRecord, {
		recordId: "$recordId",
		fields: ["VRNA__Policy__c.VRNA__Policy_Type__c", "VRNA__Policy__c.VRNA__Department__c"]
	})
	wiredPolicy({ error, data }) {
		if (data) {
			// This is a policy record
			this.departmentType = data.fields.VRNA__Department__c.value;
			this.policyType = data.fields.VRNA__Policy_Type__c.value;
		} else if (error) {
			// If we can't access policy fields, this might be an underwriting submission
			if (error.body && error.body.message &&
				error.body.message.includes('VRNA__Policy__c')) {
				// Try to get policy data from underwriting submission
				this.getPolicyDataForUnderwritingSubmission();
			} else {
				this.showToast("Error", error.body.message, "error");
			}
		}
	}

	getPolicyDataForUnderwritingSubmission() {
		getPolicyIdFromUnderwritingSubmission({ recordId: this.recordId })
			.then(result => {
					if (result) {
						this.getPolicyData(result);
					}
				})
				.catch(error => {
					this.showToast("Error", error.body.message, "error");
				});
	}

	getPolicyData(policyId) {
		getPolicyDataForDocumentRequest({ policyId: policyId })
			.then(result => {
				this.departmentType = result.departmentType;
				this.policyType = result.policyType;
			})
			.catch(error => {
				this.showToast("Error", error.body.message, "error");
			});
	}

	get isVisible() {
		return this.policyType && this.departmentType;
	}

	@wire(getDocumentMapperForCustomer, {
		sObjectType: "VRNA__Policy__c",
		departmentType: "$departmentType",
		policyType: "$policyType"
	})
	wiredDocumentTypeOptions(result) {
		const { error, data } = result;
		if (data) {
			this.documentTypeOptions = data.map((item) => ({
				label: item.Document_Label__c,
				value: item.VDocs_GenCode__c
			}));
			this.applyPreselection();
		} else if (error) {
			this.showToast('Error', error.body.message, 'error');
		}
	}

	applyPreselection() {
		if (!this._preselectedGenCodes || this._preselectedGenCodes.length === 0) {
			return;
		}
		if (!this.documentTypeOptions || this.documentTypeOptions.length === 0) {
			return;
		}

		const optionValues = new Set(this.documentTypeOptions.map(opt => opt.value));
		const preselected = this._preselectedGenCodes.filter(code => optionValues.has(code));

		if (preselected.length) {
			this.documentType = Array.from(new Set(preselected));
		}
	}

	closeModal() {
		this.dispatchEvent(new CloseActionScreenEvent());
        this.dispatchEvent(
            new CustomEvent('close', { bubbles: true, composed: true })
        );
	}

	handleDocumentTypeChange(event) {
		this.documentType = event.detail.value;
	}

	handleOtherDocumentsChange(event) {
		this.otherDocuments = event.target.value;
	}

	handleSave() {
		if (this.otherDocuments.length === 0 && this.documentType.length === 0) {
			this.errorMessage = "Document Type is required.";
			return;
		}
		this.isDcoumentSendDisabled = true;

		saveDocumentRequest({
			documentTypes: this.documentType.join(";"),
			otherDocuments: this.otherDocuments,
			recordId: this.recordId
		})
			.then(() => {
				this.showToast("Success", `Document Request created.`, "success");
				this.closeModal();
				this.clearForm();
			})
			.catch((error) => {
				this.showToast("Error", error.body.message, "error");
			});
		this.isDcoumentSendDisabled = false;
	}

	clearForm() {
		this.documentType = [];
		this.otherDocuments = "";
	}

	showToast(title, message, variant) {
		const event = new ShowToastEvent({
			title,
			message,
			variant
		});
		this.dispatchEvent(event);
	}
}
