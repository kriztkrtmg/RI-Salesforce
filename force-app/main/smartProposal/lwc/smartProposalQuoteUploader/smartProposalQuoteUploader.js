import { LightningElement, api, track } from 'lwc';
import getBearerToken from '@salesforce/apex/RI_SmartProposalTokenService.getBearerToken';
import lottie from '@salesforce/resourceUrl/LottiePlayer';
import animationData from '@salesforce/resourceUrl/AiScanAnimation';
import { loadScript } from 'lightning/platformResourceLoader';
import updateComparisonHtml from '@salesforce/apex/RI_ProposalPDFController.updateComparisonHtml';

export default class SmartProposalQuoteUploader extends LightningElement {
    @api selectedPolicies = [];  // Array of { Id, Name }
    @api accountName;
    @api accountId;
    @api selectedPolicyIds = []; // property for sending data back on prev button click

    @track uploadedFiles = {};  // { policyId: [ { name, base64 } ] }
    @track isLoading = false;
    showQuoteUploaderScreen = true;
    showPolicySelectorScreen = false;
    showSmartProposalPreviewSender = false;
    @track comparisonSummaryHtml = {};



    connectedCallback() {
        console.log('Received Account Name:', this.accountName);
        console.log('Received Selected Policies:', this.selectedPolicies.Name);
        console.log('Full selectedPoliciesFull:', JSON.stringify(this.selectedPolicies, null, 2));
        this.selectedPolicyIds = this.selectedPolicies.map(p => p.Id);
        console.log('Received Selected Policies Ids:', this.selectedPolicyIds);
    }
    renderedCallback() {
        if (this.isLoading && !this.lottieInitialized) {
            this.lottieInitialized = true;

            Promise.all([
                loadScript(this, lottie)
            ]).then(() => {
                const container = this.template.querySelector('.lottie-wrapper');
                if (container && window.lottie) {
                    window.lottie.loadAnimation({
                        container,
                        renderer: 'svg',
                        loop: true,
                        autoplay: true,
                        path: animationData
                    });
                }
            }).catch(error => {
                console.error('Error loading Lottie animation:', error);
            });
        }
    }
    // Return policies with their uploaded files attached
    get policiesWithFiles() {
        return this.selectedPolicies.map(policy => {
            const files = this.uploadedFiles[policy.Id] || [];
            return {
                ...policy,
                uploadedFiles: files
            };
        });
    }

    handleFileUpload(event) {
        const policyId = event.target.dataset.id;
        const files = event.target.files;
        const existing = this.uploadedFiles[policyId] || [];

        if ((existing.length + files.length) > 4) {
            alert('You can only upload up to 4 files per policy.');
            return;
        }

        Array.from(files).forEach(file => {
            const reader = new FileReader();

            reader.onloadend = () => {
                const base64 = reader.result.split(',')[1];

                const fileData = {
                    name: file.name,
                    base64: base64
                };

                if (!this.uploadedFiles[policyId]) {
                    this.uploadedFiles[policyId] = [];
                }

                this.uploadedFiles[policyId] = [...this.uploadedFiles[policyId], fileData];
            };

            reader.readAsDataURL(file);
        });
    }

    //method to remove uploaded attachments
    handleRemoveFile(event) {
        const policyId = event.currentTarget.dataset.policyId;
        const fileIndex = parseInt(event.currentTarget.dataset.fileIndex, 10);
    
        if (this.uploadedFiles[policyId]) {
            this.uploadedFiles[policyId].splice(fileIndex, 1);
    
            // To trigger reactivity and re-render the template
            this.uploadedFiles = { ...this.uploadedFiles };
        }
    }

    /**
     * @description Helper method to create a delay/pause in execution
     * @param {number} ms - Milliseconds to delay
     * @returns {Promise} Promise that resolves after the specified delay
     */
    delay(ms) {
        return new Promise(resolve => setTimeout(resolve, ms));
    }

    /**
     * @description Wait for document processing result with retry mechanism
     * @param {string} token - Bearer token for API calls
     * @param {string} resultId - Result ID from analyze endpoint
     * @param {string} fileName - Name of the file being processed
     * @returns {Promise<Response>} API response when result is ready
     */
    async waitForResult(token, resultId, fileName) {
        const maxRetries = 20; // Increased maximum number of retry attempts
        const baseDelay = 10000; // Base delay of 10 seconds between attempts
        const maxDelay = 60000; // Maximum delay of 60 seconds
        
        console.log(`🚀 Starting retry mechanism for "${fileName}" with resultId: ${resultId}`);
        
        for (let attempt = 1; attempt <= maxRetries; attempt++) {
            try {
                console.log(`📡 Making API call for "${fileName}" (attempt ${attempt}/${maxRetries})...`);
                console.log(`🔍 Result ID being sent to result endpoint: "${resultId}"`);
                console.log(`🔍 Request payload:`, JSON.stringify({ result_ids: [resultId] }));
                const response = await fetch('https://api.renegadeinsurance.com/kaleidoscope/api/v1/docuparser/result', {
                    method: 'POST',
                    headers: {
                        'Authorization': `Bearer ${token}`,
                        'Content-Type': 'application/json'
                    },
                    body: JSON.stringify({ result_ids: [resultId] })
                });
                
                console.log(`📊 Response status for "${fileName}": ${response.status}`);
                
                if (response.ok) {
                    console.log(`✅ Result ready for "${fileName}" on attempt ${attempt}`);
                    return response;
                }
                
                if (response.status === 404) {
                    console.log(`⏳ Result not ready yet for "${fileName}" (attempt ${attempt}/${maxRetries})`);
                    // Try to get more details about the 404 response
                    try {
                        const errorResponse = await response.text();
                        console.log(`🔍 404 Response body:`, errorResponse);
                    } catch (e) {
                        console.log(`🔍 Could not read 404 response body:`, e.message);
                    }
                    
                    if (attempt < maxRetries) {
                        // Progressive backoff: increase delay with each attempt
                        const currentDelay = Math.min(baseDelay + ((attempt - 1) * 3000), maxDelay);
                        console.log(`⏰ Waiting ${currentDelay}ms (${Math.round(currentDelay/1000)}s) before next attempt...`);
                        await this.delay(currentDelay);
                        continue;
                    } else {
                        console.log(`❌ Max retries reached for "${fileName}" - giving up`);
                    }
                }
                
                // If we get here, it's not a 404, so it's a real error
                const errorText = await response.text();
                console.log(`🚨 Error response for "${fileName}": ${errorText}`);
                throw new Error(`Result fetch failed: ${response.status} - ${errorText}`);
                
            } catch (error) {
                if (attempt === maxRetries) {
                    console.log(`💥 Final attempt failed for "${fileName}": ${error.message}`);
                    throw error;
                }
                console.log(`⚠️ Attempt ${attempt} failed for "${fileName}": ${error.message}`);
                
                // Wait before retrying on network errors
                const currentDelay = Math.min(baseDelay + ((attempt - 1) * 3000), maxDelay);
                console.log(`⏰ Waiting ${currentDelay}ms (${Math.round(currentDelay/1000)}s) before retry...`);
                await this.delay(currentDelay);
            }
        }
        
        throw new Error(`Result not available after ${maxRetries} attempts for "${fileName}"`);
    }
    

    

    handlePrev() {
        
        this.showQuoteUploaderScreen = false;
        this.showPolicySelectorScreen = true;

        setTimeout(() => {
            const policySelector = this.template.querySelector('c-smart-proposal-policy-selector');
            if (policySelector) {
                //console.log("Calling refreshOnBack with accountId:", this.accountId);
                policySelector.refreshOnBack(this.accountId); // triggers fetchPolicies
            }else {
                console.warn("policySelector component not found");
            }
        }, 0);
    }
    

    async handleNext() {
        if (!this.uploadedFiles || Object.keys(this.uploadedFiles).length === 0) {
            alert('Please upload at least one PDF file.');
            console.error('No uploaded files found:', this.uploadedFiles);
            return;
        }
    
        this.isLoading = true;   // Start animation

        try {
            const token = await getBearerToken();
            console.log('Bearer Token received:', token);
    
            const policyDocMap = new Map(); // Map<policyId, docId[]>
    
            for (const policyId in this.uploadedFiles) {
                const files = this.uploadedFiles[policyId];
                console.log(`📁 Processing ${files.length} files for policy ${policyId}`);
    
                for (let fileIndex = 0; fileIndex < files.length; fileIndex++) {
                    const file = files[fileIndex];
                    console.log(`📄 Processing file ${fileIndex + 1}/${files.length}: "${file.name}"`);
                    const formData = new FormData();
    
                    const byteCharacters = atob(file.base64);
                    const byteArrays = [];
                    for (let i = 0; i < byteCharacters.length; i++) {
                        byteArrays.push(byteCharacters.charCodeAt(i));
                    }
    
                    const blob = new Blob([new Uint8Array(byteArrays)], { type: 'application/pdf' });
                    const nativeFile = new File([blob], file.name, { type: 'application/pdf' });
    
                    formData.append('files', nativeFile);
                    formData.append('doc_type', 'POLICY_DOC');
                    formData.append('user', token);
    
                    console.log(`📤 Sending file "${file.name}" for policyId: ${policyId}...`);
    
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
                    console.log('📋 Analyze response full:', JSON.stringify(result, null, 2));
                    console.log('🔑 Result ID received:', resultPayload);
                    console.log('📊 Result data structure:', JSON.stringify(result.data[0], null, 2));
    
                    // Initial delay after analyze endpoint to let server start processing
                    console.log(`⏳ Initial delay for "${file.name}" after analyze endpoint...`);
                    await this.delay(10000); // 10 seconds initial delay
    
                    // Wait for server processing with retry mechanism
                    console.log(`⏳ Starting retry mechanism for "${file.name}"...`);
                    const response2 = await this.waitForResult(token, resultPayload, file.name);
    
                    if (!response2.ok) {
                        const errorText2 = await response2.text();
                        throw new Error(`Result fetch failed: ${response2.status} - ${errorText2}`);
                    }
    
                    const resultResponse = await response2.json();
                    const summaryPayload = resultResponse.data.results[0].doc_id;
    
                    const summaryRes = await fetch('https://api.renegadeinsurance.com/kaleidoscope/api/v1/docuparser/summary', {
                        method: 'POST',
                        headers: {
                            'Authorization': `Bearer ${token}`,
                            'Content-Type': 'application/json'
                        },
                        body: JSON.stringify({ doc_id: summaryPayload })
                    });
    
                    if (!summaryRes.ok) {
                        const err = await summaryRes.text();
                        throw new Error(`Summary fetch failed: ${summaryRes.status} - ${err}`);
                    }
    
                    const summaryData = await summaryRes.json();
                    console.log(`📋 Summary for ${file.name}:`, summaryData);
    
                    const docId = summaryData.data.doc_id;
                    if (policyDocMap.has(policyId)) {
                        policyDocMap.get(policyId).push(docId);
                    } else {
                        policyDocMap.set(policyId, [docId]);
                    }
                }
            }
    
            for (const [policyId, docIds] of policyDocMap.entries()) {
                console.log(`🔍 Calling compare for policy ${policyId} with docs:`, docIds);
    
                const compareRes = await fetch('https://api.renegadeinsurance.com/kaleidoscope/api/v1/docuparser/compare-quotes', {
                    method: 'POST',
                    headers: {
                        'Authorization': `Bearer ${token}`,
                        'Content-Type': 'application/json'
                    },
                    body: JSON.stringify({ doc_ids: docIds })
                });
    
                if (!compareRes.ok) {
                    const cmpErr = await compareRes.text();
                    throw new Error(`Compare failed for policy ${policyId}: ${compareRes.status} - ${cmpErr}`);
                }
    
                const compareData = await compareRes.json();
                console.log(`📈 Comparison result for policy ${policyId}:`, compareData);
                // Store or use compareData as needed
                const html = compareData.data.comparison_result;
                console.log('the data i am storing in the sfdc field is html : '+html);
                //this.comparisonSummaryHtml = html;
                this.comparisonSummaryHtml = {
                    ...this.comparisonSummaryHtml,
                    [policyId]: html
                };

                //await updateComparisonHtml(policyId, html);
                await updateComparisonHtml({ policyId: policyId, htmlContent: html });

            }
    
            this.dispatchEvent(new CustomEvent('uploadcomplete', {
                detail: {
                    accountName: this.accountName,
                    uploadedQuotes: this.uploadedFiles
                }
            }));
    
        } catch (error) {
            if (error instanceof Error) {
                console.error('🚨 Upload Error:', error.message, error.stack);
            } else {
                console.error('⚠️ Unknown Error:', JSON.stringify(error));
            }
            alert('Something went wrong during the upload. Please try again.');
        }finally {
            this.isLoading = false; // Stop animation
            this.lottieInitialized = false; // reset so it's ready again on next click
            this.showQuoteUploaderScreen = false //hide the quote uploader screen
            this.showSmartProposalPreviewSender = true; // show the preview and email sending screen

        }
    }
    


    
    
}