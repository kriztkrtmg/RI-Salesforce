/**
 * @description Lightning Web Component for handling DocuSeal document submissions.
 * This component manages the process of creating and submitting documents for e-signature
 * through the DocuSeal service. It handles template selection, submitter management,
 * and document preview functionality.
 * 
 * @example
 * <c-ri-docu-seal-submission-handler
 *   record-id={recordId}
 *   object-api-name={objectApiName}
 *   folder-name={folderName}
 *   widget-title={widgetTitle}
 *   widget-icon={widgetIcon}>
 * </c-ri-docu-seal-submission-handler>
 */
import { LightningElement, track, wire, api } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import createSubmission from '@salesforce/apex/RI_DocuSealSubmissionController.createSubmission';
import getTemplates from '@salesforce/apex/RI_DocuSealTemplateController.getTemplates';
import createSubmissions from '@salesforce/apex/RI_DocuSealService.createSubmissions';

import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import Id from '@salesforce/user/Id';
import userEmailFIELD from '@salesforce/schema/User.Email';
import userNameFIELD from '@salesforce/schema/User.Name';
import userPhoneFIELD from '@salesforce/schema/User.Phone';
import userMobilePhoneFIELD from '@salesforce/schema/User.MobilePhone'; 

export default class Ri_DocuSealSubmissionHandler extends LightningElement {
    @api recordId;
    @api objectApiName; // This will automatically get the current object's API name
    @api folderName; // This corresponds to the property we added in meta.xml
    @api widgetTitle; // This corresponds to the property we added in meta.xml
    @api widgetIcon; // This corresponds to the property we added in meta.xml

    @track selectedTemplate = null;
    @track templateOptions = [];
    @track submitters = [];
    @track submissionResponse = null
    @track disallowSubmission = true;
    @track previewImageUrl = null;
    @track previewPdfUrl = null;
    @track recipientName = '';
    @track recipientEmail = '';
    @track recipientPhone = '';
    @track fieldMappingsFromMetadata = {};
    @track policyNumber = '';
    @track agencyName ='';
    @track garagingAddress = '';
    @track recordFields = [];
    @track isLoading = false;

    currentUserEmail = '';
    currentUserName = '';
    currentUserPhone = '';
    msgBody = '';
    msgSubject = '';
    msgReplyTo = '';
    msgBccTo = '';

    /**
     * @description Initializes the component and updates record fields
     */
    connectedCallback() {
        this.updateRecordFields();
    }

    /**
     * @description Updates the record fields based on the object type
     * @returns {void}
     */
    @api
    updateRecordFields() {
        // Update the fields when object type changes
        if (this.objectApiName === 'Account') {
            this.recordFields = ['Account.Name', 'Account.Phone', 'Account.VRNA__Email__c'];
        } else if (this.objectApiName === 'VRNA__Policy__c') {
            this.recordFields = [
                'VRNA__Policy__c.VRNA__Account__r.Name',
                'VRNA__Policy__c.VRNA__Account__r.Phone',
                'VRNA__Policy__c.VRNA__Account__r.VRNA__Email__c',
                'VRNA__Policy__c.VRNA__Agency__c',
                'VRNA__Policy__c.VRNA__Policy_Number__c',
                'VRNA__Policy__c.VRNA__Account__r.BillingStreet',
                'VRNA__Policy__c.VRNA__Account__r.BillingCity',	
                'VRNA__Policy__c.VRNA__Account__r.BillingState',
                'VRNA__Policy__c.VRNA__Account__r.BillingCountry',
                'VRNA__Policy__c.VRNA__Account__r.BillingPostalCode'
            ];
        } else {
            this.recordFields = [];
        }
    }

    /**
     * @description Wire service to get the current record data
     * @param {Object} params - Parameters for the wire service
     * @param {string} params.recordId - The ID of the record to fetch
     * @param {Array} params.fields - The fields to retrieve
     */
    @wire(getRecord, { 
        recordId: '$recordId', 
        fields: '$recordFields'
    })
    objectRecord({error, data}) {
        if(data?.fields) {
            if(this.objectApiName === 'Account') {
                this.recipientEmail = data.fields.VRNA__Email__c?.value;
                this.recipientName = data.fields.Name?.value;
                this.recipientPhone = this.getFormattedPhoneNumber(data.fields.Phone?.value);
            } else if(this.objectApiName === 'VRNA__Policy__c') {
                // Get fields from related Account
                const accountFields = data.fields.VRNA__Account__r.value.fields;

                this.recipientEmail = accountFields?.VRNA__Email__c?.value;
                this.recipientName = accountFields?.Name?.value;
                this.recipientPhone = this.getFormattedPhoneNumber(accountFields?.Phone?.value);
                
                // Merge billing address fields into a comma-separated string
                const addressParts = [
                    accountFields?.BillingStreet?.value,
                    accountFields?.BillingCity?.value,
                    accountFields?.BillingState?.value,
                    accountFields?.BillingCountry?.value,
                    accountFields?.BillingPostalCode?.value
                ].filter(part => part); // Remove any undefined/null values
                
                this.garagingAddress = addressParts.join(', ');

                // Get Policy specific fields
                this.policyNumber = data.fields.VRNA__Policy_Number__c?.value;
                this.agencyName = data.fields.VRNA__Agency__c?.value;
            }
        }
        else if(error){
            console.error('Error fetching record:', error);
            this.error = error;
        }
    }

    /**
     * @description Wire service to get the current user's information
     * @param {Object} params - Parameters for the wire service
     * @param {string} params.recordId - The current user's ID
     * @param {Array} params.fields - The user fields to retrieve
     */
    @wire(getRecord, { recordId: Id, fields: [userEmailFIELD, userNameFIELD, userPhoneFIELD, userMobilePhoneFIELD]}) 
    currentUserInfo({error, data}) {
        if (data) {
            this.currentUserEmail = data.fields.Email.value;
            this.currentUserName = data.fields.Name.value;
            this.currentUserPhone = data.fields.Phone.value;
            this.currentUserMobilePhone = data.fields.MobilePhone.value;
            this.msgReplyTo = this.currentUserEmail;
            this.msgBccTo = this.currentUserEmail;
        } else if (error) {
            this.error = error ;
        }
    }
    
    /**
     * @description Wire service to get available templates
     * @param {Object} params - Parameters for the wire service
     * @param {string} params.folder - The folder name to get templates from
     */
    @wire(getTemplates, { folder: '$folderName' })
    wiredTemplates({ error, data }) {
        if (data) {
            this.templates = data;
            // Transform templates for the combobox
            this.templateOptions = data.map(template => ({
                label: template.name,
                value: template.id,
                submitters: template.submitters ? template.submitters.map(submitter => ({
                    role: submitter.name,
                    id: submitter.uuid,
                    fields: template.fields?.filter(field => field.submitter_uuid === submitter.uuid 
                        && (field.type === 'text' || field.type === 'date') ).map(field => ({
                      label: field.name,
                      type: field.type,
                      id: field.uuid,
                      submitterId: submitter.uuid,
                      required: field.required,
                      visible: (field.type != 'date')
                    })) || []
                  })) : [],
                  documents: template.documents ? template.documents.map(documents =>({
                    previewImageUrl: documents.preview_image_url,
                    previewPdfUrl:  documents?.url,
                    uuid: documents.uuid
                  })) : []
            }));
        } else if (error) {
            console.error('Error loading templates:', error);
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error Loading Templates',
                    message: error.body ? error.body.message : 'Unknown error',
                    variant: 'error'
                })
            );
        }
    }

    /**
     * @description Checks if there are no template options available
     * @returns {boolean} True if there are no template options
     */
    get templateOptionsEmpty() {
        return !this.templateOptions || this.templateOptions.length === 0;
    }

    /**
     * @description Filters out roles that don't have any visible fields
     * @returns {Array} Filtered list of submitters
     */
    get filteredSubmitters() {
        return this.submitters ? this.submitters.filter(submitter => 
            submitter.fields && 
            submitter.fields.length > 0 && 
            submitter.fields.some(field => field.visible)
        ) : [];
    }

    /**
     * @description Formats a phone number to include country code if needed
     * @param {string} phoneNumber - The phone number to format
     * @returns {string} Formatted phone number
     */
    getFormattedPhoneNumber(phoneNumber) {
        if (!phoneNumber) return '';
        const cleanNumber = phoneNumber.replace(/\D/g, '');
        return cleanNumber.startsWith('+1') ? cleanNumber : '+1' + cleanNumber;
    }

    /**
     * @description Shows the preview modal
     */
    handlePreview() {
        this.showPreviewModal = true;
    }

    /**
     * @description Updates the state of the submission button based on validation
     */
    updateSubmissionButtonState() {
        // Check if all required validations pass
        // Also disable if loading
        this.disallowSubmission = !this.validateInputs(false) || this.isLoading;
    }

    /**
     * @description Handles template selection change
     * @param {Event} event - The change event
     */
    handleTemplateChange(event) {
        this.selectedTemplate = event.detail.value;        
        // Get full template details
        const fullTemplateDetails = this.templateOptions.find(
            template => template.value === this.selectedTemplate
        );
        this.previewImageUrl = fullTemplateDetails.documents[0].previewImageUrl;
        this.previewPdfUrl = fullTemplateDetails.documents[0].previewPdfUrl;
        // Reset and prepare submitters based on template
        if (fullTemplateDetails.submitters) {
            // Success case: process submitters as usual
            this.submitters = fullTemplateDetails.submitters.map(submitter => ({
                uuid: submitter.uuid,
                name: this.recipientName,
                email: this.recipientEmail,
                phone: this.recipientPhone,
                role: submitter.role,
                fields: submitter.fields.map(field => ({
                    label: field.label,
                    id: field.id,
                    submitterId: submitter.id,
                    required: field.required,
                    visible: field.visible,
                    type: field.type
                })) || []
            }));
        } else {
            this.showToast('Loading Error'
                , `No template found for selected value ${this.selectedTemplate}`
                , 'error');
        }
        this.handlePolicyTemplateFields();
        this.updateSubmissionButtonState();
    }

    /**
     * @description Handles policy template fields specific to the current object
     */
    handlePolicyTemplateFields() {
        if(this.objectApiName === 'VRNA__Policy__c' 
            && this.folderName == 'Waivers') {
            this.submitters = this.submitters.map(submitter => ({
                ...submitter,
                fields: submitter.fields.map(field => {
                    let fieldValue = field.fieldValue;
                    if (field.label === 'Insured Name') {
                        fieldValue = this.recipientName;
                    } else if (field.label === 'Policy Number') {
                        fieldValue = this.policyNumber;
                    } else if (field.label === 'Agency Name') {
                        fieldValue = this.agencyName;
                    } else if (field.label === 'Garaging Address') {
                        fieldValue = this.garagingAddress;
                    } else if (field.label === 'DBA Name') {
                        fieldValue = this.recipientName;
                    } else if (field.label === 'Agent Email') {
                        fieldValue = this.currentUserEmail;
                    }
                    return {
                        ...field,
                        fieldValue
                    };
                })
            }));
        }
    }

    /**
     * @description Handles changes to submitter information
     * @param {Event} event - The change event
     */
    handleSubmitterChange(event) {
        const newValue = event.target.value;
        const index = parseInt(event.target.dataset.index, 10);
        const field = event.target.dataset.field;
    
        this.submitters = this.submitters.map((submitter, submitterIndex) => {
            if (submitterIndex === index) {
                // For top-level submitter fields (name, email, phone)
                if (['name', 'email', 'phone'].includes(field)) {
                    return {
                        ...submitter,
                        [field]: newValue
                    };
                }
                // For nested fields
                if (field === 'fieldValue') {
                    const fieldIndex = parseInt(event.target.dataset.fieldIndex, 10);
                    return {
                        ...submitter,
                        fields: submitter.fields.map((f, fIndex) => 
                            fIndex === fieldIndex 
                                ? { ...f, fieldValue: newValue }
                                : f
                        )
                    };
                }
            }
            return submitter;
        });

        // Update recipient fields and Recipient submitter
        if (['name', 'email', 'phone'].includes(field)) {
            if (field === 'name') {
                this.recipientName = newValue;
            } else if (field === 'email') {
                this.recipientEmail = newValue;
            } else if (field === 'phone') {
                this.recipientPhone = newValue;
            }

            // Update Recipient submitter with current recipient values
            this.submitters = this.submitters.map(submitter => {
                if (submitter.role === 'Recipient') {
                    return {
                        ...submitter,
                        name: this.recipientName,
                        email: this.recipientEmail,
                        phone: this.recipientPhone
                    };
                }
                return submitter;
            });
        }
        
        this.updateSubmissionButtonState();
        this.overrideDetails();
    }

    /**
     * @description Creates a new submission
     * @returns {Promise<void>}
     */
    async createSubmission() {
        if (!this.validateInputs(true)) {
            return;
        }

        this.isLoading = true; // Start loading
        this.overrideDetails();

        const submitterDetails = this.submitters.map(submitter => ({
            email: submitter.email,
            name: submitter.name,
            role: submitter.role,
            phone: submitter.phone,
            send_email: true,
            send_sms: (submitter.phone && submitter.phone.length > 10),
            fields: submitter.fields.map(field => ({
                name: field.label,
                description: 'string',
                default_value: field.fieldValue,
                readonly: field.readonly
            }))
        }));

        try {
            const result = await createSubmission({
                templateId: this.selectedTemplate,
                externalId: this.recordId,
                submitterDetails: submitterDetails,
                additionalConfig: { 
                    bcc_completed: this.msgBccTo,
                    reply_to: this.msgReplyTo,
                    order: (this.folderName == 'Waivers'? 'preserved': 'random'),
                    message: {
                        subject: this.msgSubject,
                        body: this.msgBody
                    }
                }
            });

            const parsedResult = JSON.parse(result)[0];
            const submissionId = parsedResult.id || parsedResult.submission_id || parsedResult.submissionId;
            
            // Create ESign_Submission__c records for all submitters (similar to eSign template builder)
            try {
                const templateOption = this.templateOptions.find(t => t.value === this.selectedTemplate);
                const templateName = templateOption ? templateOption.label : this.selectedTemplate;
                
                // Prepare submitters for createSubmissions
                const submitterDetailsForLogging = this.submitters.map(submitter => ({
                    id: submissionId,
                    name: submitter.name,
                    email: submitter.email,
                    phone: submitter.phone,
                    role: submitter.role || 'Recipient',
                    status: 'Sent',
                    sent_at: new Date().toISOString(),
                    slug: parsedResult.slug || parsedResult.link || ''
                }));
                
                await createSubmissions({
                    submissionId: submissionId,
                    templateName: templateName,
                    externalId: this.recordId,
                    documentType: this.folderName === 'Waivers' ? 'Waiver' : templateName,
                    submitters: JSON.stringify(submitterDetailsForLogging)
                });
            } catch (error) {
                console.error('Error creating ESign_Submission__c records:', error);
                // Continue even if submission logging fails
            }
            
            // If this is a waiver, dispatch event to parent to create document item
            if (this.folderName === 'Waivers') {
                const templateOption = this.templateOptions.find(t => t.value === this.selectedTemplate);
                this.dispatchEvent(new CustomEvent('waiverrequested', {
                    bubbles: true,
                    composed: true,
                    detail: {
                        success: true,
                        submissionId: submissionId,
                        templateName: templateOption ? templateOption.label : null
                    }
                }));
                // Don't reset form or show toast - parent will handle it
                // Keep loading state - parent will handle stopping it
                return;
            } else {
                // For non-waiver submissions, show toast as before
                this.isLoading = false; // Stop loading for non-waiver
                this.resetForm();
                this.showToast('Success', 
                    `eSign request ${parsedResult.status} successfully to ${parsedResult.email}`, 
                    'success'
                );
            }
            
        } catch (error) {
            this.isLoading = false; // Stop loading on error
            if (this.folderName === 'Waivers') {
                this.dispatchEvent(new CustomEvent('waiverrequested', {
                    detail: {
                        success: false,
                        error: error.body?.message || 'Waiver request failed'
                    }
                }));
            } else {
                this.resetForm();
                this.showToast('Error', error.body.message, 'error');
            }
        }
    }

    /**
     * @description Validates all inputs before submission
     * @param {boolean} showToasts - Whether to show validation error toasts
     * @returns {boolean} True if all validations pass
     */
    validateInputs(showToasts = true) {        
        let isValid = true;

        if (!this.selectedTemplate) {
            if (showToasts) {
                this.showToast('Validation Error', 'Template ID is required', 'error');
            }
            isValid = false;
        }

        if (!this.submitters || this.submitters.length === 0) {
            if (showToasts) {
                this.showToast('Validation Error', 'At least one submitter is required', 'error');
            }
            isValid = false;
        }

        for (let submitter of this.submitters || []) {
            if (!submitter.name || submitter.name.trim() === '' || !submitter.email || submitter.email.trim() === '') {
                if (showToasts) {
                    this.showToast('Validation Error', 'Name and email of submitters are required', 'error');
                }
                isValid = false;
            }

            if (!submitter.email || !/\S+@\S+\.\S+/.test(submitter.email)) {
                if (submitter.role == 'Agent') {
                    this.showToast('Validation Error', 'Your User profile has a missing or invalid email address', 'error');
                }
                else{
                    this.showToast('Validation Error', 'Invalid or missing email address for ' + submitter.role, 'error');
                }
                isValid = false;
            }
    
            if (!submitter.phone || !/^\+?[1-9]\d{1,14}$/.test(submitter.phone)) {
                if (submitter.role == 'Agent') {
                    this.showToast('SMS will not be sent', 'Your User profile has a missing or invalid phone number', 'warning');
                }
                else{
                    this.showToast('SMS will not be sent', 'Invalid or missing phone number for ' + submitter.role, 'warning');
                }
            }

            if (submitter.fields) {
                for (let field of submitter.fields) {
                    if (field.required && field.type !== 'date' && (!field.fieldValue || field.fieldValue.trim() === '')) {
                        if (showToasts) {
                            this.showToast('Validation Error', `${field.label} is required`, 'error');
                        }
                        isValid = false;
                    }
                }
            }
        }        
        return isValid;
    }

    /**
     * @description Overrides details based on the folder type
     */
    overrideDetails(){
        if(this.folderName == 'Agency') {
            this.overrideDetailsForAgency();
        }
        else if(this.folderName == 'Waivers') {
            this.overrideDetailsForWaivers();
        }
    }

    /**
     * @description Overrides details specific to Agency folder type
     */
    overrideDetailsForAgency() {
        this.msgReplyTo = 'franchises@renegadeinsurance.com';
        this.msgBccTo = 'franchises@renegadeinsurance.com';
        this.msgSubject = 'Renegade {template.name} Signing Request';
        this.msgBody = 'Hey {{submitter.first_name}}, ' +
                        '\n\nYou have been invited to sign the {template.name}.' +  
                        '\nPlease check it [here]({{submitter.link}}).' + 
                        '\n\nFeel free to contact us by replying to this email if you have any questions.' +  
                        '\n\nThanks,\n{{account.name}}';        

        this.submitters.forEach(submitter => {
            submitter.fields.forEach(field => {
                if (field.label.includes('Date')){
                    if (field.label.startsWith('Doug')){
                        const today = new Date();
                        const options = { year: 'numeric', month: '2-digit', day: '2-digit' };
                        field.fieldValue = today.toLocaleDateString('en-US', options);
                    }
                    else{
                        field.fieldValue = '{{date}}';
                    }
                    field.readonly = true;
                }
            });
        });
    }

    /**
     * @description Overrides details specific to Waivers folder type
     */
    overrideDetailsForWaivers() {
        this.msgReplyTo = this.currentUserEmail;
        this.msgSubject = 'Renegade {template.name} Signing Request';
        this.msgBody = 'Hey {{submitter.first_name}}, ' +
                        '\n\nYou have been invited to sign the {template.name}.' +  
                        '\nPlease check it [here]({{submitter.link}}).' + 
                        '\n\nFeel free to contact us by replying to this email if you have any questions.' +  
                        '\n\nThanks,\n{{account.name}}';
        this.submitters.forEach((submitter, index) => {            
            // Set email based on role
            if (submitter.role === 'Agent') {
                submitter.email = this.currentUserEmail;
                submitter.name = this.currentUserName;
                submitter.phone = this.getFormattedPhoneNumber(this.currentUserPhone ? 
                    this.currentUserPhone : this.currentUserMobilePhone);
            } else if (submitter.role === 'Recipient') {
                submitter.email = this.recipientEmail;
                submitter.name = this.recipientName;
                submitter.phone = this.getFormattedPhoneNumber(this.recipientPhone);
            }

            submitter.fields.forEach((field, fieldIndex) => {
                
                // Handle date fields
                if (field.label.includes('Date')) {
                    field.readonly = true; // All date fields are readonly by default
                    if (submitter.role === 'Agent' && field.label.includes('Signature')) {
                        const today = new Date();
                        const options = { year: 'numeric', month: '2-digit', day: '2-digit' };
                        field.fieldValue = today.toLocaleDateString('en-US', options);
                    } else {
                        field.fieldValue = '{{date}}';
                    }
                }

                // Handle optional fields for Agent role
                if (submitter.role === 'Agent' && !field.required) {
                    field.readonly = false;
                }
                else{
                    field.readonly = true;
                }
            });
        });
    }

    /**
     * @description Shows a toast message
     * @param {string} title - The toast title
     * @param {string} message - The toast message
     * @param {string} variant - The toast variant (success, error, warning, info)
     */
    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(evt);
    }

    /**
     * @description Resets the form to its initial state
     */
    resetForm() {
        this.selectedTemplate = null;
        this.submitters = [];
        this.submissionResponse = null;

        if(this.folderName == 'Agency' || this.folderName == 'Waivers') {
            this.template.querySelectorAll('lightning-combobox').forEach(element => {
                element.value = '';
            });
        }
    }

    /**
     * @description Stops the loading state (called by parent when done)
     */
    @api
    stopLoading() {
        this.isLoading = false;
    }
}