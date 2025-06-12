import { LightningElement, wire, api, track } from 'lwc';
import getbydepartmentbypolicytype from '@salesforce/apex/RI_DocumentMapperController.getDocumentTypesByDepartmentByPolicyType';
export default class Ri_PolicyPipelineDocumentRequest extends LightningElement {

    @api rowId;
    @api department;
    @api policyType;
    @track documentRequestOptions = [];
    otherDocumentModal = false;
    @track documentTypes = [];
    @track otherDocuments = '';
    @track newDocumentInput = '';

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
        const newDocs = this.newDocumentInput
            .split(',')
            .map(doc => doc.trim())
            .filter(doc => doc && doc.length > 0);
     
        const existingDocs = this.otherDocumentTags;
        const allDocs = [...existingDocs, ...newDocs];
        const uniqueDocs = [...new Set(allDocs)];
        
        this.otherDocuments = uniqueDocs.join(', ');
        this.newDocumentInput = '';
        this.handleCloseOtherDocumentModal();
     }

    handleRemoveDocument(event) {
        const documentToRemove = event.target.dataset.document;
        const currentDocs = this.otherDocuments.split(',').map(doc => doc.trim()).filter(doc => doc);
        const updatedDocs = currentDocs.filter(doc => doc !== documentToRemove);
        this.otherDocuments = updatedDocs.join(', ');
    }

    get invalidDocument() {
        return this.newDocumentInput.length < 1;
    }

    get otherDocumentExists() {
        return this.otherDocuments && this.otherDocuments.length > 0;
    }

    get otherDocumentTags() {
        if (!this.otherDocuments) return [];
        return this.otherDocuments.split(',').map(doc => doc.trim()).filter(doc => doc);
    }

    get isDocumentRequestButtonDisabled() {
        return !this.documentTypes.length && !this.otherDocuments;
    }

    async handleSaveDocumentRequest() {
        if (!this.otherDocuments && this.documentTypes.length === 0) {
			this.errorMessage = "Document Type is required.";
			return;
		}
		try{
            this.dispatchEvent(new CustomEvent('savedocumentrequest', { detail: {
                documentTypes: this.documentTypes.join(";"),
                otherDocuments: this.otherDocuments,
                recordId: this.rowId
            },
            bubbles: true,
            composed: true
        }));
            this.clearForm();
        }
        catch(error)
        {
            console.error("Error saving document request:", error);
        }
	}
    clearForm() {
		this.documentTypes = [];
		this.otherDocuments = '';
		this.newDocumentInput = '';
	}
}