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

    @track selectedFiles = [];
    @track isUploading = false;
    @track fileError = '';
    @track documentType = '';
    @track fileNotes = '';
    @track documentTypeOptions = [];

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
            this.documentType = this._preselectedGenCode;
        }
    }

    get uploadButtonLabel() {
        return this.isUploading ? 'Uploading...' : 'Save';
    }

    get documentName() {
        return this.documentTypeOptions.find(option => option.value === this.documentType)?.label;
    }

    get hasPreselectedGenCode() {
        return !!this._preselectedGenCode;
    }

    get isFileInputDisabled() {
        // If GenCode is preselected, file input should be enabled once documentType is set
        // Otherwise, require document type to be selected manually
        return !this.documentType || this.documentType === '';
    }

    get canUpload() {
        return this.selectedFiles.length > 0 && !this.isUploading;
    }

    handleDocumentTypeChange(event) {
        this.documentType = event.detail.value;
        if (this.documentType && this.documentType !== '') {
            this.fileError = '';
        }
    }

    handleFileNotesChange(event) {
        this.fileNotes = event.detail.value;
    }

    getDocumentTypeLabel(value) {
        if (!value || !this.documentTypeOptions) {
            return '';
        }
        const option = this.documentTypeOptions.find(opt => opt.value === value);
        return option ? option.label : value;
    }

    handleFileChange(event) {
        const files = event.target.files;
        if (files && files.length > 0) {
            if (!this.documentType || this.documentType === '') {
                this.fileError = 'Please select a document type before adding files';
                event.target.value = '';
                return;
            }

            const noteText = (this.fileNotes || '').trim();

            // Convert FileList to Array and add to selectedFiles
            const newFiles = Array.from(files).map(file => ({
                name: file.name,
                file: file,
                extension: file.name.includes('.') ? file.name.split('.').pop() : '',
                documentType: this.documentType,
                documentTypeLabel: this.getDocumentTypeLabel(this.documentType),
                notes: noteText
            }));
            this.selectedFiles = [...this.selectedFiles, ...newFiles];

            // Clear the file input
            event.target.value = '';

            // Clear any previous errors
            this.fileError = '';
        }
    }

    handleRemoveFile(event) {
        const fileName = event.currentTarget.dataset.name;
        this.selectedFiles = this.selectedFiles.filter(file => file.name !== fileName);
    }

    async handleUploadAll() {
        if (!this.recordId) {
            this.fileError = 'No record ID provided for document upload';
            return;
        }

        if (this.selectedFiles.length === 0) {
            this.fileError = 'Please add at least one file to upload';
            return;
        }

        this.fileError = '';
        this.isUploading = true;

        try {
            // Indicate in logs that a bulk upload is starting
            // Note: uses Logger on the server side via the uploadSingleFile call chain.
            await this.uploadFilesSequentially(this.selectedFiles);
            this.selectedFiles = [];
            this.documentType = '';
            this.fileNotes = '';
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

