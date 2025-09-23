import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import uploadFileToContentVersion from '@salesforce/apex/RI_DocumentPreviewController.uploadFileToContentVersion';
import getPreviewUrl from '@salesforce/apex/RI_DocumentPreviewController.getPreviewUrl';

export default class Ri_DocumentPreview extends NavigationMixin(LightningElement) {
    // Private backing fields for @api properties
    _fileSrc;
    _fileMeta;
    
    // Public API properties
    @api 
    get fileSrc() {
        return this._fileSrc;
    }
    set fileSrc(value) {
        this._fileSrc = value;
    }
    
    @api 
    get fileMeta() {
        return this._fileMeta;
    }
    set fileMeta(value) {
        this._fileMeta = value;
    }

    
    @api jsonPayload;
    @api base64Data; // Add base64 data property
    @api isParsing = false; // Add parsing state property
    @track contentVersionUrl = null;
    @track isUploading = false;
    @track uploadError = null;
    
    /**
     * Check if the document is a PDF
     */
    get isPdf() {
        return this.fileMeta && this.fileMeta.type === 'application/pdf';
    }
    
    /**
     * Check if the document is an image
     */
    get isImage() {
        return this.fileMeta && this.fileMeta.type.startsWith('image/');
    }
    
    /**
     * Check if the document is a Word document
     */
    get isWord() {
        return this.fileMeta && (
            this.fileMeta.type === 'application/vnd.openxmlformats-officedocument.wordprocessingml.document' ||
            this.fileMeta.type === 'application/msword'
        );
    }
    
    /**
     * Check if the document is an Excel file
     */
    get isExcel() {
        return this.fileMeta && (
            this.fileMeta.type === 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' ||
            this.fileMeta.type === 'application/vnd.ms-excel'
        );
    }
    
    /**
     * Check if the document is a PowerPoint file
     */
    get isPowerPoint() {
        return this.fileMeta && (
            this.fileMeta.type === 'application/vnd.openxmlformats-officedocument.presentationml.presentation' ||
            this.fileMeta.type === 'application/vnd.ms-powerpoint'
        );
    }
    
    /**
     * Check if the document is a text file
     */
    get isText() {
        return this.fileMeta && (
            this.fileMeta.type === 'text/plain' ||
            this.fileMeta.name.toLowerCase().endsWith('.txt')
        );
    }
    
    /**
     * Check if the document can be previewed
     */
    get canPreview() {
        return this.isPdf || this.isImage;
    }
    
    /**
     * Check if the document is supported
     */
    get isSupported() {
        return this.isPdf || this.isImage || this.isWord || this.isExcel || this.isPowerPoint || this.isText;
    }
    
    /**
     * Get the appropriate icon name based on file type
     */
    get fileIconName() {
        if (!this.fileMeta) return 'doctype:unknown';
        
        if (this.isPdf) return 'doctype:pdf';
        if (this.isImage) return 'doctype:image';
        if (this.isWord) return 'doctype:word';
        if (this.isExcel) return 'doctype:excel';
        if (this.isPowerPoint) return 'doctype:ppt';
        if (this.isText) return 'doctype:txt';
        
        // Check file extension for other types
        const fileName = this.fileMeta.name || '';
        const extension = fileName.split('.').pop()?.toLowerCase();
        
        switch (extension) {
            case 'csv': return 'doctype:csv';
            case 'zip':
            case 'rar': return 'doctype:zip';
            case 'mp4':
            case 'avi':
            case 'mov': return 'doctype:video';
            case 'mp3':
            case 'wav': return 'doctype:audio';
            default: return 'doctype:unknown';
        }
    }
    
    
    /**
     * Check if prefill button should be disabled
     */
    get isPrefillDisabled() {
        return !this.jsonPayload || this.isAnalyzing || this.isParsing;
    }
    
    /**
     * Format file size for display
     */
    get formattedFileSize() {
        if (!this.fileMeta || !this.fileMeta.size) {
            return '';
        }
        
        const bytes = this.fileMeta.size;
        const sizes = ['Bytes', 'KB', 'MB', 'GB'];
        
        if (bytes === 0) return '0 Bytes';
        
        const i = Math.floor(Math.log(bytes) / Math.log(1024));
        return Math.round(bytes / Math.pow(1024, i) * 100) / 100 + ' ' + sizes[i];
    }
    
    
    /**
     * Check if we can show file preview (success state)
     */
    get canShowFilePreview() {
        return this.canPreview && this.contentVersionUrl && !this.uploadError;
    }
    
    /**
     * Check if we should show loading state
     */
    get isLoading() {
        return this.isPdf && this.fileSrc && !this.contentVersionUrl && !this.uploadError;
    }
    
    /**
     * Check if document is being analyzed
     */
    get isAnalyzing() {
        return this.contentVersionUrl && !this.jsonPayload;
    }
    
    /**
     * Get prefill button text
     */
    get prefillButtonText() {
        if (this.isAnalyzing || this.isParsing) {
            return 'Parsing...';
        }
        return 'Prefill';
    }
    
    /**
     * Check if we should show upload state
     */
    get isUploadingState() {
        return false; // Skip the upload screen, go directly to preview with loading
    }
    
    /**
     * Lifecycle hook to process account matches and upload file
     */
    renderedCallback() {
        
        // Upload file if it's supported and we haven't uploaded yet
        if (this.fileSrc && this.isSupported && !this.contentVersionUrl && !this.isUploading && !this.uploadError) {
            this.uploadFileToContentVersion();
        }
        
        // Set up iframe message listener (like Briza)
        this.setupIframeMessageListener();
    }
    
    /**
     * Set up iframe message listener for communication with PDFPreviewPage
     */
    setupIframeMessageListener() {
        if (this._messageListenerSetup) return;
        
        window.addEventListener('message', (event) => {
            // Only accept messages from the same origin (like Briza does)
            if (!event.origin.startsWith('https://renegadeinsurancellc')) {
                return;
            }
            
            if (event.data && event.data.type === 'pdf-preview-ready') {
                // Iframe is ready, send the preview URL
                const iframe = this.template.querySelector('.pdf-iframe');
                if (iframe && this.contentVersionUrl) {
                    iframe.contentWindow.postMessage({
                        type: 'load-document',
                        payload: { previewUrl: this.contentVersionUrl }
                    }, '*');
                }
            }
        });
        
        this._messageListenerSetup = true;
    }
    
    /**
     * Upload file to ContentVersion and get preview URL
     */
    async uploadFileToContentVersion() {
        if (!this.fileSrc || !this.isSupported || this.isUploading) {
            return;
        }
        
        this.isUploading = true;
        this.uploadError = null;
        

        
        try {
            // Check file size before uploading (2GB limit)
            if (this.fileMeta && this.fileMeta.size > 2000000000) {
                throw new Error('File size exceeds the 2GB limit');
            }
            
            let base64Data;
            
            // Use base64 data if provided, otherwise fetch from blob URL
            if (this.base64Data) {
                base64Data = this.base64Data;
            } else {
                // Fetch the file data
                const response = await fetch(this.fileSrc);
                if (!response.ok) {
                    throw new Error(`HTTP error! status: ${response.status}`);
                }
                
                const blob = await response.blob();
                
                // Double-check blob size
                if (blob.size > 2000000000) {
                    throw new Error('File size exceeds the 2GB limit');
                }
                
                // Convert blob to base64
                base64Data = await this.blobToBase64(blob);
            }

            
            // Upload to ContentVersion
            const contentVersionId = await uploadFileToContentVersion({
                fileName: this.fileMeta.name,
                base64Data: base64Data,
                contentType: this.fileMeta.type
            });
            

            
            // Get the preview URL
            const previewUrl = await getPreviewUrl({ contentVersionId: contentVersionId });

            
            // Set the preview URL immediately to show the document
            this.contentVersionUrl = previewUrl;
            
            // Send the URL via event like Briza does
            this.dispatchEvent(new CustomEvent('previewurlready', {
                detail: { previewUrl: previewUrl }
            }));
            
            // Notify parent that preview is ready
            this.dispatchEvent(new CustomEvent('previewready'));
            
            // Parsing is handled by the parent component, no need to duplicate here
            
        } catch (error) {
            
            // Extract more detailed error information
            let errorMessage = 'Failed to upload file';
            if (error.body && error.body.message) {
                errorMessage = error.body.message;
            } else if (error.message) {
                errorMessage = error.message;
            } else if (error.detail && error.detail.body && error.detail.body.message) {
                errorMessage = error.detail.body.message;
            }
            
            this.uploadError = errorMessage;
        } finally {
            this.isUploading = false;
        }
    }
    
    /**
     * Convert blob to base64
     */
    blobToBase64(blob) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => {
                const base64 = reader.result.split(',')[1];
                resolve(base64);
            };
            reader.onerror = reject;
            reader.readAsDataURL(blob);
        });
    }
    
    /**
     * Convert blob to data URL for iframe
     */
    blobToDataUrl(blob) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => {
                resolve(reader.result);
            };
            reader.onerror = reject;
            reader.readAsDataURL(blob);
        });
    }
    
    /**
     * Handle back to upload button click
     */
    handleBackToUpload() {
        this.dispatchEvent(new CustomEvent('backtoupload'));
    }
    
    /**
     * Handle prefill button click
     */
    handlePrefill() {
        try {            
            // Extract prefill data
            const prefillData = this.extractPrefillData();
            
            if (!prefillData) {
                console.error('No prefill data available');
                this.dispatchEvent(new CustomEvent('prefilldata', {
                    detail: { error: 'No prefill data available' }
                }));
                return;
            }
            
            // Create minimal safe payload
            const safePayload = {
                doc_id: this.jsonPayload?.doc_id || null,
                hasData: true
            };
            
            // Create clean data structure
            const cleanData = {
                account: {
                    name: prefillData.account?.name || '',
                    mailingAddress: prefillData.account?.mailingAddress || '',
                    phone: prefillData.account?.phone || '',
                    email: prefillData.account?.email || ''
                },
                policy: {
                    carrierName: prefillData.policy?.carrierName || '',
                    policyNumber: prefillData.policy?.policyNumber || '',
                    policyType: prefillData.policy?.policyType || '',
                    policyStartDate: prefillData.policy?.policyStartDate || '',
                    policyExpirationDate: prefillData.policy?.policyExpirationDate || '',
                    totalPremium: prefillData.policy?.totalPremium || '',
                    drivers: prefillData.policy?.drivers || [],
                    vehicles: prefillData.policy?.vehicles || [],
                    coverages: prefillData.policy?.coverages || {},
                    endorsements: prefillData.policy?.endorsements || []
                }
            };

            this.dispatchEvent(new CustomEvent('prefilldata', {
                detail: {
                    payload: safePayload,
                    prefillData: cleanData
                }
            }));
                        
        } catch (error) {
            console.error('Error in handlePrefill:', error);
            this.dispatchEvent(new CustomEvent('prefilldata', {
                detail: { error: 'Failed to process prefill: ' + (error.message || 'Unknown error') }
            }));
        }
    }
    
    /**
     * Extract account and policy data from parsed response
     */
    extractPrefillData() {
        try {
            if (!this.jsonPayload || !this.jsonPayload.normalized_json) {
                return null;
            }
            
            const normalizedData = this.jsonPayload.normalized_json;
            
            
            // Extract account information with safe fallbacks
            const accountData = {
                name: (normalizedData && normalizedData.namedInsured) ? String(normalizedData.namedInsured) : '',
                mailingAddress: (normalizedData && normalizedData.mailingAddress) ? String(normalizedData.mailingAddress) : '',
                phone: this.normalizePhoneNumber(
                    (normalizedData && normalizedData.phone) ? String(normalizedData.phone) : 
                    (this.jsonPayload.gpt_response && this.jsonPayload.gpt_response.Phone) ? String(this.jsonPayload.gpt_response.Phone) : ''
                ),
                email: (normalizedData && normalizedData.email) ? String(normalizedData.email) : 
                       (this.jsonPayload.gpt_response && this.jsonPayload.gpt_response.Email) ? String(this.jsonPayload.gpt_response.Email) : ''
            };
            
            
            // Extract policy information with safe fallbacks
            const policyData = {
                carrierName: (normalizedData && normalizedData.carrierName) ? String(normalizedData.carrierName) : '',
                policyNumber: (normalizedData && normalizedData.policyNumber) ? String(normalizedData.policyNumber) : '',
                policyType: (normalizedData && normalizedData.policyType) ? String(normalizedData.policyType) : '',
                policyStartDate: (normalizedData && normalizedData.policyStartDate) ? String(normalizedData.policyStartDate) : '',
                policyExpirationDate: (normalizedData && normalizedData.policyExpirationDate) ? String(normalizedData.policyExpirationDate) : '',
                totalPremium: (normalizedData && normalizedData.premiums && (normalizedData.premiums['Total Premium'] || normalizedData.premiums.totalPremium)) ? String(normalizedData.premiums['Total Premium'] || normalizedData.premiums.totalPremium) : '',
                agencyCode: (this.jsonPayload.gpt_response && this.jsonPayload.gpt_response['Agency Code']) ? String(this.jsonPayload.gpt_response['Agency Code']) : '',
                drivers: Array.isArray(normalizedData?.drivers) ? normalizedData.drivers : [],
                vehicles: Array.isArray(normalizedData?.vehicles) ? normalizedData.vehicles : [],
                coverages: (normalizedData && typeof normalizedData.coverages === 'object') ? normalizedData.coverages : {},
                endorsements: Array.isArray(normalizedData?.endorsements) ? normalizedData.endorsements : []
            };
            
            
            const prefillData = {
                account: accountData,
                policy: policyData
            };
            
        return prefillData;
    } catch (error) {
        console.error('Error extracting prefill data:', error);
        return null;
    }
}

    /**
     * Normalize phone number by removing all non-numeric characters
     */
    normalizePhoneNumber(phoneString) {
        if (!phoneString) {
            return '';
        }
        
        // Remove all non-numeric characters
        const normalizedPhone = phoneString.replace(/\D/g, '');
        
        return normalizedPhone;
    }
    
    
    /**
     * Handle preview in new tab
     */
    handlePreviewInNewTab() {
        if (this.contentVersionUrl) {
            // Open the ContentVersion URL in a new tab
            window.open(this.contentVersionUrl, '_blank');
        } else if (this.fileSrc) {
            // Fallback to original file source
            window.open(this.fileSrc, '_blank');
        }
    }
    

    
    
    /**
     * Handle file selection via button click
     */
    handleFileSelect() {
        const fileInput = this.template.querySelector('[data-file-input="true"]');
        if (fileInput) {
            fileInput.click();
        }
    }
    
    /**
     * Handle file change event
     */
    handleFileChange(event) {
        const file = event.target.files[0];
        if (file) {
            this.processFile(file);
        }
    }
    
    /**
     * Handle drag over event
     */
    handleDragOver(event) {
        event.preventDefault();
        event.stopPropagation();
        const uploadArea = this.template.querySelector('[data-upload-area="true"]');
        if (uploadArea) {
            uploadArea.classList.add('drag-over');
        }
    }
    
    /**
     * Handle drag leave event
     */
    handleDragLeave(event) {
        event.preventDefault();
        event.stopPropagation();
        const uploadArea = this.template.querySelector('[data-upload-area="true"]');
        if (uploadArea) {
            uploadArea.classList.remove('drag-over');
        }
    }
    
    /**
     * Handle drop event
     */
    handleDrop(event) {
        event.preventDefault();
        event.stopPropagation();
        
        const uploadArea = this.template.querySelector('[data-upload-area="true"]');
        if (uploadArea) {
            uploadArea.classList.remove('drag-over');
        }
        
        const files = event.dataTransfer.files;
        if (files && files.length > 0) {
            this.processFile(files[0]);
        }
    }
    
    /**
     * Process the selected file
     */
    processFile(file) {
        // Create file metadata
        this.fileMeta = {
            name: file.name,
            type: file.type,
            size: file.size
        };
        
        // Create blob URL for the file
        this.fileSrc = URL.createObjectURL(file);
        

    }
    

    
    /**
     * Map JSON response to form data (simplified version)
     */
    mapJsonToData(gptResponse, selectedLob) {
        try {
            // Parse the GPT response if it's a string
            const parsedData = typeof gptResponse === 'string' ? JSON.parse(gptResponse) : gptResponse;
            
            // Return the parsed data or empty object if parsing fails
            return parsedData || {};
        } catch (error) {
            return {};
        }
    }
    
    /**
     * Extract account matches from mapped data
     */
    extractAccountMatches(mappedData) {
        // This is a placeholder - you can implement your account matching logic here
        return [];
    }
    
    /**
     * Reset component state (called when component is reused)
     */
    resetState() {
        this.selectedAccountId = null;
        this.contentVersionUrl = null;
        this.isUploading = false;
        this.uploadError = null;
        this.fileSrc = null;
        this.fileMeta = null;
        this.jsonPayload = null;
    }
} 

