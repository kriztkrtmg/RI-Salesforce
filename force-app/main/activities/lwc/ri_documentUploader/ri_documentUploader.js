/**
 * @description       : This component is used to upload documents to the VDocs API.
 * @author            : Binod Mishra
 * @group             : Document Management
 * @last modified on  : 11-12-2025
 * @last modified by  : Arijeet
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
    @api objectApiName;
    @api documentType;
    @api comments;
    @api customDocumentTypeName = 'Custom';
    @api fileAccept = '.pdf,.doc,.docx,.xls,.xlsx,.csv,.png,.jpg,.jpeg';
    @api showUploadButton = false;
    @api showDocumentType = false;

    @api showUploadedDocuments = false;
    @api showErrorAndOmmissionToggle = false;
    @api showShareWithAgentToggle = false;
    @api isMultiple = false;
    @api isUploadRequired = false;
    @api isErrorAndOmissionChecked = false;
    @api notePrefix = '';
    @api suppressToasts = false;
    @api noteId; // For linking documents to notes when uploading from UW submissions

    @track selectedFiles = [];
    @track isLoading = false;
    @track isUploading = false;
    @track error;
    @track uploadedDocuments = [];
    @track wiredDocumentsResult;
    @track fileError = '';
    @track fileNotes = '';
    @track documentTypeOptions = [];
    @api shareDocumentWithAgent = false;

    // Detect if we're in UW context
    get isUnderwritingSubmission() {
        return this.objectApiName === 'Underwriting_Submission__c';
    }

    // Dynamic upload button label
    get uploadButtonLabel() {
        return this.isUploading ? 'Uploading...' : 'Upload';
    }

    // Get the unified sharing setting from parent component
    get unifiedShareWithAgent() {
        // If we're in UW context, get the sharing setting from the parent component
        if (this.isUnderwritingSubmission) {
            // The parent component (ri_Notes) sets this property when uploading documents
            return this.shareWithAgent || false;
        }
        return false; // Default to not shared for non-UW contexts
    }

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

    get documentName() {
        return this.documentTypeOptions.find(option => option.value === this.documentType)?.label;
    }

    handleDocumentTypeChange(event) {
        this.documentType = event.detail.value;
        // Clear error when document type is selected
        if (this.documentType && this.documentType !== '') {
            this.fileError = '';
        }
    }

    handleFileNotesChange(event) {
        this.fileNotes = event.detail.value;
    }

    handleDocumentSharingChange(event) {
        this.shareDocumentWithAgent = event.target.checked;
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
            this.fileNotes = ''; // Clear the file notes field
            this.shareDocumentWithAgent = false; // Reset the Share with Agent toggle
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
                        documentId: result[0].docId,
                        documentName: this.documentName,
                        documentType: this.documentType,
                        fileName: result[0].fileName,
                        notes: this.fileNotes,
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
            // Check if document type is selected when showDocumentType is true
            if (this.showDocumentType && (!this.documentType || this.documentType === '')) {
                this.fileError = 'Please select a document type before adding files';
                event.target.value = '';
                return;
            }

            // Validate file sizes (50 MB limit)
            const MAX_FILE_SIZE = 50 * 1024 * 1024;
            const oversizedFiles = Array.from(files).filter(file => file.size > MAX_FILE_SIZE);
            if (oversizedFiles.length > 0) {
                const names = oversizedFiles.map(f => f.name).join(', ');
                this.fileError = `File size exceeds the 50 MB limit: ${names}`;
                event.target.value = '';
                return;
            }

            // Convert FileList to Array and add to selectedFiles
            const newFiles = Array.from(files).map(file => ({
                name: file.name,
                file: file,
                extension: file.name.split('.').pop(),
                documentType: this.documentType, // Store document type with each file
                documentTypeLabel: this.getDocumentTypeLabel(this.documentType), // Store document type label
                notes: this.fileNotes // Store notes with each file
            }));
            this.selectedFiles = [...this.selectedFiles, ...newFiles];

            // Clear the file input and notes for next file
            event.target.value = '';
            this.fileNotes = '';

            // Clear any previous errors
            this.fileError = '';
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
        let successCount = 0;
        let failureCount = 0;
        const failedFiles = [];

        for (const file of files) {
            try {
                await this.uploadSingleFile(file);
                successCount++;
            } catch (error) {
                failureCount++;
                failedFiles.push(file.name);
                console.error(`Failed to upload ${file.name}:`, error.message);
            }
        }

        // Show appropriate toast based on results
        if (failureCount === 0) {
            // All files uploaded successfully
            this.showToast('Success', `All ${successCount} document(s) uploaded successfully`, 'success');
        } else if (successCount === 0) {
            // All files failed
            this.showToast('Error', `Failed to upload all ${failureCount} document(s)`, 'error');
        } else {
            // Mixed results
            const errorMessage = `Upload completed with errors. ${successCount} document(s) uploaded successfully, ${failureCount} failed. Failed files: ${failedFiles.join(', ')}`;
            this.showToast('Warning', errorMessage, 'warning');
        }

        return { successCount, failureCount, failedFiles };
    }

    async uploadSingleFile(fileData) {
        try {
            const fileNote = fileData.notes || this.fileNotes || '';
            let resolvedNotes;
            if (this.notePrefix) {
                resolvedNotes = fileNote ? `${this.notePrefix} - ${fileNote}` : this.notePrefix;
            } else {
                resolvedNotes = fileNote || this.comments || '';
            }

            const documentUploadRequest = {
                fileName: fileData.name,
                fileExtension: fileData.extension,
                recordId: this.recordId,
                documentType: fileData.documentType,
                notes: resolvedNotes,
                customDocumentTypeName: this.customDocumentTypeName,
                shareWithAgent: this.shareDocumentWithAgent,
                noteId: this.noteId
            };

            const uploadFileRequestMeta = await prepareUploadRequest({documentUploadRequest});
            console.log('uploadFileRequestMeta: ', uploadFileRequestMeta);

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
                this.handleCreateEvent(fileData.name, result.docId, resolvedNotes);
            }

            // Remove individual success toast - will be shown after all uploads complete

            // Dispatch event for successful upload
            this.dispatchEvent(new CustomEvent('uploadsuccess', {
                detail: {
                    documentId: result.docId,
                    documentName: this.documentName,
                    documentType: fileData.documentType, // Use the documentType from the fileData
                    fileName: fileData.name,
                    notes: fileData.notes, // Use file-specific notes that were captured when file was added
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

    handleShareWithAgentToggle(event) {
        this.shareDocumentWithAgent = event.target.checked;

        // Automatically check E&O when sharing with agent
        if (this.shareDocumentWithAgent) {
            this.isErrorAndOmissionChecked = true;
        }
    }

    handleCreateEvent(fileName, documentId, notes) {
		const eventData = {
			whatId: this.recordId,
            subject: 'Document Uploaded - ' + fileName,
			description: notes || this.comments || '',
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
        if (this.suppressToasts) {
            return;
        }
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }

    get isDocumentTypeRequired() {
        return this.showDocumentType && this.selectedFiles.length > 0;
    }

    get isTypeNotSelected() {
        // Check if any files don't have document types when files are selected
        if (this.selectedFiles.length > 0) {
            return this.selectedFiles.some(file => !file.documentType);
        }
        // If no files selected, check the main document type
        return this.documentType === null || this.documentType === '' || this.documentType === undefined;
    }

    // Add a new getter to check if file input should be disabled
    get isFileInputDisabled() {
        // Disable file input if document type is required but not selected
        return this.showDocumentType && (!this.documentType || this.documentType === '');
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

    @api
    checkIfHasFiles() {
        return this.selectedFiles && this.selectedFiles.length > 0;
    }
}