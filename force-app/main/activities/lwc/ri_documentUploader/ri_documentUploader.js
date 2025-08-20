/**
 * @description       : 
 * @author            : Binod Mishra
 * @group             : 
 * @last modified on  : 08-20-2025
 * @last modified by  : Ranjan Koirala
**/
import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

// Apex imports
import getSynergyToken from '@salesforce/apex/RI_DocumentUploadController.getSynergyToken';
import getUploadUrl from '@salesforce/apex/RI_DocumentUploadController.getUploadUrl';
import prepareUploadRequest from '@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest';
import getUploadedDocuments from '@salesforce/apex/RI_DocumentUploadController.searchDocuments';
import deleteDocument from '@salesforce/apex/RI_VDocAPIService.deleteDocument';
import getDocumentTypeOptions from "@salesforce/apex/RI_VDocAPIService.getGenCode";
import createEvent from "@salesforce/apex/RI_DocumentUploadController.createEvent";

export default class RiDocumentUploader extends LightningElement {
    @api recordId;
    @api documentType;
    @api comments;
    @api customDocumentTypeName = 'Custom';
    @api fileAccept = '.pdf,.doc,.docx,.xls,.xlsx,.csv,.png,.jpg,.jpeg';
    @api showUploadButton = false;
    @api showDocumentType = false;
    @api showUploadedDocuments = false;
    @api showErrorAndOmmissionToggle = false;
    @api isMultiple = false;
    @api isUploadRequired = false;
    @api isErrorAndOmissionChecked = false;

    @track selectedFiles = [];
    @track isLoading = false;
    @track isUploading = false;
    @track error;
    @track uploadedDocuments = [];
    @track wiredDocumentsResult;
    @track fileError = '';
    connectedCallback() {
        if (this.recordId) {
            this.loadExistingDocuments();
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
			})).sort((a, b) => a.label.localeCompare(b.label));
		} else if (error) {
			this.showToast("Error", "File types not available for upload", "error");
			console.log(error.body.message);
		}
	}

    handleDocumentTypeChange(event) {
        this.documentType = event.detail.value;
    }

    getDocumentTypeLabel(value) {
        if (!value || !this.documentTypeOptions) return '';
        const option = this.documentTypeOptions.find(opt => opt.value === value);
        return option ? option.label : value;
    }


    @api
    async uploadAllFiles() {
        // Check if we have a valid recordId
        if (!this.recordId) {
            this.fileError = 'No record ID provided for document upload';
            return Promise.reject(new Error('No record ID provided for document upload'));
        }

        if (this.isUploadRequired && this.selectedFiles.length === 0) {
            this.fileError = 'Please upload at least one file';
            console.error('No files selected for upload');
            return Promise.reject(new Error('No files uploaded'));
        }
        this.fileError = '';

        if (this.selectedFiles.length === 0) {
            return Promise.resolve();
        }

        this.isUploading = true;
        try {
            await this.uploadFilesSequentially(this.selectedFiles);
            console.log('Documents uploaded successfully');
            this.selectedFiles = [];
            this.documentType = ''; // Clear the main document type field
            await this.loadExistingDocuments();
            return Promise.resolve();
        } catch (error) {
            this.showToast('Error', error.message, 'error');
            return Promise.reject(error);
        } finally {
            this.isUploading = false;
            // Fire event to close parent modal always
            this.dispatchEvent(new CustomEvent('closeparentmodal', { bubbles: true, composed: true }));
        }
    }

    loadExistingDocuments() {
        this.isLoading = true;
        return getUploadedDocuments({
            recordId: this.recordId,
            genCode: this.documentType,
            keyword: null
        })
        .then(result => {
            this.uploadedDocuments = result.map(doc => ({
                ...doc,
                uploadDate: this.formatDate(doc.uploadDate)
            }));

            // Dispatch event for existing documents
            if (result && result.length > 0) {
                this.dispatchEvent(new CustomEvent('uploadsuccess', {
                    detail: {
                        documentType: this.documentType,
                        fileName: result[0].fileName,
                        complianceData: {
                            documentsRelatedRisk: this.documentType,
                            policyDocumentsUploaded: true,
                            uploadDate: result[0].uploadDate,
                            documentStatus: 'Existing'
                        }
                    }
                }));
            }
        })
        .catch(error => {
            this.error = error;
            this.showToast('Error', 'Error loading documents', 'error');
        })
        .finally(() => {
            this.isLoading = false;
        });
    }

    formatDate(dateString) {
        if (!dateString) return '';
        const date = new Date(dateString);
        return date.toLocaleDateString() + ' ' + date.toLocaleTimeString();
    }

    handleFileChange(event) {
        const files = event.target.files;
        if (files && files.length > 0) {
            // Convert FileList to Array and add to selectedFiles
            const newFiles = Array.from(files).map(file => ({
                name: file.name,
                file: file,
                extension: file.name.split('.').pop(),
                documentType: this.documentType, // Store document type with each file
                documentTypeLabel: this.getDocumentTypeLabel(this.documentType) // Store document type label
            }));
            this.selectedFiles = [...this.selectedFiles, ...newFiles];
        }
    }

    handleRemoveFile(event) {
        const fileName = event.currentTarget.dataset.name;
        this.selectedFiles = this.selectedFiles.filter(file => file.name !== fileName);
    }

    handleUploadAll() {
        this.uploadAllFiles();
    }

    async uploadFilesSequentially(files) {
        for (const file of files) {
            await this.uploadSingleFile(file);
        }
    }

    async uploadSingleFile(fileData) {
        try {
            const documentUploadRequest = {
                fileName: fileData.name,
                fileExtension: fileData.extension,
                recordId: this.recordId,
                documentType: fileData.documentType, // Use the documentType from the fileData
                notes: this.comments,
                customDocumentTypeName: this.customDocumentTypeName
            };

            const uploadFileRequestMeta = await prepareUploadRequest({documentUploadRequest});

            const [token, url] = await Promise.all([
                getSynergyToken(),
                getUploadUrl()
            ]);

            const headers = new Headers();
            headers.append('Authorization', `Bearer ${token}`);

            const formData = new FormData();
            formData.append('file', fileData.file);
            formData.append('uploadFileRequestMeta', uploadFileRequestMeta);

            const response = await fetch(url, {
                method: 'POST',
                headers: headers,
                body: formData
            });

            if (!response.ok) {
                throw new Error(`Upload failed: ${response.status}`);
            }
            const result = await response.json();
            if (!Object.values(result).includes('Successfully linked file')) {
                throw new Error('Upload failed: Invalid response');
            }

            if (this.isErrorAndOmissionChecked) {
                this.handleCreateEvent(fileData.name, result.docId);
            }
            
            // Show success message for document upload
            this.showToast('Success', `Document uploaded successfully`, 'success');
            
            // Dispatch event for successful upload
            this.dispatchEvent(new CustomEvent('uploadsuccess', {
                detail: {
                    documentType: fileData.documentType, // Use the documentType from the fileData
                    fileName: fileData.name,
                    complianceData: {
                        documentsRelatedRisk: fileData.documentType, // Use the documentType from the fileData
                        policyDocumentsUploaded: true,
                        uploadDate: new Date().toISOString(),
                        documentStatus: 'Uploaded'
                    }
                }
            }));
            this.refreshActivities();
        } catch (error) {
            console.error('error: ' + JSON.stringify(error));
            throw new Error(`Failed to upload ${fileData.name}: ${error.message}`);
        }
    }

    handleDeleteDocument(event) {
        const docId = event.currentTarget.dataset.id;
        if (!docId) {
            this.showToast('Error', 'No document to delete', 'error');
            return;
        }

        this.isLoading = true;
        deleteDocument({ docId: docId })
            .then(() => {
                this.showToast('Success', 'Document deleted successfully', 'success');
                this.loadExistingDocuments();
            })
            .catch(error => {
                this.showToast('Error', error.body?.message || 'Error deleting document', 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleErrorAndOmissionToggle(event) {
        this.isErrorAndOmissionChecked = event.target.checked;
    }

    handleCreateEvent(fileName, documentId) {
		const eventData = {
			whatId: this.recordId,
            subject: 'Document Uploaded - ' + fileName,
			description: this.comments,
			documentId : documentId
		}

		createEvent({eventData})
        .then(event => {
            console.log('Event Created, Event Subject: ' + event.Subject);
        })
        .catch((error) => {
			console.error('Error creating event:', error);
        });

    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }

    get isTypeNotSelected() {
        // Check if any files don't have document types when files are selected
        if (this.selectedFiles.length > 0) {
            return this.selectedFiles.some(file => !file.documentType);
        }
        // If no files selected, check the main document type
        return this.documentType === null || this.documentType === '' || this.documentType === undefined;
    }

    refreshActivities() {
    // Send message to refresh activities timeline
    window.postMessage({
                    source: 'ri_documentUploader',
                    action: 'refreshActivities',
            recordId: this.recordId,
            timestamp: Date.now()
        }, '*');
    }
}