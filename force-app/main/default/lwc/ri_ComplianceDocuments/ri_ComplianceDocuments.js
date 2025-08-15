import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { updateRecord } from 'lightning/uiRecordApi';
import getDocumentMapperByDepartmentByPolicyType from '@salesforce/apex/RI_DocumentMapperController.getDocumentMapperByDepartmentByPolicyType';
import getUploadedDocuments from '@salesforce/apex/RI_DocumentUploadController.searchDocuments';
import getSynergyToken from '@salesforce/apex/RI_DocumentUploadController.getSynergyToken';
import getUploadUrl from '@salesforce/apex/RI_DocumentUploadController.getUploadUrl';
import prepareUploadRequest from '@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest';
import deleteDocument from '@salesforce/apex/RI_VDocAPIService.deleteDocument';

export default class Ri_ComplianceDocuments extends LightningElement {
  @api account;
  @api policy;

  // Base document requirements from Apex
  // Type: Array<{
  //   name: string,         // Document_Label__c
  //   genCode: string,      // VDocs_GenCode__c
  //   description: string,  // Description__c
  //   isRequired: boolean,  // Whether document is required
  //   complianceField: string, // Corresponding_Field_API_Name__c from Apex
  //   _tempId: string       // Unique UUID for tracking in UI
  // }>
  @track documentRequirements = [];
  
  // State tracking arrays
  // Type: Array<{
  //   docId: string,        // VDocs document ID (unique identifier from upload response)
  //   genCode: string,      // Document type code (e.g., "ACORD125", "ACORD130")
  //   documentName: string, // Document name/label
  //   fileName: string,     // Original uploaded filename
  //   uploadDate: string    // Document upload date
  // }> | null
  @track uploadedDocuments = null;
  
  // Array of _tempIds currently being uploaded
  // Type: Array<string> - each string is a _tempId from documentRequirements
  @track uploadingDocuments = [];
  
  // Documents requested via Document_Request__c
  // Type: Array<string> - each string is a _tempId from documentRequirements
  @track requestedDocuments = [];

  // Additional documents requested (not from document requirements)
  // Type: Array<{
  //   name: string,         // Document name entered by user
  //   _tempId: string,      // Unique UUID for tracking in UI
  //   requestDate: string   // Date when requested
  // }>
  @track additionalRequestedDocuments = [];
  
  // UI state
  @track isLoading = false;
  @track error;
  @track showUploadModal = false;
  @track currentDocumentForUpload = null;
  @track showDocumentRequestModal = false;

  @track fileAccept = '.pdf,.doc,.docx,.xls,.xlsx,.png,.jpg,.jpeg';
  @track isMultiple = false;

  get STATUS() {
    return {
      PENDING: 'pending',
      UNAVAILABLE: 'unavailable',
      UPLOADING: 'uploading',
      UPLOADED: 'uploaded',
      REQUESTED: 'requested',
      RECEIVED: 'received'
    };
  }

  // Get document requirements based on department and policy type
  @wire(getDocumentMapperByDepartmentByPolicyType, {
    sObjectType: "VRNA__Policy__c",
    departmentType: "$policy.VRNA__Department__c",
    policyType: "$policy.VRNA__Policy_Type__c"
  })
  wiredDocumentRequirements(result) {
    const { error, data } = result;
    
    if (data) {
      this.documentRequirements = data.map(docMapper => {
        return {
          name: docMapper.Document_Label__c,
          genCode: docMapper.VDocs_GenCode__c, // VDocs document type code
          description: docMapper.Description__c,
          isRequired: this.isRequiredDocument(docMapper.Document_Label__c),
          complianceField: docMapper.Corresponding_Field_API_Name__c,
          // Using a random UUID to avoid duplicate IDs in individual rows
          _tempId: crypto.randomUUID()
        };
      }).sort((a, b) => b.isRequired - a.isRequired);
      this.error = undefined;
    } else if (error) {
      this.error = error;
      this.showToast('Error', error.body?.message || 'Failed to load document requirements', 'error');
    }
  }

  // Get uploaded documents for the policy
  @wire(getUploadedDocuments, { 
    recordId: "$policy.Id", 
    genCode: null
  })
  wiredUploadedDocuments(result) {
    const { error, data } = result;
    this.uploadedDocuments = data ?? [];
    
    if (error) {
      console.error('Error loading uploaded documents:', error);
    }
  }

  // Main aggregator - combines all state sources
  // Returns: Array<{
  //   // All properties from documentRequirements
  //   status: string,        // Current status: 'pending', 'uploading', 'uploaded', 'requested', 'received'
  //   statusClass: string,   // CSS class for styling: 'status-pending', 'status-uploading', etc.
  //   statusText: string,    // Status text such as 'Pending', 'Uploading...', 'Uploaded', etc.
  //   
  //   // State flags for easy template usage
  //   isUnavailable: boolean,
  //   isPending: boolean,
  //   isUploading: boolean,
  //   isUploaded: boolean,
  //   isRequested: boolean,
  //   isReceived: boolean,
  //   
  //   // Additional metadata
  //   uploadedFile: {docId: string, genCode: string, documentName: string, fileName: string, uploadDate: string} | null,
  //   requestedDate: string | null,  // Currently always null
  //   date: string | null            // Formatted upload date or null
  // }>
  get allDocumentTypes() {
    if (!this.documentRequirements || this.documentRequirements.length === 0) {
      return [];
    }

    // Start with document requirements
    const documentTypes = this.documentRequirements.map(doc => {
      // Determine current status based on all state sources
      const status = this.determineDocumentStatus(doc);
      
      return {
        ...doc,
        status: status,
        statusClass: this.getStatusClass(status),
        statusText: this.getStatusText(status),
        
        // State flags for easy template usage
        isUnavailable: status === this.STATUS.UNAVAILABLE,
        isPending: status === this.STATUS.PENDING,
        isUploading: status === this.STATUS.UPLOADING,
        isUploaded: status === this.STATUS.UPLOADED,
        isRequested: status === this.STATUS.REQUESTED,
        isReceived: status === this.STATUS.RECEIVED,
        
        // Additional metadata
        uploadedFile: this.getUploadedFileForDocument(doc),
        requestedDate: this.getRequestedDateForDocument(doc),
        date: this.getUploadDateForDocument(doc)
      };
    });

    // Add additional requested documents
    const additionalDocs = this.additionalRequestedDocuments.map(doc => ({
      name: doc.name,
      genCode: null, // No genCode for additional documents
      description: 'Additional document requested',
      isRequired: false,
      complianceField: null,
      _tempId: doc._tempId,
      status: this.STATUS.REQUESTED,
      statusClass: this.getStatusClass(this.STATUS.REQUESTED),
      statusText: this.getStatusText(this.STATUS.REQUESTED),
      
      // State flags
      isUnavailable: false,
      isPending: false,
      isUploading: false,
      isUploaded: false,
      isRequested: true,
      isReceived: false,
      
      // Additional metadata
      uploadedFile: null,
      requestedDate: doc.requestDate,
      date: doc.requestDate
    }));

    return [...documentTypes, ...additionalDocs];
  }

  // Get available documents for the modal
  get availableDocuments() {
    if (!this.documentRequirements || this.documentRequirements.length === 0) {
      return [];
    }
    
    return this.documentRequirements.filter(doc => {
      const status = this.determineDocumentStatus(doc);
      return status === this.STATUS.PENDING;
    });
  }

  // Determine document status based on all state sources
  // Parameters: doc - object from documentRequirements array
  determineDocumentStatus(doc) {
    // Check if currently uploading
    if (this.uploadingDocuments.includes(doc._tempId)) {
      return this.STATUS.UPLOADING;
    }
    
    // Check if requested
    if (this.requestedDocuments.includes(doc._tempId)) {
      return this.STATUS.REQUESTED;
    }
    
    // Check if uploaded (from wire service)
    if (this.uploadedDocuments && this.uploadedDocuments.length > 0) {
      const uploadedDoc = this.uploadedDocuments.find(uploadedDoc => 
        uploadedDoc.genCode === doc.genCode || uploadedDoc.documentName === doc.name
      );
      
      if (uploadedDoc) {
        return this.STATUS.UPLOADED;
      }
    }
    
    // Default to pending if no other state applies
    return this.STATUS.PENDING;
  }

  // Helper methods for getting document metadata
  // Parameters: doc - object from documentRequirements array
  getUploadedFileForDocument(doc) {
    if (this.uploadedDocuments && this.uploadedDocuments.length > 0) {
      const uploadedDoc = this.uploadedDocuments.find(uploadedDoc => 
        uploadedDoc.genCode === doc.genCode || uploadedDoc.documentName === doc.name
      );
      return uploadedDoc;
    }
    return null;
  }

  getRequestedDateForDocument(doc) {
    // This would need to be implemented differently if date tracking is needed
    return null;
  }

  getUploadDateForDocument(doc) {
    if (this.uploadedDocuments && this.uploadedDocuments.length > 0) {
      const uploadedDoc = this.uploadedDocuments.find(uploadedDoc => 
        uploadedDoc.docId === doc.genCode || uploadedDoc.documentName === doc.name
      );
      
      if (uploadedDoc && uploadedDoc.uploadDate) {
        return new Date(uploadedDoc.uploadDate).toLocaleDateString('en-US', { 
          day: '2-digit', 
          month: 'short', 
          year: 'numeric' 
        });
      }
    }
    return null;
  }

  getStatusClass(status) {
    switch (status) {
      case this.STATUS.UPLOADED:
        return 'status-uploaded';
      case this.STATUS.REQUESTED:
        return 'status-requested';
      case this.STATUS.RECEIVED:
        return 'status-received';
      case this.STATUS.UPLOADING:
        return 'status-uploading';
    default:
        return 'status-pending';
    }
  }

  getStatusText(status) {
    switch (status) {
      case this.STATUS.UPLOADED:
        return 'Uploaded';
      case this.STATUS.REQUESTED:
        return 'Requested';
      case this.STATUS.RECEIVED:
        return 'Received';
      case this.STATUS.UPLOADING:
        return 'Uploading...';
      default:
        return '-';
    }
  }

  findDocument(tempId) {
    return this.documentRequirements.find(doc => doc._tempId === tempId);
  }

  handleFileChange(event) {
    const files = event.target.files;
    const tempId = event.target.dataset.id;
    
    if (files && files.length > 0) {
      const file = files[0];
      this.uploadDocument(tempId, file);
    }
  }

  async uploadDocument(tempId, file) {
    const documentData = this.findDocument(tempId);
    if (!documentData) return;

    // Add to uploading array using _tempId
    this.uploadingDocuments = [...this.uploadingDocuments, documentData._tempId];

    try {
      const documentUploadRequest = {
        fileName: file.name,
        fileExtension: file.name.split('.').pop(),
        recordId: this.policy.Id,
        documentType: documentData.genCode,
        notes: '',
      };

      const uploadFileRequestMeta = await prepareUploadRequest({ documentUploadRequest });

      // Get token and URL
      const [token, url] = await Promise.all([
        getSynergyToken(),
        getUploadUrl()
      ]);

      // Upload file
      const headers = new Headers();
      headers.append('Authorization', `Bearer ${token}`);

      const formData = new FormData();
      formData.append('file', file);
      formData.append('uploadFileRequestMeta', uploadFileRequestMeta);

      const response = await fetch(url, {
        method: 'POST',
        headers: headers,
        body: formData
      });

      if (!response.ok) {
        throw new Error(`Upload failed: ${response.status}`);
      }

      const result = await response.json();
      if (!Object.values(result).includes('Successfully linked file')) {
        throw new Error('Upload failed: Invalid response');
      }

      // Remove from uploading array
      this.uploadingDocuments = this.uploadingDocuments.filter(tempId => tempId !== documentData._tempId);

      // Update compliance field if mapping exists
      const complianceField = documentData.complianceField;
      if (complianceField && this.policy.Id) {
        await this.updateComplianceField(complianceField, 'Yes');
      }

      // Manually add to uploaded documents array
      const uploadedDoc = {
        docId: result.docId,
        genCode: result.genCode,
        documentName: documentData.name,
        fileName: file.name,
        uploadDate: new Date().toISOString()
      };
      this.uploadedDocuments = [...(this.uploadedDocuments || []), uploadedDoc];

      this.showToast('Success', `${file.name} uploaded successfully`, 'success');

    } catch (error) {
      console.error('Upload error:', error);
      
      // Remove from uploading array on error
      this.uploadingDocuments = this.uploadingDocuments.filter(tempId => tempId !== this.documentRequirements[docIndex]._tempId);
      
      this.showToast('Error', `Failed to upload ${file.name}: ${error.message}`, 'error');
    }
  }

  handleSendDocumentRequest(event) {
    const tempId = event.currentTarget.dataset.id;
    const documentData = this.findDocument(tempId);
    
    if (!documentData) {
      this.showToast('Error', 'Document not found', 'error');
      return;
    }
    
    // Add to requested array using _tempId
    this.requestedDocuments = [...this.requestedDocuments, documentData._tempId];
    
    this.showToast('Success', `Document request sent for ${documentData.name}`, 'success');
  }

  async handleDeleteDocument(event) {
    const tempId = event.currentTarget.dataset.id;
    const documentData = this.findDocument(tempId);
    
    if (!documentData) {
      this.showToast('Error', 'Document not found', 'error');
      return;
    }
    
    try {
      const uploadedFile = this.getUploadedFileForDocument(documentData);
      
      if (uploadedFile) {
        const response = await deleteDocument({ docId: uploadedFile.docId });
        
        this.uploadedDocuments = this.uploadedDocuments.filter(doc => 
          doc.docId !== uploadedFile.docId
        );
        
        // Update compliance field if mapping exists
        if (documentData.complianceField && this.policy.Id) {
          await this.updateComplianceField(documentData.complianceField, 'No');
        }
      } else if (this.requestedDocuments.includes(documentData._tempId)) {
        // Document was requested but not uploaded, remove from requested array
        this.requestedDocuments = this.requestedDocuments.filter(id => id !== documentData._tempId);
        this.showToast('Success', 'Document request removed', 'success');
      }
      
    } catch (error) {
      console.error('Error deleting document:', error);
      this.showToast('Error', `Failed to delete document: ${error.message}`, 'error');
    }
  }

  handleDocumentsRequested(event) {
    const { requestedDocuments, additionalDocuments } = event.detail;
    
    // Mark pending documents as requested
    requestedDocuments.forEach(doc => {
      if (!this.requestedDocuments.includes(doc._tempId)) {
        this.requestedDocuments.push(doc._tempId);
      }
    });

    this.additionalRequestedDocuments = additionalDocuments;
  }

  handleRequestDocumentsFromInsured() {
    this.showDocumentRequestModal = true;
  }

  handleNext() {
    const validation = this.validateRequiredDocuments();
    
    if (validation.isValid) {
      this.dispatchEvent(new CustomEvent('documentscomplete', {
        detail: {
          documents: this.allDocumentTypes,
          uploadedDocuments: this.uploadedDocuments,
          requestedDocuments: Array.from(this.requestedDocuments),
          validation: validation
        }
      }));
    } else {
      this.showToast('Error', validation.message, 'error');
    }
  }

  async updateComplianceField(fieldName, value) {
    try {
      const fields = { Id: this.policy.Id };
      fields[fieldName] = value;
      await updateRecord({ fields });
    } catch (error) {
      console.error('Error updating compliance field:', error);
      this.showToast('Error', 'Failed to update record: ' + (error.body?.message || error.message), 'error');
    }
  }

  isRequiredDocument(documentName) {
    // This will be expanded based on policy/coverage type requirements
    // This method can be enhanced later to check specific policy types
    const requiredDocuments = ['Signed Application'];
    return requiredDocuments.includes(documentName);
  }

  validateRequiredDocuments() {
    if (!this.documentRequirements || this.documentRequirements.length === 0) {
      return { isValid: false, missingDocuments: [], message: 'No document requirements found' };
    }

    const requiredDocs = this.documentRequirements.filter(doc => doc.isRequired);
    
    if (requiredDocs.length === 0) {
      return { isValid: true, missingDocuments: [], message: 'No required documents for this policy type' };
    }

    const missingDocuments = [];
    
    for (const doc of requiredDocs) {
      const status = this.determineDocumentStatus(doc);
      
      if (status !== this.STATUS.UPLOADED && 
          status !== this.STATUS.REQUESTED) {
        missingDocuments.push({
          name: doc.name,
          genCode: doc.genCode,
          description: doc.description
        });
      }
    }

    const isValid = missingDocuments.length === 0;
    let message = '';
    
    if (isValid) {
      message = 'All required documents are present';
    } else if (missingDocuments.length === 1) {
      message = `Missing required document: ${missingDocuments[0].name}`;
    } else {
      const docNames = missingDocuments.map(doc => doc.name).join(', ');
      message = `Missing ${missingDocuments.length} required documents: ${docNames}`;
    }

    return {
      isValid,
      missingDocuments,
      message
    };
  }

  // Show toast message
  showToast(title, message, variant) {
    const event = new ShowToastEvent({
      title: title,
      message: message,
      variant: variant
    });
    this.dispatchEvent(event);
  }
}