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
                console.log('value of const files is', files);
    
                for (const file of files) {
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
    
                    const response2 = await fetch('https://api.renegadeinsurance.com/kaleidoscope/api/v1/docuparser/result/', {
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
    
                const compareRes = await fetch('https://api.renegadeinsurance.com/kaleidoscope/api/v1/docuparser/compare', {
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