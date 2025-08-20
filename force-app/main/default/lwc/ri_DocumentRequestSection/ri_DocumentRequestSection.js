import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import saveDocumentRequest from '@salesforce/apex/RI_DocumentRequestHandler.saveDocumentRequest';

export default class Ri_DocumentRequestSection extends LightningElement {
  @api documents = [];
  @api policyId;

  @track documentRequestSearchText = '';
  @track additionalRequestedDocuments = [];
  @track selectedDocuments = []; // Array of _tempIds for selected documents
  @track isLoading = false;

  connectedCallback() {
    this.resetComponentState();
    this.initializeSelectedDocuments();
  }

  resetComponentState() {
    this.documentRequestSearchText = '';
    this.additionalRequestedDocuments = [];
    this.selectedDocuments = [];
  }

  initializeSelectedDocuments() {
    if (this.documents && this.documents.length > 0) {
      this.selectedDocuments = this.documents
        .filter(doc => doc.isRequired)
        .map(doc => doc._tempId);
    }
  }

  get isRequestButtonDisabled() {
    return this.isLoading || (this.selectedDocuments.length === 0 && this.additionalRequestedDocuments.length === 0);
  }

  get isAddButtonDisabled() {
    return this.isLoading || !this.documentRequestSearchText.trim();
  }

  get totalDocumentsToRequest() {
    return this.selectedDocumentsCount + this.additionalRequestedDocuments.length;
  }

  get hasSelectedDocuments() {
    return this.selectedDocumentsCount > 0;
  }

  get selectedDocumentsCount() {
    return this.selectedDocuments.length;
  }

  // Get documents with their checkbox states for template rendering
  get documentsWithCheckboxStates() {
    if (!this.documents || this.documents.length === 0) {
      return [];
    }
    
    return this.documents.map(doc => ({
      ...doc,
      isChecked: this.selectedDocuments.includes(doc._tempId)
    }));
  }

  handleClose() {
    this.dispatchEvent(new CustomEvent('close'));
  }

  handleDocumentCheckboxChange(event) {
    const docId = event.target.dataset.id;
    const isChecked = event.target.checked;
    
    if (isChecked) {
      if (!this.selectedDocuments.includes(docId)) {
        this.selectedDocuments = [...this.selectedDocuments, docId];
      }
    } else {
      this.selectedDocuments = this.selectedDocuments.filter(id => id !== docId);
    }
  }

  handleDocumentRequestSearchChange(event) {
    this.documentRequestSearchText = event.target.value;
  }

  handleAdditionalDocumentSubmit(event) {
    event.preventDefault();
    event.stopPropagation();

    if (this.documentRequestSearchText.trim()) {
      const docName = this.documentRequestSearchText.trim();
      
      const isDuplicate = this.additionalRequestedDocuments.some(doc => 
        doc.toLowerCase() === docName.toLowerCase()
      );
      
      if (isDuplicate) {
        return;
      }

      this.additionalRequestedDocuments = [...this.additionalRequestedDocuments, docName];
      this.documentRequestSearchText = '';
    }
  }

  handleRemoveAdditionalDocument(event) {
    const docName = event.currentTarget.dataset.name;
    this.additionalRequestedDocuments = this.additionalRequestedDocuments.filter(doc => 
      doc !== docName
    );
  }

  async handleSaveDocumentRequest() {
    if (this.isLoading) {
      return;
    }

    this.isLoading = true;
    try {
      if (!this.hasSelectedDocuments && this.additionalRequestedDocuments.length === 0) {
        this.showToast('Warning', 'No documents to request', 'warning');
        return;
      }

      const checkedDocNames = this.documents
        .filter(doc => this.selectedDocuments.includes(doc._tempId))
        .map(doc => doc.name);

      const additionalDocs = this.additionalRequestedDocuments;

      const documentTypes = checkedDocNames.join(';');
      const otherDocuments = additionalDocs.join(',');

      await saveDocumentRequest({
        documentTypes: documentTypes,
        otherDocuments: otherDocuments,
        recordId: this.policyId
      });

      this.showToast('Success', 'Document request created successfully', 'success');
      
      // Dispatch event with the requested documents
      this.dispatchEvent(new CustomEvent('documentsrequested', {
        detail: {
          documents: this.documents.filter(doc => this.selectedDocuments.includes(doc._tempId)),
          additionalDocuments: this.additionalRequestedDocuments
        }
      }));
      
      this.handleClose();
      
    } catch (error) {
      console.error('Error creating document request:', error);
      this.showToast('Error', `Failed to create document request: ${error.body?.message || error.message}`, 'error');
    } finally {
      this.isLoading = false;
    }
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
