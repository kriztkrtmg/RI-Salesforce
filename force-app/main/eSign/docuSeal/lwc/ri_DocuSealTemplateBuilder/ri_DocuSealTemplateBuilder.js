import { LightningElement, wire, track, api } from 'lwc';
import { getPicklistValues, getObjectInfo} from 'lightning/uiObjectInfoApi';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import uploadFile from '@salesforce/apex/RI_DocuSealTemplatePDFController.uploadFile';
import generateJWT from '@salesforce/apex/RI_DocuSealTemplatePDFController.generateJWT';
import docusealScript from '@salesforce/resourceUrl/DocusealTemplateBuilder';
import createSubmission from '@salesforce/apex/RI_DocuSealService.createSubmissions';
import ESIGN_SUBMISSION_OBJECT from '@salesforce/schema/ESign_Submission__c';
import DOCUMENT_TYPE_PICKLIST from '@salesforce/schema/ESign_Submission__c.Document_Type__c';

import POLICY_NAME_FIELD from "@salesforce/schema/VRNA__Policy__c.Name";
import POLICY_ACCOUNT_EMAIL_FIELD from "@salesforce/schema/VRNA__Policy__c.VRNA__Account__r.VRNA__Email__c";
import POLICY_ACCOUNT_PHONE_FIELD from "@salesforce/schema/VRNA__Policy__c.VRNA__Account__r.Phone";

import Id from '@salesforce/user/Id';
import userEmailFIELD from '@salesforce/schema/User.Email';
import userNameFIELD from '@salesforce/schema/User.Name';



export default class Ri_DocuSealTemplateBuilder extends LightningElement {
    @api folderName;
    @api recordId;
    @api objectApiName;

    @track fileSelectorDisabled = true;
    currentUserEmail = '';
    currentUserName = '';

    @track documentUrl;
    @track templateId;
    @track isLoading = false;
    @track documentTypeOptions =[];
    @track documentType = 'NA';
    @track selectedDocumentType;
    @track error;
    @track jwtToken;
    @track hasScriptLoaded = false;
    @track isModalOpen = false;
    @track defaultRecordTypeId;

    @track relatedRecordName;
    @track signerEmail ='';
    @track signerPhone ='';

    @wire(getObjectInfo, { objectApiName: '$folderName' })
    relatedObjectInfo;

    @wire(getRecord,{ recordId: '$recordId', 
        fields: [POLICY_NAME_FIELD, POLICY_ACCOUNT_EMAIL_FIELD, POLICY_ACCOUNT_PHONE_FIELD] })
    relatedPolicyRecord({ error, data }) {
        if (data) {
            this.relatedRecordName = data.fields.Name.value;
            this.signerEmail = data.fields.VRNA__Account__r.value.fields.VRNA__Email__c.value;
            this.signerPhone = this.getFormattedPhoneNumber(data.fields.VRNA__Account__r.value.fields.Phone.value);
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
    @wire(getPicklistValues, {
        recordTypeId: '$defaultRecordTypeId', 
        fieldApiName: DOCUMENT_TYPE_PICKLIST 
    })
    getDocumentTypes({ data, error }) {
        if (!this.defaultRecordTypeId) {
            return;
        }
        if (data) {
            this.documentTypeOptions = data.values;
            this.error = undefined;
        }
        else if (error) {
            console.error('@@Error fetching data type values:', error);
            this.error = error;
            this.documentTypeOptions = [];
        }
    }

    handleFileChange(event) {
        const file = event.target.files[0];
        this.isLoading = true;
        this.error = null;

        const reader = new FileReader();
        reader.onload = () => {
            const base64 = reader.result.split(',')[1];
            this.uploadFileToAPI(
                this.recordId,
                this.relatedRecordName.split(' -')[0], 
                this.documentType, 
                base64);
        };
        reader.readAsDataURL(file);
    }

    handleDocumentTypeChange(event) {
        this.documentType = event.target.value;
        this.fileSelectorDisabled = false;
    }

    handleSignerEmailChange(event){
        this.signerEmail = event.target.value;
    }

    handleSignerPhoneChange(event){
        this.signerPhone = event.target.value;
    }

    async uploadFileToAPI(parentID, templateName, fileName, base64Data) {
        try {
            const responseStr = await uploadFile({ parentID, templateName, fileName, base64Data });
            const response = JSON.parse(responseStr);
            this.documentUrl = response?.documents?.[0]?.url;
            this.templateId = response?.id;
            if (this.templateId) {
                this.openModal();
            }
        } catch (error) {
            console.error('@@Error uploading file:', error);
            this.error = error.message;
        } finally {
            this.isLoading = false;
        }
    }
    async loadDocusealBuilder() {
        try {
            try{
                this.jwtToken = await generateJWT({submissionBody:{
                    'integration_email': this.currentUserEmail, // Replace with actual signer email
                    'name': this.documentType,
                    'template_id': this.templateId
                }});
            } catch (error) {
                console.error('@@Error generating JWT:', error);
                this.jwtToken = null;
            }
            // Load the builder script if not already loaded
            if (this.jwtToken) {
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
        }
    }

    createBuilderElement() {
        // Create the docuseal-builder element
        const recipients = JSON.stringify([{
            "role": "Recipient", 
            "name": this.relatedRecordName.split(' -')[0],
            "email": this.signerEmail,
            "phone": this.signerPhone,
            "external_id": this.recordId
        }]);

        const subject = this.getEmailSubject();
        const body = this.getEmailBody();

        const builder = document.createElement('docuseal-builder');
        builder.setAttribute('data-token', this.jwtToken);
        builder.setAttribute('data-with-sign-yourself-button', false);
        builder.setAttribute('data-submitters', recipients);
        builder.setAttribute('data-email', this.signerEmail);
        if (subject != '') 
            builder.setAttribute('data-email-subject', subject);  
        if (body != '') 
            builder.setAttribute('data-email-body', body); 
        builder.addEventListener('send', (e) => {
            this.handleSignerClose(e.detail, e.detail.submitters[0].status == 'sent',e.detail.error ); 
        });
       
        // Append to the container
        const container = this.template.querySelector('.builder-container');
        container.innerHTML = ''; // Clear previous content
        container.appendChild(builder);
    }

    getEmailSubject(){
        try{
            const subject =  this.relatedRecordName.split(' -')[0] + ', ' +
                this.currentUserName +
                ' has sent you a ' + 
                this.documentType + 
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
            const body = 
                'Hi {{submitter.first_name}},\n\n'+
                'You have been invited to sign the ' + 
                this.documentType + ' by '+ 
                this.currentUserName.split(' ')[0] +
                ', your insurance agent at {{account.name}}.\n' +
                'Please review and sign [here]({{submitter.link}}).\n' +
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
            submissionDetails.submitters[0].name = this.relatedRecordName.split(' -')[0];
            
            console.log('@@ Submitters: ', JSON.stringify({   
                submissionId:   submissionDetails.id, 
                templateName:   submissionDetails.template.name,
                externalId:     this.recordId, 
                documentType:   this.documentType,
                submitters:     submissionDetails.submitters}));

            const result = await createSubmission({   
                submissionId:   submissionDetails.id, 
                templateName:   submissionDetails.template.name,
                externalId:     this.recordId, 
                documentType:   this.documentType,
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
        if(success){
            this.showToast('Success', 
                `eSign request for ${details.template.name.split('-')[1]} ${details.submitters[0].status} successfully to ${details.submitters[0].email} .`, 'success');
            this.logSubmission(details); 
            this.closeModal();  
        }
        else{
            this.showToast('Error','eSign request failed', 
                'error.message', error? error.message : 'Error occurred while sending the request. Please try again.'); 
            this.closeModal();  
        }     
    }

    openModal() {
        this.isModalOpen = true;
        this.loadDocusealBuilder(); // Load the builder when the modal opens
    }

    closeModal() {
        this.isModalOpen = false;
        this.jwtToken = null; 
        this.hasScriptLoaded = false; // Reset script load status
        this.documentType = '';
        this.selectedDocumentType = '';
        this.fileSelectorDisabled = true;
        const container = this.template.querySelector('.builder-container');
        container.innerHTML = ''; // Clear the builder content
    }
}