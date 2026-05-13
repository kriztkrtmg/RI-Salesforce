import { LightningElement, api, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import prepareUploadRequest from "@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest";
import getSynergyToken from "@salesforce/apex/RI_DocumentUploadController.getSynergyToken";
import getUploadUrl from "@salesforce/apex/RI_DocumentUploadController.getUploadUrl";
import getDocumentTypeOptions from "@salesforce/apex/RI_VDocAPIService.getGenCode";
import createEvent from "@salesforce/apex/RI_DocumentUploadController.createEvent";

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
	@track eAndO = true;
	@track isFileTypeNotOther = true;
	@track customDocumentType;
	@api isLoading = false; 
    @api isSuccess = false; 
    @api isError = false;
	documentId = "";

	fileAccept = ".pdf,.doc,.docx,.png,.jpg,.jpeg,.msg,.eml";

	@wire(getDocumentTypeOptions)
	wiredDocumentTypeOptions(result) {
		const { error, data } = result;
		if (data) {
			const codes = data.codes;
			this.documentTypeOptions = Object.keys(codes).map((key) => ({
				label: codes[key],
				value: key
			})).sort((a, b) => a.label.localeCompare(b.label));
		} else if (error) {
			this.showToast("Error", "File types not available for upload", "error");
			console.log(error.body.message);
		}
	}

	handleDocumentTypeChange(event) {
		this.documentType = event.detail.value;
		if (this.documentType === "OTH") {
			this.isFileTypeNotOther = false;
			this.isFileUploadDisabled = false;
		} else {
			this.isFileUploadDisabled = !this.documentType;
		}
	}

	handleCustomDocumentTypeChange(event) {
		this.customDocumentType = event.detail.value;
		this.isFileUploadDisabled = !this.customDocumentType;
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

	async handleSave() {
        if (!this.documentType || !this.fileData) {
            this.showToast("Error", "Please select a document type and upload a file", "error");
            return;
        }
        if (this.documentType === "OTH" && !this.customDocumentType) {
            this.showToast(
                "Error",
                "Custom Document Type Name is required if document type is Other document.",
                "error"
            );
            return;
        }

		//initiating the loading icon
		this.isLoading = true;

        this.isFileUploadedDisabled = true;
        const file = this.fileData;
		const documentUploadRequest = {
			fileName: this.fileName,
			fileExtension: this.fileExtension,
			recordId: this.recordId,
			documentType: this.documentType,
			notes: this.notes,
			customDocumentTypeName: this.customDocumentType
		}
        prepareUploadRequest({documentUploadRequest})
        .then(uploadRequest => {
            this.handleFileUpload(file, uploadRequest);
        })
        .catch((error) => {
            this.showToast("Error", error.body.message, "error");
            this.isFileUploadedDisabled = false;
			this.isError = true;
        });

    }

	async handleFileUpload(file, uploadFileRequestMeta) {
		if (!file || !uploadFileRequestMeta) {
			console.error('File or meta data is missing');
			this.showToast("Error", "File or meta data is missing", "error");
			this.isFileUploadedDisabled = false;
			this.isError = true;
			return;
		}
	
		try {
			const token = await getSynergyToken();
			console.log('Got Synergy Token: ', token!=null);

			const myHeaders = new Headers();
			myHeaders.append("Authorization", "Bearer " + token);
			
			const formData = new FormData();
			formData.append('file', file);
			formData.append("uploadFileRequestMeta", uploadFileRequestMeta);
	
			const requestOptions = {
				method: "POST",
				headers: myHeaders,
				body: formData,
				redirect: "follow"
			};
	
			const url = await getUploadUrl();
			console.log('About to make fetch request to:', url);

			const response = await fetch(url, requestOptions);
			console.log('Fetch request completed');

			//response status and success status checking
			if (!response.ok) {
				this.isError = true;
				throw new Error(`Upload Failed HTTP status : ${response.status}`);
			}

			const jsonResponse = await response.json();

			if(jsonResponse.docId && this.eAndO) {
				console.log('Document Id Fetched');
				this.documentId = jsonResponse.docId;
				this.handleCreateEvent();
			}

			this.isSuccess = true;
			this.showToast("Success", `Document name: ${this.fileName} uploaded successfully`, "success");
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
	
		} catch (error) {
			console.error('Error during file upload:', error);
			this.isError = true;
			this.showToast("Error", "File upload failed: " + error.message, "error");
		} finally {
			this.isFileUploadedDisabled = false;
		}
	}

	handleNotesChange(event) {
		this.notes = event.target.value;
	}

	handleEAndOChange(event) {
		this.eAndO = event.target.checked;
	}

	handleCreateEvent() {
		const eventData = {
			whatId: this.recordId,
            subject: 'Document Uploaded - ' + this.fileName,
			description: this.notes ? this.notes : "Document Name: " + this.fileName,
			documentId : this.documentId
		}

		createEvent({eventData})
        .then(event => {
            console.log('Event Created, Event Subject: ' + event.Subject);
        })
        .catch((error) => {
			console.error('Error creating event:', error);
        });

    }

	clearForm() {
		this.documentType = "";
		this.fileData = null;
		this.fileName = "";
		this.isFileUploadDisabled = true;
		this.isFileUploadedDisabled = true;
		this.isFileTypeNotOther = true;
		this.notes = "";
		this.customDocumentType = "";
		this.isLoading = false;
		this.isError = false;
		this.isSuccess = false;
		this.eAndO = true;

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
