import { LightningElement, api, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import saveDocument from "@salesforce/apex/RI_DocumentUploadController.saveDocument";
import getDocumentTypeOptions from "@salesforce/apex/RI_VDocAPIService.getGenCode";

export default class DocumentUploadForm extends LightningElement {
	@api recordId;
	@track documentType;
	@track documentTypeOptions = [];
	@track fileData;
	@track fileName;
	@track fileExtension;
	@track isFileUploadDisabled = true;
	@track isFileUploadedDisabled = true;
	@track notes = "";

	fileAccept = ".pdf,.doc,.docx,.xls,.xlsx,.png,.jpg,.jpeg";

	@wire(getDocumentTypeOptions)
	wiredDocumentTypeOptions(result) {
		const { error, data } = result;
		if (data) {
			const codes = data.codes;
			this.documentTypeOptions = Object.keys(codes).map((key) => ({
				label: codes[key],
				value: key
			}));
		} else if (error) {
			this.showToast("Error", error.body.message, "error");
		}
	}

	handleDocumentTypeChange(event) {
		this.documentType = event.detail.value;
		this.isFileUploadDisabled = !this.documentType;
	}

	handleFileChange(event) {
		const file = event.target.files[0];
		if (file) {
			this.fileName = file.name;
			this.fileData = file;
			this.fileExtension = file.name.split(".").pop();
			this.isFileUploadedDisabled = !this.fileData;
		}
	}

	handleSave() {
		if (!this.documentType || !this.fileData) {
			this.showToast("Error", "Please select a document type and upload a file", "error");
			return;
		}
		this.isFileUploadedDisabled = true;
		const file = this.fileData;
		const reader = new FileReader();
		reader.onloadend = () => {
			const base64Data = reader.result.split(",")[1];

			saveDocument({
				base64Data: base64Data,
				fileName: this.fileName,
				fileExtension: this.fileExtension,
				recordId: this.recordId,
				documentType: this.documentType,
				notes: this.notes
			})
				.then(() => {
					this.showToast("Success", "Document name: " + this.fileName + " uploaded successfully", "success");
					this.clearForm();
					// Dispatch a custom event to notify parent component
					const event = new CustomEvent("documentuploaded", {
						detail: {
							documentType: this.documentType,
							fileName: this.fileName,
							notes: this.notes
						}
					});
					this.dispatchEvent(event);
				})
				.catch((error) => {
					this.showToast("Error", error.body.message, "error");
				});
		};
		reader.readAsDataURL(file);
	}

	handleNotesChange(event) {
		this.notes = event.target.value;
	}

	clearForm() {
		this.documentType = "";
		this.fileData = null;
		this.fileName = "";
		this.isFileUploadDisabled = true;
		this.isFileUploadedDisabled = true;
		this.notes = "";

		const fileInput = this.template.querySelector("#fileInput");
		if (fileInput) {
			fileInput.value = "";
		}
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
