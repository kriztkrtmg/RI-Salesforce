/**
 * @description       : Document Request Page component
 * @author            : Sumee
 * @group             : Document Management
 * @last modified on  : 11-10-2025
 * @last modified by  : Arijeet
**/
import { LightningElement, api, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getGenCode from "@salesforce/apex/RI_VDocAPIService.getGenCode";
import createDocumentItemsFromGenCodes from "@salesforce/apex/RI_DocumentItemController.createDocumentItemsFromGenCodes";
import { CloseActionScreenEvent } from "lightning/actions";

export default class DocumentRequestForm extends LightningElement {
	@api recordId; // Record ID passed from the record page
	@api parentType; // Parent type: 'Policy', 'Account', or 'Submission'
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
	@track isDcoumentSendDisabled = false;

	_preselectedGenCodes = [];

	get isVisible() {
		return true; // Always visible since we're using GenCode API
	}

	@wire(getGenCode)
	wiredDocumentTypeOptions(result) {
		const { error, data } = result;
		if (data && data.codes) {
			const codes = data.codes;
			this.documentTypeOptions = Object.keys(codes).map((key) => ({
				label: codes[key],
				value: key
			})).sort((a, b) => a.label.localeCompare(b.label));
			this.applyPreselection();
		} else if (error) {
			this.showToast('Error', error.body?.message || 'Failed to load document types', 'error');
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

		if (!this.parentType) {
			this.showToast("Error", "Parent type is required", "error");
			return;
		}

		this.isDcoumentSendDisabled = true;
		this.errorMessage = "";

		// Build map of GenCode to label from selected document types
		const documentTypeMap = {};
		for (const genCode of this.documentType) {
			const option = this.documentTypeOptions.find(opt => opt.value === genCode);
			if (option) {
				documentTypeMap[genCode] = option.label;
			}
		}

		createDocumentItemsFromGenCodes({
			parentId: this.recordId,
			parentType: this.parentType,
			documentTypeMap: documentTypeMap,
			otherDocuments: this.otherDocuments || null
		})
			.then(() => {
				this.showToast("Success", "Document request created successfully.", "success");
				// Dispatch event to refresh parent component
				this.dispatchEvent(new CustomEvent('requestcreated', { bubbles: true, composed: true }));
				this.closeModal();
				this.clearForm();
			})
			.catch((error) => {
				this.showToast("Error", error.body?.message || "Failed to create document request", "error");
			})
			.finally(() => {
				this.isDcoumentSendDisabled = false;
			});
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
