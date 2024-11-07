import { LightningElement, api, track, wire } from "lwc";
import getUploadedDocuments from "@salesforce/apex/RI_DocumentUploadController.getUploadedDocuments";
import deleteDocument from "@salesforce/apex/RI_VDocAPIService.deleteDocument";
import getDocumentTypeOptions from "@salesforce/apex/RI_VDocAPIService.getGenCode";
import getPrecisBaseUrl from "@salesforce/apex/RI_DocumentUploadController.getPrecisBaseUrl";
import downloadDocument from "@salesforce/apex/RI_VDocAPIService.downloadDocument";
import parseGzipEncodeData from "@salesforce/apex/RI_VDocAPIService.parseGzipEncodeData";
import getUrlEncodableString from "@salesforce/apex/RI_Utils.getUrlEncodableString";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { refreshApex } from "@salesforce/apex";


const ENABLE_PREVIEW_LIST = ['jpeg','jpg','pdf'];

export default class DocumentList extends LightningElement {
	@api recordId;
	@track documents = [];
	@track error;
	@track documentType = null;
	@track searchKeyword = null;
	@track documentTypeOptions = [];
	@api isLoading = false; 
    @api isSuccess = false; 
    @api isError = false;

	wiredDocumentResult;
	fileName;
	actionName;
	columns = [
		{ label: "File Name", fieldName: "fileName", type: "text" },
		{ label: "Description", fieldName: "description", type: "text" },
		{ label: "Added By", fieldName: "addWho", type: "text" },
		{ label: "Added Date", fieldName: "addDate", type: "date" },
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
		console.log("row.fileName" + row.fileName);

		getUrlEncodableString({ inputString: row.fileName })
		.then((response) => {
			console.log("response: " + response);
			this.fileName = response;
			console.log("fileName: " + this.fileName);
		})
    	.catch((error) => {
    	    console.log("Error while fetching the sanitized file name: ", error);
    	    this.showToast("Error", error.body.message, "error");
    	});
		
		if (action.name === "download") {
			this.handleDownload(row);
		} else if (action.name === "delete") {
			this.handleDelete(row);
		} else if (action.name === "preview") {
			this.handlePreview(row);
		}
	}

	handleDownload(row) {
		this.isLoading = true;
		downloadDocument({ docId: row.docId })
			.then((result) => {
				const downloadUrl = this.createDownloadLink(result.fileData);
				this.triggerDownload(downloadUrl, this.fileName);
				this.showToast("Success", "Document downloaded successfully", "success");
			})
			.catch((error) => {

			parseGzipEncodeData({ docId: row.docId })
			.then((result) => {
				const downloadUrl = this.createDownloadLink(result.fileData);
				this.triggerDownload(downloadUrl, this.fileName);
				this.showToast("Success", "Document downloaded successfully", "success");
			})
			.catch((error) => {

						//this.isLoading = true;
						getPrecisBaseUrl()
								.then(url=>{
									const downloadUrl = url + "/download?docId="+row.docId+"&fileName=" + this.fileName;
									this.triggerDownload(downloadUrl, this.fileName);
								})
								.catch(error=>{
									console.log("Error while fetching Precis Base url before downloading the file: ",error);
									this.showToast("Error", `Document Download Failed error: {$error}`, "error");
								 })
								 //.finally(()=> {
								// 	setTimeout(() => {
								// 		this.isLoading = false;
								// 	},1500);
								// });
					})
				}).finally(()=> {
					setTimeout(() => {
						this.isLoading = false;
					},2000);
				});
	}

	handleDelete(row) {
		deleteDocument({ docId: row.docId })
			.then(() => {
				return refreshApex(this.wiredDocumentResult);
			})
			.then(() => {
				this.showToast("Success", this.fileName + " deleted successfully", "success");
			})
			.catch((error) => {
				this.error = error;
				this.showToast("Error", "Error deleting document", "error");
			})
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
		const extension = row.fileName.split(".").pop().toLowerCase();
				if(!ENABLE_PREVIEW_LIST.includes(extension)){
					this.showToast("Warning", this.fileName + " cannot be previewed. Please download the file.", "warning");
				}else{
					this.isLoading = true;
				}
		downloadDocument({ docId: row.docId })
			.then((result) => {
				const base64Data = result.fileData;
				const downloadUrl = this.createDownloadLink(base64Data);
				const extension = this.fileName.split(".").pop().toLowerCase();
				if(!ENABLE_PREVIEW_LIST.includes(extension)){
					this.showToast("Warning", row.fileName + " cannot be previewed. Please download the file.", "warning");
				}else{
					this.isLoading = true;
					window.open(downloadUrl, "_blank");
				}
			})
			.catch((error) => {

			parseGzipEncodeData({ docId: row.docId })
			.then((result) => {
				const base64Data = result.fileData;
				const downloadUrl = this.createDownloadLink(base64Data);
				const extension = this.fileName.split(".").pop().toLowerCase();
				if(!ENABLE_PREVIEW_LIST.includes(extension)){
					this.showToast("Warning", this.fileName + " cannot be previewed. Please download the file.", "warning");
				}else{
					this.isLoading = true;
					window.open(downloadUrl, "_blank");
				}
			})
			.catch((error) => {
					const extension = this.fileName.split(".").pop().toLowerCase();
							if(!ENABLE_PREVIEW_LIST.includes(extension)){
								this.showToast("Warning", this.fileName + " cannot be previewed. Please download the file.", "warning");
							}else{
								this.isLoading = true;
								getPrecisBaseUrl()
								.then(url=>{
									this.isLoading = true;
									const downloadUrl = url + "/preview?docId="+row.docId+"&fileName=" + this.fileName;
									window.open(downloadUrl, "_blank");
								})
								.catch((errorA)=>{
									console.log("Error while fetching Precis Base url before Previewing the file: ",errorA);
									this.showToast("Error", `Document Preview Failed error: {$errorA}`, "error");
								}).finally(()=> {
									this.isLoading = false;
								});
							}
						})
					}).finally(()=> {
						this.isLoading = false;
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
