import { LightningElement, track , wire, api} from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import createSubmission from '@salesforce/apex/RI_DocuSealSubmissionController.createSubmission';
import getTemplates from '@salesforce/apex/RI_DocuSealTemplateController.getTemplates';
import getFieldMappings from '@salesforce/apex/RI_DocuSealTemplateController.getFieldMappings';

import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { EnclosingUtilityId, minimize } from 'lightning/platformUtilityBarApi';
import Id from '@salesforce/user/Id';
import userEmailFIELD from '@salesforce/schema/User.Email';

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

    currentUserEmail = '';
    msgBody = '';
    msgSubject = '';
    msgReplyTo = '';
    msgBccTo = '';

    connectedCallback() {
        this.updateRecordFields();
    }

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
                'VRNA__Policy__c.VRNA__Policy_Number__c'
            ];
        } else {
            this.recordFields = [];
        }
    }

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

    @wire(getRecord, { recordId: Id, fields: [userEmailFIELD]}) 
    currentUserInfo({error, data}) {
        if (data) {
            this.currentUserEmail = data.fields.Email.value;
            this.msgReplyTo = this.currentUserEmail;
            this.msgBccTo = this.currentUserEmail;
        } else if (error) {
            this.error = error ;
        }
    }
    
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

    //TODO make use of this for mapping data
    @wire(getFieldMappings, { objectApiName: '$objectApiName' })
    wiredFieldMappings({ error, data }) {
        if (data) {
            // Transform the list to a map for easier lookup
            this.fieldMappingsFromMetadata = {};
            data.forEach(mapping => {
                // Use the template field name as the key (cleaned of spaces)
                const cleanFieldName = mapping.Template_Field_Name__c.replace(/\s+/g, '');
                this.fieldMappingsFromMetadata[cleanFieldName] = mapping.Salesforce_Field_API_Name__c;
            });
        } else if (error) {
            console.error('Error loading field mappings:', error);
        }
    }

    get templateOptionsEmpty() {
        return !this.templateOptions || this.templateOptions.length === 0;
    }

    // To filter out Roles which don't have any visible fields to show on the UI
    get filteredSubmitters() {
        return this.submitters.filter(submitter => 
            submitter.fields && 
            submitter.fields.length > 0 && 
            submitter.fields.some(field => field.visible)
        );
    }

    getFormattedPhoneNumber(phoneNumber) {
        if (!phoneNumber) return '';
        const cleanNumber = phoneNumber.replace(/\D/g, '');
        return cleanNumber.startsWith('+1') ? cleanNumber : '+1' + cleanNumber;
    }

    handlePreview() {
        this.showPreviewModal = true;
    }

    updateSubmissionButtonState() {
        // Check if all required validations pass
        this.disallowSubmission = !this.validateInputs(false);
    }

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
                    visible: field.visible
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

    handlePolicyTemplateFields() {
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
        this.updateSubmissionButtonState();
        this.overrideDetails();
    }

    async createSubmission() {
        if (!this.validateInputs(true)) return;
        this.overrideDetails();
        const submitterDetails = this.submitters.map(submitter => ({
            email: submitter.email,
            name: submitter.name,
            role: submitter.role,
            phone: submitter.phone,
            send_email: true,
            send_sms: true,
            fields: submitter.fields.map(field => ({
                name: field.label,
                description: 'string',
                default_value: field.fieldValue,
                readonly: true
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
                    order: 'preserved',
                    message: {
                        subject: this.msgSubject,
                        body: this.msgBody
                    }
                }
            });

            const parsedResult = JSON.parse(result)[0];
            this.resetForm();
            this.showToast('Success', 
                `eSign request ${parsedResult.status} successfully to ${parsedResult.email}`, 
                'success'
            );
            
        } catch (error) {
            this.resetForm();
            this.showToast('Error', error.body.message, 'error');
        }
    }

    validateInputs(showToasts = true) {
        let isValid = true;

        if (!this.selectedTemplate) {
            if (showToasts) {
                this.showToast('Validation Error', 'Template ID is required', 'error');
            }
            isValid =  false;
        }

        if (!this.submitters || this.submitters.length === 0) {
            if (showToasts) {
                this.showToast('Validation Error', 'At least one submitter is required', 'error');
            }
            isValid = false;
        }
        for (let submitter of this.submitters) {
            if (!submitter.name || submitter.name.trim() === '' || !submitter.email || submitter.email.trim() === '') {
                if (showToasts) {
                    this.showToast('Validation Error', 'Name and email of submitters are required', 'error');
                }
                isValid = false;
            }

            if (!submitter.email || !/\S+@\S+\.\S+/.test(submitter.email)) {
                if (showToasts) {
                    this.showToast('Validation Error', 'Invalid email address', 'error');
                }
                isValid = false;
            }
    
            if (!submitter.phone || !/^\+?[1-9]\d{1,14}$/.test(submitter.phone)) {
                if (showToasts) {
                    this.showToast('Validation Error', 'Invalid phone number', 'error');
                }
                isValid = false;
            }
            for (let field of submitter.fields) {
                if (field.required && (!field.fieldValue || field.fieldValue.trim() === '')) {
                    if (showToasts) {
                        this.showToast('Validation Error', `${field.label} is required`, 'error');
                    }
                    isValid = false;
                }
            }
        }        
        return isValid;
    }

    overrideDetails(){
        if(this.folderName == 'Agency') {
            this.overrideDetailsForAgency();
        }
        else if(this.folderName == 'Waivers') {
            this.overrideDetailsForWaivers();
        }
    }

    overrideDetailsForAgency(){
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

    overrideDetailsForWaivers(){
        this.msgReplyTo = this.currentUserEmail;
        this.msgSubject = 'Renegade {template.name} Signing Request';
        this.msgBody = 'Hey {{submitter.first_name}}, ' +
                        '\n\nYou have been invited to sign the {template.name}.' +  
                        '\nPlease check it [here]({{submitter.link}}).' + 
                        '\n\nFeel free to contact us by replying to this email if you have any questions.' +  
                        '\n\nThanks,\n{{account.name}}';        

        // Set email based on role
        if (submitter.role === 'Agent') {
            submitter.email = this.currentUserEmail;
        } else if (submitter.role === 'Recipient') {
            submitter.email = this.recipientEmail;
        }
        this.submitters.forEach(submitter => {
            submitter.fields.forEach(field => {
                if (field.label.includes('Date')){
                    if (field.label.startsWith('Agent')){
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

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(evt);
    }

    resetForm() {
        this.selectedTemplate = null;
        this.submitters = [];
        this.submissionResponse = null;
        this.template.querySelectorAll('lightning-input, lightning-combobox').forEach(element => {
            element.value = '';
        });
    }

    @wire(EnclosingUtilityId) utilityId;

    async handleMinimize() {
        try {
            if (!this.utilityId) {
                return;
            }
            const isMinimized = await minimize(this.utilityId);
        }
        catch (error) {
            console.error('Error minimizing the Utility:', error);
        }
    }
}