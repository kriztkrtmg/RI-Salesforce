import { LightningElement, api, track, wire } from "lwc";
import getUploadedDocuments from "@salesforce/apex/RI_DocumentUploadController.getUploadedDocuments";
import downloadDocument from "@salesforce/apex/RI_VDocAPIService.downloadDocument";
import deleteDocument from "@salesforce/apex/RI_VDocAPIService.deleteDocument";
import getDocumentTypeOptions from "@salesforce/apex/RI_VDocAPIService.getGenCode";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { refreshApex } from "@salesforce/apex";

export default class DocumentList extends LightningElement {
	@api recordId;
	@track documents = [];
	@track error;
	@track documentType = null;
	@track searchKeyword = null;
	@track documentTypeOptions = [];

	wiredDocumentResult;
	fileName;
	actionName;
	columns = [
		{ label: "File Name", fieldName: "fileName", type: "text" },
		{ label: "Description", fieldName: "description", type: "text" },
		{ label: "Added By", fieldName: "addWho", type: "text" },
		{ label: "Added Date", fieldName: "editDate", type: "date" },
		{ label: "Notes", fieldName: "notes", type: "text" },
		{
			label: "Actions",
			type: "action",
			initialWidth: 100,
			typeAttributes: {
				rowActions: [
					{ label: "Preview", name: "preview", iconName: "utility:document_preview" },
					{ label: "Download", name: "download", iconName: "utility:download" },
					{ label: "Delete", name: "delete", iconName: "utility:delete" }
				]
			}
		}
	];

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

	@wire(getUploadedDocuments, { recordId: "$recordId", genCode: "$documentType", keyword: "$searchKeyword" })
	wiredDocuments(result) {
		this.wiredDocumentResult = result;
		const { error, data } = result;
		if (data) {
			this.documents = data.map((doc) => ({ ...doc }));
			this.error = undefined;
		} else if (error || data == null) {
			this.documents = [];
			this.error = error;
		}
	}

	handleRowAction(event) {
		const { action, row } = event.detail;
		this.actionName = action.name;
		if (action.name === "download") {
			this.handleDownload(row);
		} else if (action.name === "delete") {
			this.handleDelete(row);
		} else if (action.name === "preview") {
			this.handlePreview(row);
		}
	}

	handleDownload(row) {
		downloadDocument({ docId: row.docId })
			.then((result) => {
				const downloadUrl = this.createDownloadLink(result.fileData);
				this.triggerDownload(downloadUrl, row.fileName);
				this.showToast("Success", "Document downloaded successfully", "success");
			})
			.catch((error) => {
				this.error = error;
				this.showToast("Error", "Error downloading document", "error");
			});
	}

	handleDelete(row) {
		deleteDocument({ docId: row.docId })
			.then(() => {
				return refreshApex(this.wiredDocumentResult);
			})
			.then(() => {
				this.showToast("Success", row.fileName + " deleted successfully", "success");
			})
			.catch((error) => {
				this.error = error;
				this.showToast("Error", "Error deleting document", "error");
			});
	}

	@api handleRefresh() {
		this.documentType = null;
		this.searchKeyword = null;
		return refreshApex(this.wiredDocumentResult);
	}

	handleSearch() {
		return refreshApex(this.wiredDocumentResult);
	}

	handleDocumentTypeChange(event) {
		this.documentType = event.detail.value;
		return refreshApex(this.wiredDocumentResult);
	}

	handleKeywordChange(event) {
		this.searchKeyword = event.target.value;
		if (!event.target.value || event.target.value =='')
			this.searchKeyword = null;
		return refreshApex(this.wiredDocumentResult);
	}


	handlePreview(row) {
		downloadDocument({ docId: row.docId })
			.then((result) => {
				const base64Data = result.fileData;
				this.fileName = row.fileName;
				const downloadUrl = this.createDownloadLink(base64Data);
				window.open(downloadUrl, "_blank");
			})
			.catch((error) => {
				this.error = error;
				this.showToast("Error", "Error previewing document", "error");
			});
	}

	createDownloadLink(base64Data) {
		const byteCharacters = atob(base64Data);
		const byteArray = new Uint8Array(byteCharacters.length).map((_, i) => byteCharacters.charCodeAt(i));
		const blob = new Blob([byteArray], { type: this.getFileType(this.fileName) });
		return URL.createObjectURL(blob);
	}

	getFileType(fileName) {
		if (this.actionName === "download") {
			return "application/octet-stream";
		}
		const extension = fileName.split(".").pop().toLowerCase();
		switch (extension) {
			case "pdf":
				return "application/pdf";
			case "png":
				return "image/png";
			case "jpg":
			case "jpeg":
				return "image/jpeg";
			case "txt":
				return "text/plain";
			default:
				return "application/octet-stream";
		}
	}

	triggerDownload(url, fileName) {
		const link = document.createElement("a");
		link.href = url;
		link.download = fileName;
		document.body.appendChild(link);
		link.click();
		document.body.removeChild(link);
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
