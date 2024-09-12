import { LightningElement, api, track, wire } from "lwc";
import getUploadedDocuments from "@salesforce/apex/RI_DocumentUploadController.getUploadedDocuments";
import downloadDocument from "@salesforce/apex/RI_VDocAPIService.downloadDocument";
import parseGzipEncodeData from "@salesforce/apex/RI_VDocAPIService.parseGzipEncodeData";
import deleteDocument from "@salesforce/apex/RI_VDocAPIService.deleteDocument";
import getDocumentTypeOptions from "@salesforce/apex/RI_VDocAPIService.getGenCode";
import getPrecisBaseUrl from "@salesforce/apex/RI_DocumentUploadController.getPrecisBaseUrl";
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
		if (action.name === "download") {
			this.handleDownload(row);
		} else if (action.name === "delete") {
			this.handleDelete(row);
		} else if (action.name === "preview") {
			this.handlePreview(row);
		}
	}

	handleDownload(row) {

		//region Testing method
		// const randomEntry = this.getRandomItemFromMap();
		// const key = randomEntry.key;
		// const value = randomEntry.value;

		// row.docId = key; 
		// row.fileName = 'cool.'+value;
		//endregion Testing method

		downloadDocument({ docId: row.docId })
			.then((result) => {
				const downloadUrl = this.createDownloadLink(result.fileData);
				this.triggerDownload(downloadUrl, row.fileName);
				this.showToast("Success", "Document downloaded successfully", "success");
			})
			.catch((error) => {

			parseGzipEncodeData({ docId: row.docId })
			.then((result) => {
				const downloadUrl = this.createDownloadLink(result.fileData);
				this.triggerDownload(downloadUrl, row.fileName);
				this.showToast("Success", "Document downloaded successfully", "success");
			})
			.catch((error) => {

				getPrecisBaseUrl()
				.then(url=>{
					const downloadUrl = url + "/download?docId="+row.docId+"&fileName=" + row.fileName;
					this.triggerDownload(downloadUrl, row.fileName);
				})
				.catch(error=>{
					console.log("Error while fetching Precis Base url before downloading the file: ",error);
					this.showToast("Error", `Document Download Failed error: {$error}`, "error");
				})
			});

			});
	}

	// Function to get a random item from a map
	getRandomItemFromMap() {
		const map = new Map([
			// ['5cfc6cf0-d986-4f3b-be07-bc00feeeaea8', 'pdf'],
			// ['1b89cab9-1d34-4061-bc7e-aadafbac9f19', 'pdf'],
			// ['426ac2d3-e24b-4aa8-8257-d07a02d3b8b7', 'pdf'],
			// ['f8f40700-e095-4eb1-bfb2-ffa8b61b370c', 'pdf'],
			// ['d989bba8-c387-4a45-a945-b44cdae9a7aa', 'pdf'],
			// ['e3a7f859-3c46-46d5-96b1-a6bc41aab63f', 'pdf'],
			// ['c0e9b57b-0d82-447a-9dfd-3ba506d60e13', 'pdf'],
			// ['82f57c50-04f3-4d4b-9232-2625af785ef6', 'pdf'],
			// ['c10a7cab-fc6d-45b0-9b82-4cde215fd9c5', 'pdf'],
			// ['bd7f8262-37ee-4ff4-8339-f47801f21aa7', 'pdf'],
			// ['c99f5267-ca75-41f7-8d87-570b2333630b', 'pdf'],
			// ['1b46ade8-2300-43b2-b8f4-8d479bab8719', 'pdf'],
			// ['c7c12ce0-b4f3-4cef-bc17-e1743d287410', 'pdf'],
			// ['79725223-6812-4416-a5e7-478716ab69b2', 'pdf'],
			// ['1e94f7b2-47a7-44c4-a4eb-f3e87b0e6d8e', 'pdf'],
			// ['affaf171-b3fb-48ab-abbc-2adba7555d22', 'pdf'],
			// ['6b3d9a45-f47b-4f34-b003-aaf7b19e19c7', 'pdf'],
			 //['055ca042-8553-4058-be5a-6d01c9c3391e', 'pdf']
			 //['affaf171-b3fb-48ab-abbc-2adba7555d22', 'msg'],
    //['cd95df23-f30a-4513-a7df-881233207442', 'msg'],
	// ['b5708c93-8a09-4e31-9376-3e908666d8d4', 'webp'],
    // ['85a0768b-8950-4cd2-a6b1-baf57c2135c0', 'eml'],
	// ['9c44b6f7-dda1-487e-a4ff-72193e50dfd4', 'jpeg'],
    // ['37ffa130-b3f9-4429-a86d-7b54930841c2', 'zip'],

	
	//['05dc3473-1aa2-4792-8c0c-53b21e9d7277', 'pdf'],//file more than 6mb
    //['eac2a0fb-f18f-49d9-bb60-2fcaf6b4baa0', 'jpg'],

	['24c6ee55-9443-4296-94db-86055f74edb4','msg'] // 22mb file



//QA data
// ['b642f360-1e7e-4559-9836-8cada7a1bb38', 'xlsx'],
// ['3cbd0460-0d8e-47ca-b432-53042214076e','docx'],
//   ['6a4e34c6-2d49-4310-b083-aec5be9f39ea','jpg'],
//   ['058d6597-dacb-4542-b1f4-b34bf2d17eca','jpg'],
//   ['64a046d4-eff4-4d51-bd56-2808130434a8','jpg'],
//   ['65ab1673-92af-4533-9967-6c2940bba7c3','pdf']

		]);

		try{
			const keys = Array.from(map.keys());
			const randomKey = keys[Math.floor(Math.random() * keys.length)];
			return { key: randomKey, value: map.get(randomKey) };
	}catch(err){
		console.log("Error on getting random docId:",err);
	}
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
		//region Testing method
		// const randomEntry = this.getRandomItemFromMap();
		// const key = randomEntry.key;
		// const value = randomEntry.value;

		// row.docId = key; 
		// row.fileName = 'cool.'+value;
		//endregion Testing method

		downloadDocument({ docId: row.docId })
			.then((result) => {
				const base64Data = result.fileData;
				this.fileName = row.fileName;
				const downloadUrl = this.createDownloadLink(base64Data);
				const extension = this.fileName.split(".").pop().toLowerCase();
				if(!ENABLE_PREVIEW_LIST.includes(extension)){
					this.showToast("Warning", row.fileName + " cannot be previewed. Please download the file.", "warning");
				}else{
					window.open(downloadUrl, "_blank");
				}
			})
			.catch((error) => {

			parseGzipEncodeData({ docId: row.docId })
			.then((result) => {
				const base64Data = result.fileData;
				this.fileName = row.fileName;
				const downloadUrl = this.createDownloadLink(base64Data);
				const extension = this.fileName.split(".").pop().toLowerCase();
				if(!ENABLE_PREVIEW_LIST.includes(extension)){
					this.showToast("Warning", row.fileName + " cannot be previewed. Please download the file.", "warning");
				}else{
					window.open(downloadUrl, "_blank");
				}

			})
			.catch((error) => {
				const extension = row.fileName.split(".").pop().toLowerCase();
				if(!ENABLE_PREVIEW_LIST.includes(extension)){
					this.showToast("Warning", row.fileName + " cannot be previewed. Please download the file.", "warning");
				}else{
					getPrecisBaseUrl()
					.then(url=>{
						const downloadUrl = url + "/preview?docId="+row.docId+"&fileName=" + row.fileName;
						window.open(downloadUrl, "_blank");
					})
					.catch(error=>{
						console.log("Error while fetching Precis Base url before Previewing the file: ",error);
						this.showToast("Error", `Document Preview Failed error: {$error}`, "error");
					})
				}

			});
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
