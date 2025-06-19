import { LightningElement, wire, api, track } from 'lwc';
import getbydepartmentbypolicytype from '@salesforce/apex/RI_DocumentMapperController.getDocumentTypesByDepartmentByPolicyType';
import { logInteraction } from 'c/ri_PolicyPipelineUtils';
export default class Ri_PolicyPipelineDocumentRequest extends LightningElement {

    @api rowId;
    @api actionRow;
    @track documentRequestOptions = [];
    @track otherDocumentModal = false;
    @track documentTypes = [];
    @track otherDocumentTags = [];
    @track newDocumentInput = '';

    get department() {
        return this.actionRow?.VRNA__Department__c || '';
    }
    get policyType() {
        return this.actionRow?.VRNA__Policy_Type__c || '';
    }

    handleOpenOtherDocumentModal() {
        this.otherDocumentModal = true;
    }

    handleCloseOtherDocumentModal() {
        this.otherDocumentModal = false;
    }

    @wire(getbydepartmentbypolicytype, { sObjectType: 'VRNA__Policy__c', departmentType: '$department', policyType: '$policyType' })
    wiredDocumentTypes({ error, data }) {
        if (data) {
            this.documentRequestOptions = data.map((item) => ({
                label: item,
                value: item
            }));
        }
        else console.error("Error fetching Document Types:", error);
    }

    handleDocumentTypeChange(event) {
        this.documentTypes = event.detail.value;
    }

    handleDocumentInputChange(event) {
        this.newDocumentInput = event.target.value;
    }

    handleAddOtherDocument() {
        if (!this.newDocumentInput?.trim()) return;

        const newDocs = this.newDocumentInput
            .split(',')
            .map(doc => doc.trim())
            .filter(doc => doc && !this.otherDocumentTags.includes(doc));

        if (newDocs.length > 0) {
            this.otherDocumentTags.push(...newDocs);
        }

        this.newDocumentInput = '';
        this.handleCloseOtherDocumentModal();
    }

    handleRemoveDocument(event) {
        const documentToRemove = event.target.dataset.document;
        this.otherDocumentTags = this.otherDocumentTags.filter(doc => doc !== documentToRemove);
    }

    get otherDocumentExists() {
        return this.otherDocumentTags && this.otherDocumentTags.length > 0;
    }

    get isDocumentRequestButtonDisabled() {
        return this.documentTypes.length === 0 && this.otherDocumentTags.length === 0;
    }

    async handleSaveDocumentRequest() {
        if (this.documentTypes.length === 0 && this.otherDocumentTags.length === 0) return;

        try {
            this.dispatchEvent(new CustomEvent('savedocumentrequest', {
                detail: {
                    documentTypes: this.documentTypes.join(";"),
                    otherDocuments: this.otherDocumentTags.join(','),
                    recordId: this.rowId
                },
                bubbles: true,
                composed: true
            }));
            logInteraction({ actionName: 'Document Request Sent', description: 'Document Request Sent.', policyId: this.rowId });
            this.clearForm();
        }
        catch (error) {
            console.error("Error saving document request:", error);
        }
    }
    clearForm() {
        this.documentTypes = [];
        this.otherDocumentTags = [];
        this.newDocumentInput = '';
    }
}