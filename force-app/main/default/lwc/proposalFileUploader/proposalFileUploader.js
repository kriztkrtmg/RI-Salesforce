import { LightningElement } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getBearerToken from '@salesforce/apex/RI_SmartProposalTokenService.getBearerToken';
import { mapJsonToData } from './proposalDataMapper';

export default class ProposalFileUploader extends LightningElement {
    files = [];
    isLoading = false;
    policyDocMap = new Map();

    get isSubmitDisabled() {
        return this.files.length === 0;
    }

    get submitButtonLabel() {
        return this.isLoading ? 'Processing...' : 'Submit Files';
    }

    handleFileChange(event) {
        const fileList = event.target.files;
        const selectedFiles = Array.from(fileList);
        
        // Validate file count
        if (selectedFiles.length > 3) {
            this.showToast('Error', 'Maximum 3 files allowed', 'error');
            return;
        }
        
        // Validate file types
        const invalidFiles = selectedFiles.filter(file => file.type !== 'application/pdf');
        if (invalidFiles.length > 0) {
            this.showToast('Error', 'Only PDF files are allowed', 'error');
            return;
        }
        
        // Update files array
        this.files = selectedFiles;
    }

    removeFile(event) {
        const fileName = event.currentTarget.dataset.fileName;
        this.files = this.files.filter(file => file.name !== fileName);
    }

    async submitToApi() {
        if (this.files.length === 0) {
            this.showToast('Warning', 'No files to submit', 'warning');
            return;
        }

        this.isLoading = true;

        try {
            const token = await getBearerToken();
            console.log('Bearer Token received:', token);

            // Property map to store JSON responses

            for (const file of this.files) {
                console.log(`📤 Processing file "${file.name}"...`);

                // Convert file to base64
                const base64 = await this.fileToBase64(file);
                
                const formData = new FormData();

                const byteCharacters = atob(base64);
                const byteArrays = [];
                for (let i = 0; i < byteCharacters.length; i++) {
                    byteArrays.push(byteCharacters.charCodeAt(i));
                }

                const blob = new Blob([new Uint8Array(byteArrays)], { type: 'application/pdf' });
                const nativeFile = new File([blob], file.name, { type: 'application/pdf' });

                formData.append('files', nativeFile);
                formData.append('doc_type', 'POLICY_DOC');
                formData.append('user', token);

                console.log(`📤 Sending file "${file.name}" to analyze endpoint...`);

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

                console.log(`📤 Fetching result for file "${file.name}" with result_id: ${resultPayload}`);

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
                console.log(`Raw API response for file "${file.name}":`, resultResponse);
                
                // Map the JSON response to form fields (default to 'Personal' LOB for now)
                let gptResponse = resultResponse?.data?.results?.[0]?.gpt_response;
                let mappedData = {};
                if (gptResponse) {
                    mappedData = mapJsonToData(gptResponse, 'Personal'); // TODO: Replace 'Personal' with dynamic LOB if available
                }
                // Store the mapped data in the property map
                this.policyDocMap.set(file.name, mappedData);
                
                // Sanity check: log key fields
                console.log(`Mapped data for file "${file.name}":`, mappedData);
                console.log(`Sanity check for file "${file.name}": firstName=${mappedData.firstName}, lastName=${mappedData.lastName}, policyNumber=${mappedData.policyNumber}, effectiveDate=${mappedData.effectiveDate}`);
                // Print all mapped fields in a readable way
                if (mappedData && typeof mappedData === 'object') {
                    const allFields = Object.entries(mappedData).map(([k, v]) => `${k}: ${v}`).join(', ');
                    console.log(`All mapped fields for file "${file.name}": { ${allFields} }`);
                }
                
                // Log the current state of policyDocMap after each file
                console.log('Current policyDocMap:', Object.fromEntries(this.policyDocMap));
                
                console.log(`✅ Successfully processed file "${file.name}"`);
            }

            this.showToast('Success', 'Files processed successfully', 'success');
            // Log the final policyDocMap as an object
            console.log('Final policyDocMap:', Object.fromEntries(this.policyDocMap));
            // Print all mapped fields for each file in the final map
            const finalMapObj = Object.fromEntries(this.policyDocMap);
            Object.entries(finalMapObj).forEach(([fileName, mappedData]) => {
                if (mappedData && typeof mappedData === 'object') {
                    const allFields = Object.entries(mappedData).map(([k, v]) => `${k}: ${v}`).join(', ');
                    console.log(`Final mapped fields for file "${fileName}": { ${allFields} }`);
                }
            });
            
        } catch (error) {
            console.error('Error processing files:', error);
            this.showToast('Error', 'Failed to process files: ' + error.message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // Helper method to convert file to base64
    fileToBase64(file) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.readAsDataURL(file);
            reader.onload = () => {
                const base64 = reader.result.split(',')[1]; // Remove data:application/pdf;base64, prefix
                resolve(base64);
            };
            reader.onerror = error => reject(error);
        });
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
}