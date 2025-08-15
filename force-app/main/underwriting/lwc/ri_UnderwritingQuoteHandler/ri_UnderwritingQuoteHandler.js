import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getRecord, updateRecord } from 'lightning/uiRecordApi';
import createQuote from '@salesforce/apex/RI_QuickProposal.createQuote';
import prepareUploadRequest from '@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest';
import { fileUpload as sharedFileUpload } from 'c/ri_FileUploadHelper';

const SUBMISSION_POLICY_FIELD = 'Policy__c';
const QUOTE_UPLOADED_CHECK = 'Quote_added_to_Policy__c';
const SUBMISSION_OBJECT = 'Underwriting_Submission__c';
const QUOTE_STATUS = 'Received from Carrier';
const DOCUMENT_TYPE = 'QUOTE';

export default class Ri_UnderwritingQuoteHandler extends LightningElement {
    @api recordId; // Underwriting Submission Id
    @track policyId;
    @track quoteAddedToPolicy = false;
    @track issuer = '';
    @track premium = '';
    @track term = '';
    @track status = 'Received from Carrier';
    @track comments = '';
    @track fileData;
    @track fileName = '';
    @track fileExtension = '';
    @track isLoading = false;
    @track error;
    @track isError = false;
    @track showForm = false;
    @track isMinimized = false;

    get shouldShowForm() {
        // Show the form if no quote has been added, or if user clicked "Add Another Quote"
        return !this.quoteAddedToPolicy || this.showForm;
    }

    get showExpanded() {
        return !this.isMinimized;
    }

    get showMinimizedStatus() {
        return this.isMinimized && this.quoteAddedToPolicy;
    }

    get toggleIcon() {
        return this.isMinimized ? 'utility:chevronright' : 'utility:chevrondown';
    }

    handleToggleMinimize() {
        this.isMinimized = !this.isMinimized;
    }

    handleAddAnotherQuote() {
        this.showForm = true;
        this.quoteAddedToPolicy = false;
        this.resetForm();
    }

    get carrierAccountFilterCriteria() {
		return {
            criteria: [
                {
                    fieldPath: "RecordType.DeveloperName",
                    operator: "eq",
                    value: "Carrier_Broker_Billing_Company"
                },
                {
                    fieldPath: "VRNA__Issuing_Carrier__c",
                    operator: "eq",
                    value: true
                }
                ],
                filterLogic: "1 AND 2"
        };
    }

    // Wire the parent Policy__c from the submission
    @wire(getRecord, { recordId: '$recordId',
        fields: [
            `${SUBMISSION_OBJECT}.${SUBMISSION_POLICY_FIELD}`,
            `${SUBMISSION_OBJECT}.${QUOTE_UPLOADED_CHECK}`]
        })
    wiredSubmission({ error, data }) {
        if (data) {
            this.policyId = data.fields[SUBMISSION_POLICY_FIELD].value;
            this.quoteAddedToPolicy = data.fields[QUOTE_UPLOADED_CHECK].value;
        } else if (error) {
            this.error = error.body.message;
        }
    }

    handleCarrierSelectChange(event) {
        this.issuer = event.detail.recordId;
    }

    handleFieldChange(event) {
        const field = event.target.name;
        this[field] = event.target.value;
    }

    handleFileChange(event) {
        const file = event.target.files[0];
        if (file) {
            this.fileName = file.name;
            this.fileData = file;
            this.fileExtension = file.name.split('.').pop();
        }
    }

    async handleSubmit() {
        console.log('@@handleSubmit', JSON.stringify(this));
        if (!this.policyId || !this.issuer || !this.premium || !this.term) {
            this.showToast('Error', 'Please fill all required fields.', 'error');
            return;
        }
        this.isLoading = true;
        const quoteData = {
            Carrier_Name__c: this.issuer,
            Premium__c: this.premium,
            Policy_Term__c: this.term,
            Status__c: QUOTE_STATUS,
            Comments__c: this.comments,
            Policy__c: this.policyId,
            Source__c: 'Underwriting'
        };
        try {
            const quoteId = await createQuote({ quoteData });
            if (this.fileData) {
                const documentUploadRequest = {
                    fileName: this.fileName,
                    fileExtension: this.fileExtension,
                    recordId: quoteId,
                    documentType: DOCUMENT_TYPE,
                    comments: this.comments,
                    customDocumentTypeName: 'Custom'
                };
                const uploadFileRequestMeta = await prepareUploadRequest({ documentUploadRequest });
                try {
                    await sharedFileUpload({
                        file: this.fileData,
                        uploadFileRequestMeta,
                        refreshApex: () => {},
                        wiredDocumentsResult: null,
                        setLoading: (val) => { this.isLoading = val; }
                    });
                    this.isError = false;
                } catch (error) {
                    this.isError = true;
                    this.showToast('Error', error.message, 'error');
                }
            }
            this.showToast('Success', 'Quote created successfully!', 'success');

            // Update the submission record to set Quote_added_to_Policy__c = true
            const fields = {};
            fields['Id'] = this.recordId;
            fields['Quote_added_to_Policy__c'] = true;
            fields['Status__c'] = 'Quoting';
            await updateRecord({ fields });

            this.quoteAddedToPolicy = true; // Update local state so UI updates immediately
            this.showForm = false;
        } catch (e) {
            this.isError = true;
            this.showToast('Error', e.body?.message || e.message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    handleRemoveFile() {
        this.fileData = null;
        this.fileName = '';
        this.fileExtension = '';
    }

    resetForm() {
        this.issuer = '';
        this.premium = '';
        this.term = '';
        this.status = 'Received from Carrier';
        this.comments = '';
        this.fileData = null;
        this.fileName = '';
        this.fileExtension = '';
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}