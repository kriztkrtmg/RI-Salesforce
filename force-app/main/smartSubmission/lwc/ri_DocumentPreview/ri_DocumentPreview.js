import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import uploadFileToContentVersion from '@salesforce/apex/RI_DocumentPreviewController.uploadFileToContentVersion';
import getPreviewUrl from '@salesforce/apex/RI_DocumentPreviewController.getPreviewUrl';
import getBearerToken from '@salesforce/apex/RI_SmartProposalTokenService.getBearerToken';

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
    @api accountMatches = [];
    @api base64Data; // Add base64 data property
    
    // Tracked properties for component state
    @track selectedAccountId = null;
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
     * Check if there are account matches
     */
    get hasAccountMatches() {
        return this.accountMatches && this.accountMatches.length > 0;
    }
    
    /**
     * Check if prefill button should be disabled
     */
    get isPrefillDisabled() {
        return !this.jsonPayload || this.isAnalyzing;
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
     * Get processed account matches with pill styling
     */
    get processedAccountMatches() {
        if (!this.accountMatches) return [];
        
        return this.accountMatches.map(account => ({
            ...account,
            pillClass: account.id === this.selectedAccountId ? 'selected-pill' : ''
        }));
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
        if (this.isAnalyzing) {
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
        // Update pill styling when account matches change
        if (this.hasAccountMatches) {
            this.updatePillStyling();
        }
        
        // Upload file if it's supported and we haven't uploaded yet
        if (this.fileSrc && this.isSupported && !this.contentVersionUrl && !this.isUploading && !this.uploadError) {
            this.uploadFileToContentVersion();
        }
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
            
            // Start the parsing process in the background immediately
            this.startDocumentParsing();
            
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
        this.dispatchEvent(new CustomEvent('prefill', {
            detail: {
                payload: this.jsonPayload,
                selectedAccountId: this.selectedAccountId
            }
        }));
    }
    
    /**
     * Handle account pill selection
     */
    handleAccountSelect(event) {
        const accountId = event.currentTarget.dataset.accountId;
        
        this.selectedAccountId = accountId;
        
        // Dispatch account selection event
        this.dispatchEvent(new CustomEvent('accountselect', {
            detail: { accountId }
        }));
        
        // Update pill styling
        this.updatePillStyling();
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
     * Update pill styling based on selection
     */
    updatePillStyling() {
        const pills = this.template.querySelectorAll('lightning-pill');
        pills.forEach(pill => {
            const accountId = pill.dataset.accountId;
            if (accountId === this.selectedAccountId) {
                pill.classList.add('selected-pill');
            } else {
                pill.classList.remove('selected-pill');
            }
        });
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
     * Start document parsing in the background
     */
    async startDocumentParsing() {
        if (!this.fileSrc || !this.fileMeta) {
            return;
        }
        

        
        // Set analyzing state to show "Parsing..." on button
        this.isAnalyzing = true;
        
        try {
            // Fetch the file data
            const response = await fetch(this.fileSrc);
            if (!response.ok) {
                throw new Error(`HTTP error! status: ${response.status}`);
            }
            
            const blob = await response.blob();

            
            // Convert blob to base64
            const base64Data = await this.blobToBase64(blob);

            
            // Call the parsing API
            await this.callParsingAPI(base64Data);
            
        } catch (error) {
            // Don't show error to user since preview is already working
        } finally {
            // Reset analyzing state
            this.isAnalyzing = false;
        }
    }
    
    /**
     * Call the parsing API
     */
    async callParsingAPI(base64Data) {
        try {
            const token = await getBearerToken();

            const formData = new FormData();
            const byteCharacters = atob(base64Data);
            const byteArrays = [];
            for (let i = 0; i < byteCharacters.length; i++) {
                byteArrays.push(byteCharacters.charCodeAt(i));
            }

            const blob = new Blob([new Uint8Array(byteArrays)], { type: 'application/pdf' });
            const nativeFile = new File([blob], this.fileMeta.name, { type: 'application/pdf' });

            formData.append('files', nativeFile);
            formData.append('doc_type', 'POLICY_DOC');
            formData.append('user', token);



            // Call analyze endpoint
            const response = await fetch('https://api.renegadeinsurance.com/kaleidoscope/api/v1/docuparser/analyze', {
                method: 'POST',
                headers: {
                    'Authorization': `Bearer ${token}`
                },
                body: formData
            });

            if (!response.ok) {
                const errorText = await response.text();
                throw new Error(`Upload failed: ${response.statusText} - ${errorText}`);
            }

            const result = await response.json();
            const resultPayload = result.data[0].result_id;



            // Call result endpoint
            const response2 = await fetch('https://api.renegadeinsurance.com/kaleidoscope/api/v1/docuparser/result', {
                method: 'POST',
                headers: {
                    'Authorization': `Bearer ${token}`,
                    'Content-Type': 'application/json'
                },
                body: JSON.stringify({ result_ids: [resultPayload] })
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
                mappedData = this.mapJsonToData(gptResponse, this.selectedLob || 'Personal');
            }
            
            // Store the parsed data
            this.jsonPayload = gptResponse;
            

            
        } catch (error) {
            // Don't throw error to user since preview is already working
        }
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

