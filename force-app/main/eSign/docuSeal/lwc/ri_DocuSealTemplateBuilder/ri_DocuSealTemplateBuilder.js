import { LightningElement, wire, track, api } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import generateJWT from '@salesforce/apex/RI_DocuSealTemplatePDFController.generateJWT';
import docusealScript from '@salesforce/resourceUrl/DocusealTemplateBuilder';
import eventPathFix from '@salesforce/resourceUrl/DocusealEventPathFix';
import createSubmission from '@salesforce/apex/RI_DocuSealService.createSubmissions';
import getSynergyToken from "@salesforce/apex/RI_DocumentUploadController.getSynergyToken";
import getSynergyUrlforUpload from "@salesforce/apex/RI_DocuSealTemplatePDFController.getSynergyUrlforUpload";
import getEnvironmentName from "@salesforce/apex/RI_EnvironmentUtils.getEnvironmentName";
import getDocumentMapperForCustomer from '@salesforce/apex/RI_DocumentMapperController.getDocumentMapperForCustomer';
import getGenCode from '@salesforce/apex/RI_VDocAPIService.getGenCode';
import ESIGN_SUBMISSION_OBJECT from '@salesforce/schema/ESign_Submission__c';
import DOCUMENT_TYPE_FIELD from '@salesforce/schema/ESign_Submission__c.Document_Type__c';

import POLICY_NAME_FIELD from "@salesforce/schema/VRNA__Policy__c.Name";
import POLICY_ACCOUNT_EMAIL_FIELD from "@salesforce/schema/VRNA__Policy__c.VRNA__Account__r.VRNA__Email__c";
import POLICY_ACCOUNT_PHONE_FIELD from "@salesforce/schema/VRNA__Policy__c.VRNA__Account__r.Phone";
import POLICY_DEPARTMENT_FIELD from "@salesforce/schema/VRNA__Policy__c.VRNA__Department__c";
import POLICY_TYPE_FIELD from "@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c";

import Id from '@salesforce/user/Id';
import userEmailFIELD from '@salesforce/schema/User.Email';
import userNameFIELD from '@salesforce/schema/User.Name';
import { logInteraction } from 'c/ri_PolicyPipelineUtils';

export default class RiDocuSealTemplateBuilder extends LightningElement {
    @api folderName;
    @api recordId;
    @api objectApiName;
    @api preselectedDocumentType; // Document type to pre-select and disable dropdown
    @api disableDocumentTypeSelection = false; // Whether to disable the document type dropdown

    currentUserEmail = '';
    currentUserName = '';

    @track documentUrl;
    @track templateId;
    @track isLoading = false;
    @track documentType = 'NA'; // Stores the code (VDocs_GenCode__c)
    @track documentTypeLabel = ''; // Stores the label (Document_Label__c)
    @track selectedDocumentType;
    @track error;
    @track jwtToken;
    @track hasScriptLoaded = false;
    @track isModalOpen = false;
    @track defaultRecordTypeId;

    @track relatedRecordName;
    @track signerName ='';
    @track signerEmail ='';
    @track signerPhone ='';
    @track customerPortalUrl;
    @track documentTypeOptions = [];
    @track departmentType;
    @track policyType;

    // DocuSeal generates page-preview images asynchronously; opening the builder before they are
    // ready leaves pages blank (the builder requests a fallback URL that 404s). Wait briefly for the
    // previews before opening. DocuSeal caps generation at 16 pages, so larger documents never fully
    // complete - we just open after a short wait.
    DOCUSEAL_BASE_URL = 'https://docuseal.com';
    PREVIEW_POLL_INTERVAL_MS = 1500;
    PREVIEW_MAX_WAIT_MS = 12000; // open regardless after this; must exceed the ~10s preview generation for <=16-page docs

    get isFileInputDisabled() {
        return !this.documentType || this.documentType === 'NA';
    }

    @wire(getObjectInfo, { objectApiName: '$folderName' })
    relatedObjectInfo;

    @wire(getRecord,{ recordId: '$recordId',
        fields: [POLICY_NAME_FIELD, POLICY_ACCOUNT_EMAIL_FIELD, POLICY_ACCOUNT_PHONE_FIELD, POLICY_DEPARTMENT_FIELD, POLICY_TYPE_FIELD] })
    relatedPolicyRecord({ error, data }) {
        if (data) {
            this.relatedRecordName = data.fields.Name.value;
            this.signerName = this.relatedRecordName.split(' -')[0];
            this.signerEmail = data.fields.VRNA__Account__r.value.fields.VRNA__Email__c.value;
            this.signerPhone = this.getFormattedPhoneNumber(data.fields.VRNA__Account__r.value.fields.Phone.value);
            this.departmentType = data.fields.VRNA__Department__c?.value;
            this.policyType = data.fields.VRNA__Policy_Type__c?.value;
        } else if (error) {
            this.error = error;
            console.error('@@Error fetching related record:', error);
        }
    }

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

    @wire(getRecord, { recordId: Id, fields: [userEmailFIELD, userNameFIELD]})
    currentUserInfo({error, data}) {
        if (data) {
            this.currentUserEmail = data.fields.Email.value;
            this.currentUserName = data.fields.Name.value;
        } else if (error) {
            this.error = error ;
        }
    }

    @wire(getObjectInfo, { objectApiName: ESIGN_SUBMISSION_OBJECT })
    submissionObjectInfo({ data, error }) {
        if (data) {
            this.defaultRecordTypeId = data.defaultRecordTypeId;
        } else if (error) {
            this.error = error;
            console.error('@@Error fetching object info:', error);
        }
    }

    // Get document types from VDocs GenCodes
    @wire(getGenCode)
    wiredGenCodes({ error, data }) {
        if (data && data.codes) {
            // Map GenCodes to combobox options (code as value, description as label)
            this.documentTypeOptions = Object.keys(data.codes)
                .map(code => ({
                    label: data.codes[code],
                    value: code
                }))
                .sort((a, b) => a.label.localeCompare(b.label)); // Sort alphabetically by label

            // If preselected document type is provided, set it
            if (this.preselectedDocumentType && this.documentTypeOptions.length > 0) {
                const preselectedOption = this.documentTypeOptions.find(opt => 
                    opt.value === this.preselectedDocumentType || opt.label === this.preselectedDocumentType
                );
                
                if (preselectedOption) {
                    this.selectedDocumentType = preselectedOption.value;
                    this.documentType = preselectedOption.value;
                    this.documentTypeLabel = preselectedOption.label; // Store the label
                }
            }
        } else if (error) {
            console.error('Error fetching GenCodes:', error);
            this.error = error;
        }
    }

    // Get document mappers for e-sign document types
    // @wire(getDocumentMapperForCustomer, {
    //     sObjectType: '$objectApiName',
    //     departmentType: '$departmentType',
    //     policyType: '$policyType'
    // })
    // wiredDocumentMappers({ error, data }) {
    //     if (data) {
    //         // Filter to only include document mappers where Esign_Requested__c = true
    //         const esignMappers = data.filter(mapper => mapper.Esign_Requested__c === true);
            
    //         // Create options for the combobox - using VDocs_GenCode__c as value
    //         this.documentTypeOptions = esignMappers.map(mapper => ({
    //             label: mapper.Document_Label__c,
    //             value: mapper.VDocs_GenCode__c
    //         }));

    //         // If preselected document type is provided, set it
    //         // preselectedDocumentType could be either Document_Label__c or VDocs_GenCode__c
    //         if (this.preselectedDocumentType && this.documentTypeOptions.length > 0) {
    //             // First try to match by value (GenCode)
    //             let preselectedOption = this.documentTypeOptions.find(opt => opt.value === this.preselectedDocumentType);
                
    //             // If not found, try to match by label (Document_Label__c)
    //             if (!preselectedOption) {
    //                 preselectedOption = this.documentTypeOptions.find(opt => opt.label === this.preselectedDocumentType);
    //             }
                
    //             if (preselectedOption) {
    //                 this.selectedDocumentType = preselectedOption.value; // Use GenCode as value
    //                 this.documentType = preselectedOption.value; // Use GenCode for documentType
    //                 this.documentTypeLabel = preselectedOption.label; // Store the label
    //             }
    //         }
    //     } else if (error) {
    //         console.error('Error fetching document mappers:', error);
    //         this.error = error;
    //     }
    // }

    // Handle preselected document type
    connectedCallback() {
        // Don't set here - wait for document mappers to load in wiredDocumentMappers
    }

    // Watch for changes to preselectedDocumentType
    renderedCallback() {
        // Handle preselection after document mappers are loaded
        if (this.preselectedDocumentType && this.documentTypeOptions && this.documentTypeOptions.length > 0) {
            // Try to match by value (GenCode) first
            let preselectedOption = this.documentTypeOptions.find(opt => opt.value === this.preselectedDocumentType);
            
            // If not found, try to match by label (Document_Label__c)
            if (!preselectedOption) {
                preselectedOption = this.documentTypeOptions.find(opt => opt.label === this.preselectedDocumentType);
            }
            
            if (preselectedOption && this.selectedDocumentType !== preselectedOption.value) {
                this.selectedDocumentType = preselectedOption.value;
                this.documentType = preselectedOption.value;
                this.documentTypeLabel = preselectedOption.label;
            }
        }
    }

    handleFileChange(event) {
        const file = event.target.files[0];
        const maxSize = 50 * 1024 * 1024; //50 MB Limit

        if (file.size > maxSize) {
            this.showToast('Error', 'Selected file exceeds the allowed limit (50MB)', 'error');
            return;
        }

        this.isLoading = true;
        this.error = null;

        const reader = new FileReader();
        reader.onload = () => {
            // Use label for display, fall back to GenCode if label not available
            const docTypeForTemplate = this.documentType === 'Multiple' 
                ? file.name.split('.')[0] 
                : (this.documentTypeLabel || this.documentType);
            this.uploadFileToAPI(
                this.recordId,
                this.signerName,
                docTypeForTemplate,
                file);
        };
        reader.onerror = () => {
            this.showToast('Error', 'Error reading file', 'error');
            this.isLoading = false;
        };
        reader.readAsDataURL(file);
    }

    handleDocumentTypeChange(event) {
        // Don't allow changes if document type selection is disabled
        if (this.disableDocumentTypeSelection) {
            return;
        }
        this.selectedDocumentType = event.detail.value;
        this.documentType = event.detail.value;
        
        // Find and store the label for the selected document type
        const selectedOption = this.documentTypeOptions.find(opt => opt.value === event.detail.value);
        if (selectedOption) {
            this.documentTypeLabel = selectedOption.label;
        }
    }

    handleSignerEmailChange(event){
        this.signerEmail = event.target.value;
    }

    handleSignerPhoneChange(event){
        this.signerPhone = event.target.value;
    }

    async uploadFileToAPI(parentID, templateName, fileName, file) {
        try {

            //Getting the synergy token
            const token = await getSynergyToken();
			console.log('Got Synergy Token: ', token!=null);

            // Get upload URL
            const url = await getSynergyUrlforUpload();

            //Building the request for Synergy endpoint
            const myHeaders = new Headers();
			myHeaders.append("Authorization", "Bearer " + token);


            const requestBody = JSON.stringify({
                parentId: parentID,
                templateName : templateName,
                fileName : fileName
            });

            const formData = new FormData();
			formData.append('file', file);
			formData.append("uploadRequest", requestBody);

            // Configure request options
            const requestOptions = {
				method: "POST",
				headers: myHeaders,
				body: formData,
				redirect: "follow"
			};

            //Calling the endpoint
            const response = await fetch(url, requestOptions);
            //response status and success status checking
			if (!response.ok) {
				this.isError = true;
                this.isLoading = false;
				throw new Error(`Upload Failed HTTP status : ${response.status}`);
			}
            const responseData = await response.json();
            console.log(responseData);
            this.documentUrl = responseData?.documents?.[0]?.url;
            this.templateId = responseData?.id;
            if (this.templateId) {
                // Keep the spinner up and wait for DocuSeal to finish generating every page preview
                // before opening the builder, so no page renders blank.
                await this.waitForPreviewsReady();
                this.openModal();
            } else {
                this.isLoading = false;
            }
        } catch (error) {
            console.error('@@Error uploading file:', JSON.stringify(error));
            this.error = error.message;
        } finally {
            this.isLoading = false;
        }
    }
    /**
     * Loads (once) a tiny main-realm script that neutralizes the legacy, non-standard Event.path.
     * DocuSeal builder.js's upload handler destructures `event.path` and Salesforce's synthetic
     * shadow DOM populates it with a node array, breaking the in-builder document upload.
     * Loaded as a <script> so it runs in the same (main) realm as builder.js, where it can affect
     * the events the builder reads.
     */
    loadEventPathFix() {
        if (this.eventPathPatchLoaded) {
            return;
        }
        this.eventPathPatchLoaded = true;
        const patch = document.createElement('script');
        patch.src = eventPathFix;
        patch.onerror = () => {
            this.eventPathPatchLoaded = false; // allow a retry on next open
            console.warn('@@Failed to load DocuSeal event.path fix.');
        };
        document.head.appendChild(patch);
    }


    /**
     * Briefly polls DocuSeal until all page previews for the uploaded document are generated, then
     * opens the builder. Opens regardless after a short window (DocuSeal caps generation at 16 pages,
     * so larger docs never complete). Fails open on error so we never block the user.
     */
    async waitForPreviewsReady() {
        if (!this.templateId) {
            return;
        }
        let token;
        try {
            token = await this.getEmbedToken();
        } catch (error) {
            console.error('@@Error generating embed token for preview poll:', error);
            return; // fail open
        }
        if (!token) {
            return;
        }

        const deadline = Date.now() + this.PREVIEW_MAX_WAIT_MS;
        while (Date.now() < deadline) {
            let ready;
            try {
                ready = await this.arePreviewsReady(token);
            } catch (error) {
                console.error('@@Error checking preview readiness:', error);
                return; // fail open - don't block the user on a polling failure
            }
            if (ready) {
                return;
            }
            if (Date.now() + this.PREVIEW_POLL_INTERVAL_MS >= deadline) {
                break; // don't sleep past the give-up window
            }
            await this.delay(this.PREVIEW_POLL_INTERVAL_MS);
        }
    }

    /**
     * Returns true once DocuSeal has generated a DISTINCT preview image for every page of every
     * document. Distinct page index (parseInt(filename)) - not array length - is the correct measure:
     * DocuSeal can return a duplicated preview filename, which would otherwise look complete while a
     * page is still missing. We require full page coverage (NOT a hardcoded 16) so this stays correct
     * on any DocuSeal account; the wait window in the caller bounds documents that exceed an account's
     * generation cap.
     * @returns {Promise<boolean>}
     */
    async arePreviewsReady(token) {
        const response = await fetch(`${this.DOCUSEAL_BASE_URL}/embed/templates/${this.templateId}`, {
            method: 'GET',
            headers: { 'X-Embed-Token': token }
        });
        if (!response.ok) {
            throw new Error(`Preview status HTTP ${response.status}`);
        }
        const data = await response.json();
        const documents = Array.isArray(data?.documents) ? data.documents : [];
        if (documents.length === 0) {
            return false; // template not processed yet
        }
        return documents.every((doc) => {
            const pageCount = doc?.metadata?.pdf?.number_of_pages;
            if (!pageCount) {
                return false; // page count not recorded yet
            }
            const distinctPages = new Set(
                (Array.isArray(doc?.preview_images) ? doc.preview_images : [])
                    .map((p) => parseInt(p?.filename, 10))
                    .filter((n) => !Number.isNaN(n))
            );
            return distinctPages.size >= pageCount;
        });
    }

    /**
     * Generates (once) and caches the DocuSeal embed JWT, reused for both the readiness poll and the
     * builder element's data-token.
     */
    async getEmbedToken() {
        if (!this.jwtToken) {
            this.jwtToken = await generateJWT({
                submissionBody: {
                    'integration_email': this.currentUserEmail,
                    'name': this.documentType,
                    'template_id': this.templateId
                }
            });
        }
        return this.jwtToken;
    }

    delay(ms) {
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        return new Promise((resolve) => setTimeout(resolve, ms));
    }

    async loadDocusealBuilder() {
        try {
            try{
                this.jwtToken = await this.getEmbedToken();
            } catch (error) {
                console.error('@@Error generating JWT:', error);
                this.jwtToken = null;
            }
            // Load the builder script if not already loaded
            if (this.jwtToken) {
                this.loadEventPathFix(); // neutralize legacy event.path so builder uploads work
                const script = document.createElement('script');
                script.src = docusealScript;
                script.onload = () => {
                    this.createBuilderElement();
                    this.hasScriptLoaded = true;
                };
                script.onerror = () => {
                    this.error = '@@Failed to load DocuSeal builder script.';
                };
                document.head.appendChild(script);
            }
        } catch (error) {
            console.error('@@Error loading builder script:', error);
            this.error = error.message;
            this.closeModal();
        }
    }

    createBuilderElement() {
        // Create the docuseal-builder element
        const recipients = JSON.stringify([{
            "role": "Recipient",
            "name": this.signerName,
            "email": this.signerEmail,
            "phone": this.signerPhone,
            "external_id": this.recordId
        }]);

        const subject = this.getEmailSubject();
        const body = this.getEmailBody();

        const builder = document.createElement('docuseal-builder');
        builder.setAttribute('data-token', this.jwtToken);
        builder.setAttribute('data-with-sign-yourself-button', 'false');
        builder.setAttribute('data-submitters', recipients);
        builder.setAttribute('data-email', this.signerEmail);
        
        // Enable upload button for Multiple document type (case-insensitive check)
        const withUploadButton = this.documentType && this.documentType.toLowerCase() === 'multiple';
        console.log('@@Setting data-with-upload-button:', withUploadButton, 'documentType:', this.documentType);
        builder.setAttribute('data-with-upload-button', withUploadButton ? 'true' : 'false');
        
        if (subject != '')
            builder.setAttribute('data-email-subject', subject);
        if (body != '')
            builder.setAttribute('data-email-body', body);
        builder.addEventListener('send', (e) => {
            this.handleSignerClose(e.detail, e.detail.submitters[0].status == 'sent',e.detail.error );
            this.sendButtonLog();
        });

        // Append to the container
        const container = this.template.querySelector('.builder-container');
        container.innerHTML = ''; // Clear previous content
        container.appendChild(builder);
    }

    sendButtonLog() {
        const segments = window.location.pathname.split('/');
        logInteraction({ actionName: 'E-Sign Request Sent', apiPath: segments[3], description: 'E-Sign Request Sent.', policyId: this.recordId });
    }

    getEmailSubject(){
        try{
            const docTypeDisplay = this.documentTypeLabel || this.documentType;
            const subject = this.currentUserName +
                ' has sent you a ' +
                docTypeDisplay +
                ' for signing';
            return subject;
        }
        catch(error){
            console.error('@@Error getting email subject:', error);
            return '';
        }
    }

    getEmailBody(){
        try{
            const docTypeDisplay = this.documentTypeLabel || this.documentType;
            const body =
                'Hi {{submitter.first_name}},\n\n'+
                'You have been invited to sign the ' +
                docTypeDisplay + ' by '+
                this.currentUserName.split(' ')[0] +
                ', your insurance agent at {{account.name}}.\n\n' +
                `Please review and sign [here](${this.customerPortalUrl}/app/action-page/submission/{submitter.slug}). \n\n` +
                'Feel free to contact us by replying to this email if you have any questions.\n\n' +
                'Thanks,\n' +
                this.currentUserName;
            return body;
        }
        catch(error){
            console.error('@@Error getting email body:', JSON.stringify(error));
            return '';
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant })
        );
    }

    async logSubmission(submissionDetails){
        try{

            submissionDetails.submitters[0].phone = this.signerPhone;
            submissionDetails.submitters[0].name = this.signerName;

            const result = await createSubmission({
                submissionId:   submissionDetails.id,
                templateName:   submissionDetails.template.name,
                externalId:     this.recordId,
                documentType:   this.documentTypeLabel || this.documentType,
                submitters:     JSON.stringify(submissionDetails.submitters)}
            );
            if (result) console.log('@@Submission logged successfully');
        }
        catch(error){
            console.error('@@Error logging submission:', error);
            this.showToast('@@Error','Error logging eSign request',
                'error.message', error? error.message : 'Error occurred while logging the request. Please try again.');
        }
    }
    handleSignerClose(details, success = false, error = null) {
        console.log('@@handleSignerClose called', { success, details, error });
        
        if(success){
            // Set loading state to show spinner
            this.isLoading = true;
            
            // Extract submission ID - check multiple possible locations
            const submissionId = details.id || details.submission_id || details.submissionId;
            console.log('@@Extracted submission ID:', submissionId, 'from details:', JSON.stringify(details));
            
            // For Multiple document type, extract template information if available
            // DocuSeal may include template array with names when multiple documents are uploaded
            let templateNames = [];
            if (this.documentType === 'Multiple' && details.template) {
                // If template has a name, it might be a single template
                if (details.template.name) {
                    templateNames.push(details.template.name);
                }
                // Check if there are multiple templates in the details
                if (details.templates && Array.isArray(details.templates)) {
                    templateNames = details.templates.map(t => t.name);
                }
            }
            
            console.log('@@Template names for Multiple:', templateNames);
            
            // Don't show toast here - parent will show a single message after all processes complete
            // this.logSubmission(details);
            
            // Dispatch event to parent to notify e-sign was created
            // Parent will handle closing modal after all processes are done
            const event = new CustomEvent('onesignrequested', {
                bubbles: true,
                composed: true,
                detail: {
                    success: true,
                    documentType: this.documentType, // Keep code in event
                    documentTypeLabel: this.documentTypeLabel, // Include label in event
                    submissionId: submissionId,
                    templateNames: templateNames.length > 0 ? templateNames : null, // Pass template names for Multiple
                    recipientEmail: details.submitters && details.submitters[0] ? details.submitters[0].email : null
                }
            });
            
            console.log('@@Dispatching onesignrequested event:', event.detail);
            this.dispatchEvent(event);
            
            // Fallback: Close modal after 10 seconds if parent doesn't handle it
            setTimeout(() => {
                if (this.isModalOpen) {
                    console.warn('@@Fallback: Closing modal after timeout');
                    this.closeModal();
                }
            }, 10000);
            
            // Don't close modal here - parent will close it after processing
            // Loading will continue until parent calls closeModal()
        }
        else{
            this.isLoading = false; // Stop loading on error
            this.showToast('Error','eSign request failed',
                'error.message', error? error.message : 'Error occurred while sending the request. Please try again.');
            
            // Dispatch event to parent to notify e-sign failed
            this.dispatchEvent(new CustomEvent('onesignrequested', {
                bubbles: true,
                composed: true,
                detail: {
                    success: false,
                    error: error || 'E-sign request failed'
                }
            }));
            
            // Close modal on error
            this.closeModal();
        }
    }

    openModal() {
        this.isModalOpen = true;
        this.loadDocusealBuilder(); // Load the builder when the modal opens
    }

    @api
    closeModal() {
        this.isLoading = false; // Stop loading when modal closes
        this.isModalOpen = false;
        this.jwtToken = null;
        this.hasScriptLoaded = false; // Reset script load status
        this.documentType = 'NA';
        this.documentTypeLabel = '';
        this.selectedDocumentType = '';
        // Reset the file input
        const fileInput = this.template.querySelector('lightning-input[type="file"]');
        if (fileInput) {
            fileInput.value = '';
        }
        this.template.querySelectorAll('lightning-input-field').forEach(field => field.reset());
        const container = this.template.querySelector('.builder-container');
        if (container) {
            container.innerHTML = ''; // Clear the builder content
        }
    }
}