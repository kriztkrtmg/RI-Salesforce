import { LightningElement, api, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getDocumentTypeOptions from "@salesforce/apex/RI_DocumentRequestHandler.getDocumentTypeOptions";
import saveDocumentRequest from "@salesforce/apex/RI_DocumentRequestHandler.saveDocumentRequest";
import { CloseActionScreenEvent } from "lightning/actions";

export default class DocumentRequestForm extends LightningElement {
	@api recordId; // Record ID passed from the record page
	@track isModalOpen = false;
	@track documentTypeOptions = [];
	@track documentType = [];
	@track otherDocuments = "";

	@wire(getDocumentTypeOptions)
	wiredDocumentTypeOptions(result) {
		const { error, data } = result;
		if (data) {
			this.documentTypeOptions = Object.keys(data).map((key) => ({
				label: data[key],
				value: key
			}));
		} else if (error) {
			this.showToast("Error", error.body.message, "error");
		}
	}

	closeModal() {
		this.dispatchEvent(new CloseActionScreenEvent());
	}

	handleDocumentTypeChange(event) {
		this.documentType = event.detail.value;
	}

	handleOtherDocumentsChange(event) {
		this.otherDocuments = event.target.value;
	}

	handleSave() {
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
