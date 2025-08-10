import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { updateRecord } from 'lightning/uiRecordApi';
import getDocumentMapperByDepartmentByPolicyType from '@salesforce/apex/RI_DocumentMapperController.getDocumentMapperByDepartmentByPolicyType';
import getUploadedDocuments from '@salesforce/apex/RI_DocumentUploadController.searchDocuments';
import getSynergyToken from '@salesforce/apex/RI_DocumentUploadController.getSynergyToken';
import getUploadUrl from '@salesforce/apex/RI_DocumentUploadController.getUploadUrl';
import prepareUploadRequest from '@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest';
import deleteDocument from '@salesforce/apex/RI_VDocAPIService.deleteDocument';

// Schema field imports
import SIGNED_APPLICATION_PROVIDED_FIELD from '@salesforce/schema/VRNA__Policy__c.Signed_Application_provided__c';
import PROOF_OF_PRIOR_FIELD from '@salesforce/schema/VRNA__Policy__c.Proof_of_Prior__c';
import ANY_EXCLUDED_DRIVERS_FIELD from '@salesforce/schema/VRNA__Policy__c.Any_excluded_drivers__c';
import UM_LIMITS_LESS_THAN_BI_FIELD from '@salesforce/schema/VRNA__Policy__c.UM_UIM_is_rejected_lower_limit_than_BI__c';
import PIP_REJECTED_FIELD from '@salesforce/schema/VRNA__Policy__c.PIP_Rejected__c';
import DEFENSIVE_DRIVING_DISCOUNT_APPLIED_FIELD from '@salesforce/schema/VRNA__Policy__c.Defensive_Driving_Discount_Applied__c';
import GOOD_STUDENT_DISCOUNT_APPLIED_FIELD from '@salesforce/schema/VRNA__Policy__c.Good_Student_Discount_Applied__c';
import PROOF_OF_HOMEOWNERSHIP_DISCOUNT_APPLIED_FIELD from '@salesforce/schema/VRNA__Policy__c.Proof_of_Homeownership_Discount_Applied__c';
import ADDRESS_DISCREPANCIES_FIELD from '@salesforce/schema/VRNA__Policy__c.Address_Discrepancies__c';
import CENTRAL_ALARM_DISCOUNT_APPLIED_FIELD from '@salesforce/schema/VRNA__Policy__c.Central_Alarm_Discount_Applied__c';
import WIND_MITIGATION_DISCOUNT_APPLIED_FIELD from '@salesforce/schema/VRNA__Policy__c.Wind_Mitigation_discount__c';
import FOUR_POINT_INSPECTION_FIELD from '@salesforce/schema/VRNA__Policy__c.Have_4_point_inspections_done__c';
import FLOOD_POLICY_REJECTION_ACCEPTANCE_FORM_FIELD from '@salesforce/schema/VRNA__Policy__c.Flood_Policy_Rejection_Acceptance_Form__c';
import PROOF_OF_PRIOR_OR_NEW_PURCHASE_FIELD from '@salesforce/schema/VRNA__Policy__c.Proof_of_Prior_New_Purchase_Provided__c';
import NFIP_POLICY_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.NFIP_Policy_Submitted__c';
import CARRIER_REQUESTED_PHOTOS_FIELD from '@salesforce/schema/VRNA__Policy__c.Carrier_Requested_Photos__c';
import DIFFERENT_CARRIERS_FOR_UNDERLYING_POLICIES_FIELD from '@salesforce/schema/VRNA__Policy__c.Different_carriers_for_base_policies__c';
import BENEFICIARY_FORMS_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Beneficiary_Forms_Submitted__c';
import BENEFICIARY_AND_TAX_FORMS_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Beneficiary_and_Tax_Forms_Submitted__c';
import LOSS_RUNS_PROVIDED_WITH_THE_QUOTE_FIELD from '@salesforce/schema/VRNA__Policy__c.Loss_Runs_Provided_with_the_Quote__c';
import TERRORISM_FORM_SIGNED_IF_REJECTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Terrorism_Form_Signed_if_Rejected__c';
import QUOTE_PROPOSAL_SIGNED_FIELD from '@salesforce/schema/VRNA__Policy__c.Quote_Proposal_Signed__c';
import SUPPLEMENTAL_APPLICATIONS_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Supplemental_Applications_Submitted__c';
import DILIGENT_EFFORT_FORMS_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Diligent_Effort_Forms_Submitted__c';
import UM_UIM_IS_REJECTED_FIELD from '@salesforce/schema/VRNA__Policy__c.UM_UIM_is_Rejected__c';
import TERRORISM_FORM_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Terrorism_Form_Submitted__c';
import POLICY_BINDER_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Binder_Submitted__c';
import MVR_PROVIDED_WITH_QUOTE_FIELD from '@salesforce/schema/VRNA__Policy__c.MVRs_Provided_with_Quote_if_Applicable__c';
import IFTA_REPORTS_PROVIDED_WITH_QUOTE_FIELD from '@salesforce/schema/VRNA__Policy__c.IFTA_reports_provided_with_the_quote__c';
import FEIN_MC_DOT_NUMBERS_PROVIDED_FIELD from '@salesforce/schema/VRNA__Policy__c.FEIN_MC_DOT_numbers_provided__c';
import QUOTE_PROPOSAL_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Quote_Proposal_Submitted__c';

const COMPLIANCE_FIELD_MAP = {
  'signedApplication': SIGNED_APPLICATION_PROVIDED_FIELD.fieldApiName,
  'proofOfPrior': PROOF_OF_PRIOR_FIELD.fieldApiName,
  'excludedDrivers': ANY_EXCLUDED_DRIVERS_FIELD.fieldApiName,
  'umUimRejection': UM_LIMITS_LESS_THAN_BI_FIELD.fieldApiName,
  'defensiveDriving': DEFENSIVE_DRIVING_DISCOUNT_APPLIED_FIELD.fieldApiName,
  'goodStudent': GOOD_STUDENT_DISCOUNT_APPLIED_FIELD.fieldApiName,
  'homeownershipProof': PROOF_OF_HOMEOWNERSHIP_DISCOUNT_APPLIED_FIELD.fieldApiName,
  'pipRejection': PIP_REJECTED_FIELD.fieldApiName,
  'addressDiscrepancy': ADDRESS_DISCREPANCIES_FIELD.fieldApiName,
  'centralAlarm': CENTRAL_ALARM_DISCOUNT_APPLIED_FIELD.fieldApiName,
  'windMitigation': WIND_MITIGATION_DISCOUNT_APPLIED_FIELD.fieldApiName,
  'fourPointInspection': FOUR_POINT_INSPECTION_FIELD.fieldApiName,
  'floodWaiverForm': FLOOD_POLICY_REJECTION_ACCEPTANCE_FORM_FIELD.fieldApiName,
  'proofOfPriorOrPurchase': PROOF_OF_PRIOR_OR_NEW_PURCHASE_FIELD.fieldApiName,
  'nfipPolicy': NFIP_POLICY_SUBMITTED_FIELD.fieldApiName,
  'carrierPhotos': CARRIER_REQUESTED_PHOTOS_FIELD.fieldApiName,
  'differentCarriers': DIFFERENT_CARRIERS_FOR_UNDERLYING_POLICIES_FIELD.fieldApiName,
  'beneficiaryForms': BENEFICIARY_FORMS_SUBMITTED_FIELD.fieldApiName,
  'beneficiaryAndTaxForms': BENEFICIARY_AND_TAX_FORMS_SUBMITTED_FIELD.fieldApiName,
  'lossRuns': LOSS_RUNS_PROVIDED_WITH_THE_QUOTE_FIELD.fieldApiName,
  'terrorismForm': TERRORISM_FORM_SIGNED_IF_REJECTED_FIELD.fieldApiName,
  'quoteProposal': QUOTE_PROPOSAL_SIGNED_FIELD.fieldApiName,
  'supplementalApplications': SUPPLEMENTAL_APPLICATIONS_SUBMITTED_FIELD.fieldApiName,
  'diligentEffortForms': DILIGENT_EFFORT_FORMS_SUBMITTED_FIELD.fieldApiName,
  'umUimRejected': UM_UIM_IS_REJECTED_FIELD.fieldApiName,
  'terrorismFormSubmitted': TERRORISM_FORM_SUBMITTED_FIELD.fieldApiName,
  'policyBinder': POLICY_BINDER_SUBMITTED_FIELD.fieldApiName,
  'mvrs': MVR_PROVIDED_WITH_QUOTE_FIELD.fieldApiName,
  'iftaReports': IFTA_REPORTS_PROVIDED_WITH_QUOTE_FIELD.fieldApiName,
  'identificationNumbers': FEIN_MC_DOT_NUMBERS_PROVIDED_FIELD.fieldApiName,
  'quoteProposalSubmitted': QUOTE_PROPOSAL_SUBMITTED_FIELD.fieldApiName
};

export default class Ri_ComplianceDocuments extends LightningElement {
  @api account;
  @api policy;

  // Base document requirements from Apex
  // Type: Array<{
  //   name: string,         // Document_Label__c
  //   genCode: string,      // VDocs_GenCode__c
  //   description: string,  // Description__c
  //   isRequired: boolean,  // Whether document is required
  //   fieldName: string,    // Mapped field name for compliance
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
  
  // Array of _tempIds that have been requested from client
  // Type: Array<string> - each string is a _tempId from documentRequirements
  @track requestedDocuments = [];
  
  // UI state
  @track isLoading = false;
  @track error;
  @track showUploadModal = false;
  @track currentDocumentForUpload = null;
  @track showAddDocumentSection = false;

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
          fieldName: this.getFieldNameForDocument(docMapper.Document_Label__c),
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
  //   // All properties from documentRequirements (name, genCode, description, isRequired, fieldName, complianceField, _tempId)
  //   status: string,        // Current status: 'pending', 'uploading', 'uploaded', 'requested', 'received'
  //   statusClass: string,   // CSS class for styling: 'status-pending', 'status-uploading', etc.
  //   statusText: string,    // Human readable status: 'Pending', 'Uploading...', 'Uploaded', etc.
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

    return this.documentRequirements.map(doc => {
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
    // Since we're now using _tempId arrays, we can't easily get the request date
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

  handleRequestDocumentsFromInsured() {
    // Implementation for bulk document requests
  }

  handleNext() {
    const hasRequiredDocuments = this.allDocumentTypes.some(doc => 
      doc.isRequired && (doc.isUploaded || doc.isRequested)
    );
    
    if (hasRequiredDocuments) {
      this.dispatchEvent(new CustomEvent('documentscomplete', {
        detail: {
          documents: this.allDocumentTypes,
          uploadedDocuments: this.uploadedDocuments,
          requestedDocuments: Array.from(this.requestedDocuments)
        }
      }));
    } else {
      this.showToast('Warning', 'Please upload or request all required documents before proceeding', 'warning');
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
    const requiredDocuments = ['Signed Application'];
    return requiredDocuments.includes(documentName);
  }

  getFieldNameForDocument(documentName) {
    // Map document names to field names
    const fieldMap = {
      'Signed Application': 'signedApplication',
      'Proof of Prior': 'proofOfPrior',
      'Driver Exclusion': 'excludedDrivers',
      'Defensive Driving Discount': 'defensiveDriving',
      'Good Student Discount': 'goodStudent',
      'Proof of Homeownership': 'homeownershipProof'
    };
    return fieldMap[documentName];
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