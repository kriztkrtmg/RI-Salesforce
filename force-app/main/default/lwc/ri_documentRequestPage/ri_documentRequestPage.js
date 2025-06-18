import { LightningElement, api, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getDocumentTypesByDepartmentByPolicyType from "@salesforce/apex/RI_DocumentMapperController.getDocumentTypesByDepartmentByPolicyType";
import saveDocumentRequest from "@salesforce/apex/RI_DocumentRequestHandler.saveDocumentRequest";
import { CloseActionScreenEvent } from "lightning/actions";
import { getRecord } from "lightning/uiRecordApi";

export default class DocumentRequestForm extends LightningElement {
	@api recordId; // Record ID passed from the record page
	@track isModalOpen = false;
	@track documentTypeOptions = [];
	@track documentType = [];
	@track otherDocuments = "";
	@track errorMessage = "";
	@track departmentType = "";
	@track policyType = "";
	@track isDcoumentSendDisabled = false;

	@wire(getRecord, {
		recordId: "$recordId",
		fields: ["VRNA__Policy__c.VRNA__Policy_Type__c", "VRNA__Policy__c.VRNA__Department__c"]
	})
	wiredPolicy({ error, data }) {
		if (data) {
			this.departmentType = data.fields.VRNA__Department__c.value;
			this.policyType = data.fields.VRNA__Policy_Type__c.value;
		} else if (error) {
			this.showToast("Error", error.body.message, "error");
		}
	}

	get isVisible() {
		return this.policyType && this.departmentType;
	}

	@wire(getDocumentTypesByDepartmentByPolicyType, {
		sObjectType: "VRNA__Policy__c",
		departmentType: "$departmentType",
		policyType: "$policyType"
	})
	wiredDocumentTypeOptions(result) {
		const { error, data } = result;
		if (data) {
			this.documentTypeOptions = data.map((item) => ({
				label: item,
				value: item
			}));
		} else if (error) {
			this.showToast('Error', error.body.message, 'error');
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
