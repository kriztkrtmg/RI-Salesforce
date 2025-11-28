import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getRecord } from 'lightning/uiRecordApi';
import generateJWT from '@salesforce/apex/RI_DocuSealTemplatePDFController.generateJWT';
import docusealScript from '@salesforce/resourceUrl/DocusealTemplateBuilder';
import createSubmission from '@salesforce/apex/RI_DocuSealService.createSubmissions';
import getSynergyToken from "@salesforce/apex/RI_DocumentUploadController.getSynergyToken";
import getSynergyUrlforUpload from "@salesforce/apex/RI_DocuSealTemplatePDFController.getSynergyUrlforUpload";
import getEnvironmentName from "@salesforce/apex/RI_EnvironmentUtils.getEnvironmentName";

// User fields
import Id from '@salesforce/user/Id';
import userEmailField from '@salesforce/schema/User.Email';
import userNameField from '@salesforce/schema/User.Name';

export default class RiComplianceDocumentsESign extends LightningElement {
    @api recordId; // Policy record ID
    @api objectApiName; // Object API name (should be VRNA__Policy__c)
    @api documentType; // Document type passed from parent component

    @track isModalOpen = false;
    @track isLoading = false;
    @track error = null;
    @track jwtToken;
    @track hasScriptLoaded = false;
    @track templateId;
    @track documentUrl;

    // Account details
    @track signerName = '';
    @track signerEmail = '';
    @track signerPhone = '';

    // Current user details
    @track currentUserEmail = '';
    @track currentUserName = '';
    @track customerPortalUrl;


    // Handle file selection
    handleFileChange(event) {
        const file = event.target.files[0];
        if (file) {
            const maxSize = 50 * 1024 * 1024; // 50 MB limit

            if (file.size > maxSize) {
                this.showToast('Error', 'Selected file exceeds the allowed limit (50MB)', 'error');
                return;
            }

            // Start processing immediately
            this.handleSendESignRequest(file);
        }

        // Reset the input so the same file can be selected again
        event.target.value = '';
    }

    // Handle e-sign request (called automatically when file is selected)
    handleSendESignRequest(file) {
        if (!file) {
            this.showToast('Error', 'No file selected', 'error');
            return;
        }

        if (!this.documentType) {
            this.showToast('Error', 'Document type is missing', 'error');
            console.error('@@ Document type is missing:', this.documentType);
            return;
        }

        if (!this.signerEmail) {
            this.showToast('Error', 'Client email address is required', 'error');
            return;
        }

        this.isModalOpen = true;
        this.uploadFileToAPI(file);
    }

    // Wire service to get account details from policy
    @wire(getRecord, {
        recordId: '$recordId',
        fields: [
            'VRNA__Policy__c.VRNA__Account__r.VRNA__Email__c',
            'VRNA__Policy__c.VRNA__Account__r.Phone',
            'VRNA__Policy__c.VRNA__Account__r.Name'
        ]
    })
    wiredPolicyRecord({ error, data }) {
        if (data) {
            const accountFields = data?.fields?.VRNA__Account__r?.value?.fields || {};
            this.signerName = accountFields?.Name?.value || '';
            this.signerEmail = accountFields?.VRNA__Email__c?.value || '';
            this.signerPhone = this.getFormattedPhoneNumber(accountFields?.Phone?.value);
        } else if (error) {
            this.error = error;
            console.error('Error fetching policy record:', error);
        }
    }

    // Wire service to get current user info
    @wire(getRecord, { recordId: Id, fields: [userEmailField, userNameField]})
    currentUserInfo({error, data}) {
        if (data) {
            this.currentUserEmail = data.fields.Email.value;
            this.currentUserName = data.fields.Name.value;
        } else if (error) {
            this.error = error;
        }
    }

    // Format phone number for DocuSeal
    getFormattedPhoneNumber(phoneNumber) {
        if (!phoneNumber) return '';
        const cleanNumber = phoneNumber.replace(/\D/g, '');
        return cleanNumber.startsWith('+1') ? cleanNumber : '+1' + cleanNumber;
    }

    getCustomerPortalUrl(envName) {
        switch(envName){
            case 'production':
                return 'https://customer.renegadeinsurance.com';
            case 'qa':
                return 'https://qa-customer.renegadeinsurance.com';
            default:
                return 'https://qa-customer.renegadeinsurance.com';
        }
    }

    @wire(getEnvironmentName)
    wiredEnvironmentName({ error, data }) {
        if (data) {
            this.customerPortalUrl = this.getCustomerPortalUrl(data);
        } else if (error) {
            console.error('Error loading environment name:', error);
            this.customerPortalUrl = 'https://customer.renegadeinsurance.com';
        }
    }

    // Upload file to Synergy API
    async uploadFileToAPI(file) {
        try {
            this.isLoading = true;
            this.error = null;

            // Get Synergy token
            const token = await getSynergyToken();
            if (!token) {
                throw new Error('Failed to get Synergy token');
            }

            // Get upload URL
            const url = await getSynergyUrlforUpload();
            if (!url) {
                throw new Error('Failed to get upload URL');
            }

            // Prepare request body
            const requestBody = JSON.stringify({
                parentId: this.recordId,
                templateName: this.documentType,
                fileName: file.name
            });

            // Create form data
            const formData = new FormData();
            formData.append('file', file);
            formData.append('uploadRequest', requestBody);

            // Configure request options
            const requestOptions = {
                method: 'POST',
                headers: {
                    'Authorization': `Bearer ${token}`
                },
                body: formData,
                redirect: 'follow'
            };

            // Upload file
            const response = await fetch(url, requestOptions);
            if (!response.ok) {
                throw new Error(`Upload failed with status: ${response.status}`);
            }

            const responseData = await response.json();
            this.documentUrl = responseData?.documents?.[0]?.url;
            this.templateId = responseData?.id;

            if (this.templateId) {
                await this.loadDocusealBuilder();
            } else {
                throw new Error('No template ID received from upload');
            }

        } catch (error) {
            console.error('Error uploading file:', error);
            this.error = error.message;
            this.showToast('Error', `Upload failed: ${error.message}`, 'error');
            this.closeModal();
        } finally {
            this.isLoading = false;
        }
    }

    // Load DocuSeal builder
    async loadDocusealBuilder() {
        try {
            // Generate JWT token
            this.jwtToken = await generateJWT({
                submissionBody: {
                    'integration_email': this.currentUserEmail,
                    'name': this.documentType,
                    'template_id': this.templateId
                }
            });

            if (!this.jwtToken) {
                throw new Error('Failed to generate JWT token');
            }

            // Load DocuSeal script
            const script = document.createElement('script');
            script.src = docusealScript;
            script.onload = () => {
                this.createBuilderElement();
                this.hasScriptLoaded = true;
            };
            script.onerror = () => {
                throw new Error('Failed to load DocuSeal builder script');
            };

            document.head.appendChild(script);

        } catch (error) {
            console.error('Error loading DocuSeal builder:', error);
            this.error = error.message;
            this.showToast('Error', `Failed to load e-sign builder: ${error.message}`, 'error');
            this.closeModal();
        }
    }

    // Create DocuSeal builder element
    createBuilderElement() {
        try {
            // Prepare recipients
            const recipients = JSON.stringify([{
                role: 'Recipient',
                name: this.signerName,
                email: this.signerEmail,
                phone: this.signerPhone,
                external_id: this.recordId
            }]);

            // Get email subject and body
            const subject = this.getEmailSubject();
            const body = this.getEmailBody();

            // Create builder element
            const builder = document.createElement('docuseal-builder');
            builder.setAttribute('data-token', this.jwtToken);
            builder.setAttribute('data-with-sign-yourself-button', false);
            builder.setAttribute('data-submitters', recipients);
            builder.setAttribute('data-email', this.signerEmail);
            builder.setAttribute('data-with-upload-button', false);

            if (subject) {
                builder.setAttribute('data-email-subject', subject);
            }
            if (body) {
                builder.setAttribute('data-email-body', body);
            }

            // Add event listeners
            builder.addEventListener('send', (e) => {
                this.handleSignerClose(e.detail, e.detail.submitters[0].status === 'sent', e.detail.error);
            });

            // Append to container
            const container = this.template.querySelector('.builder-container');
            if (container) {
                container.innerHTML = '';
                container.appendChild(builder);
            }

        } catch (error) {
            console.error('Error creating builder element:', error);
            this.showToast('Error', 'Failed to create e-sign builder', 'error');
            this.closeModal();
        }
    }

    // Generate email subject
    getEmailSubject() {
        try {
            return `${this.signerName}, ${this.currentUserName} has sent you a ${this.documentType} for signing`;
        } catch (error) {
            console.error('Error generating email subject:', error);
            return '';
        }
    }

    // Generate email body
    getEmailBody() {
        try {
            return `Hi {{submitter.first_name}},\n\n` +
                   `You have been invited to sign the ${this.documentType} by ${this.currentUserName.split(' ')[0]}, your insurance agent at {{account.name}}.\n` +
                   `Please review and sign [here](${this.customerPortalUrl}/app/action-page/submission/{submitter.slug}).\n` +
                   `Feel free to contact us by replying to this email if you have any questions.\n\n` +
                   `Thanks,\n` +
                   `${this.currentUserName}`;
        } catch (error) {
            console.error('Error generating email body:', error);
            return '';
        }
    }

    // Handle signer close event
    async handleSignerClose(details, success = false, error = null) {
        if (success) {
            // Log submission
            console.log('@@Submission will be logged via webhook: ' + details.id);
            // await this.logSubmission(details);

            // Dispatch event to parent to update document status
            this.dispatchEvent(new CustomEvent('esignrequested', {
                detail: {
                    success: true,
                    documentType: this.documentType,
                    submissionId: details.id,
                    recipientEmail: details.submitters[0].email
                }
            }));

            this.closeModal();
        } else {
            this.showToast('Error', 'E-sign request failed', 'error');
            this.dispatchEvent(new CustomEvent('esignrequested', {
                detail: {
                    success: false,
                    error: error || 'E-sign request failed'
                }
            }));

            this.closeModal();
        }
    }

    // Log submission to Salesforce
    async logSubmission(submissionDetails) {
        try {
            // Update submitter details
            if (submissionDetails?.submitters?.length > 0) {
                submissionDetails.submitters[0].phone = this.signerPhone;
                submissionDetails.submitters[0].name  = this.signerName;
            } else {
                console.error('No submitters found in submission details');
            }

            // Create submission record
            await createSubmission({
                submissionId: submissionDetails.id,
                templateName: submissionDetails.template.name,
                externalId: this.recordId,
                documentType: this.documentType,
                submitters: JSON.stringify(submissionDetails.submitters)
            });
        } catch (error) {
            console.error('Error logging submission:', error);
            this.showToast('Error', 'Error logging e-sign request', 'error');
        }
    }

    // Close modal
    closeModal() {
        this.isModalOpen = false;
        this.jwtToken = null;
        this.hasScriptLoaded = false;
        this.templateId = null;
        this.documentUrl = null;
        this.error = null;
        this.isLoading = false;

        // Clear file input
        const fileInput = this.template.querySelector('input[type="file"]');
        if (fileInput) {
            fileInput.value = '';
        }

        // Clear builder container
        const container = this.template.querySelector('.builder-container');
        if (container) {
            container.innerHTML = '';
        }
    }

    // Show toast notification
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant })
        );
    }
}
