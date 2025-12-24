import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getOrgDomain from '@salesforce/apex/RI_DocumentPreviewController.getOrgDomain';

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

    @api recordId; // Record ID for file association
    @api jsonPayload;
    @api base64Data; // Add base64 data property
    @api isParsing = false; // Add parsing state property
    @api parsingError = null; // Add parsing error property from parent
    @track contentVersionUrl = null;
    @track isUploading = false;
    @track uploadError = null;
    
    /**
     * Get accepted file formats for lightning-file-upload
     */
    get acceptedFormats() {
        return ['.pdf', '.docx', '.doc', '.xlsx', '.xls', '.pptx', '.ppt', '.txt', '.png', '.jpg', '.jpeg', '.gif', '.bmp', '.tiff', '.webp'];
    }
    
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
        return this.fileMeta && this.fileMeta.type && this.fileMeta.type.startsWith('image/');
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
        return !this.jsonPayload || this.isAnalyzing || this.isParsing || this.parsingError;
    }
    
    get isReuploadDisabled() {
        return this.isParsing;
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
        return this.isSupported && this.fileSrc && !this.contentVersionUrl && !this.uploadError;
    }
    
    /**
     * Check if document is being analyzed
     */
    get isAnalyzing() {
        return this.contentVersionUrl && !this.jsonPayload;
    }
    
    /**
     * Check if scanning animation should be shown
     * Show scanning until parsing is complete (jsonPayload exists) OR Prefill button becomes available
     */
    get shouldShowScanningAnimation() {
        return this.contentVersionUrl && 
               !this.jsonPayload && 
               !this.parsingError;
    }
    
    /**
     * Get prefill button text
     */
    get prefillButtonText() {
        if (this.parsingError) {
            return 'Prefill';
        }
        if (this.isAnalyzing || this.isParsing) {
            return 'Parsing...';
        }
        if (this.isPrefillDisabled) {
            return 'It takes about 2 minutes to parse the document. Please wait.';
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
     * Lifecycle hook to set up iframe message listener
     */
    renderedCallback() {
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
     * Handle parsing error
     */
    handleParsingError(errorMessage) {
        this.parsingError = errorMessage;
        this.isParsing = false;
    }
    
    /**
     * Clear parsing error
     */
    clearParsingError() {
        this.parsingError = null;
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
     * Initialize preview for uploaded file (called by parent component)
     */
    @api
    initializePreview() {
        if (this.fileMeta && this.fileMeta.documentId) {
            this.getPreviewUrlForDocument(this.fileMeta.documentId);
        }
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
            case 'xlsx': return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
            case 'xls': return 'application/vnd.ms-excel';
            case 'pptx': return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
            case 'ppt': return 'application/vnd.ms-powerpoint';
            case 'txt': return 'text/plain';
            case 'png': return 'image/png';
            case 'jpg':
            case 'jpeg': return 'image/jpeg';
            case 'gif': return 'image/gif';
            case 'bmp': return 'image/bmp';
            case 'tiff': return 'image/tiff';
            case 'webp': return 'image/webp';
            default: return 'application/octet-stream';
        }
    }
    
    /**
     * Get preview URL for uploaded document
     */
    async getPreviewUrlForDocument(documentId) {
        try {
            this.uploadError = null;
            
            const orgDomain = await getOrgDomain();
            const previewUrl = orgDomain + '/apex/PDFPreviewPage?contentDocumentId=' + documentId;
            
            this.contentVersionUrl = previewUrl;
            
            // Send the URL via event
            this.dispatchEvent(new CustomEvent('previewurlready', {
                detail: { previewUrl: previewUrl }
            }));
            
            // Notify parent that preview is ready
            this.dispatchEvent(new CustomEvent('previewready'));
            
        } catch (error) {
            this.uploadError = 'Failed to get preview URL: ' + (error.message || 'Unknown error');
        }
    }
    

    
    /**
     * Map JSON response to form data (simplified version)
     */
    mapJsonToData(gptResponse) {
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

