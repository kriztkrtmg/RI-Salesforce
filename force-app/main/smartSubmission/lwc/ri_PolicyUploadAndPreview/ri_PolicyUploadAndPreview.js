import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getBearerToken from '@salesforce/apex/RI_SmartProposalTokenService.getBearerToken';
import getBaseUrl from '@salesforce/apex/RI_SmartProposalTokenService.getBaseUrl';
import { mapJsonToData } from './policyDataMapper';

export default class RiPolicyUploadAndPreview extends LightningElement {
    @api maxFileSize = 15 * 1024 * 1024; // 15MB default
    @api selectedLob = 'Personal'; // Default to Personal, can be 'Personal' or 'Commercial'
    
    @track hasFile = false;
    @track isProcessing = false;
    @track isProcessed = false;
    @track selectedFile = null;
    @track fileBlobUrl = null;
    @track fileMeta = null;
    @track jsonPayload = null;
    @track accountMatches = [];
    @track selectedAccountId = null;
    @track base64Data = null;
    @track baseUrl = null;
    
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
    
    // Accepted file types
    get acceptedTypes() {
        return [
            'application/pdf',
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
        ];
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
     * Handle file selection via click
     */
    handleUploadClick(event) {
        event.preventDefault();
        event.stopPropagation();
        this.template.querySelector('[data-lwc-file-input="true"]').click();
    }
    
    /**
     * Handle dropzone click
     */
    handleDropzoneClick(event) {
        // Only trigger if clicking on the dropzone itself, not child elements
        if (event.target === event.currentTarget || event.target.classList.contains('dropzone')) {
            this.template.querySelector('[data-lwc-file-input="true"]').click();
        }
    }
    
    /**
     * Handle file input change
     */
    handleFileSelect(event) {
        const files = event.target.files;
        if (files && files.length > 0) {
            this.processSelectedFile(files[0]);
        }
    }
    
    /**
     * Handle drag and drop
     */
    handleDrop(event) {
        event.preventDefault();
        event.stopPropagation();
        
        const files = event.dataTransfer.files;
        if (files && files.length > 0) {
            // Only process the first file
            this.processSelectedFile(files[0]);
        }
    }
    
    /**
     * Handle drag over
     */
    handleDragOver(event) {
        event.preventDefault();
        event.stopPropagation();
        event.currentTarget.classList.add('drag-over');
    }
    
    /**
     * Handle drag leave
     */
    handleDragLeave(event) {
        event.preventDefault();
        event.stopPropagation();
        event.currentTarget.classList.remove('drag-over');
    }
    
    /**
     * Process the selected file
     */
    async processSelectedFile(file) {
        // Validate file type
        if (!this.isValidFileType(file)) {
            this.showToast('Error', 'Please select a valid PDF or DOCX file.', 'error');
            return;
        }
        
        // Validate file size
        if (file.size > this.maxFileSize) {
            this.showToast('Error', `File size must be less than ${this.maxFileSize / (1024 * 1024)}MB.`, 'error');
            return;
        }
        
        // Store file info
        this.selectedFile = file;
        this.hasFile = true;
        this.isProcessed = false;
        
        // Create blob URL for preview
        this.fileBlobUrl = URL.createObjectURL(file);
        
        // Store file metadata
        this.fileMeta = {
            name: file.name,
            type: file.type,
            size: file.size
        };
        
        // Reset previous processing results
        this.jsonPayload = null;
        this.accountMatches = [];
        this.selectedAccountId = null;
        
        // Automatically start processing the file
        await this.processFile();
    }
    
    /**
     * Validate file type
     */
    isValidFileType(file) {
        const fileName = file.name.toLowerCase();
        const fileType = file.type.toLowerCase();
        
        // Check MIME type
        if (this.acceptedTypes.includes(fileType)) {
            return true;
        }
        
        // Check file extension as fallback
        return this.acceptedExtensions.some(ext => fileName.endsWith(ext));
    }
    
    /**
     * Process the file (extracted from handleSubmit)
     */
    async processFile() {
        if (!this.selectedFile) {
            this.showToast('Error', 'Please select a file first.', 'error');
            return;
        }
        
        if (!this.baseUrl) {
            this.showToast('Error', 'API configuration not available. Please refresh the page.', 'error');
            return;
        }
        
        this.isProcessing = true;
        
        try {
            const token = await getBearerToken();

            // Convert file to base64
            const base64 = await this.fileToBase64(this.selectedFile);
            this.base64Data = base64; // Store base64 data for preview component
            
            const formData = new FormData();

            const byteCharacters = atob(base64);
            const byteArrays = [];
            for (let i = 0; i < byteCharacters.length; i++) {
                byteArrays.push(byteCharacters.charCodeAt(i));
            }

            const blob = new Blob([new Uint8Array(byteArrays)], { type: 'application/pdf' });
            const nativeFile = new File([blob], this.selectedFile.name, { type: 'application/pdf' });

            formData.append('files', nativeFile);
            formData.append('doc_type', 'POLICY_DOC');
            formData.append('user', token);



            // Call analyze endpoint
            const response = await fetch(this.constructApiUrl('api/v1/docuparser/analyze'), {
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
            console.log('Full resultResponse:', JSON.stringify(resultResponse, null, 2));

            // TODO: REMOVE THIS DUMMY PAYLOAD AFTER TESTING - START
            // Dummy payload for testing prefill functionality
            const dummyPayload = {
                "carrierName": "AssuranceAmerica Insurance Company",
                "policyNumber": "PGA1803437-7",
                "policyType": "Personal Auto",
                "namedInsured": "Jonathan Fitzgerald Hardy",
                "policyStartDate": "08/29/2024 09:41 PM",
                "policyExpirationDate": "02/28/2025 12:01 AM",
                "mailingAddress": "790 WINDY HILL RD SE APT 2, SMYRNA, GA 30080-1868",
                "propertyLocation": "N/A",
                "propertyDetails": {},
                "coverages": {
                    "Bodily Injury Liability": {
                        "Limits and/or Deductibles": "$25,000 per person/$50,000 per accident",
                        "VEH 1": "$399"
                    },
                    "Property Damage Liability": {
                        "Limits and/or Deductibles": "$25,000 per accident",
                        "VEH 1": "$313"
                    },
                    "Medical Payments (Full)": {
                        "Limits and/or Deductibles": "$1,000 per person",
                        "VEH 1": "$62"
                    },
                    "Uninsured Motorists - Reduced BI": {
                        "Limits and/or Deductibles": "$25,000 per person/$50,000 per acc $500 Ded",
                        "VEH 1": "$110"
                    },
                    "Uninsured Motorists - Reduced PD": {
                        "Limits and/or Deductibles": "$25,000 per accident $500 Ded",
                        "VEH 1": "$58"
                    },
                    "Comprehensive": {
                        "Limits and/or Deductibles": "$500",
                        "VEH 1": "$91"
                    },
                    "Collision": {
                        "Limits and/or Deductibles": "$500",
                        "VEH 1": "$530"
                    }
                },
                "premiums": {
                    "Total Premium per Vehicle": "$1,563.00",
                    "Policy Fee": "$25.00",
                    "Policy Total": "$1,603.00"
                },
                "discountsAndSurcharges": {
                    "Valued Customer Renewal": "Applied",
                    "Full Coverage": "Applied",
                    "e-Sign at Bind": "Applied",
                    "Electronically Verified Proof of Prior": "Applied"
                },
                "deductibles": {
                    "Comprehensive": "$500",
                    "Collision": "$500",
                    "Uninsured Motorist PD": "$500"
                },
                "endorsements": [
                    "05-GA (01/2021)",
                    "GA-2 (11/17)",
                    "Discounts/Surcharges Applied: Valued Customer Renewal, Full Coverage, e-Sign at Bind, Electronically Verified Proof of Prior",
                    "Notice: The laws of the State of Georgia prohibit insurers from unfairly discriminating against any person based upon his or her status as a victim of family violence."
                ],
                "vehicles": [
                    {
                        "Year Make Model": "2020 Chevrolet Equinox",
                        "VIN": "2GNAXKEV7L6218813",
                        "Zip": "30080",
                        "Driver": "48SM",
                        "Usage": "P",
                        "Lienholder": "BRIDGECREST ACCEPTANCE"
                    }
                ],
                "drivers": [
                    {
                        "Name": "Jonathan F Hardy",
                        "Date of Birth": "01/29/1976",
                        "Points": "0"
                    }
                ]
            };
            // TODO: REMOVE THIS DUMMY PAYLOAD AFTER TESTING - END
            
            // Map the JSON response to form fields using selected LOB
            let normalizedJson = dummyPayload; // TODO: CHANGE BACK TO resultResponse?.data?.results?.[0]?.normalized_json; AFTER TESTING
            console.log('Normalized JSON:', normalizedJson);
            let gptResponse = resultResponse?.data?.results?.[0]?.gpt_response;
            console.log('GPT Response:', gptResponse);
            let mappedData = {};
            if (gptResponse) {
                mappedData = mapJsonToData(gptResponse, this.selectedLob);
            }
            
            // Store the mapped data
            this.jsonPayload = normalizedJson;
            console.log('JSON Payload:', this.jsonPayload);
            this.accountMatches = this.extractAccountMatches(mappedData);
            
            // Dispatch prefill event with the jsonPayload
            this.dispatchEvent(new CustomEvent('prefill', {
                detail: {
                    payload: this.jsonPayload
                }
            }));
            
            // Set processed state - preview will show loading until ContentVersion is ready
            this.isProcessed = true;
            
        } catch (error) {
            console.error('Document processing error:', error);
            this.showToast('Error', 'An error occurred while processing the document. Please try again.', 'error');
        } finally {
            this.isProcessing = false;
        }
    }
    
    /**
     * Handle submit button click (kept for backward compatibility)
     */
    async handleSubmit() {
        await this.processFile();
    }
    
    /**
     * Convert file to base64
     */
    fileToBase64(file) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.readAsDataURL(file);
            reader.onload = () => {
                const base64 = reader.result.split(',')[1]; // Remove data URL prefix
                resolve(base64);
            };
            reader.onerror = error => reject(error);
        });
    }
    
    /**
     * Handle prefill event from child component
     */
    handlePrefill(event) {
        const { payload, selectedAccountId } = event.detail;
        
        // Emit prefill event to parent
        this.dispatchEvent(new CustomEvent('prefill', {
            detail: {
                payload: payload,
                selectedAccountId: selectedAccountId
            }
        }));
    }
    
    /**
     * Handle account selection from child component
     */
    handleAccountSelect(event) {
        this.selectedAccountId = event.detail.accountId;
    }
    
    /**
     * Handle preview ready event from child component
     */
    handlePreviewReady(event) {
        // Show success toast only when preview is actually ready
        this.showToast('Success', 'Document processed and preview ready!', 'success');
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
        this.accountMatches = [];
        this.selectedAccountId = null;
        
        // Clean up blob URL
        if (this.fileBlobUrl) {
            URL.revokeObjectURL(this.fileBlobUrl);
            this.fileBlobUrl = null;
        }
        
        // Reset file metadata
        this.fileMeta = null;
        
        // Reset file input
        const fileInput = this.template.querySelector('[data-lwc-file-input="true"]');
        if (fileInput) {
            fileInput.value = '';
        }
    }
    
    /**
     * Handle file removal
     */
    handleRemoveFile() {
        // Reset file state
        this.selectedFile = null;
        this.hasFile = false;
        this.isProcessed = false;
        
        // Clean up blob URL
        if (this.fileBlobUrl) {
            URL.revokeObjectURL(this.fileBlobUrl);
            this.fileBlobUrl = null;
        }
        
        // Reset file metadata
        this.fileMeta = null;
        
        // Reset processing results
        this.jsonPayload = null;
        this.accountMatches = [];
        this.selectedAccountId = null;
        
        // Reset file input
        const fileInput = this.template.querySelector('[data-lwc-file-input="true"]');
        if (fileInput) {
            fileInput.value = '';
        }
    }
    
    /**
     * Extract account matches from mapped data
     * This is a placeholder - you can implement actual account lookup logic here
     */
    extractAccountMatches(mappedData) {
        const accountMatches = [];
        
        // If we have company name (Commercial) or person name (Personal), create a mock account match
        if (mappedData.companyName) {
            accountMatches.push({
                id: 'mock-commercial-id',
                name: mappedData.companyName
            });
        } else if (mappedData.firstName || mappedData.lastName) {
            const fullName = `${mappedData.firstName || ''} ${mappedData.lastName || ''}`.trim();
            if (fullName) {
                accountMatches.push({
                    id: 'mock-personal-id',
                    name: fullName
                });
            }
        }
        
        return accountMatches;
    }
    
    /**
     * Handle processing result from parent component
     * @param {Object} result - Processing result with success, payload, and accountMatches
     */
    @api
    handleProcessingResult(result) {
        this.isProcessing = false;
        
        if (result.success) {
            // Store results
            this.jsonPayload = result.payload;
            this.accountMatches = result.accountMatches || [];
            
            // Set processed state
            this.isProcessed = true;
            
            this.showToast('Success', 'Document processed successfully!', 'success');
        } else {
            this.showToast('Error', result.message || 'Failed to process document.', 'error');
        }
    }
    
    /**
     * Handle processing error from parent component
     * @param {String} errorMessage - Error message to display
     */
    @api
    handleProcessingError(errorMessage) {
        this.isProcessing = false;
        this.showToast('Error', errorMessage || 'An error occurred while processing the document. Please try again.', 'error');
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