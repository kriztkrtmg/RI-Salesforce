import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getBearerToken from '@salesforce/apex/RI_SmartProposalTokenService.getBearerToken';
import getBaseUrl from '@salesforce/apex/RI_SmartProposalTokenService.getBaseUrl';
import getFileContentFromContentVersion from '@salesforce/apex/RI_DocumentPreviewController.getFileContentFromContentVersion';
import getSynergyToken from '@salesforce/apex/RI_DocumentUploadController.getSynergyToken';
import getUploadUrl from '@salesforce/apex/RI_DocumentUploadController.getUploadUrl';
import prepareUploadRequest from '@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest';
export default class RiPolicyUploadAndPreview extends LightningElement {
    @api maxFileSize = 15 * 1024 * 1024; // 15MB default
    @api selectedLob = 'Personal'; // Default to Personal, can be 'Personal' or 'Commercial'
    @api recordId; // Record ID for file association
    
    @track hasFile = false;
    @track isProcessing = false;
    @track isProcessed = false;
    @track isParsing = false;
    @track selectedFile = null;
    @track fileBlobUrl = null;
    @track fileMeta = null;
    @track jsonPayload = null;
    @track base64Data = null;
    @track baseUrl = null;
    @track _previewInitialized = false; // Flag to track if preview has been initialized
    @track analysisCountdown = 0; // Countdown timer for analysis
    @track parsingError = null; // Track parsing errors
    
    /**
     * Initialize component when connected to DOM
     */
    async connectedCallback() {
        try {
            this.baseUrl = await getBaseUrl();
        } catch (error) {
            console.error('Failed to get base URL:', error);
            this.showToast('Error', 'Failed to initialize API configuration.', 'error');
        }
    }
    
    /**
     * Lifecycle hook to initialize preview when file is uploaded
     */
    renderedCallback() {
        if (this.isProcessed && this.fileMeta && this.fileMeta.documentId && !this._previewInitialized) {
            const childComponent = this.template.querySelector('c-ri-_-document-preview');
            if (childComponent && typeof childComponent.initializePreview === 'function') {
                this._previewInitialized = true; // Prevent multiple calls
                childComponent.initializePreview();
            }
        }
    }
    
    
    /**
     * Helper method to construct API URLs properly
     * Ensures no double slashes in the URL
     */
    constructApiUrl(endpoint) {
        if (!this.baseUrl) {
            throw new Error('Base URL not available');
        }
        
        // Remove trailing slash from base URL if it exists
        const cleanBaseUrl = this.baseUrl.endsWith('/') ? this.baseUrl.slice(0, -1) : this.baseUrl;
        
        // Remove leading slash from endpoint if it exists
        const cleanEndpoint = endpoint.startsWith('/') ? endpoint.slice(1) : endpoint;
        
        return `${cleanBaseUrl}/${cleanEndpoint}`;
    }
    
    
    // Get accepted formats for lightning-file-upload
    get acceptedFormats() {
        return ['.pdf', '.docx'];
    }
    
    // Get file icon based on file type
    get fileIcon() {
        if (!this.selectedFile) return 'doctype:unknown';
        
        const fileType = this.selectedFile.type.toLowerCase();
        if (fileType === 'application/pdf') {
            return 'doctype:pdf';
        } else if (fileType === 'application/vnd.openxmlformats-officedocument.wordprocessingml.document') {
            return 'doctype:word';
        }
        return 'doctype:unknown';
    }
    
    get acceptedExtensions() {
        return ['.pdf', '.docx'];
    }
    
    /**
     * Handle upload finished event from lightning-file-upload
     */
    handleUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        
        if (uploadedFiles && uploadedFiles.length > 0) {
            const uploadedFile = uploadedFiles[0];
            
            // Create file metadata from uploaded file
            this.fileMeta = {
                name: uploadedFile.name,
                type: this.getMimeTypeFromFileName(uploadedFile.name),
                size: 0, // Size not available from lightning-file-upload
                documentId: uploadedFile.documentId
            };
            
            // Set file source to indicate file is ready for preview
            this.fileBlobUrl = 'uploaded';
            this.hasFile = true;
            this.isProcessed = true;
            this._previewInitialized = false; // Reset flag for new upload
            this.parsingError = null; // Clear any previous parsing errors
            
            // Try to initialize preview immediately
            this.initializeChildPreview();
            
            // Don't start processing yet - wait for preview to be ready
            // The processFile() will be called from handlePreviewReady()
        }
    }
    
    /**
     * Initialize child preview component
     */
    initializeChildPreview() {
        // Use requestAnimationFrame to ensure DOM is updated
        requestAnimationFrame(() => {
            const childComponent = this.template.querySelector('c-ri-_-document-preview');
            if (childComponent && typeof childComponent.initializePreview === 'function') {
                childComponent.initializePreview();
            } else {
                // Try again after a short delay
                setTimeout(() => {
                    const retryChildComponent = this.template.querySelector('c-ri-_-document-preview');
                    if (retryChildComponent && typeof retryChildComponent.initializePreview === 'function') {
                        retryChildComponent.initializePreview();
                    }
                }, 500);
            }
        });
    }
    
    /**
     * Get MIME type from file name
     */
    getMimeTypeFromFileName(fileName) {
        const extension = fileName.split('.').pop()?.toLowerCase();
        
        switch (extension) {
            case 'pdf': return 'application/pdf';
            case 'docx': return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
            case 'doc': return 'application/msword';
            default: return 'application/octet-stream';
        }
    }
    
    
    /**
     * Process the file (extracted from handleSubmit)
     */
    async processFile() {
        if (!this.fileMeta || !this.fileMeta.documentId) {
            this.showToast('Error', 'No file uploaded.', 'error');
            return;
        }
        
        if (!this.baseUrl) {
            this.showToast('Error', 'API configuration not available. Please refresh the page.', 'error');
            return;
        }
        
        this.isProcessing = true;
        
        // Make the API calls non-blocking by deferring execution
        setTimeout(() => {
            this.processFileAsync();
        }, 0);
    }

    /**
     * Process file asynchronously to avoid blocking UI
     */
    async processFileAsync() {
        try {
            // Set parsing state and wait 10 seconds before calling the result endpoint
            this.isParsing = true;
            this.isProcessing = true;
            const token = await getBearerToken();
            
            // Yield control to browser
            await new Promise(resolve => setTimeout(resolve, 0));

            // Get the file content from ContentVersion
            const fileContent = await getFileContentFromContentVersion({ contentDocumentId: this.fileMeta.documentId });
            this.base64Data = fileContent; // Store base64 data for preview component
            
            // Yield control to browser again
            await new Promise(resolve => setTimeout(resolve, 0));
            
            const formData = new FormData();

            // More efficient base64 to blob conversion
            const binaryString = atob(fileContent);
            const bytes = new Uint8Array(binaryString.length);
            for (let i = 0; i < binaryString.length; i++) {
                bytes[i] = binaryString.charCodeAt(i);
            }

            const blob = new Blob([bytes], { type: this.fileMeta.type });
            const nativeFile = new File([blob], this.fileMeta.name, { type: this.fileMeta.type });

            formData.append('files', nativeFile);
            formData.append('doc_type', 'POLICY_DOC');
            formData.append('user', token);

            // Make the API call
            const response = await fetch(this.constructApiUrl('api/v1/docuparser/analyze'), {
                method: 'POST',
                headers: {
                    'Authorization': `Bearer ${token}`
                },
                body: formData
            });

            if (!response.ok) {
                // Don't show technical error details to users
                // Log the error for debugging but throw a user-friendly message
                const errorText = await response.text();
                console.error('Upload failed:', response.statusText, errorText);
                throw new Error('Unable to upload the document. Please ensure you have uploaded a valid Policy document and try again.');
            }

            const result = await response.json();
            
            // Check if result has the expected structure
            if (!result || !result.data || !result.data[0] || !result.data[0].result_id) {
                console.error('Invalid response structure from analyze API:', result);
                throw new Error('Unable to parse the document. Please ensure you have uploaded a valid Policy document and try again.');
            }
            
            const resultPayload = result.data[0].result_id;
            
            // Get file size from base64 data to calculate appropriate timeout
            let timeoutMs = 45000; // Default 45 seconds
            let countdownSeconds = 45;
            
            try {
                // Calculate file size from base64 data (base64 is ~33% larger than original)
                const base64Length = this.base64Data ? this.base64Data.length : 0;
                const fileSize = Math.round((base64Length * 3) / 4); // Convert base64 to original file size
                timeoutMs = this.calculateTimeoutByFileSize(fileSize);
                countdownSeconds = Math.round(timeoutMs / 1000);
            } catch (error) {
                console.warn('Could not calculate file size from base64, using default timeout:', error);
            }
            
            // Start countdown to show progress
            this.startAnalysisCountdown(countdownSeconds);
            
            // Use setTimeout instead of await to avoid blocking the UI
            setTimeout(async () => {
                try {
                    await this.callResultEndpoint(resultPayload, token);
                } catch (error) {
                    // This catch is a backup - callResultEndpoint should handle its own errors
                    // But if an unexpected error occurs, ensure parsing stops
                    console.error('Unexpected error in result endpoint call:', error);
                    
                    // User-friendly error message
                    const userFriendlyMessage = 'Unable to parse the document. Please ensure you have uploaded a valid Policy document and try again. If the issue persists, you can enter the information manually.';
                    
                    // Update state immediately to stop parsing indicator
                    // Set parsingError first, then isParsing to false to ensure button text updates
                    this.parsingError = userFriendlyMessage;
                    this.isProcessing = false;
                    this.isParsing = false;
                    
                    // Dispatch error event to parent component
                    this.dispatchEvent(new CustomEvent('prefill', {
                        detail: {
                            error: this.parsingError,
                            prefillData: null,
                            documentData: null
                        }
                    }));
                } finally {
                    // Ensure parsing is always stopped, even if there's an unexpected error
                    this.isParsing = false;
                    this.isProcessing = false;
                }
            }, timeoutMs);
            
            // Return early to avoid blocking the UI
            return;

        } catch (error) {
            console.error('Document processing error:', JSON.stringify(error));
            
            // User-friendly error message
            const userFriendlyMessage = 'Unable to parse the document. Please ensure you have uploaded a valid Policy document and try again. If the issue persists, you can enter the information manually.';
            
            this.isProcessing = false;
            this.isParsing = false;
            this.parsingError = userFriendlyMessage;
            
            // Dispatch error event to parent component
            this.dispatchEvent(new CustomEvent('prefill', {
                detail: {
                    error: this.parsingError,
                    prefillData: null,
                    documentData: null
                }
            }));
        } finally {
            // Ensure parsing is always stopped, even if there's an unexpected error
            this.isParsing = false;
            this.isProcessing = false;
        }
    }

    /**
     * Call the result endpoint to get analysis results
     */
    async callResultEndpoint(resultPayload, token) {
        try {
            const resultRequestBody = { result_ids: [resultPayload] };
            
            const response2 = await fetch(this.constructApiUrl('api/v1/docuparser/result'), {
                method: 'POST',
                headers: {
                    'Authorization': `Bearer ${token}`,
                    'Content-Type': 'application/json'
                },
                body: JSON.stringify(resultRequestBody)
            });
            
            if (!response2.ok) {
                // Don't show technical error details to users
                // Log the error for debugging but throw a user-friendly message
                const errorText2 = await response2.text();
                console.error('Result fetch failed:', response2.status, errorText2);
                throw new Error('Unable to parse the document. Please ensure you have uploaded a valid Policy document and try again.');
            }

            const resultResponse = await response2.json();          

            // Store the full result object (contains both gpt_response and normalized_json)
            this.jsonPayload = resultResponse?.data?.results?.[0];
            
            // Stop parsing indicator on success
            this.isParsing = false;
            this.isProcessing = false;
            
            // Show success toast when parsing completes and button changes to "Prefill"
            this.showToast('Success', 'Document parsing completed successfully! You can now prefill the form.', 'success');
            
            // Dispatch event with the parsed data and document metadata
            this.dispatchEvent(new CustomEvent('prefilldata', {
                detail: { 
                    data: this.jsonPayload,
                    documentData: {
                        fileMeta: this.fileMeta,
                        base64Data: this.base64Data,
                        fileName: this.fileMeta.name,
                        fileType: this.fileMeta.type,
                        documentId: this.fileMeta.documentId
                    }
                }
            }));

        } catch (error) {
            console.error('Error in result endpoint call:', error);
            
            // User-friendly error message
            const userFriendlyMessage = 'Unable to parse the document. Please ensure you have uploaded a valid Policy document and try again. If the issue persists, you can enter the information manually.';
            
            // Update state immediately to stop parsing indicator
            // Set parsingError first, then isParsing to false to ensure button text updates
            this.parsingError = userFriendlyMessage;
            this.isProcessing = false;
            this.isParsing = false;
            
            // Dispatch error event to parent component
            this.dispatchEvent(new CustomEvent('prefill', {
                detail: {
                    error: this.parsingError,
                    prefillData: null,
                    documentData: null
                }
            }));
        } finally {
            // Ensure parsing is always stopped, even if there's an unexpected error
            this.isParsing = false;
            this.isProcessing = false;
        }
    }

    /**
     * Calculate timeout based on file size
     * @param {number} fileSizeBytes - File size in bytes
     * @return {number} Timeout in milliseconds
     */
    calculateTimeoutByFileSize(fileSizeBytes) {
        const fileSizeMB = fileSizeBytes / (1024 * 1024);
        
        if (fileSizeMB < 4) {
            return 15 * 1000; // 25 seconds
        } else if (fileSizeMB >= 4 && fileSizeMB < 10) {
            return 35 * 1000; // 45 seconds
        } else if (fileSizeMB >= 10 && fileSizeMB <= 15) {
            return 60 * 1000; // 60 seconds
        } else {
            return 90 * 1000; // 90 seconds
        }
    }

    /**
     * Start countdown timer for analysis progress
     * @param {number} timeoutSeconds - Timeout duration in seconds
     */
    startAnalysisCountdown(timeoutSeconds = 45) {
        this.analysisCountdown = timeoutSeconds;
        
        const countdownInterval = setInterval(() => {
            this.analysisCountdown--;
            
            if (this.analysisCountdown <= 0) {
                clearInterval(countdownInterval);
                this.analysisCountdown = 0;
            }
        }, 1000);
    }
    
    
    
    
    /**
     * Handle preview ready event from child component
     */
    handlePreviewReady() {
        // Show success toast when preview is ready
        this.showToast('Success', 'Document uploaded and preview ready!', 'success');
        
        // Now start the API processing flow
        this.processFile();
    }
    
    /**
     * Handle prefill event from child component
     */
    handlePrefilldata(event) {
        try {
    
            if (!event || !event.detail) {
                this.showToast('Error', 'No event data received.', 'error');
                return;
            }
    
            const { payload, prefillData, error } = event.detail;
    
            if (error) {
                console.error('Prefill error from child component:', error);
                this.showToast('Error', 'Failed to extract prefill data: ' + error, 'error');
                return;
            }
    
            if (!prefillData || typeof prefillData !== 'object' || Array.isArray(prefillData)) {
                console.error('Invalid prefill data structure:', prefillData);
                this.showToast('Error', 'Invalid prefill data structure.', 'error');
                return;
            }
    
            const safeEventDetail = {
                payload: payload || {},
                prefillData: {
                    account: prefillData.account || {},
                    policy: prefillData.policy || {}
                },
                documentData: {
                    fileMeta: this.fileMeta,
                    base64Data: this.base64Data,
                    fileName: this.fileMeta?.name,
                    fileType: this.fileMeta?.type,
                    documentId: this.fileMeta?.documentId
                }
            };
    
            this.dispatchEvent(new CustomEvent('prefill', { detail: safeEventDetail }));
    
        } catch (err) {
            console.error('Error in handlePrefilldata:', err);
            this.showToast('Error', 'An error occurred while processing prefill data.', 'error');
        }
    }
    
    
    /**
     * Handle back to upload from child component
     */
    handleBackToUpload() {
        // Reset to upload state
        this.isProcessed = false;
        this.hasFile = false;
        this.selectedFile = null;
        this.jsonPayload = null;
        this._previewInitialized = false; // Reset preview initialization flag
        this.analysisCountdown = 0; // Reset countdown
        
        // Clean up blob URL
        if (this.fileBlobUrl) {
            URL.revokeObjectURL(this.fileBlobUrl);
            this.fileBlobUrl = null;
        }
        
        // Reset file metadata
        this.fileMeta = null;
        
        // Clear any prefilled form data by dispatching a clear event
        this.dispatchEvent(new CustomEvent('clearformdata'));
    }
    
    /**
     * Handle file removal
     */
    handleRemoveFile() {
        // Reset file state
        this.selectedFile = null;
        this.hasFile = false;
        this.isProcessed = false;
        this._previewInitialized = false; // Reset preview initialization flag
        this.analysisCountdown = 0; // Reset countdown
        
        // Clean up blob URL
        if (this.fileBlobUrl) {
            URL.revokeObjectURL(this.fileBlobUrl);
            this.fileBlobUrl = null;
        }
        
        // Reset file metadata
        this.fileMeta = null;
        
        // Reset processing results
        this.jsonPayload = null;
    }

    /**
     * Handle cancel processing button click
     */
    handleCancelProcessing() {
        this.isProcessing = false;
        this.isParsing = false;
        this.analysisCountdown = 0;
        this.showToast('Info', 'Document processing cancelled.', 'info');
    }
    
    
    
    /**
     * Show toast notification
     */
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }
    
    /**
     * Public method to upload document to VDoc after policy creation
     * This should be called by the parent component after account and policy are created
     * @param {string} policyId - The created policy ID
     * @param {Object} documentData - Document data from the prefill event
     */
    @api
    async uploadDocumentToVDocAfterPolicyCreation(policyId, documentData) {
        if (!policyId) {
            console.warn('Policy ID is required for VDoc upload');
            return { success: false, error: 'Policy ID is required' };
        }

        if (!documentData) {
            console.warn('Document data is required for VDoc upload');
            return { success: false, error: 'Document data is required' };
        }

        try {
            // Get the file content from the document data
            const fileContent = await getFileContentFromContentVersion({ 
                contentDocumentId: documentData.documentId 
            });

            // Convert base64 to blob (same as ri_documentUploader)
            const byteCharacters = atob(fileContent);
            const byteArrays = [];
            for (let i = 0; i < byteCharacters.length; i++) {
                byteArrays.push(byteCharacters.charCodeAt(i));
            }
            const blob = new Blob([new Uint8Array(byteArrays)], { type: documentData.fileType });
            const file = new File([blob], documentData.fileName, { type: documentData.fileType });

            // Prepare the upload request (same structure as ri_documentUploader)
            const documentUploadRequest = {
                fileName: documentData.fileName,
                fileExtension: documentData.fileName.split('.').pop(),
                recordId: policyId,
                documentType: 'OTH', // Default document type for policy documents
                notes: 'Uploaded from Smart Submission document parser',
                customDocumentTypeName: 'Custom'
            };

            const uploadFileRequestMeta = await prepareUploadRequest({ documentUploadRequest });

            // Get upload URL and token (same as ri_documentUploader)
            const [token, url] = await Promise.all([
                getSynergyToken(),
                getUploadUrl()
            ]);

            // Create headers and FormData (same as ri_documentUploader)
            const headers = new Headers();
            headers.append('Authorization', `Bearer ${token}`);

            const formData = new FormData();
            formData.append('file', file);
            formData.append('uploadFileRequestMeta', uploadFileRequestMeta);

            // Upload the file to VDoc (same as ri_documentUploader)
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
            
            return {
                success: true,
                docId: result.docId,
                fileName: documentData.fileName,
                documentType: 'POLICY_DOC'
            };

        } catch (error) {
            console.error('Error uploading document to VDoc:', error);
            return {
                success: false,
                error: error.message,
                fileName: documentData.fileName
            };
        }
    }

    /**
     * Cleanup blob URL when component is destroyed
     */
    disconnectedCallback() {
        if (this.fileBlobUrl) {
            URL.revokeObjectURL(this.fileBlobUrl);
        }
    }
} 