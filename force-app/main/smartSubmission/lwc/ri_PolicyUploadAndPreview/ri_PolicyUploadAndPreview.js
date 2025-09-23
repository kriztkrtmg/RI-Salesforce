import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getBearerToken from '@salesforce/apex/RI_SmartProposalTokenService.getBearerToken';
import getBaseUrl from '@salesforce/apex/RI_SmartProposalTokenService.getBaseUrl';
import getFileContentFromContentVersion from '@salesforce/apex/RI_DocumentPreviewController.getFileContentFromContentVersion';
import { mapJsonToData } from './policyDataMapper';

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
            const token = await getBearerToken();
            console.log('Token:', token);
            
            // Yield control to browser
            await new Promise(resolve => setTimeout(resolve, 0));

            // Get the file content from ContentVersion
            const fileContent = await getFileContentFromContentVersion({ contentDocumentId: this.fileMeta.documentId });
            this.base64Data = fileContent; // Store base64 data for preview component
            
            // Yield control to browser again
            await new Promise(resolve => setTimeout(resolve, 0));
            
            const formData = new FormData();

            const byteCharacters = atob(fileContent);
            const byteArrays = [];
            for (let i = 0; i < byteCharacters.length; i++) {
                byteArrays.push(byteCharacters.charCodeAt(i));
            }

            const blob = new Blob([new Uint8Array(byteArrays)], { type: this.fileMeta.type });
            const nativeFile = new File([blob], this.fileMeta.name, { type: this.fileMeta.type });

            formData.append('files', nativeFile);
            formData.append('doc_type', 'POLICY_DOC');
            formData.append('user', token);

            // Yield control to browser before making the API call
            await new Promise(resolve => setTimeout(resolve, 0));

            // Call analyze endpoint using Promise to avoid blocking
            const analyzePromise = fetch(this.constructApiUrl('api/v1/docuparser/analyze'), {
                method: 'POST',
                headers: {
                    'Authorization': `Bearer ${token}`
                },
                body: formData
            });

            // Use setTimeout to yield control back to the browser
            await new Promise(resolve => setTimeout(resolve, 0));
            
            const response = await analyzePromise;
            console.log('analyze api response:', JSON.stringify(response));

            if (!response.ok) {
                const errorText = await response.text();
                throw new Error(`Upload failed: ${response.statusText} - ${errorText}`);
            }

            const result = await response.json();
            
            // Check if result has the expected structure
            if (!result || !result.data || !result.data[0] || !result.data[0].result_id) {
                console.error('Invalid response structure from analyze API:', result);
                throw new Error('Invalid response from analyze API - missing result_id');
            }
            
            const resultPayload = result.data[0].result_id;

            // Set parsing state and wait 10 seconds before calling the result endpoint
            this.isParsing = true;
            this.isProcessing = true;
            
            // Start countdown to show progress
            this.startAnalysisCountdown();
            
            // Use setTimeout instead of await to avoid blocking the UI
            setTimeout(async () => {
                try {
                    await this.callResultEndpoint(resultPayload, token);
                } catch (error) {
                    console.error('Error in result endpoint call:', error);
                    this.showToast('Error', 'Failed to get analysis results: ' + error.message, 'error');
                    this.isProcessing = false;
                    this.isParsing = false;
                }
            }, 10000);
            
            // Return early to avoid blocking the UI
            return;

        } catch (error) {
            console.error('Document processing error:', JSON.stringify(error));
            this.showToast('Error', 'An error occurred while processing the document. Please try again.', 'error');
            this.isProcessing = false;
            this.isParsing = false;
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
                const errorText2 = await response2.text();
                throw new Error(`Result fetch failed: ${response2.status} - ${errorText2}`);
            }

            const resultResponse = await response2.json();

            // Map the JSON response to form fields using selected LOB
            let gptResponse = resultResponse?.data?.results?.[0]?.gpt_response;
            let mappedData = {};
            if (gptResponse) {
                mappedData = mapJsonToData(gptResponse, this.selectedLob);
            }
            
            // Store the full result object (contains both gpt_response and normalized_json)
            this.jsonPayload = resultResponse?.data?.results?.[0];
            
            // Dispatch event with the parsed data
            this.dispatchEvent(new CustomEvent('prefilldata', {
                detail: { data: this.jsonPayload }
            }));

        } catch (error) {
            console.error('Error in result endpoint call:', error);
            this.showToast('Error', 'Failed to get analysis results: ' + error.message, 'error');
        } finally {
            this.isProcessing = false;
            this.isParsing = false;
        }
    }

    /**
     * Start countdown timer for analysis progress
     */
    startAnalysisCountdown() {
        this.analysisCountdown = 10; // Start with 10 seconds
        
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
    handlePreviewReady(event) {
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
     * Cleanup blob URL when component is destroyed
     */
    disconnectedCallback() {
        if (this.fileBlobUrl) {
            URL.revokeObjectURL(this.fileBlobUrl);
        }
    }
} 