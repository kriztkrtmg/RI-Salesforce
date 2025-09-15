import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { updateRecord } from 'lightning/uiRecordApi';
import getDocumentMapperForCustomer from '@salesforce/apex/RI_DocumentMapperController.getDocumentMapperForCustomer';
import getUploadedDocuments from '@salesforce/apex/RI_DocumentUploadController.searchDocuments';
import getSynergyToken from '@salesforce/apex/RI_DocumentUploadController.getSynergyToken';
import getUploadUrl from '@salesforce/apex/RI_DocumentUploadController.getUploadUrl';
import prepareUploadRequest from '@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest';
import deleteDocument from '@salesforce/apex/RI_VDocAPIService.deleteDocument';
import getSubmissions from '@salesforce/apex/RI_DocuSealSubmissionController.getSubmissionsNonCacheable';

export default class Ri_ComplianceDocuments extends LightningElement {
  @api account;
  @api policy;
  @api isSubmitting;
  @api showBackButton = false;

  connectedCallback() {
    // Always refresh eSign submissions when component loads
    if (this.policy && this.policy.Id) {
      this.refreshESignSubmissions();
    }
  }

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
  // Type: Array<{
  //   _tempId: string,      // _tempId from documentRequirements
  //   requestDate: string   // Date when requested (YYYY-MM-DD format)
  // }>
  @track requestedDocuments = [];

  // Documents requested via E-Sign (legacy - for current session only)
  // Type: Array<{
  //   _tempId: string,      // _tempId from documentRequirements
  //   requestDate: string   // Date when requested (YYYY-MM-DD format)
  // }>
  @track eSignRequestedDocuments = [];

  // Actual eSign submissions from database
  // Type: Map<string, ESignSubmissionWrapper> - key is document type name
  @track eSignSubmissions = new Map();

  // Additional documents requested (not from document requirements)
  // Type: Array<{
  //   name: string,         // Document name entered by user
  //   _tempId: string,      // Unique UUID for tracking in UI
  //   requestDate: string   // Date when requested
  // }>
  @track additionalRequestedDocuments = [];

  // Manual uploads (not from document requirements)
  // Type: Array<{
  //   docId: string,        // VDocs document ID
  //   genCode: string,      // Document type code
  //   documentName: string, // Document name/label
  //   fileName: string,     // Original uploaded filename
  //   uploadDate: string,   // Document upload date
  //   _tempId: string       // Unique UUID for tracking in UI
  // }>
  @track manualUploadedDocuments = [];

  // UI state
  @track showUploadModal = false;
  @track showDocumentRequestModal = false;
  @track isLoading = false;

  falseValue = false;

  get STATUS() {
    return {
      PENDING: 'pending',
      UPLOADING: 'uploading',
      UPLOADED: 'uploaded',
      REQUESTED: 'requested',
      ESIGN_REQUESTED: 'esign_requested',
      DECLINED: 'declined',
      CANCELLED: 'cancelled'
    };
  }

  commonPersonalRequiredDocuments = ["Signed Application"];
  commonCommercialRequiredDocuments = ["Signed Application", "Policy Binder", "Quote Proposal"];
  commonTruckingRequiredDocuments = ["Signed Application", "FEIN/MC/DOT numbers", "Quote Proposal", "Policy Binder"];

  requiredDocumentsMap = {
    // Personal
    "Personal Auto": ["Proof of Prior"],
    "Homeowners": ["Proof of New Purchase"],
    "Condo": ["Proof of New Purchase"],
    "Condominium": ["Proof of New Purchase"],
    "Dwelling Fire": ["Proof of New Purchase"],
    "Wind": ["Diligent Effort Form"],
    "Individual Life": ["Beneficiary Form"],
    "Life": ["Beneficiary Information", "Tax Form"],

    // Commercial
    "Worker's Compensation": ["Signed Officer Include/Exclude Form"],
  }

  getRequiredDocuments(department,policyType) {
    switch(department) {
      case "Personal":
        return [...this.commonPersonalRequiredDocuments, ...(this.requiredDocumentsMap[policyType] ?? [])];
      case "Commercial":
        return [...this.commonCommercialRequiredDocuments, ...(this.requiredDocumentsMap[policyType] ?? [])];
      case "Trucking":
        return this.commonTruckingRequiredDocuments;
      default:
        console.warn(`Unexpected department type: ${department}`);
        return [];
    }
  }

  // Get document requirements based on department and policy type
  @wire(getDocumentMapperForCustomer, {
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
          isRequired: this.isRequiredDocument(docMapper.Document_Label__c, this.policy.VRNA__Department__c, this.policy.VRNA__Policy_Type__c),
          complianceField: docMapper.Corresponding_Field_API_Name__c,
          isCustomerFacing: docMapper.Customer_Facing__c,
          isESignRequested: docMapper.Esign_Requested__c,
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


  // Process eSign submissions data (extracted for reuse)
  processESignSubmissions(data) {
    // Group by Document_Type__c and keep only the latest record for each type
    const submissionsByType = new Map();

    data.forEach(submission => {
      const docType = submission.Document_Type__c;
      const existingSubmission = submissionsByType.get(docType);

      if (!existingSubmission || submission.CreatedDate > existingSubmission.CreatedDate) {
        submissionsByType.set(docType, submission);
      }
    });

    this.eSignSubmissions = submissionsByType;

    // Force reactivity update
    this.eSignSubmissions = new Map(this.eSignSubmissions);
  }

  // Main aggregator - combines all state sources
  // Returns: Array<{
  //   // All properties from documentRequirements
  //   status: string,        // Current status: 'pending', 'uploading', 'uploaded', 'requested', 'esign_requested'
  //   statusClass: string,   // CSS class for styling: 'status-pending', 'status-uploading', etc.
  //   statusText: string,    // Status text such as 'Pending', 'Uploading...', 'Uploaded', etc.
  //
  //   // State flags for easy template usage
  //   isPending: boolean,
  //   isUploading: boolean,
  //   isUploaded: boolean,
  //   isRequested: boolean,
  //   isESignRequested: boolean,
  //   isCustomerFacing: boolean,
  //
  //   // Additional metadata
  //   uploadedFile: {docId: string, genCode: string, documentName: string, fileName: string, uploadDate: string} | null,
  //   date: string | null
  // }>
  get allDocumentTypes() {
    if (!this.documentRequirements || this.documentRequirements.length === 0) {
      return [];
    }

    // Start with document requirements
    const documentTypes = this.documentRequirements.map(doc => {
      // Determine current status based on all state sources
      const status = this.determineDocumentStatus(doc);

      const result = {
        ...doc,
        status: status,
        statusClass: this.getStatusClass(status),
        statusText: this.getStatusText(status),

        // State flags for easy template usage
        isPending: status === this.STATUS.PENDING,
        isUploading: status === this.STATUS.UPLOADING,
        isUploaded: status === this.STATUS.UPLOADED,
        isRequested: status === this.STATUS.REQUESTED,
        // isESignRequested should be based on document requirements, not current status
        isESignRequested: doc.isESignRequested,
        // Show action buttons for pending, declined, or eSign requested statuses
        showActionButtons: this.shouldShowActionButtons(status),

        // Additional metadata
        uploadedFile: this.getUploadedFileForDocument(doc),
        date: this.getDateForDocument(doc)
      };
      return result;
    });

    // Add additional requested documents
    const additionalDocs = this.additionalRequestedDocuments.map(doc => ({
      name: doc.name,
      genCode: null,
      description: 'Additional document requested',
      isRequired: false,
      complianceField: null,
      _tempId: doc._tempId,
      status: this.STATUS.REQUESTED,
      statusClass: this.getStatusClass(this.STATUS.REQUESTED),
      statusText: this.getStatusText(this.STATUS.REQUESTED),

      // State flags
      isPending: false,
      isUploading: false,
      isUploaded: false,
      isRequested: true,
      isESignRequested: false,

      // Additional metadata
      uploadedFile: null,
      date: this.formatDateForDisplay(doc.requestDate)
    }));

    const manualDocs = this.manualUploadedDocuments.map(doc => ({
      name: doc.documentName,
      genCode: doc.genCode,
      description: 'Manually uploaded document',
      isRequired: false,
      complianceField: null,
      _tempId: doc._tempId,
      status: this.STATUS.UPLOADED,
      statusClass: this.getStatusClass(this.STATUS.UPLOADED),
      statusText: this.getStatusText(this.STATUS.UPLOADED),

      // State flags
      isPending: false,
      isUploading: false,
      isUploaded: true,
      isRequested: false,
      isESignRequested: false,

      // Additional metadata
      uploadedFile: doc,
      date: this.formatDateForDisplay(doc.uploadDate)
    }));

    // Sort all documents with customer-facing first, then by required status
    const allDocs = [...documentTypes, ...additionalDocs, ...manualDocs];
    return allDocs.sort((a, b) => {
      // First sort by customer-facing (true first)
      if (a.isCustomerFacing !== b.isCustomerFacing) {
        return b.isCustomerFacing - a.isCustomerFacing;
      }
      // Then sort by required status (required first)
      if (a.isRequired !== b.isRequired) {
        return b.isRequired - a.isRequired;
      }
      // Finally sort alphabetically by name
      return a.name.localeCompare(b.name);
    });
  }

  get availableDocuments() {
    if (!this.documentRequirements || this.documentRequirements.length === 0) {
      return [];
    }

    return this.documentRequirements.filter(doc => {
      const status = this.determineDocumentStatus(doc);
      return status === this.STATUS.PENDING &&
             doc.genCode !== 'SIGNAPP' &&
             doc.isCustomerFacing === true; // Filter the customer facing documents only to be available for outbound requests
    });
  }

  get isSubmitDisabled() {
    return this.isSubmitting || this.isLoading;
  }

  get completedDocumentsCount() {
    if (!this.allDocumentTypes || this.allDocumentTypes.length === 0) {
      return 0;
    }
    return this.allDocumentTypes.filter(doc => doc.isUploaded).length;
  }

  get totalDocumentsCount() {
    if (!this.allDocumentTypes || this.allDocumentTypes.length === 0) {
      return 0;
    }
    return this.allDocumentTypes.length;
  }

  // Required documents (both customer facing and non-customer facing)
  get requiredDocuments() {
    if (!this.allDocumentTypes || this.allDocumentTypes.length === 0) {
      return [];
    }
    return this.allDocumentTypes.filter(doc => doc.isRequired);
  }

  get requiredDocumentsCount() {
    return this.requiredDocuments.length;
  }

  // Customer facing documents (non-required only)
  get customerFacingDocuments() {
    if (!this.allDocumentTypes || this.allDocumentTypes.length === 0) {
      return [];
    }
    return this.allDocumentTypes.filter(doc => doc.isCustomerFacing && !doc.isRequired);
  }

  get customerFacingDocumentsCount() {
    return this.customerFacingDocuments.length;
  }

  // Non-customer facing documents (non-required only)
  get nonCustomerFacingDocuments() {
    if (!this.allDocumentTypes || this.allDocumentTypes.length === 0) {
      return [];
    }
    return this.allDocumentTypes.filter(doc => !doc.isCustomerFacing && !doc.isRequired);
  }

  get nonCustomerFacingDocumentsCount() {
    return this.nonCustomerFacingDocuments.length;
  }

  // Boolean getters for template conditional rendering
  get hasRequiredDocuments() {
    return this.requiredDocuments && this.requiredDocuments.length > 0;
  }

  get hasCustomerFacingDocuments() {
    return this.customerFacingDocuments && this.customerFacingDocuments.length > 0;
  }

  get hasNonCustomerFacingDocuments() {
    return this.nonCustomerFacingDocuments && this.nonCustomerFacingDocuments.length > 0;
  }

  @api
  validateDocuments() {
    const validation = this.validateRequiredDocuments();
    return {
      isValid: validation.isValid,
      missingDocuments: validation.missingDocuments,
      message: validation.message,
    };
  }

  async handlePendingComplianceQuestions() {
    try {
      if (!this.documentRequirements || this.documentRequirements.length === 0) {
        return { success: false, message: 'No document requirements found' };
      }

      const pendingDocs = this.documentRequirements.filter(doc => {
        const status = this.determineDocumentStatus(doc);
        return status !== this.STATUS.UPLOADED && doc.complianceField;
      });

      if (pendingDocs.length === 0) {
        return { success: true, message: 'No pending compliance questions to handle' };
      }

      const errors = [];

      if (pendingDocs.length > 0) {
        try {
          const fields = { Id: this.policy.Id };

          pendingDocs.forEach(doc => {
            if (doc.complianceField) {
              fields[doc.complianceField] = 'No';
            }
          });

          await updateRecord({ fields });

        } catch (error) {
          console.error('Failed to batch update compliance fields:', error);
          errors.push(`Batch update failed: ${error.message}`);
        }
      }

      if (errors.length > 0) {
        return {
          success: false,
          message: `Failed to update compliance questions: ${errors.join('; ')}`,
          errors
        };
      }

      return {
        success: true,
        message: `Updated compliance questions to 'No'`,
        updatedDocuments: pendingDocs.map(doc => ({
          name: doc.name,
          complianceField: doc.complianceField,
        }))
      };

    } catch (error) {
      console.error('Error handling compliance questions:', error);
      return {
        success: false,
        message: `Failed to handle compliance questions: ${error.message}`
      };
    }
  }

  determineDocumentStatus(doc) {
    if (this.uploadingDocuments.includes(doc._tempId)) {
      return this.STATUS.UPLOADING;
    }

    // Check for actual eSign submissions from database first
    const eSignSubmission = this.eSignSubmissions.get(doc.name);

    if (eSignSubmission) {
      if (eSignSubmission.Status__c === 'Completed') {
        return this.STATUS.UPLOADED;
      } else if (eSignSubmission.Status__c === 'Declined') {
        return this.STATUS.DECLINED;
      } else if (eSignSubmission.Status__c === 'Cancelled') {
        return this.STATUS.CANCELLED;
      } else if (eSignSubmission.Status__c === 'Submitted' ||
                 eSignSubmission.Status__c === 'Sent' ||
                 eSignSubmission.Status__c === 'Awaiting' ||
                 eSignSubmission.Status__c === 'Viewed') {
        return this.STATUS.ESIGN_REQUESTED;
      }
    }

    // Fallback to legacy session-based tracking
    if (this.eSignRequestedDocuments.some(esignDoc => esignDoc._tempId === doc._tempId)) {
      return this.STATUS.ESIGN_REQUESTED;
    }

    if (this.requestedDocuments.some(reqDoc => reqDoc._tempId === doc._tempId)) {
      return this.STATUS.REQUESTED;
    }

    if (this.uploadedDocuments && this.uploadedDocuments.length > 0) {
      const uploadedDoc = this.uploadedDocuments.find(uploadedDoc =>
        uploadedDoc.genCode === doc.genCode && uploadedDoc.documentName === doc.name
      );

      if (uploadedDoc) {
        return this.STATUS.UPLOADED;
      }
    }

    return this.STATUS.PENDING;
  }

  // Helper methods for getting document metadata
  // Parameters: doc - object from documentRequirements array
  getUploadedFileForDocument(doc) {
    if (this.uploadedDocuments && this.uploadedDocuments.length > 0) {
      const uploadedDoc = this.uploadedDocuments.find(uploadedDoc =>
        uploadedDoc.genCode === doc.genCode && uploadedDoc.documentName === doc.name
      );
      return uploadedDoc;
    }
    return null;
  }

  getDateForDocument(doc) {
    if (this.uploadingDocuments.includes(doc._tempId)) {
      return null;
    }

    if (this.uploadedDocuments && this.uploadedDocuments.length > 0) {
      const uploadedDoc = this.uploadedDocuments.find(uploadedDoc =>
        uploadedDoc.genCode === doc.genCode && uploadedDoc.documentName === doc.name
      );

      if (uploadedDoc && uploadedDoc.uploadDate) {
        return this.formatDateForDisplay(uploadedDoc.uploadDate);
      }
    }

    // Check for actual eSign submissions from database first
    const eSignSubmission = this.eSignSubmissions.get(doc.name);
    if (eSignSubmission) {
      // Use the most recent date available
      if (eSignSubmission.Completed_At__c) {
        return this.formatDateForDisplay(eSignSubmission.Completed_At__c);
      } else if (eSignSubmission.Declined_At__c) {
        return this.formatDateForDisplay(eSignSubmission.Declined_At__c);
      } else if (eSignSubmission.Sent_At__c) {
        return this.formatDateForDisplay(eSignSubmission.Sent_At__c);
      } else if (eSignSubmission.CreatedDate) {
        return this.formatDateForDisplay(eSignSubmission.CreatedDate);
      }
    }

    // Check if document was requested via document request
    const requestedDoc = this.requestedDocuments.find(reqDoc => reqDoc._tempId === doc._tempId);
    if (requestedDoc) {
      return this.formatDateForDisplay(requestedDoc.requestDate);
    }

    // Fallback to legacy session-based eSign tracking
    const esignDoc = this.eSignRequestedDocuments.find(esignDoc => esignDoc._tempId === doc._tempId);
    if (esignDoc) {
      return this.formatDateForDisplay(esignDoc.requestDate);
    }

    return null;
  }

  getStatusClass(status) {
    switch (status) {
      case this.STATUS.UPLOADED:
        return 'status-uploaded';
      case this.STATUS.REQUESTED:
        return 'status-requested';
      case this.STATUS.ESIGN_REQUESTED:
        return 'status-esign-requested';
      case this.STATUS.UPLOADING:
        return 'status-uploading';
      case this.STATUS.DECLINED:
        return 'status-declined';
      case this.STATUS.CANCELLED:
        return 'status-cancelled';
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
      case this.STATUS.ESIGN_REQUESTED:
        return 'E-Sign Requested';
      case this.STATUS.UPLOADING:
        return 'Uploading...';
      case this.STATUS.DECLINED:
        return 'Declined';
      case this.STATUS.CANCELLED:
        return 'Cancelled';
      default:
        return '';
    }
  }

  shouldShowActionButtons(status) {
    // Show action buttons for pending, declined, or cancelled statuses
    // Don't show for eSign requested (already sent) or uploaded (completed)
    return status === this.STATUS.PENDING ||
           status === this.STATUS.DECLINED ||
           status === this.STATUS.CANCELLED;
  }

  /**
   * Formats a date string or DateTime consistently for display
   * @param {string|DateTime} dateInput - Date string or DateTime to format
   * @returns {string} Formatted date string
   */
  formatDateForDisplay(dateInput) {
    if (!dateInput) return '';

    // Handle both string and DateTime objects
    const date = typeof dateInput === 'string' ? new Date(dateInput) : new Date(dateInput);
    return date.toLocaleDateString('en-US', {
      day: '2-digit',
      month: 'short',
      year: 'numeric'
    });
  }

  async handleFileChange(event) {
    const file = event.target.files[0];
    const tempId = event.target.dataset.id;

    if (!file) {return;}

    // File validation
    const MAX_FILE_SIZE = 10 * 1024 * 1024; // 10MB
    const ALLOWED_EXTENSIONS = ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png'];

    if (file.size > MAX_FILE_SIZE) {
      this.showToast('Error', 'File size must be less than 10MB', 'error');
      return;
    }

    const fileExtension = file.name.split('.').pop().toLowerCase();
    if (!ALLOWED_EXTENSIONS.includes(fileExtension)) {
      this.showToast(
        'Error',
        `File type not allowed. Allowed types: ${ALLOWED_EXTENSIONS.join(', ')}`,
        'error'
      );
      return;
    }

    const documentData = this.documentRequirements.find(doc => doc._tempId === tempId);
    if (!documentData) {
      this.showToast('Error', 'Document not found', 'error');
      return;
    }

    this.uploadingDocuments = [...this.uploadingDocuments, tempId];

    try {
      const documentUploadRequest = {
        fileName: file.name,
        fileExtension: file.name.split('.').pop(),
        recordId: this.policy.Id,
        documentType: documentData.genCode,
        notes: '',
      };

      const uploadRequest = await prepareUploadRequest({ documentUploadRequest });

      const [token, url] = await Promise.all([
        getSynergyToken(),
        getUploadUrl()
      ]);

      const formData = new FormData();
      formData.append('file', file);
      formData.append('uploadFileRequestMeta', uploadRequest);

      const response = await fetch(url, {
        method: 'POST',
        headers: {
          'Authorization': `Bearer ${token}`
        },
        body: formData
      });

      if (!response.ok) {
        throw new Error(`Upload failed: ${response.statusText}`);
      }

      const uploadResult = await response.json();

      if (!uploadResult || !Object.values(uploadResult).includes('Successfully linked file')) {
        throw new Error('Upload failed: Invalid response from server');
      }

      if (documentData.complianceField) {
        await this.updateComplianceField(documentData.complianceField, 'Yes');
      }

      const uploadedDoc = {
        docId: uploadResult.docId,
        genCode: documentData.genCode, // Use the document requirement's genCode, not the server response
        documentName: documentData.name,
        fileName: file.name,
        uploadDate: new Date().toISOString()
      };

      this.uploadedDocuments = [...(this.uploadedDocuments || []), uploadedDoc];
      this.uploadingDocuments = this.uploadingDocuments.filter(id => id !== tempId);

    } catch (error) {
      console.error('Upload error:', error);
      this.showToast('Error', `Upload failed: ${error.message}`, 'error');

      this.uploadingDocuments = this.uploadingDocuments.filter(id => id !== tempId);
    }
  }

  async handleDeleteDocument(event) {
    const documentId = event.currentTarget.dataset.id;

    const documentData = this.documentRequirements.find(doc => doc._tempId === documentId);

    if (documentData) {
      // Handle deletion of document requirement documents
      const uploadedFile = this.uploadedDocuments.find(uploadedDoc =>
        uploadedDoc.genCode === documentData.genCode && uploadedDoc.documentName === documentData.name
      );

      if (!uploadedFile) {
        this.showToast('Error', 'Uploaded file not found', 'error');
        return;
      }

      try {
        await deleteDocument({ doctId: uploadedFile.docId });
        this.uploadedDocuments = this.uploadedDocuments.filter(doc =>
          doc.docId !== uploadedFile.docId
        );

        if (documentData.complianceField) {
          await this.updateComplianceField(documentData.complianceField, 'No');
        }

        this.showToast('Success', 'Document deleted successfully', 'success');

      } catch (error) {
        this.showToast('Error', `Failed to delete document: ${error.message}`, 'error');
      }
    } else {
      // Handle deletion of manual uploaded documents
      const manualDoc = this.manualUploadedDocuments.find(doc => doc._tempId === documentId);
      if (!manualDoc) {
        this.showToast('Error', 'Document not found', 'error');
        return;
      }

      try {
        // For manual documents, we might not have a real docId, so just remove from the list
        if (manualDoc.docId && manualDoc.docId.startsWith('temp_')) {
          // This is a temporary document, just remove from list
          this.manualUploadedDocuments = this.manualUploadedDocuments.filter(doc =>
            doc._tempId !== documentId
          );
        } else {
          // This has a real document ID, try to delete from server
          await deleteDocument({ doctId: manualDoc.docId });
          this.manualUploadedDocuments = this.manualUploadedDocuments.filter(doc =>
            doc._tempId !== documentId
          );
        }
        this.showToast('Success', 'Document deleted successfully', 'success');

      } catch (error) {
        // Even if server deletion fails, remove from local list
        this.manualUploadedDocuments = this.manualUploadedDocuments.filter(doc =>
          doc._tempId !== documentId
        );
        this.showToast('Success', 'Document removed from list', 'success');
      }
    }
  }

  handleDocumentsRequested(event) {
    const { documents, additionalDocuments } = event.detail;
    const requestDate = new Date().toISOString().split('T')[0];

    const selectedDocumentObjects = documents.map(doc => ({
      _tempId: doc._tempId,
      requestDate: requestDate
    }));
    this.requestedDocuments = [...this.requestedDocuments, ...selectedDocumentObjects];

    const additionalDocsWithMetadata = additionalDocuments.map(docName => ({
      name: docName,
      _tempId: crypto.randomUUID(),
      requestDate: requestDate
    }));

    this.additionalRequestedDocuments = [...this.additionalRequestedDocuments, ...additionalDocsWithMetadata];
  }

  handleRequestDocumentsFromInsured() {
    this.showDocumentRequestModal = true;
  }

  handleCloseDocumentRequestModal() {
    this.showDocumentRequestModal = false;
  }

  async handleNext() {
    const validation = this.validateRequiredDocuments();

    if (validation.isValid) {
      try {
        this.isLoading = true;

        // Handle compliance questions first
        await this.handlePendingComplianceQuestions();

        this.dispatchEvent(new CustomEvent('completed', {
          detail: {
            documents: this.allDocumentTypes.filter(doc => doc.uploadedFile).map(doc => ({
              docId: doc.uploadedFile.docId,
              genCode: doc.genCode,
              documentName: doc.name
            }))
          }
        }));
      } catch (error) {
        this.showToast('Error', 'Failed to submit policy: ' + (error.body?.message || error.message), 'error');
      } finally {
        this.isLoading = false;
      }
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

  isRequiredDocument(documentName, department, policyType) {
    const requiredDocuments = this.getRequiredDocuments(department, policyType);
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

      if (status !== this.STATUS.UPLOADED
        && status !== this.STATUS.REQUESTED
        && status !== this.STATUS.ESIGN_REQUESTED) {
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

  showToast(title, message, variant) {
    const event = new ShowToastEvent({
      title: title,
      message: message,
      variant: variant
    });
    this.dispatchEvent(event);
  }

  async handleESignRequested(event) {
      const { success, documentType, error } = event.detail;

      if (success) {
          await this.updateDocumentStatusToESignRequested(documentType);
          this.refreshESignSubmissions();
          this.showToast('Success', `E-Sign request sent successfully`, 'success');
      } else {
          this.showToast('Error', `E-sign request failed: ${error}`, 'error');
      }
  }

  async updateDocumentStatusToESignRequested(documentType) {
      const doc = this.documentRequirements.find(doc =>
          doc.name === documentType
      );

      if (doc) {
          const requestDate = new Date().toISOString().split('T')[0];
          this.eSignRequestedDocuments = [{
              _tempId: doc._tempId,
              requestDate: requestDate
          }];
      }
  }


  // Method to refresh eSign submissions
  async refreshESignSubmissions() {
      try {
          const submissions = await getSubmissions({ parentId: this.policy.Id });
          this.processESignSubmissions(submissions);
      } catch (error) {
          console.error('Error refreshing eSign submissions:', error);
      }
  }

  handleOpenUploadModal() {
    this.showUploadModal = true;
  }

  handleCloseUploadModal() {
    this.showUploadModal = false;
  }



  // Handle upload success from ri-document-uploader
  handleUploadSuccess(event) {
    const { documentId, documentType, fileName } = event.detail;

    if(!documentType) {
      return;
    }

    const existingDoc = this.manualUploadedDocuments.find(doc => doc.docId === documentId);
    if (existingDoc) {
      return;
    }

    // Handle custom document types that aren't in requirements
    const manualDoc = {
      docId: documentId,
      genCode: documentType,
      documentName: fileName,
      fileName: fileName,
      uploadDate: new Date().toISOString(),
      _tempId: crypto.randomUUID() // Generate unique ID for tracking
    };

    // Add to manual uploaded documents array
    this.manualUploadedDocuments = [...this.manualUploadedDocuments, manualDoc];

    // Close the modal after successful upload
    this.handleCloseUploadModal();
  }

  handleBackClick() {
    // Dispatch back click event to parent
    this.dispatchEvent(new CustomEvent('backclick', {
      detail: {}
    }));
  }

}