/**
 * @description       : Simplified document uploader for Document Manager - upload ad-hoc documents with type and notes
 * @author            : Arijeet
 * @group             : Document Management
 * @last modified on  : 11-12-2025
 * @last modified by  : Arijeet
**/
import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

// Apex imports
import getSynergyToken from '@salesforce/apex/RI_DocumentUploadController.getSynergyToken';
import getUploadUrl from '@salesforce/apex/RI_DocumentUploadController.getUploadUrl';
import prepareUploadRequest from '@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest';
import getDocumentTypeOptions from "@salesforce/apex/RI_VDocAPIService.getGenCode";
import createEvent from '@salesforce/apex/RI_DocumentUploadController.createEvent';

export default class RiDocumentManagerUploader extends LightningElement {
    @api recordId;
    @api objectApiName;
    @api fileAccept = '.pdf,.doc,.docx,.xls,.xlsx,.csv,.png,.jpg,.jpeg';
    @api title;
    @api
    get preselectedGenCode() {
        return this._preselectedGenCode;
    }
    set preselectedGenCode(value) {
        this._preselectedGenCode = value;
        // Apply preselection after document types are loaded
        if (value && this.documentTypeOptions.length > 0) {
            this.applyPreselection();
        }
    }

    @track selectedFiles = []; // Array of {type, files: []}
    @track isUploading = false;
    @track fileError = '';
    @track currentDocumentType = '';
    @track currentFileNotes = '';
    @track documentTypeOptions = [];
    @track groupedFilesByType = []; // Grouped files by document type
    @track isDragOver = false;
    @track eAndO = true; // E&O Note checkbox - checked by default

    _preselectedGenCode = null;

    connectedCallback() {
        this.loadDocumentTypes();
    }

    loadDocumentTypes() {
        getDocumentTypeOptions()
            .then(result => {
                if (result && result.codes) {
                    const codes = result.codes;
                    this.documentTypeOptions = Object.keys(codes).map((key) => ({
                        label: codes[key],
                        value: key
                    })).sort((a, b) => a.label.localeCompare(b.label));
                    // Apply preselection after options are loaded
                    if (this._preselectedGenCode) {
                        this.applyPreselection();
                    }
                }
            })
            .catch(error => {
                this.showToast("Error", "File types not available for upload", "error");
                console.error('@@Error loading document types:', error);
            });
    }

    applyPreselection() {
        if (!this._preselectedGenCode || !this.documentTypeOptions || this.documentTypeOptions.length === 0) {
            return;
        }
        // Check if the preselected GenCode exists in the options
        const option = this.documentTypeOptions.find(opt => opt.value === this._preselectedGenCode);
        if (option) {
            this.currentDocumentType = this._preselectedGenCode;
        }
    }

    get uploadButtonLabel() {
        return this.isUploading ? 'Uploading...' : 'Save';
    }

    get documentName() {
        return this.documentTypeOptions.find(option => option.value === this.currentDocumentType)?.label;
    }

    get hasPreselectedGenCode() {
        return !!this._preselectedGenCode;
    }

    get isFileInputDisabled() {
        // If GenCode is preselected, file input should be enabled once currentDocumentType is set
        // Otherwise, require document type to be selected manually
        return !this.currentDocumentType || this.currentDocumentType === '';
    }

    get canUpload() {
        return this.groupedFilesByType.length > 0 && !this.isUploading;
    }

    // Get total file count across all groups
    get totalFileCount() {
        return this.groupedFilesByType.reduce((total, group) => total + group.files.length, 0);
    }

    handleDocumentTypeChange(event) {
        this.currentDocumentType = event.detail.value;
        if (this.currentDocumentType && this.currentDocumentType !== '') {
            this.fileError = '';
        }
    }

    handleFileNotesChange(event) {
        this.currentFileNotes = event.detail.value;
    }

    handleEAndOChange(event) {
        this.eAndO = event.target.checked;
    }

    getDocumentTypeLabel(value) {
        if (!value || !this.documentTypeOptions) {
            return '';
        }
        const option = this.documentTypeOptions.find(opt => opt.value === value);
        return option ? option.label : value;
    }


    handleDragOver(event) {
        event.preventDefault();
        event.stopPropagation();
        this.isDragOver = true;
    }

    handleDragLeave(event) {
        event.preventDefault();
        event.stopPropagation();
        this.isDragOver = false;
    }

    handleDrop(event) {
        event.preventDefault();
        event.stopPropagation();
        this.isDragOver = false;

        if (!this.currentDocumentType || this.currentDocumentType === '') {
            this.fileError = 'Please select a document type before adding files';
            return;
        }

        const files = event.dataTransfer.files;
        if (files && files.length > 0) {
            this.processFiles(files);
        }
    }

    handleFileChange(event) {
        const files = event.target.files;
        if (files && files.length > 0) {
            this.processFiles(files);
            // Clear the file input
            const fileInput = event.target;
            if (fileInput) {
                fileInput.value = '';
            }
        }
    }

    processFiles(files) {
        if (!this.currentDocumentType || this.currentDocumentType === '') {
            this.fileError = 'Please select a document type before adding files';
            return;
        }

        const noteText = (this.currentFileNotes || '').trim();
        const documentTypeLabel = this.getDocumentTypeLabel(this.currentDocumentType);

        // Convert FileList to Array
        const newFiles = Array.from(files).map(file => ({
            name: file.name,
            file: file,
            extension: file.name.includes('.') ? file.name.split('.').pop() : '',
            documentType: this.currentDocumentType,
            documentTypeLabel: documentTypeLabel,
            notes: noteText,
            id: `${this.currentDocumentType}_${file.name}_${Date.now()}_${Math.random()}`
        }));

        // Find or create group for this document type
        let group = this.groupedFilesByType.find(g => g.documentType === this.currentDocumentType);
        if (!group) {
            group = {
                documentType: this.currentDocumentType,
                documentTypeLabel: documentTypeLabel,
                files: []
            };
            this.groupedFilesByType = [...this.groupedFilesByType, group];
        }

        // Add files to the group
        group.files = [...group.files, ...newFiles];
        this.groupedFilesByType = [...this.groupedFilesByType];

        // Clear notes after adding files
        this.currentFileNotes = '';

        // Clear any previous errors
        this.fileError = '';
    }

    handleRemoveFile(event) {
        const fileId = event.currentTarget.dataset.id;
        const documentType = event.currentTarget.dataset.type;
        
        // Find the group
        const group = this.groupedFilesByType.find(g => g.documentType === documentType);
        if (group) {
            // Remove the file
            group.files = group.files.filter(f => f.id !== fileId);
            
            // If group is empty, remove it
            if (group.files.length === 0) {
                this.groupedFilesByType = this.groupedFilesByType.filter(g => g.documentType !== documentType);
            } else {
                this.groupedFilesByType = [...this.groupedFilesByType];
            }
        }
    }

    async handleUploadAll() {
        if (!this.recordId) {
            this.fileError = 'No record ID provided for document upload';
            return;
        }

        if (this.groupedFilesByType.length === 0) {
            this.fileError = 'Please add at least one file to upload';
            return;
        }

        this.fileError = '';
        this.isUploading = true;

        try {
            // Flatten all files from all groups
            const allFiles = this.groupedFilesByType.flatMap(group => group.files);
            
            // Indicate in logs that a bulk upload is starting
            // Note: uses Logger on the server side via the uploadSingleFile call chain.
            await this.uploadFilesSequentially(allFiles);
            
            // Clear state after successful upload
            this.groupedFilesByType = [];
            this.currentDocumentType = '';
            this.currentFileNotes = '';
            
            // Clear file input safely
            try {
                const fileInput = this.template.querySelector('.upload-file-input');
                if (fileInput) {
                    // Clear the lightning-input value
                    fileInput.value = '';
                }
            } catch (error) {
                console.error('Error clearing file input:', error);
            }
            
            // Success - parent will handle closing modal via uploadsuccess event
        } catch (error) {
            this.showToast('Error', error.message, 'error');
        } finally {
            this.isUploading = false;
        }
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
                console.error(`@@Failed to upload ${file.name}:`, error.message);
            }
        }

        // Show appropriate toast based on results
        if (failureCount === 0) {
            this.showToast('Success', `All ${successCount} document(s) uploaded successfully`, 'success');
        } else if (successCount === 0) {
            this.showToast('Error', `Failed to upload all ${failureCount} document(s)`, 'error');
            throw new Error(`Failed to upload documents`);
        } else {
            const errorMessage = `Upload completed with errors. ${successCount} document(s) uploaded successfully, ${failureCount} failed.`;
            this.showToast('Warning', errorMessage, 'warning');
        }
    }

    async uploadSingleFile(fileData) {
        try {
            const trimmedNotes = (fileData.notes || '').trim();

            const documentUploadRequest = {
                fileName: fileData.name,
                fileExtension: fileData.extension,
                recordId: this.recordId,
                documentType: fileData.documentType,
                notes: trimmedNotes,
                customDocumentTypeName: 'Custom',
                shareWithAgent: false,
                noteId: null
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

            // Create E&O Note event if checkbox is checked
            if (result.docId && this.eAndO) {
                this.handleCreateEvent(result.docId, fileData.name, trimmedNotes);
            }

            // Dispatch event for successful upload with file-specific notes
            this.dispatchEvent(new CustomEvent('uploadsuccess', {
                detail: {
                    documentId: result.docId,
                    documentName: fileData.documentTypeLabel,
                    documentType: fileData.documentType,
                    fileName: fileData.name,
                    notes: trimmedNotes,
                    complianceData: {
                        documentsRelatedRisk: fileData.documentType,
                        policyDocumentsUploaded: true,
                        uploadDate: new Date().toISOString(),
                        documentStatus: 'Uploaded'
                    }
                }
            }));
        } catch (error) {
            console.error('@@Error uploading file:', JSON.stringify(error));
            throw new Error(`Failed to upload ${fileData.name}: ${error.message}`);
        }
    }

    handleCreateEvent(documentId, fileName, notes) {
        const eventData = {
            whatId: this.recordId,
            subject: 'Document Uploaded - ' + fileName,
            description: notes ? notes : 'Document Name: ' + fileName,
            documentId: documentId
        };

        createEvent({ eventData })
            .then(event => {
                console.log('E&O Event Created, Event Subject: ' + event.Subject);
            })
            .catch((error) => {
                console.error('Error creating E&O event:', error);
                // Don't show error toast as upload was successful, just log it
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
}

