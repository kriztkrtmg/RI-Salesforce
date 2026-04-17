import { LightningElement, api, track, wire } from "lwc";
import getUploadedDocuments from "@salesforce/apex/RI_DocumentUploadController.searchDocuments";
import deleteDocument from "@salesforce/apex/RI_VDocAPIService.deleteDocument";
import getDocumentTypeOptions from "@salesforce/apex/RI_VDocAPIService.getGenCode";
import getSynergyVDocsBaseUrl from "@salesforce/apex/RI_DocumentUploadController.getSynergyVDocsBaseUrl";
import getSynergyToken from "@salesforce/apex/RI_DocumentUploadController.getSynergyToken";
import isEAndOEvent from "@salesforce/apex/RI_DocumentUploadController.isEAndOEvent";
import getSanitizedFileName from "@salesforce/apex/RI_Utils.getSanitizedFileName";
import updateDocumentStatusWithReason from "@salesforce/apex/RI_DocumentItemController.updateDocumentStatusWithReason";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { refreshApex } from "@salesforce/apex";
import LightningConfirm from 'lightning/confirm';
import Id from '@salesforce/user/Id';
import userNameFIELD from '@salesforce/schema/User.Name';
import { getRecord } from 'lightning/uiRecordApi';


const ENABLE_PREVIEW_LIST = ['jpeg','jpg','pdf'];
const MONTH_NAMES = [
	'January', 'February', 'March', 'April', 'May', 'June',
	'July', 'August', 'September', 'October', 'November', 'December'
];

function formatPriorAddDate(iso) {
	if (!iso) return '';
	const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(iso);
	if (!match) return iso;
	const [, year, month, day] = match;
	const monthName = MONTH_NAMES[parseInt(month, 10) - 1];
	if (!monthName) return iso;
	return `${monthName} ${day}, ${year}`;
}

export default class DocumentList extends LightningElement {
	@api recordId;
	@track currentUserName;
	@track documents = [];
	@track error;
	@track documentType = null;
	@track searchKeyword = null;
	@track documentTypeOptions = [];
	@track filteredDocuments = [];
	@track sortedBy;
	@track sortDirection = 'asc';
	@api isLoading = false;
    @api isSuccess = false;
    @api isError = false;

	wiredDocumentResult;
	fileName;
	actionName;
	messageHandler;
	columns = [
		{ label: "File Name", fieldName: "fileName", type: "text", sortable: true },
		{ label: "Description", fieldName: "description", type: "text", sortable: true },
		{ label: "Added By", fieldName: "addWho", type: "text", sortable: true },
		{
			label: "Added Date",
			fieldName: "addDate",
			type: "date",
			typeAttributes:{
				year: "numeric",
				month: "long",
				day: "2-digit",
				hour: "2-digit",
				minute: "2-digit",
				second: "2-digit"
			},
			sortable: true
		},
		{
			label: "Prior Added Date",
			fieldName: "priorAddDateDisplay",
			type: "text",
			sortable: true,
			sortFieldName: "priorAddDate"
		},
		{ label: "Notes", fieldName: "notes", type: "text", sortable: true },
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

	@wire(getRecord, { recordId: Id, fields: [userNameFIELD]})
	currentUserInfo({error, data}) {
		if (data) {
			this.currentUserName = data.fields.Name.value;
		} else if (error) {
			this.error = error ;
		}
	}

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

	connectedCallback() {
		// Listen for document upload messages
		this.messageHandler = this.handleMessage.bind(this);
		window.addEventListener('message', this.messageHandler);
	}

	disconnectedCallback() {
		// Clean up event listener
		if (this.messageHandler) {
			window.removeEventListener('message', this.messageHandler);
		}
	}

	handleMessage(event) {
		// Only process messages from document uploader
		if (event.data && event.data.source === 'ri_documentUploader' && event.data.action === 'refreshActivities') {
			// Check if it's for the correct record
			if (event.data.recordId === this.recordId) {
				this.handleRefresh();
			}
		}
	}

	@wire(getUploadedDocuments, { recordId: "$recordId", genCode: "$documentType" })
	wiredDocuments(result) {
		this.wiredDocumentResult = result;
		const { error, data } = result;
		if (data) {
			this.documents = data.map((doc) => {
				const parts = (doc.addWho || '').split('|').map((s) => s.trim());
				const hasPrior = parts.length > 1;
				const priorAddDate = hasPrior ? parts[parts.length - 1] : null;
				return {
					...doc,
					addWho: hasPrior ? parts.slice(0, -1).join(' | ') : (doc.addWho || ''),
					priorAddDate: priorAddDate,
					priorAddDateDisplay: formatPriorAddDate(priorAddDate)
				};
			});
			this.handleSearch()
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

		getSanitizedFileName({ inputString: row.fileName })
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
			this.handleDeleteButtonClick(row);
		} else if (action.name === "preview") {
			this.handlePreview(row);
		}
	}

	async handleDownload(row) {
		this.isLoading = true;

		try {
			const blob = await this.downloadVdocs(row);
			const blobUrl = URL.createObjectURL(blob);
			this.triggerDownload(blobUrl, row.fileName);

		} catch (error) {
			console.log("Error while downloading file: ", error);
			this.showToast("Error", `Document Download Failed error: ${error}`, "error");
		} finally {
			// Ensure loading state is updated after all processes are complete
			setTimeout(() => {
				this.isLoading = false;
			}, 2000);
		}
	}

	handleDelete(row) {
		this.isLoading = true;

		deleteDocument({ docId: row.docId })
			.then(() => {
				// Sync deletion with Document_Item__c if it exists (using vdocsDocId)
				return updateDocumentStatusWithReason({
					itemId: null,
					status: 'Deleted',
					vdocsDocId: row.docId,
					fileName: null,
					eSignSubmissionId: null,
					reason: 'Document deleted by ' + this.currentUserName
				})
				.catch((error) => {
					// Log but don't fail - document item may not exist (legacy upload)
					console.log('@@Document Item sync note: ' + JSON.stringify(error.message || error.body));
				});
			})
			.then(() => {
				return refreshApex(this.wiredDocumentResult);
			})
			.then(() => {
				this.showToast("Success", this.fileName + " deleted successfully", "success");
			})
			.catch((error) => {
				this.error = error;
				this.showToast("Error", "Error deleting document", "error");
			}).finally(() => {
				this.isLoading = false;
			})
	}

	@api handleRefresh() {
		this.documentType = null;
		this.searchKeyword = null;
		return refreshApex(this.wiredDocumentResult);
	}


	handleSearch() {
		if(!this.searchKeyword){
			this.filteredDocuments = this.documents;
		}
		else{
			const searchKeywordLowercase = this.searchKeyword.toLowerCase();
			this.filteredDocuments = this.documents.filter(
				(doc) => {
					return doc.fileName.toLowerCase().includes(searchKeywordLowercase)
					|| doc.description.toLowerCase().includes(searchKeywordLowercase)
					|| doc.notes.toLowerCase().includes(searchKeywordLowercase)}
			);
		}
		this.applySort();
	}

	handleSort(event) {
		this.sortedBy = event.detail.fieldName;
		this.sortDirection = event.detail.sortDirection;
		this.applySort();
	}

	applySort() {
		if (!this.sortedBy) {
			return;
		}
		const column = this.columns.find((col) => col.fieldName === this.sortedBy);
		const sortField = column?.sortFieldName || this.sortedBy;
		const cloneData = [...this.filteredDocuments];
		cloneData.sort(this.sortBy(sortField, this.sortDirection === 'asc' ? 1 : -1));
		this.filteredDocuments = cloneData;
	}

	sortBy(field, order) {
		return (a, b) => {
			const aVal = a[field] == null ? '' : a[field];
			const bVal = b[field] == null ? '' : b[field];
			return order * ((aVal > bVal) - (bVal > aVal));
		};
	}

	handleDocumentTypeChange(event) {
		this.documentType = event.detail.value;
		return refreshApex(this.wiredDocumentResult);
	}

	handleKeywordChange(event) {
		this.searchKeyword = event.target.value;
		this.handleSearch();
	}


	async handlePreview(row) {
		const extension = row.fileName.split(".").pop().toLowerCase();
				if(!ENABLE_PREVIEW_LIST.includes(extension)){
					this.showToast("Warning", row.fileName + " cannot be previewed. Please download the file.", "warning");
				}else{
					this.isLoading = true;
					try {
						const blob = await this.downloadVdocs(row);
						const previewBlobUrl = URL.createObjectURL(new Blob([blob], { type: this.getFileType(row.fileName) }));
						window.open(`${previewBlobUrl}#filename=${row.fileName}`, "_blank");

					} catch (error) {
						console.log("Error while downloading file: ", error);
						this.showToast("Error", `Document Preview Failed error: ${error}`, "error");
					} finally {
						// Ensure loading state is updated after all processes are complete
						setTimeout(() => {
							this.isLoading = false;
						}, 2000);
					}
				}
	}

	async downloadVdocs(row){
		const url = await getSynergyVDocsBaseUrl();
			const downloadUrl = `${url}/download?docId=${row.docId}`;

			const token = await getSynergyToken();
			const headers = {
				Authorization: `Bearer ${token}`,
			};

			const response = await fetch(downloadUrl, { headers });

			if (!response.ok) {
				throw new Error(`HTTP error! status: ${response.status}`);
			}

			return await response.blob();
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

	async handleDeleteButtonClick(row) {
        const result = await LightningConfirm.open({
            message: 'Do you want to delete this document?',
            variant: 'header',
            label: 'Confirm Document Deletion'
        });

        if (result) {
			isEAndOEvent({whatId: this.recordId, documentId: row.docId})
			.then((response) => {
				if(!response){
					this.handleDelete(row);
				} else{
					this.showToast("Error", `Error and Omission related documents cannot be deleted.`, "error");
				}
			}).catch((error) => {
				this.showToast("Error", error.body.message, "error");
			});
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
