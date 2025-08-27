import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getPDFPreviewUrl from '@salesforce/apex/RI_PDFPreviewController.getPDFPreviewUrl';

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
        console.log('🔍 [fileSrc setter] Setting fileSrc:', value);
        this._fileSrc = value;
    }
    
    @api 
    get fileMeta() {
        return this._fileMeta;
    }
    set fileMeta(value) {
        console.log('🔍 [fileMeta setter] Setting fileMeta:', value);
        this._fileMeta = value;
    }
    
    @api jsonPayload;
    @api accountMatches = [];
    
    // Tracked properties for component state
    @track selectedAccountId = null;
    @track pdfPreviewUrl = null;
    @track isCreatingPreview = false;
    @track _hasAttemptedPreview = false; // Prevent multiple preview attempts
    
    /**
     * Check if the document is a PDF
     */
    get isPdf() {
        return this.fileMeta && this.fileMeta.type === 'application/pdf';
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
        return !this.jsonPayload;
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
     * Check if we can show PDF in iframe (only for static resources with https/http)
     */
    get canShowPdfInIframe() {
        if (!this.isPdf || !this.fileSrc) {
            return false;
        }
        
        // Only allow https/http URLs for iframe (LWS requirement)
        return this.fileSrc.startsWith('https://') || this.fileSrc.startsWith('http://');
    }
    
    /**
     * Get the PDF source URL for iframe (only for LWS-compatible URLs)
     */
    get pdfIframeSrc() {
        if (!this.canShowPdfInIframe) {
            return null;
        }
        
        return this.fileSrc;
    }
    
    /**
     * Check if we have a Visualforce preview URL for blob URLs
     */
    get hasVisualforcePreview() {
        return this.isPdf && this.fileSrc && this.fileSrc.startsWith('blob:') && this.pdfPreviewUrl;
    }
    
    /**
     * Lifecycle hook to process account matches and convert blob URLs to data URIs
     */
    async renderedCallback() {
        console.log('🔄 [renderedCallback] Component rendered');
        console.log('🔍 [renderedCallback] isPdf:', this.isPdf);
        console.log('🔍 [renderedCallback] fileSrc:', this.fileSrc);
        console.log('🔍 [renderedCallback] fileMeta:', this.fileMeta);
        
        // Update pill styling when account matches change
        if (this.hasAccountMatches) {
            console.log('🔄 [renderedCallback] Updating pill styling...');
            this.updatePillStyling();
        }
        
        // Create Visualforce preview URL for blob URLs (only once)
        if (this.isPdf && this.fileSrc && this.fileSrc.startsWith('blob:') && !this.pdfPreviewUrl && !this.isCreatingPreview && !this._hasAttemptedPreview) {
            console.log('🔄 [renderedCallback] Creating Visualforce preview URL for blob...');
            this._hasAttemptedPreview = true; // Mark as attempted
            this.createVisualforcePreview();
        }
    }
    

    
    /**
     * Handle back to upload button click
     */
    handleBackToUpload() {
        console.log('🔄 [handleBackToUpload] Dispatching back to upload event');
        this.dispatchEvent(new CustomEvent('backtoupload'));
    }
    
    /**
     * Handle prefill button click
     */
    handlePrefill() {
        console.log('🔄 [handlePrefill] Dispatching prefill event');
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
        console.log('🔄 [handleAccountSelect] Account selected:', accountId);
        
        this.selectedAccountId = accountId;
        
        // Dispatch account selection event
        this.dispatchEvent(new CustomEvent('accountselect', {
            detail: { accountId }
        }));
        
        // Update pill styling
        this.updatePillStyling();
    }
    
    /**
     * Create Visualforce preview URL for blob URLs
     */
    async createVisualforcePreview() {
        console.log('🔄 [createVisualforcePreview] Method started');
        console.log('🔄 [createVisualforcePreview] getPDFPreviewUrl function:', typeof getPDFPreviewUrl);
        
        if (!this.fileSrc || !this.fileSrc.startsWith('blob:')) {
            console.log('❌ [createVisualforcePreview] Invalid fileSrc:', this.fileSrc);
            return;
        }
        
        // Check file size before processing (3.4MB limit for Salesforce)
        if (this.fileMeta && this.fileMeta.size > 3400000) {
            console.error('❌ [createVisualforcePreview] File too large:', this.fileMeta.size, 'bytes');
            throw new Error('File size too large. Maximum size is approximately 3.4MB.');
        }
        
        this.isCreatingPreview = true;
        
        try {
            console.log('🔄 [createVisualforcePreview] Fetching blob data...');
            const response = await fetch(this.fileSrc);
            
            if (!response.ok) {
                throw new Error(`HTTP error! status: ${response.status}`);
            }
            
            const blob = await response.blob();
            console.log('✅ [createVisualforcePreview] Blob size:', blob.size, 'bytes');
            
            // Convert blob to base64 using chunks to avoid stack overflow
            const arrayBuffer = await blob.arrayBuffer();
            const uint8Array = new Uint8Array(arrayBuffer);
            console.log('✅ [createVisualforcePreview] ArrayBuffer size:', arrayBuffer.byteLength, 'bytes');
            
            // Process in chunks to avoid stack overflow
            const chunkSize = 8192; // 8KB chunks
            let base64 = '';
            
            for (let i = 0; i < uint8Array.length; i += chunkSize) {
                const chunk = uint8Array.slice(i, i + chunkSize);
                const charString = String.fromCharCode.apply(null, chunk);
                base64 += btoa(charString);
            }
            
            console.log('✅ [createVisualforcePreview] Base64 length:', base64.length);
            console.log('✅ [createVisualforcePreview] Base64 string (first 100 chars):', base64.substring(0, 100));
            console.log('✅ [createVisualforcePreview] Base64 string (last 100 chars):', base64.substring(base64.length - 100));
            console.log('✅ [createVisualforcePreview] Full base64 string:', base64);
            
            // Call Apex to create ContentVersion and get preview URL
            console.log('🔄 [createVisualforcePreview] Calling Apex to create preview URL...');
            console.log('🔄 [createVisualforcePreview] File name:', this.fileMeta.name);
            console.log('🔄 [createVisualforcePreview] Base64 data length:', base64.length);
            console.log('🔄 [createVisualforcePreview] Parameters for getPDFPreviewUrl:', {
                base64DataLength: base64.length,
                fileName: this.fileMeta.name,
                base64Data: base64 // This will show the actual base64 string in the console
            });
            
            try {
                console.log('🔄 [createVisualforcePreview] About to call getPDFPreviewUrl...');
                console.log('🔄 [createVisualforcePreview] base64 type:', typeof base64);
                console.log('🔄 [createVisualforcePreview] fileName type:', typeof this.fileMeta.name);
                console.log('🔄 [createVisualforcePreview] base64 is string:', typeof base64 === 'string');
                console.log('🔄 [createVisualforcePreview] fileName is string:', typeof this.fileMeta.name === 'string');
                
                const previewUrl = await getPDFPreviewUrl({ 
                    base64Data: base64, 
                    fileName: this.fileMeta.name 
                });
                
                console.log('✅ [createVisualforcePreview] Apex call completed successfully');
                this.pdfPreviewUrl = previewUrl;
                console.log('✅ [createVisualforcePreview] Preview URL created:', previewUrl);
                
            } catch (apexError) {
                console.error('❌ [createVisualforcePreview] Apex error:', apexError);
                console.error('❌ [createVisualforcePreview] Apex error body:', apexError.body);
                console.error('❌ [createVisualforcePreview] Apex error message:', apexError.message);
                console.error('❌ [createVisualforcePreview] Apex error stack:', apexError.stack);
                console.error('❌ [createVisualforcePreview] Apex error status:', apexError.status);
                console.error('❌ [createVisualforcePreview] Apex error statusText:', apexError.statusText);
                console.error('❌ [createVisualforcePreview] Apex error headers:', apexError.headers);
                
                // Try to extract more detailed error information
                let errorMessage = 'Unknown error occurred';
                let errorDetails = '';
                
                if (apexError.body) {
                    console.error('❌ [createVisualforcePreview] Full error body:', JSON.stringify(apexError.body, null, 2));
                    if (apexError.body.message) {
                        errorMessage = apexError.body.message;
                    }
                    if (apexError.body.stackTrace) {
                        errorDetails = apexError.body.stackTrace;
                    }
                } else if (apexError.message) {
                    errorMessage = apexError.message;
                }
                
                console.error('❌ [createVisualforcePreview] Final error message:', errorMessage);
                if (errorDetails) {
                    console.error('❌ [createVisualforcePreview] Error details:', errorDetails);
                }
                throw new Error(`PDF Preview creation failed: ${errorMessage}`);
            }
            
        } catch (error) {
            console.error('❌ [createVisualforcePreview] Error creating preview:', error);
            console.error('❌ [createVisualforcePreview] Error details:', {
                message: error.message,
                stack: error.stack,
                name: error.name
            });
            
            // Show user-friendly error message
            const errorMessage = error.message || 'Failed to create PDF preview';
            console.error('❌ [createVisualforcePreview] User error message:', errorMessage);
            
            // Fallback to card view - could also dispatch an error event here
        } finally {
            this.isCreatingPreview = false;
        }
    }
    
    /**
     * Handle preview in new tab
     */
    handlePreviewInNewTab() {
        if (this.pdfPreviewUrl) {
            // Open Visualforce preview in new tab
            window.open(this.pdfPreviewUrl, '_blank');
        } else if (this.fileSrc) {
            // Fallback to blob URL
            window.open(this.fileSrc, '_blank');
        }
    }
    
    /**
     * Handle file download
     */
    handleDownload() {
        if (!this.fileSrc) {
            return;
        }
        
        try {
            // Create a temporary link element to trigger download
            const link = document.createElement('a');
            link.href = this.fileSrc;
            link.download = this.fileMeta.name || 'document';
            link.style.display = 'none';
            document.body.appendChild(link);
            link.click();
            document.body.removeChild(link);
        } catch (error) {
            console.error('Error downloading file:', error);
            // Fallback: open in new tab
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
     * Reset component state (called when component is reused)
     */
    resetState() {
        console.log('🔄 [resetState] Resetting component state...');
        this.selectedAccountId = null;
        this.pdfPreviewUrl = null;
        this.isCreatingPreview = false;
        this._hasAttemptedPreview = false;
    }
} 