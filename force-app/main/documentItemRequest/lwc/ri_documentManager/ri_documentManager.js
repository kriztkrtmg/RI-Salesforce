import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import { getRecord } from 'lightning/uiRecordApi';
import Id from '@salesforce/user/Id';
import userNameFIELD from '@salesforce/schema/User.Name';

// Document Mapper Controller
import getDocumentMapperForCustomer from '@salesforce/apex/RI_DocumentMapperController.getDocumentMapperForCustomer';

// Policy fields for mapper filtering
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import ISSUING_CARRIER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__c';
import PRIOR_EXPIRED_POLICY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Prior_Expired_Policy__c';

// Document Item Controller
import createDocumentItems from '@salesforce/apex/RI_DocumentItemController.createDocumentItems';
import getDocumentItems from '@salesforce/apex/RI_DocumentItemController.getDocumentItems';
import getESignSubmitters from '@salesforce/apex/RI_DocumentItemController.getESignSubmitters';
import markAsUploadedWithNote from '@salesforce/apex/RI_DocumentItemController.markAsUploadedWithNote';
import markAsRequested from '@salesforce/apex/RI_DocumentItemController.markAsRequested';
import markAsCancelledWithReason from '@salesforce/apex/RI_DocumentItemController.markAsCancelledWithReason';
import updateDocumentStatusWithReason from '@salesforce/apex/RI_DocumentItemController.updateDocumentStatusWithReason';
import markAsESignRequested from '@salesforce/apex/RI_DocumentItemController.markAsESignRequested';
import markAsWaiverRequested from '@salesforce/apex/RI_DocumentItemController.markAsWaiverRequested';
import fetchAndCreateDocumentItemsFromVdocs from '@salesforce/apex/RI_DocumentItemController.fetchAndCreateDocumentItemsFromVdocs';

// VDocs Upload
import getSynergyToken from '@salesforce/apex/RI_DocumentUploadController.getSynergyToken';
import getUploadUrl from '@salesforce/apex/RI_DocumentUploadController.getUploadUrl';
import prepareUploadRequest from '@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest';
import deleteDocument from '@salesforce/apex/RI_VDocAPIService.deleteDocument';
import getSynergyVDocsBaseUrl from '@salesforce/apex/RI_DocumentUploadController.getSynergyVDocsBaseUrl';
import isEAndOEvent from '@salesforce/apex/RI_DocumentUploadController.isEAndOEvent';
import getGenCode from '@salesforce/apex/RI_VDocAPIService.getGenCode';

// E-Sign
import recallSubmission from '@salesforce/apex/RI_DocuSealSubmissionController.recallSubmission';
import getReminderInfo from '@salesforce/apex/RI_DocumentReminderService.getReminderInfo';
import sendReminder from '@salesforce/apex/RI_DocumentReminderService.sendReminder';

const ENABLE_PREVIEW_LIST = ['jpeg', 'jpg', 'pdf', 'png'];

export default class Ri_documentManager extends LightningElement {
    @api recordId;           // Parent record ID (Policy, Account, or Submission)
    @api objectApiName;      // Parent object type
    @api showBackButton = false;
    @api isSubmitting = false;
    @api showNavigationFooter = false;  // Control visibility of Complete Submission and Back buttons
    @api continueButtonLabel = 'Complete Submission';  // e.g. 'Save and Continue' for Quick Create flow
    @api showSaveAndExitButton = false;  // When true, show "Save and Exit" on the left (Quick Create flow)
    @api isInModal = false;  // Flag to indicate if component is inside a modal
    
    get bottomNavigationClass() {
        return this.isInModal ? 'bottom-navigation in-modal' : 'bottom-navigation';
    }

    @track documentMappers = [];      // From Document_Mapper__c
    @track documentItems = [];        // From Document_Item__c (single source of truth)
    @track uploadingDocuments = [];   // Array of document IDs currently uploading
    @track expandedDocuments = new Set(); // Track which documents have expanded submitter details
    @track submittersByDocId = new Map(); // Cache submitters by document temp ID
    @track expandedGenCodeGroups = new Set(); // Track which gen code groups are expanded

    @track showUploadModal = false;
    @track showRequestModal = false;
    @track showWaiverModal = false;
    @track showEsignModal = false;
    @track showNotesModal = false;
    @track selectedDocumentNotes = '';
    @track isLoading = false;
    @track deletingDocumentId = null; // Track which document is being deleted
    @track showReminderModal = false;
    @track reminderDocumentItem = null;
    @track reminderInfo = null;
    @track selectedDocumentIds = []; // For bulk request
    @track selectedRequestGenCodes = []; // For document request modal preselection
    @track selectedRequestItemsByGenCode = new Map(); // Map of GenCode to {itemId, status} for document request modal
    @track preselectedUploadGenCode = null; // For upload modal document type preselection
    @track preselectedUploadDocumentName = null; // For upload modal document name (when opened from row)
    @track preselectedEsignDocumentType = null; // For e-sign modal document type preselection
    @track disableEsignDocumentTypeSelection = false; // Whether to disable document type selection in e-sign modal
    @track openActionMenuId = null; // which row's action dropdown is open
    @track openActionMenuStyle = ''; // inline style for fixed-position dropdown
    @track hasCheckedVdocs = false; // Flag to prevent multiple vdocs checks
    @track genCodeMap = {}; // Map of GenCode to description from vDocs

    wiredDocumentItemsResult;
    wiredPolicyRecord;

    falseValue = false;
    fileAccept = '.pdf,.doc,.docx,.jpg,.jpeg,.png';

    // Bound handler reference for global click listener
    _boundHandleGlobalClick;

    connectedCallback() {
        this._boundHandleGlobalClick = this.handleGlobalClick.bind(this);
        window.addEventListener('click', this._boundHandleGlobalClick);
        
        // Add explicit event listener for onesignrequested event as backup
        // The HTML attribute binding should work, but this ensures we catch the event
        this._boundHandleESignRequested = this.handleESignRequested.bind(this);
        this.addEventListener('onesignrequested', this._boundHandleESignRequested);
    }

    disconnectedCallback() {
        if (this._boundHandleGlobalClick) {
            window.removeEventListener('click', this._boundHandleGlobalClick);
        }
        if (this._boundHandleESignRequested) {
            this.removeEventListener('onesignrequested', this._boundHandleESignRequested);
        }
    }

    @wire(getRecord, { recordId: Id, fields: [userNameFIELD]})
    currentUserInfo({error, data}) {
        if (data) {
            this.currentUserName = data.fields.Name.value;
        } else if (error) {
            this.error = error ;
        }
    }

    // Fetch GenCode map from vDocs
    @wire(getGenCode)
    wiredGenCodes({ error, data }) {
        if (data && data.codes) {
            this.genCodeMap = data.codes;
        } else if (error) {
            console.error('Error fetching GenCodes:', error);
        }
    }

    // For Policy objects, fetch the record to get Department and Policy Type
    @wire(getRecord, {
        recordId: '$recordId',
        fields: [DEPARTMENT_FIELD, POLICY_TYPE_FIELD, ISSUING_CARRIER_FIELD, PRIOR_EXPIRED_POLICY_FIELD]
    })
    wiredPolicy(result) {
        if (this.objectApiName !== 'VRNA__Policy__c') {
            return; // Skip for non-Policy objects
        }

        this.wiredPolicyRecord = result;
        if (result.error) {
            console.error('Error loading policy:', result.error);
        }
    }

    // Extract department type from Policy record
    get departmentType() {
        if (this.objectApiName === 'VRNA__Policy__c' && this.wiredPolicyRecord?.data) {
            return this.wiredPolicyRecord.data.fields.VRNA__Department__c?.value;
        }
        return null;
    }

    // Extract policy type from Policy record
    get policyType() {
        if (this.objectApiName === 'VRNA__Policy__c' && this.wiredPolicyRecord?.data) {
            return this.wiredPolicyRecord.data.fields.VRNA__Policy_Type__c?.value;
        }
        return null;
    }

    // Extract issuing carrier from Policy record. Used as a reactive wire param so the document
    // mapper requirement re-evaluates (NB/Rewrite/Renewal classification) when the carrier changes,
    // without requiring a manual page refresh.
    get issuingCarrierId() {
        if (this.objectApiName === 'VRNA__Policy__c' && this.wiredPolicyRecord?.data) {
            return this.wiredPolicyRecord.data.fields.VRNA__Issuing_Carrier__c?.value;
        }
        return null;
    }

    // Extract prior expired policy from Policy record. Also a reactive wire param so the document
    // mapper requirement re-evaluates when the prior policy lookup changes (empty<->set, or to a
    // different prior), without requiring a manual page refresh.
    get priorExpiredPolicyId() {
        if (this.objectApiName === 'VRNA__Policy__c' && this.wiredPolicyRecord?.data) {
            return this.wiredPolicyRecord.data.fields.VRNA__Prior_Expired_Policy__c?.value;
        }
        return null;
    }

    // Determine parent type from objectApiName
    get parentType() {
        switch (this.objectApiName) {
            case 'VRNA__Policy__c':
                return 'Policy';
            case 'Account':
                return 'Account';
            case 'Underwriting_Submission__c':
                return 'Submission';
            default:
                console.error('Unknown object type:', this.objectApiName);
                return null;
        }
    }

    // Load document mappers based on parent object type
    @wire(getDocumentMapperForCustomer, {
        sObjectType: '$objectApiName',
        departmentType: '$departmentType',
        policyType: '$policyType',
        recordId: '$recordId',
        priorExpiredPolicyId: '$priorExpiredPolicyId',
        issuingCarrierId: '$issuingCarrierId'
    })
    wiredDocumentMappers(result) {
        const { error, data } = result;

        if (data) {
            this.documentMappers = data.map(mapper => ({
                mapperId: mapper.Id,
                name: mapper.Document_Label__c,
                genCode: mapper.VDocs_GenCode__c,
                description: mapper.Description__c,
                isApplicableForAllTypes: mapper.Is_Applicable_For_All_Types__c,
                applicableDepartmentType: mapper.Applicable_Department_Type__c,
                applicableSObjectType: mapper.Applicable_sObject_Type__c,
                isCustomerFacing: mapper.Customer_Facing__c,
                needsESign: mapper.Esign_Requested__c,
                isRequired: mapper.Is_Required__c,
                parentFieldApiName: mapper.Parent_Field_API_Name__c,
                agentLabel: mapper.Agent_Document_Label__c,
                customerLabel: mapper.Customer_Document_Label__c,
                _tempId: crypto.randomUUID()
            }));
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.showToast('Error', error.body?.message || 'Failed to load document requirements', 'error');
        }
    }

    // Load existing document items for this parent
    @wire(getDocumentItems, {
        parentId: '$recordId',
        parentType: '$parentType'
    })
    wiredDocumentItems(result) {
        this.wiredDocumentItemsResult = result;
        const { error, data } = result;

        if (data) {
            this.documentItems = data;
            this.error = undefined;
            
            // Load submitters for eSign items to compute display status
            this.loadESignSubmittersForStatusCheck(data).then(() => {
                // Force re-render after submitters are loaded by updating the Map reference
                this.submittersByDocId = new Map(this.submittersByDocId);
            });
            
            // Always check VDocs on first load to sync any new documents
            // This will create items for VDocs documents that don't have a matching VDocs_Document_ID__c
            if (!this.hasCheckedVdocs && this.recordId && this.parentType) {
                this.hasCheckedVdocs = true;
                this.fetchAndCreateFromVdocs();
            }
        } else if (error) {
            console.error('Error loading document items:', error);
            this.documentItems = [];
        }
    }

    // Fetch documents from vdocs and create document items
    async fetchAndCreateFromVdocs() {
        try {
            this.isLoading = true;
            const createdItems = await fetchAndCreateDocumentItemsFromVdocs({
                parentId: this.recordId,
                parentType: this.parentType
            });
            
            if (createdItems && createdItems.length > 0) {
                // Refresh the document items after creation
                await refreshApex(this.wiredDocumentItemsResult);
                this.showToast('Success', `Found and imported ${createdItems.length} document(s) from vdocs`, 'success');
            }
        } catch (error) {
            console.error('Error fetching documents from vdocs:', error);
            // Don't show error toast as this is a background operation
            // Only log for debugging
        } finally {
            this.isLoading = false;
        }
    }

    // Delete confirmation modal
    showDeleteConfirmModal = false;
    documentToDelete = null;
    deleteReason = '';
    cancelReason = '';
    get deleteReasonCharCount() {
        return this.deleteReason ? this.deleteReason.length : 0;
    }

    get isDeleteReasonTooShort() {
        const length = this.deleteReason ? this.deleteReason.trim().length : 0;
        return length > 0 && length < 20;
    }

    get isDeleteButtonDisabled() {
        const length = this.deleteReason ? this.deleteReason.trim().length : 0;
        return length < 20;
    }

    get cancelReasonCharCount() {
        return this.cancelReason ? this.cancelReason.length : 0;
    }

    get isCancelReasonTooShort() {
        const length = this.cancelReason ? this.cancelReason.trim().length : 0;
        return length > 0 && length < 20;
    }

    get isCancelButtonDisabled() {
        const length = this.cancelReason ? this.cancelReason.trim().length : 0;
        return length < 20;
    }


    // Cancel request confirmation modal
    showCancelConfirmModal = false;
    documentToCancel = null;

    // Search filter
    searchTerm = '';

    // Combine mappers with document items to show current status
    get hasSelectedDocuments() {
        return this.selectedDocumentIds.length > 0;
    }

    get hasNoSelectedDocuments() {
        return !this.hasSelectedDocuments;
    }

    get selectedDocumentsCount() {
        return this.selectedDocumentIds.length;
    }

    get selectedDocumentsCountText() {
        const count = this.selectedDocumentIds.length;
        if (count === 1) {
            return '1 item selected';
        }
        return `${count} items selected`;
    }

    get canRequestDocuments() {
        // Show request button if there are any pending customer-facing documents
        return this.allDocumentTypes.some(doc =>
            doc.status === 'Pending' && doc.isCustomerFacing === true
        );
    }

    get allDocumentTypes() {
        const documentsMap = new Map();

        // First, add all documents from mappers
        if (this.documentMappers && this.documentMappers.length > 0) {
            this.documentMappers.forEach(mapper => {
                // Find matching Document_Item__c record
                // For e-sign documents, also check by genCode alone since Document_Type__c might differ
                const item = this.documentItems.find(di => {
                    // Exact match on both fields
                    if (di.Document_Type__c === mapper.name && di.VDocs_GenCode__c === mapper.genCode) {
                        return true;
                    }
                    // For e-sign documents, match by genCode alone if it has an e-sign submission ID
                    if (di.VDocs_GenCode__c === mapper.genCode && di.ESign_Submission_ID__c) {
                        return true;
                    }
                    return false;
                });

                let status = item ? item.Status__c : 'Pending';
                const isUploading = this.uploadingDocuments.includes(mapper._tempId);
                
                // If it's a waiver with ESign_Submission_ID__c but status is still Pending, treat it as E-Sign Requested
                const isWaiver = item?.Source__c === 'Waiver';
                if (isWaiver && item?.ESign_Submission_ID__c && status === 'Pending') {
                    status = 'Waiver Requested';
                }
                
                // For eSign items (including waivers), compute display status based on submission statuses
                // Check submitters if item has ESign_Submission_ID__c and is in eSign/waiver status OR is a waiver with any status
                if (item?.ESign_Submission_ID__c) {
                    const isESignOrWaiverStatus = status === 'In Progress' || status === 'E-Sign Requested' || status === 'E-Sign In Progress' || status === 'E-Sign Completed' || status === 'Waiver Requested' || status === 'Waiver In Progress' || status === 'Waiver Completed';
                    
                    // Check submitters if it's an eSign/waiver status OR if it's a waiver (even with Pending status)
                    if (isESignOrWaiverStatus || (isWaiver && status === 'Pending')) {
                        const submitters = this.submittersByDocId.get(mapper._tempId) || [];
                        if (submitters.length > 0) {
                            const allCompleted = submitters.every(sub => 
                                sub.Status__c === 'Completed' || sub.Status__c === 'completed'
                            );
                            if (allCompleted) {
                                // For waivers, check Source__c - if 'Waiver', show 'Received' (like eSign), otherwise 'Waiver Completed'
                                if (isWaiver) {
                                    // Check Source__c to determine if it should show as 'Received'
                                    if (item?.Source__c === 'Waiver') {
                                        status = 'Received';
                                    } else {
                                        status = 'Waiver Completed';
                                    }
                                } else {
                                    status = 'E-Sign Completed';
                                }
                            } else {
                                // For waivers, use 'Waiver In Progress', for eSign use 'E-Sign In Progress'
                                if (isWaiver) {
                                    status = 'Waiver In Progress';
                                } else {
                                    status = 'E-Sign In Progress';
                                }
                            }
                        }
                    }
                }
                
                // Always use LastModifiedDate as it reflects any update to the record
                const lastUpdated = item?.LastModifiedDate || null;
                const requestDateForEsign = item?.Request_Date__c;
                
                const daysPending = this.calculateDaysPending(requestDateForEsign, status);
                const daysPendingText = this.getDaysPendingText(requestDateForEsign, status);
                // Show requested date if Request_Date__c has a value, regardless of status
                const showDaysPending = !!requestDateForEsign;
                const daysPendingClass = daysPending !== null && daysPending > 2 ? 'days-pending-overdue' : 'days-pending-normal';

                // Check if this document has e-sign submitters (including waivers)
                const hasESignSubmitters = item?.ESign_Submission_ID__c &&
                    (status === 'E-Sign Requested' || status === 'E-Sign In Progress' || status === 'E-Sign Completed' || status === 'Declined' ||
                     status === 'Waiver Requested' || status === 'Waiver In Progress' || status === 'Waiver Completed');
                const isExpanded = this.expandedDocuments.has(mapper._tempId);
                // Try both mapper tempId and item.Id as keys to get submitters
                const submitters = this.submittersByDocId.get(mapper._tempId) || 
                                  this.submittersByDocId.get(item?.Id) || 
                                  [];
                
                // Check if any submission is completed (for showing download button and hiding cancel button)
                // Use case-insensitive check and also check for exact match
                const hasCompletedSubmission = submitters.length > 0 && submitters.some(sub => {
                    const status = sub.Status__c;
                    return status === 'Completed' || status === 'completed' || 
                           (status && status.toLowerCase() === 'completed');
                });

                const doc = {
                    ...mapper,
                    // Prefer the stored Document_Type__c label from the item when it exists,
                    // otherwise fall back to the mapper label.
                    name: item?.Document_Type__c || mapper.name,
                    itemId: item?.Id,
                    status: isUploading ? 'Uploading' : status,
                    statusClass: this.getStatusClass(isUploading ? 'Uploading' : status),
                    statusText: this.getStatusText(isUploading ? 'Uploading' : status),
                    lastUpdated: lastUpdated,
                    formattedDate: this.formatDateForDisplay(lastUpdated),
                    formattedDateShort: this.formatDateShortForDisplay(lastUpdated),
                    uploadedFileName: item?.Uploaded_File_Name__c,
                    truncatedFileName: this.truncateFileName(item?.Uploaded_File_Name__c),
                    vdocsDocId: item?.VDocs_Document_ID__c,
                    isRequired: mapper.isRequired ?? item?.Is_Required__c ?? false,
                    isInternal: item?.Is_Internal__c || !mapper.isCustomerFacing,
                    canPreview: this.canPreviewDocument(item?.Uploaded_File_Name__c),
                    eSignSubmissionId: item?.ESign_Submission_ID__c,
                    eSignDocumentUrl: item?.ESign_Document_URL__c, // Use URL from document item
                    isESignDocument: !!(item?.ESign_Submission_ID__c) && item?.Source__c !== 'Waiver',
                    isWaiverDocument: !!(item?.ESign_Submission_ID__c) && item?.Source__c === 'Waiver',
                    notes: item?.Notes__c,
                    hasNotes: item?.Notes__c && item.Notes__c.trim().length > 0,
                    createdByName: item?.CreatedBy?.Name,
                    cancelledByName: item?.Cancelled_By__r?.Name,
                    formattedNotes: this.formatNotesForDisplay(item),
                    isPending: status === 'Pending',
                    isUploading: isUploading,
                    isUploaded: status === 'Uploaded' || status === 'E-Sign Completed' || status === 'Waiver Completed' || status === 'Received',
                    // For eSign in progress, show download if any submission is completed
                    canDownloadESign: (status === 'E-Sign In Progress' || status === 'In Progress') && hasCompletedSubmission && item?.Source__c !== 'Waiver',
                    // For waiver in progress, show download if any submission is completed
                    canDownloadWaiver: (status === 'E-Sign In Progress' || status === 'In Progress' || status === 'Waiver In Progress') && hasCompletedSubmission && item?.Source__c === 'Waiver',
                    isRequested: status === 'Requested',
                    isESignRequested: status === 'E-Sign Requested' && item?.Source__c !== 'Waiver',
                    isESignInProgress: status === 'E-Sign In Progress' && item?.Source__c !== 'Waiver',
                    isWaiverRequested: status === 'Waiver Requested',
                    isWaiverInProgress: status === 'Waiver In Progress',
                    isDeclined: status === 'Declined',
                    isCancelled: status === 'Cancelled',
                    isDeleted: status === 'Deleted',
                    isDeleting: this.deletingDocumentId === item?.Id, // Check if this document is being deleted
                    showActionButtons: this.shouldShowActionButtons(isUploading ? 'Uploading' : status),
                    rowClass: (mapper.isCustomerFacing ? 'customer-facing-row' : '') + (this.deletingDocumentId === item?.Id ? ' row-deleting' : ''),
                    isSelectable: mapper.isCustomerFacing && status !== 'Requested' && status !== 'E-Sign Requested',
                    isSelected: this.selectedDocumentIds.includes(mapper._tempId),
                    daysPending: daysPending,
                    daysPendingText: daysPendingText,
                    showDaysPending: showDaysPending,
                    daysPendingClass: daysPendingClass,
                    hasESignSubmitters: hasESignSubmitters,
                    isExpanded: isExpanded,
                    submitters: submitters,
                    expandIcon: isExpanded ? 'utility:chevrondown' : 'utility:chevronright',
                    isMenuOpen: this.openActionMenuId === mapper._tempId,
                    canCancelESign: !hasCompletedSubmission && item?.Source__c !== 'Waiver', // Show cancel only if none of the submissions are completed and not a waiver
                    cancelButtonClass: `row-action-button row-action-button_single row-action-button_secondary${!hasCompletedSubmission ? '' : ' row-action-button_disabled'}`,
                    cancelButtonTitle: !hasCompletedSubmission ? "Cancel E-Sign Request" : "Cancel E-Sign Request (Cannot cancel - Submission in progress)"
                };

                // Use itemId as key if exists, otherwise mapper tempId
                const key = item?.Id || mapper._tempId;
                documentsMap.set(key, doc);
            });
        }

        // Now add any Document_Item__c records that don't have a mapper
        if (this.documentItems && this.documentItems.length > 0) {
            this.documentItems.forEach(item => {
                // Skip if we already have this item from mapper
                if (documentsMap.has(item.Id)) {
                    return;
                }

                // This is a document without a mapper (e.g., manually uploaded)
                let status = item.Status__c;
                
                // If it's a waiver with ESign_Submission_ID__c but status is still Pending, treat it as Waiver Requested
                const isWaiver = item.Source__c === 'Waiver';
                if (isWaiver && item.ESign_Submission_ID__c && status === 'Pending') {
                    status = 'Waiver Requested';
                }
                
                // For eSign items and waivers, compute display status based on submission statuses
                // Check submitters if item has ESign_Submission_ID__c and is in eSign/waiver status
                if (item.ESign_Submission_ID__c) {
                    const isESignOrWaiverStatus = status === 'E-Sign Requested' || status === 'E-Sign In Progress' || status === 'E-Sign Completed' || status === 'Waiver Requested' || status === 'Waiver In Progress' || status === 'Waiver Completed';
                    
                    // Check submitters if it's an eSign/waiver status OR if it's a waiver (even with Pending status)
                    if (isESignOrWaiverStatus || (isWaiver && status === 'Pending')) {
                        const submitters = this.submittersByDocId.get(item.Id) || [];
                        if (submitters.length > 0) {
                            const allCompleted = submitters.every(sub => 
                                sub.Status__c === 'Completed' || sub.Status__c === 'completed'
                            );
                            if (allCompleted) {
                                // Set appropriate completed status based on whether it's a waiver or e-sign
                                if (isWaiver) {
                                    status = 'Waiver Completed';
                                } else {
                                    status = 'E-Sign Completed';
                                }
                            } else {
                                // Set appropriate in-progress status based on whether it's a waiver or e-sign
                                if (isWaiver) {
                                    status = 'Waiver In Progress';
                                } else {
                                    status = 'E-Sign In Progress';
                                }
                            }
                        }
                    }
                }
                
                // Always use LastModifiedDate as it reflects any update to the record
                const lastUpdated = item.LastModifiedDate || null;
                const requestDateForEsign = item.Request_Date__c;
                
                const daysPending = this.calculateDaysPending(requestDateForEsign, status);
                const daysPendingText = this.getDaysPendingText(requestDateForEsign, status);
                // Show requested date if Request_Date__c has a value, regardless of status
                const showDaysPending = !!requestDateForEsign;
                const daysPendingClass = daysPending !== null && daysPending > 2 ? 'days-pending-overdue' : 'days-pending-normal';

                // Check if this document has e-sign submitters (including waivers)
                const hasESignSubmitters = item.ESign_Submission_ID__c &&
                    (status === 'E-Sign Requested' || status === 'E-Sign In Progress' || status === 'E-Sign Completed' || status === 'Declined' ||
                     status === 'Waiver Requested' || status === 'Waiver In Progress' || status === 'Waiver Completed');
                const isExpanded = this.expandedDocuments.has(item.Id);
                const submitters = this.submittersByDocId.get(item.Id) || [];
                
                // Check if any submission is completed (for showing download button and hiding cancel button)
                // Use case-insensitive check and also check for exact match
                const hasCompletedSubmission = submitters.length > 0 && submitters.some(sub => {
                    const status = sub.Status__c;
                    return status === 'Completed' || status === 'completed' || 
                           (status && status.toLowerCase() === 'completed');
                });

                const doc = {
                    _tempId: item.Id, // Use item ID as temp ID
                    mapperId: null,
                    // For orphan items, always use the stored Document_Type__c as the primary name,
                    // falling back to other labels only if it's missing.
                    name: item.Document_Type__c || item.Agent_Document_Label__c || item.Customer_Document_Label__c || 'Unknown Document',
                    genCode: item.VDocs_GenCode__c,
                    description: item.Document_Description__c || '',
                    isCustomerFacing: !item.Is_Internal__c,
                    needsESign: item.Needs_ESign__c || false,
                    isRequired: item.Is_Required__c || false,
                    isApplicableForAllTypes: null, // Items without mappers don't have this field
                    parentFieldApiName: item.Parent_Field_API_Name__c,
                    agentLabel: item.Agent_Document_Label__c,
                    customerLabel: item.Customer_Document_Label__c,
                    itemId: item.Id,
                    status: status,
                    statusClass: this.getStatusClass(status),
                    statusText: this.getStatusText(status),
                    lastUpdated: lastUpdated,
                    formattedDate: this.formatDateForDisplay(lastUpdated),
                    formattedDateShort: this.formatDateShortForDisplay(lastUpdated),
                    uploadedFileName: item.Uploaded_File_Name__c,
                    truncatedFileName: this.truncateFileName(item.Uploaded_File_Name__c),
                    vdocsDocId: item.VDocs_Document_ID__c,
                    canPreview: this.canPreviewDocument(item.Uploaded_File_Name__c),
                    isInternal: item.Is_Internal__c,
                    eSignSubmissionId: item.ESign_Submission_ID__c,
                    eSignDocumentUrl: item.ESign_Document_URL__c, // Use URL from document item
                    isESignDocument: !!(item.ESign_Submission_ID__c) && item.VDocs_GenCode__c !== 'WAIVER',
                    isWaiverDocument: !!(item.ESign_Submission_ID__c) && item.Source__c === 'Waiver',
                    notes: item.Notes__c,
                    hasNotes: item.Notes__c && item.Notes__c.trim().length > 0,
                    createdByName: item.CreatedBy?.Name,
                    cancelledByName: item.Cancelled_By__r?.Name,
                    formattedNotes: this.formatNotesForDisplay(item),
                    isPending: status === 'Pending',
                    isUploading: false,
                    isUploaded: status === 'Uploaded' || status === 'E-Sign Completed' || status === 'Waiver Completed' || status === 'Received',
                    // For eSign in progress, show download if any submission is completed
                    canDownloadESign: (status === 'E-Sign In Progress' || status === 'In Progress') && hasCompletedSubmission && item.VDocs_GenCode__c !== 'WAIVER',
                    // For waiver in progress, show download if any submission is completed
                    canDownloadWaiver: (status === 'E-Sign In Progress' || status === 'In Progress' || status === 'Waiver In Progress') && hasCompletedSubmission && item.Source__c === 'Waiver',
                    isRequested: status === 'Requested',
                    isESignRequested: status === 'E-Sign Requested' && item.VDocs_GenCode__c !== 'WAIVER',
                    isESignInProgress: status === 'E-Sign In Progress' && item.VDocs_GenCode__c !== 'WAIVER',
                    isWaiverRequested: status === 'Waiver Requested',
                    isWaiverInProgress: status === 'Waiver In Progress',
                    isDeclined: status === 'Declined',
                    isCancelled: status === 'Cancelled',
                    isDeleted: status === 'Deleted',
                    isDeleting: this.deletingDocumentId === item.Id, // Check if this document is being deleted
                    showActionButtons: this.shouldShowActionButtons(status),
                    rowClass: (!item.Is_Internal__c ? 'customer-facing-row' : '') + (this.deletingDocumentId === item.Id ? ' row-deleting' : ''),
                    isSelectable: false, // Don't allow selection of items without mappers
                    isSelected: false,
                    daysPending: daysPending,
                    daysPendingText: daysPendingText,
                    showDaysPending: showDaysPending,
                    daysPendingClass: daysPendingClass,
                    hasESignSubmitters: hasESignSubmitters,
                    isExpanded: isExpanded,
                    submitters: submitters,
                    expandIcon: isExpanded ? 'utility:chevrondown' : 'utility:chevronright',
                    isMenuOpen: this.openActionMenuId === item.Id,
                    canCancelESign: !hasCompletedSubmission && item.VDocs_GenCode__c !== 'WAIVER', // Show cancel only if none of the submissions are completed and not a waiver
                    cancelButtonClass: `row-action-button row-action-button_single row-action-button_secondary${!hasCompletedSubmission ? '' : ' row-action-button_disabled'}`,
                    cancelButtonTitle: !hasCompletedSubmission ? "Cancel E-Sign Request" : "Cancel E-Sign Request (Cannot cancel - Submission in progress)"
                };

                documentsMap.set(item.Id, doc);
            });
        }

        // Convert map to array and sort
        const documents = Array.from(documentsMap.values());

        // Helper function to get document priority for sorting
        const getDocumentPriority = (doc) => {
            // 0. SIGNAPP gen code (highest priority)
            const genCode = (doc.genCode || '').toUpperCase();
            if (genCode === 'SIGNAPP') return 0;
            
            // 1. Mandatory Document Type (Is_Required__c = true)
            if (doc.isRequired) return 1;
            
            // 2. Document type configured for E-Sign (Esign_Requested__c = true)
            if (doc.needsESign) return 2;
            
            // 3. Customer Facing Document Type (Customer_Facing__c = true)
            if (doc.isCustomerFacing) return 3;
            
            // 4. Document Type Configured for that LOB (Is_Applicable_For_All_Types__c = false)
            if (doc.isApplicableForAllTypes === false) return 4;
            
            // 5. Other Document Type (gen code OTH)
            if (genCode === 'OTH') return 5;
            
            // Default: documents that don't match any category
            return 6;
        };

        documents.sort((a, b) => {
            const priorityA = getDocumentPriority(a);
            const priorityB = getDocumentPriority(b);
            
            // First, sort by priority
            if (priorityA !== priorityB) {
                return priorityA - priorityB;
            }
            
            // Within same priority, sort alphabetically by name
            return a.name.localeCompare(b.name);
        });

        const seenDocTypes = new Set();
        const docTypeCounts = new Map();
        let previousTypeKey = null;
        let previousDoc = null;
        
        // Count occurrences of each document type
        documents.forEach(doc => {
            const typeKey = (doc.name || '').trim();
            if (typeKey) {
                docTypeCounts.set(typeKey, (docTypeCounts.get(typeKey) || 0) + 1);
            }
        });
        
        documents.forEach((doc, index) => {
            const typeKey = (doc.name || '').trim();
            const typeCount = typeKey ? docTypeCounts.get(typeKey) : 0;
            
            // Check if this row has the same type as the previous row
            const isSameTypeAsPrevious = typeKey && typeKey === previousTypeKey;
            
            // If current row has same type as previous, mark previous row to remove bottom border
            if (isSameTypeAsPrevious && previousDoc) {
                previousDoc.hideBorderBottom = true;
                previousDoc.rowClass = previousDoc.rowClass ? previousDoc.rowClass + ' no-border-bottom' : 'document-row no-border-bottom';
            }
            
            doc.hideBorderTop = isSameTypeAsPrevious;
            // Set row class - add no-border-top if same type as previous
            doc.rowClass = isSameTypeAsPrevious ? 'document-row no-border-top' : 'document-row';
            
            if (typeKey && seenDocTypes.has(typeKey)) {
                // Subsequent row for same document type – hide label and icon
                doc.displayNameForType = '';
                doc.showCustomerIcon = false;
                // Always show document name (file name) - don't hide it
                doc.hideDocumentName = false;
            } else {
                // First row for this document type
                doc.displayNameForType = doc.name;
                doc.showCustomerIcon = !!doc.isCustomerFacing && !!typeKey;
                // Always show document name (file name)
                doc.hideDocumentName = false;
                if (typeKey) {
                    seenDocTypes.add(typeKey);
                }
            }
            
            previousTypeKey = typeKey;
            previousDoc = doc;
        });

        return documents;
    }



    // Filtered documents based on search term
    get filteredDocumentTypes() {
        if (!this.searchTerm || this.searchTerm.trim() === '') {
            return this.allDocumentTypes;
        }

        const searchLower = this.searchTerm.toLowerCase();
        return this.allDocumentTypes.filter(doc => {
            const nameMatch = doc.name?.toLowerCase().includes(searchLower);
            const agentLabelMatch = doc.agentLabel?.toLowerCase().includes(searchLower);
            const customerLabelMatch = doc.customerLabel?.toLowerCase().includes(searchLower);
            const typeMatch = doc.genCode?.toLowerCase().includes(searchLower);
            const statusMatch = doc.statusText?.toLowerCase().includes(searchLower);

            return nameMatch || agentLabelMatch || customerLabelMatch || typeMatch || statusMatch;
        });
    }

    handleSearchChange(event) {
        this.searchTerm = event.target.value;
    }

    // Group documents by gen code
    get groupedDocumentsByGenCode() {
        const groups = new Map();
        const otherDocuments = []; // Collect all OTH/empty/null genCode documents
        
        // Helper to check if a genCode should go to "Other Document" group
        const shouldGoToOtherDocument = (genCode) => {
            if (!genCode || genCode.trim() === '') {
                return true; // Empty or null genCode
            }
            const normalized = genCode.trim().toUpperCase();
            return normalized === 'OTH'; // OTH genCode
        };
        
        this.filteredDocumentTypes.forEach(doc => {
            const genCode = doc.genCode || '';
            const normalizedGenCode = genCode.trim() || 'OTH';
            
            // If genCode is OTH, empty, or null, add to "Other Document" group
            if (shouldGoToOtherDocument(genCode)) {
                otherDocuments.push(doc);
            } else {
                // Group by genCode
                if (!groups.has(normalizedGenCode)) {
                    groups.set(normalizedGenCode, []);
                }
                groups.get(normalizedGenCode).push(doc);
            }
        });
        
        // Add "Other Document" group if there are any OTH/empty/null documents
        // Use uppercase 'OTH' consistently
        if (otherDocuments.length > 0) {
            groups.set('OTH', otherDocuments);
        }

        // Helper function to get status priority for sorting within genCode groups
        const getStatusPriority = (status) => {
            if (!status) return 999; // Unknown status goes to bottom
            
            const statusUpper = status.toUpperCase();
            
            // 1. Uploaded (top) - includes Uploaded, E-Sign Completed, Waiver Completed, Received
            if (statusUpper === 'UPLOADED' || 
                statusUpper === 'E-SIGN COMPLETED' || 
                statusUpper === 'WAIVER COMPLETED' || 
                statusUpper === 'RECEIVED') {
                return 1;
            }
            
            // 2. Requested - includes Requested, E-Sign Requested, Waiver Requested
            if (statusUpper === 'REQUESTED' || 
                statusUpper === 'E-SIGN REQUESTED' || 
                statusUpper === 'WAIVER REQUESTED') {
                return 2;
            }
            
            // 3. Pending
            if (statusUpper === 'PENDING') {
                return 3;
            }
            
            // 4. Canceled/Deleted (bottom)
            if (statusUpper === 'CANCELLED' || statusUpper === 'DELETED') {
                return 4;
            }
            
            // Other statuses (like 'In Progress', 'Declined', etc.) go between Pending and Cancelled
            return 3.5;
        };

        // Sort documents within each genCode group by status priority
        groups.forEach((docs, genCode) => {
            docs.sort((a, b) => {
                const priorityA = getStatusPriority(a.status);
                const priorityB = getStatusPriority(b.status);
                
                // First, sort by status priority
                if (priorityA !== priorityB) {
                    return priorityA - priorityB;
                }
                
                // Within same status priority, maintain original order (or sort by date if needed)
                return 0;
            });
        });

        // Convert to array format with group info
        const groupedArray = Array.from(groups.entries()).map(([genCode, docs]) => {
            // Normalize genCode for expansion check (ensure uppercase for OTH)
            const normalizedGenCodeForExpansion = (genCode || '').toUpperCase();
            // Check expansion state - try both normalized and original
            const isExpanded = this.expandedGenCodeGroups.has(normalizedGenCodeForExpansion) || 
                              this.expandedGenCodeGroups.has(genCode) ||
                              (genCode && this.expandedGenCodeGroups.has(genCode.toUpperCase()));
            const isGroup = docs.length > 1;
            
            // Get display name - use "Other Document" for OTH genCode
            const getDisplayName = (genCode, doc) => {
                if (genCode === 'OTH' || genCode === 'oth') {
                    return 'Other Document';
                }
                return doc?.displayNameForType || doc?.name || genCode;
            };
            
            const mapperForGenCode = this.documentMappers.find(m => m.genCode === genCode);
            const mapperIsRequired = mapperForGenCode?.isRequired || false;
            
            // For OTH group, always treat it as a group and show "Other Document" as header
            const isOtherDocumentGroup = (genCode === 'OTH' || genCode === 'oth');
            const effectiveIsGroup = isOtherDocumentGroup ? true : isGroup;
            let documentsToProcess = docs;
            if (isOtherDocumentGroup && docs.length > 0) {
                // Create a synthetic header object (not based on any actual document)
                const headerDoc = {
                    _tempId: `oth-header-${genCode}`,
                    name: '',
                    displayNameForType: '',
                    isOtherDocumentHeader: true,
                    isFirstInGroup: true
                };
                // Prepend the synthetic header, then add all documents as children
                documentsToProcess = [headerDoc, ...docs];
            }
            
            // Mark first document in each group
            const documentsWithGroupInfo = documentsToProcess.map((doc, index) => {
                const isFirst = !effectiveIsGroup || (effectiveIsGroup && index === 0);
                const isHeaderRow = isOtherDocumentGroup && index === 0;
                const isChildRow = isOtherDocumentGroup && index > 0;
                
                // For single documents (not a group) or group header (first document), use mapper's isRequired
                const shouldUseMapperIsRequired = !effectiveIsGroup || (effectiveIsGroup && index === 0);
                const finalIsRequired = shouldUseMapperIsRequired ? mapperIsRequired : doc.isRequired;
                
                // For OTH genCode documents, always show document type for non-first items
                let displayNameForType = doc.displayNameForType;
                if (isOtherDocumentGroup) {
                    if (isHeaderRow) {
                        // Header row shows "Other Document" as header, so hide document type
                        displayNameForType = '';
                    } else {
                        // Child rows show their document type name
                        displayNameForType = doc.name || doc.displayNameForType || '';
                    }
                } else if (!isFirst && effectiveIsGroup) {
                    // For other groups, use existing logic
                    displayNameForType = doc.displayNameForType;
                }
                
                // Determine if this document should be shown
                // For OTH group header (index 0): always show (as header only, no document data)
                // For OTH group children (index 1+): show when expanded
                // For other groups: use standard logic
                let shouldShow;
                if (isOtherDocumentGroup) {
                    if (isHeaderRow) {
                        shouldShow = true; // Header always shows
                    } else {
                        shouldShow = isExpanded; // Children show when expanded
                    }
                } else {
                    shouldShow = !effectiveIsGroup || index === 0 || isExpanded; // Standard logic
                }
               
                return {
                    ...doc,
                    _tempId: isHeaderRow ? `oth-header-${genCode}` : doc._tempId,
                    isFirstInGroup: isFirst,
                    isGroup: effectiveIsGroup,
                    isOtherDocumentHeader: isHeaderRow,
                    groupGenCode: genCode,
                    groupDisplayName: getDisplayName(genCode, docs[0]),
                    groupCount: docs.length,
                    isRequired: finalIsRequired,
                    displayNameForType: displayNameForType,
                    shouldShow: shouldShow
                };
            });
            return {
                genCode: genCode,
                documents: documentsWithGroupInfo,
                count: docs.length,
                isGroup: effectiveIsGroup,
                isExpanded: isExpanded,
                displayName: getDisplayName(genCode, docs[0]),
                expandIcon: isExpanded ? 'utility:chevrondown' : 'utility:chevronright',
                expandText: isExpanded ? 'Collapse group' : 'Expand group',
                shouldShowDocuments: !effectiveIsGroup || isExpanded
            };
        });
        
        // Helper function to get group priority for sorting
        const getGroupPriority = (group) => {
            // Get the first document in the group to determine priority
            const firstDoc = group.documents[0];
            
            const genCode = (group.genCode || '').toUpperCase();
            
            // Check OTH first - always put at the end regardless of other properties
            if (genCode === 'OTH') return 999;
            
            // 0. SIGNAPP gen code (highest priority)
            if (genCode === 'SIGNAPP') return 0;
            
            // 1. Mandatory Document Type (Is_Required__c = true)
            if (firstDoc.isRequired) return 1;
            
            // 2. Document type configured for E-Sign (Esign_Requested__c = true)
            if (firstDoc.needsESign) return 2;
            
            // 3. Customer Facing Document Type (Customer_Facing__c = true)
            if (firstDoc.isCustomerFacing) return 3;
            
            // 4. Document Type Configured for that LOB (Is_Applicable_For_All_Types__c = false)
            if (firstDoc.isApplicableForAllTypes === false) return 4;
            
            // Default: groups that don't match any category
            return 6;
        };

        // Sort groups by priority, then alphabetically
        return groupedArray.sort((a, b) => {
            const priorityA = getGroupPriority(a);
            const priorityB = getGroupPriority(b);
            
            // First, sort by priority
            if (priorityA !== priorityB) {
                return priorityA - priorityB;
            }
            
            // Within same priority, sort alphabetically by display name
            return a.displayName.localeCompare(b.displayName);
        });
    }

    // Handle gen code group toggle
    handleToggleGenCodeGroup(event) {
        const genCode = event.currentTarget.dataset.genCode;
        // Normalize genCode (ensure consistency, especially for OTH)
        const normalizedGenCode = (genCode || '').toUpperCase();
        
        // Check both original and normalized
        const isCurrentlyExpanded = this.expandedGenCodeGroups.has(genCode) || this.expandedGenCodeGroups.has(normalizedGenCode);
        
        // Create a new Set to ensure reactivity
        const newExpandedSet = new Set(this.expandedGenCodeGroups);
        
        if (isCurrentlyExpanded) {
            // Collapse this group - remove both original and normalized if they exist
            newExpandedSet.delete(genCode);
            newExpandedSet.delete(normalizedGenCode);
        } else {
            // Expand this group - collapse all others first
            newExpandedSet.clear();
            // Use normalized genCode for consistency
            newExpandedSet.add(normalizedGenCode);
            
            // Scroll to the expanded group after DOM updates
            setTimeout(() => {
                this.scrollToGenCodeGroup(normalizedGenCode);
            }, 100);
        }
        
        // Force reactivity by assigning new Set
        this.expandedGenCodeGroups = newExpandedSet;
    }
    
    // Scroll to a specific genCode group
    scrollToGenCodeGroup(genCode) {
        try {
            // Normalize genCode for search
            const normalizedGenCode = (genCode || '').toUpperCase();
            
            // Try to find the row with the matching genCode (try both normalized and original)
            let row = this.template.querySelector(`tr[data-gen-code="${normalizedGenCode}"]`);
            if (!row) {
                row = this.template.querySelector(`tr[data-gen-code="${genCode}"]`);
            }
            
            if (row) {
                row.scrollIntoView({ behavior: 'smooth', block: 'start' });
            }
        } catch (error) {
            console.error('Error scrolling to genCode group:', error);
        }
    }

    async handleRefreshClick() {
        this.isLoading = true;
        try {
            await refreshApex(this.wiredDocumentItemsResult);
        } catch (error) {
            this.showToast('Error', error?.body?.message || 'Failed to refresh documents', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    get completedDocumentsCount() {
        return this.allDocumentTypes.filter(doc => doc.isUploaded).length;
    }

    get totalDocumentsCount() {
        return this.allDocumentTypes.length;
    }

    get requiredDocuments() {
        return this.allDocumentTypes.filter(doc => doc.isRequired);
    }

    get customerFacingDocuments() {
        return this.allDocumentTypes.filter(doc => doc.isCustomerFacing && !doc.isRequired);
    }

    get nonCustomerFacingDocuments() {
        return this.allDocumentTypes.filter(doc => !doc.isCustomerFacing && !doc.isRequired);
    }

    get hasRequiredDocuments() {
        return this.requiredDocuments.length > 0;
    }

    get hasCustomerFacingDocuments() {
        return this.customerFacingDocuments.length > 0;
    }

    get hasNonCustomerFacingDocuments() {
        return this.nonCustomerFacingDocuments.length > 0;
    }

    shouldShowActionButtons(status) {
        return status === 'Pending' || status === 'Declined' || status === 'Cancelled' || status === 'Deleted';
    }

    getStatusClass(status, wasRequested) {
        switch (status) {
            case 'Uploaded':
                return wasRequested ? 'status-received' : 'status-uploaded';
            case 'E-Sign Completed':
                return 'status-received';
            case 'Received':
                return 'status-received';
            case 'E-Sign Completed':
                return 'status-received';
            case 'Requested':
                return 'status-requested';
            case 'E-Sign Requested':
                return 'status-esign-requested';
            case 'E-Sign In Progress':
                return 'status-esign-in-progress';
            case 'Waiver Requested':
                return 'status-esign-requested';
            case 'Waiver In Progress':
                return 'status-esign-in-progress';
            case 'Waiver Completed':
                return 'status-received';
            case 'Uploading':
                return 'status-uploading';
            case 'Declined':
                return 'status-declined';
            case 'Cancelled':
                return 'status-cancelled';
            case 'Deleted':
                return 'status-deleted';
            default:
                return 'status-pending';
        }
    }

    getStatusText(status, wasRequested) {
        switch (status) {
            case 'Uploaded':
                // If it was requested first, show "Received", otherwise "Uploaded"
                return wasRequested ? 'Received' : 'Uploaded';
            case 'E-Sign Completed':
                return 'Received';
            case 'Received':
                return 'Received';
            case 'Requested':
                return 'Requested';
            case 'E-Sign Requested':
                return 'Requested';
            case 'E-Sign In Progress':
                return 'In Progress';
            case 'Waiver Requested':
                return 'Requested';
            case 'Waiver In Progress':
                return 'In Progress';
            case 'Waiver Completed':
                return 'Received';
            case 'Uploading':
                return 'Uploading...';
            case 'Declined':
                return 'Declined';
            case 'Cancelled':
                return 'Cancelled';
            case 'Deleted':
                return 'Deleted';
            case 'Pending':
                return 'Pending';
            default:
                return 'Pending';
        }
    }

    calculateDaysPending(requestDate, status) {
        if (!requestDate || (status !== 'Requested' && status !== 'E-Sign Requested')) {
            return null;
        }

        const today = new Date();
        const requested = new Date(requestDate);
        
        // Reset time to midnight for both dates to calculate calendar days difference
        today.setHours(0, 0, 0, 0);
        requested.setHours(0, 0, 0, 0);
        
        const diffTime = today - requested;
        const diffDays = Math.floor(diffTime / (1000 * 60 * 60 * 24));

        // Return 0 if negative (shouldn't happen, but safety check)
        return diffDays >= 0 ? diffDays : 0;
    }

    getDaysPendingText(requestDate, status) {
        if (!requestDate) {
            return null;
        }

        const today = new Date();
        const requested = new Date(requestDate);
        
        // Reset time to midnight for both dates to calculate calendar days difference
        today.setHours(0, 0, 0, 0);
        requested.setHours(0, 0, 0, 0);
        
        const diffTime = today - requested;
        const diffDays = Math.floor(diffTime / (1000 * 60 * 60 * 24));

        if (diffDays < 0) {
            return null;
        }

        return diffDays === 0 ? 'Today' : (diffDays === 1 ? 'Yesterday' : `${diffDays} days ago`);
    }

    formatDateForDisplay(dateInput) {
        if (!dateInput) return '—';
        const date = new Date(dateInput);
        // Check if date is valid
        if (isNaN(date.getTime())) return '—';
        const day = date.getDate();
        const month = date.toLocaleString('en-US', { month: 'short' });
        const year = date.getFullYear();

        // Convert to 12-hour format with AM/PM
        let hours = date.getHours();
        const ampm = hours >= 12 ? 'PM' : 'AM';
        hours = hours % 12;
        hours = hours ? hours : 12; // 0 should be 12
        const hoursStr = String(hours).padStart(2, '0');

        const minutes = String(date.getMinutes()).padStart(2, '0');
        const seconds = String(date.getSeconds()).padStart(2, '0');

        return `${month} ${day}, ${year} at ${hoursStr}:${minutes}:${seconds} ${ampm}`;
    }

    // Short date (no time) for table display; full datetime shown in tooltip
    formatDateShortForDisplay(dateInput) {
        if (!dateInput) return '—';
        const date = new Date(dateInput);
        // Check if date is valid
        if (isNaN(date.getTime())) return '—';
        const day = date.getDate();
        const month = date.toLocaleString('en-US', { month: 'short' });
        const year = date.getFullYear();
        return `${month} ${day}, ${year}`;
    }

    formatNotesForDisplay(item) {
        if (!item) return '';
        
        const entries = [];
        const status = item.Status__c;
        
        // Parse all timestamp entries from notes
        // Format: [MMM,dd yyyy HH:mm:ss - Action Label: reason]
        if (item.Notes__c && item.Notes__c.trim().length > 0) {
            const notesContent = item.Notes__c.trim();
            
            // Match all timestamp entries: [timestamp - Label: reason]
            const entryRegex = /\[\s*([^\]]+)\s*-\s*([^:]+):\s*([^\]]+)\s*\]/g;
            let match;
            
            // Reset regex lastIndex
            entryRegex.lastIndex = 0;
            
            // Find all matches
            while ((match = entryRegex.exec(notesContent)) !== null) {
                const timestamp = match[1].trim();
                const actionLabel = match[2].trim();
                const reason = match[3].trim();
                
                // Determine action type and user
                let action = '';
                let userName = '';
                
                if (actionLabel.includes('Deletion Reason')) {
                    action = 'Deleted';
                    userName = item.Cancelled_By__r?.Name || 'Unknown User';
                } else if (actionLabel.includes('Cancellation Reason')) {
                    action = 'Cancelled';
                    userName = item.Cancelled_By__r?.Name || 'Unknown User';
                } else if (actionLabel.includes('Status Update')) {
                    // Status Update typically means upload
                    action = 'Uploaded';
                    userName = item.CreatedBy?.Name || 'Unknown User';
                } else {
                    // Generic status update - assume upload
                    action = 'Uploaded';
                    userName = item.CreatedBy?.Name || 'Unknown User';
                }
                
                entries.push({
                    timestamp,
                    dateTime: this.parseTimestamp(timestamp),
                    userName,
                    action,
                    reason
                });
            }
        }
        
        // Add upload entry if document was uploaded but not in notes
        // Only add fallback entry if we didn't parse any upload entries from notes
        const hasParsedUploadEntry = entries.some(e => e.action === 'Uploaded');
        const isUploaded = item.Uploaded_File_Name__c || item.Upload_Date__c || 
                          status === 'Uploaded' || status === 'Received' ||
                          status === 'E-Sign Completed' || status === 'Waiver Completed';
        if (isUploaded && item.CreatedBy?.Name && item.Upload_Date__c && !hasParsedUploadEntry) {
            const uploadDate = new Date(item.Upload_Date__c);
            const uploadTimestamp = this.formatTimestamp(uploadDate);
            // Extract any notes that aren't in timestamp format
            const uploadNotes = this.extractPlainNotes(item.Notes__c);
            
            entries.push({
                timestamp: uploadTimestamp,
                dateTime: uploadDate,
                userName: item.CreatedBy.Name,
                action: 'Uploaded',
                reason: uploadNotes || ''
            });
        }
        
        // Add deletion entry if document was deleted but not in notes
        // Only add fallback entry if we didn't parse any delete entries from notes
        const hasParsedDeleteEntry = entries.some(e => e.action === 'Deleted');
        if (status === 'Deleted' && item.Cancelled_By__r?.Name && item.Cancelled_Date__c && !hasParsedDeleteEntry) {
            const deleteDate = new Date(item.Cancelled_Date__c);
            const deleteTimestamp = this.formatTimestamp(deleteDate);
            const deleteReason = this.extractDeletionReason(item.Notes__c) || '';
            
            entries.push({
                timestamp: deleteTimestamp,
                dateTime: deleteDate,
                userName: item.Cancelled_By__r.Name,
                action: 'Deleted',
                reason: deleteReason
            });
        }
        
        // Add cancellation entry if document was cancelled but not in notes
        // Only add fallback entry if we didn't parse any cancel entries from notes
        const hasParsedCancelEntry = entries.some(e => e.action === 'Cancelled');
        if (status === 'Cancelled' && item.Cancelled_By__r?.Name && item.Cancelled_Date__c && !hasParsedCancelEntry) {
            const cancelDate = new Date(item.Cancelled_Date__c);
            const cancelTimestamp = this.formatTimestamp(cancelDate);
            const cancelReason = this.extractCancellationReason(item.Notes__c) || '';
            
            entries.push({
                timestamp: cancelTimestamp,
                dateTime: cancelDate,
                userName: item.Cancelled_By__r.Name,
                action: 'Cancelled',
                reason: cancelReason
            });
        }
        
        // Sort by date (most recent first)
        entries.sort((a, b) => b.dateTime - a.dateTime);
        
        // Format entries as: [Date Time : User: Action: 'Reason']
        return entries.map(entry => {
            const reasonText = entry.reason && entry.reason.trim() ? `'${entry.reason.trim()}'` : '';
            return `[${entry.timestamp} : ${entry.userName}: ${entry.action}: ${reasonText}]`;
        }).join('\n\n');
    }
    
    parseTimestamp(timestampStr) {
        // Parse format: "MMM,dd yyyy HH:mm:ss" (e.g., "Dec,22 2025 06:15:34")
        try {
            // Replace comma after month with space for parsing
            // "Dec,22 2025 06:15:34" -> "Dec 22 2025 06:15:34"
            const normalized = timestampStr.replace(/(\w+),(\d+)/, '$1 $2');
            return new Date(normalized);
        } catch (e) {
            console.error('Error parsing timestamp:', timestampStr, e);
            return new Date(0); // Return epoch if parsing fails
        }
    }
    
    formatTimestamp(date) {
        // Format as: "MMM,dd yyyy HH:mm:ss" (e.g., "Dec,22 2025 06:15:34")
        if (!date) return '';
        try {
            const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
            const month = months[date.getMonth()];
            const day = String(date.getDate()).padStart(2, '0');
            const year = date.getFullYear();
            const hours = String(date.getHours()).padStart(2, '0');
            const minutes = String(date.getMinutes()).padStart(2, '0');
            const seconds = String(date.getSeconds()).padStart(2, '0');
            return `${month},${day} ${year} ${hours}:${minutes}:${seconds}`;
        } catch (e) {
            return '';
        }
    }
    
    extractPlainNotes(notes) {
        // Extract notes that are not in timestamp format (plain text notes)
        if (!notes) return '';
        let notesContent = notes.trim();
        
        // Remove all timestamp entries
        const entryRegex = /\[\s*[^\]]+\s*-\s*[^:]+:\s*[^\]]+\s*\]/g;
        notesContent = notesContent.replace(entryRegex, '').trim();
        
        // Clean up extra newlines
        notesContent = notesContent.replace(/\n{3,}/g, '\n\n').replace(/^\n+|\n+$/g, '').trim();
        
        return notesContent;
    }
    
    extractDeletionReason(notes) {
        if (!notes) return '';
        // Get the most recent deletion reason
        const regex = /\[\s*([^\]]+)\s*-\s*Deletion\s+Reason:\s*([^\]]+)\s*\]/g;
        let match;
        let lastMatch = null;
        
        while ((match = regex.exec(notes)) !== null) {
            lastMatch = match[2].trim();
        }
        
        return lastMatch || '';
    }
    
    extractCancellationReason(notes) {
        if (!notes) return '';
        // Get the most recent cancellation reason
        const regex = /\[\s*([^\]]+)\s*-\s*Cancellation\s+Reason:\s*([^\]]+)\s*\]/g;
        let match;
        let lastMatch = null;
        
        while ((match = regex.exec(notes)) !== null) {
            lastMatch = match[2].trim();
        }
        
        return lastMatch || '';
    }

    // Truncate file name for display with tooltip showing full name
    // Default max length is 15 characters, then "..."
    truncateFileName(fileName, maxLength = 15) {
        if (!fileName) {
            return '';
        }
        if (fileName.length <= maxLength) {
            return fileName;
        }
        return fileName.substring(0, maxLength) + '...';
    }

    // Helper: Create Document_Item__c if it doesn't exist for a document
    async ensureDocumentItemExists(documentData, source) {
        // If item already exists, return its ID
        if (documentData.itemId) {
            return documentData.itemId;
        }

        // Create new Document_Item__c
        const itemId = await this.createDocumentItemForMapper(documentData, source);

        // Refresh to update UI
        await refreshApex(this.wiredDocumentItemsResult);

        return itemId;
    }

    // Handle file upload
    async handleFileChange(event) {
        const file = event.target.files[0];
        const tempId = event.target.dataset.id;

        if (!file) {
            return;
        }

        // File validation
        const MAX_FILE_SIZE = 10 * 1024 * 1024; // 10MB
        const ALLOWED_EXTENSIONS = ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png'];

        if (file.size > MAX_FILE_SIZE) {
            this.showToast('Error', 'File size must be less than 10MB', 'error');
            return;
        }

        const fileExtension = file.name.split('.').pop().toLowerCase();
        if (!ALLOWED_EXTENSIONS.includes(fileExtension)) {
            this.showToast('Error', `File type not allowed. Allowed: ${ALLOWED_EXTENSIONS.join(', ')}`, 'error');
            return;
        }

        const documentData = this.allDocumentTypes.find(doc => doc._tempId === tempId);

        if (!documentData) {
            this.showToast('Error', 'Document not found', 'error');
            return;
        }

        this.uploadingDocuments = [...this.uploadingDocuments, tempId];

        try {
            // 1. Ensure Document_Item__c exists
            const itemId = await this.ensureDocumentItemExists(documentData, 'Agent - Manual');

            // 2. Upload to VDocs
            const documentUploadRequest = {
                fileName: file.name,
                fileExtension: fileExtension,
                recordId: this.recordId,
                documentType: documentData.genCode,
                notes: ''
            };

            const uploadRequest = await prepareUploadRequest({ documentUploadRequest });
            const [token, url] = await Promise.all([getSynergyToken(), getUploadUrl()]);

            const formData = new FormData();
            formData.append('file', file);
            formData.append('uploadFileRequestMeta', uploadRequest);

            const response = await fetch(url, {
                method: 'POST',
                headers: { 'Authorization': `Bearer ${token}` },
                body: formData
            });

            if (!response.ok) {
                throw new Error(`Upload failed: ${response.statusText}`);
            }

            const uploadResult = await response.json();

            if (!uploadResult || !Object.values(uploadResult).includes('Successfully linked file')) {
                throw new Error('Upload failed: Invalid response from server');
            }

            // 3. Update Document_Item__c status
            await markAsUploadedWithNote({
                itemId: itemId,
                vdocsDocId: uploadResult.docId,
                fileName: file.name,
                reason: 'Document uploaded by ' + this.currentUserName
            });

            // 4. Refresh document items
            await refreshApex(this.wiredDocumentItemsResult);

            this.showToast('Success', `${documentData.name} uploaded successfully`, 'success');

        } catch (error) {
            console.error('Upload error:', error);
            this.showToast('Error', `Upload failed: ${error.message}`, 'error');
        } finally {
            this.uploadingDocuments = this.uploadingDocuments.filter(id => id !== tempId);
        }
    }

    // Called after e-sign submission is created
    async handleESignRequested(event) {
        console.log('@@handleESignRequested called', event.detail);
        const { success, documentType, submissionId, templateNames, error } = event.detail || {};

        // Get reference to inner eSign component
        const eSignComponent = this.template.querySelector('c-ri-_-docu-seal-template-builder');

        // Helper to close both modals
        const closeModals = () => {
            // Close inner modal first
            if (eSignComponent && typeof eSignComponent.closeModal === 'function') {
                console.log('@@Closing inner eSign modal');
                eSignComponent.closeModal();
            }
            
            // Close outer modal and reset state
            this.isLoading = false;
            this.showEsignModal = false;
            this.preselectedEsignDocumentType = null;
            this.disableEsignDocumentTypeSelection = false;
        };

        if (success && documentType) {
            // Show loading while we process the eSign request
            this.isLoading = true;

            try {
                // For "Multiple" document type, create Document_Items for each template
                if (documentType === 'Multiple' && templateNames && templateNames.length > 0) {
                    console.log('@@Multiple documents sent via eSign, creating Document_Items for:', templateNames);
                    
                    // Create Document_Item for each template
                    for (const templateName of templateNames) {
                        // Template name is the filename without extension (e.g., "Application" from "Application.pdf")
                        // Use it as the GenCode
                        const genCode = templateName;
                        const documentLabel = this.genCodeMap[genCode] || genCode;
                        
                        const documentData = {
                            name: documentLabel,
                            genCode: genCode,
                            description: null,
                            mapperId: null,
                            isCustomerFacing: true,
                            needsESign: true,
                            parentFieldApiName: null,
                            isRequired: false
                        };
                        
                        const itemId = await this.createDocumentItemForMapper(documentData, 'E-Sign');
                        console.log('@@Created Document_Item for', templateName, 'with ID:', itemId);
                        
                        // Mark as eSign requested (submissionId might be for the first submission)
                        await markAsESignRequested({
                            itemId: itemId,
                            eSignSubmissionId: submissionId || null
                        });
                    }
                    
                    await refreshApex(this.wiredDocumentItemsResult);
                    
                    setTimeout(() => {
                        closeModals();
                        this.showToast('Success', `${templateNames.length} document(s) sent for eSign successfully`, 'success');
                    }, 0);
                    return;
                }
                
                // documentType can be either the GenCode (value) or the name (label)
                // Try to find by genCode first (most common case from e-sign modal)
                let documentData = this.allDocumentTypes.find(doc => doc.genCode === documentType);
                
                // If not found by genCode, try by name
                if (!documentData) {
                    documentData = this.allDocumentTypes.find(doc => doc.name === documentType);
                }
                
                console.log('@@Found documentData:', documentData, 'for documentType:', documentType);

                // If not found in mapper, create a minimal documentData object
                // This allows eSign to work even if the GenCode is not in Document Mapper
                if (!documentData) {
                    console.warn('@@Document data not found in mapper, creating minimal entry for GenCode:', documentType);
                    // Get the description/label from the GenCode map
                    const documentLabel = this.genCodeMap[documentType] || documentType;
                    documentData = {
                        name: documentLabel,
                        genCode: documentType,
                        description: null,
                        mapperId: null,
                        isCustomerFacing: true,
                        needsESign: true,
                        parentFieldApiName: null,
                        isRequired: false
                    };
                }
                
                const itemId = await this.createDocumentItemForMapper(documentData, 'E-Sign');
                console.log('@@Document item ID:', itemId);
                
                await markAsESignRequested({
                    itemId: itemId,
                    eSignSubmissionId: submissionId || null
                });
                console.log('@@Marked as eSign requested');

                await refreshApex(this.wiredDocumentItemsResult);
                console.log('@@Refreshed document items');
                
                // Get document label before closing
                const documentLabel = documentData.name || documentType;
                
                // Use setTimeout to batch all updates in the same render cycle
                setTimeout(() => {
                    closeModals();
                    this.showToast('Success', `${documentLabel} eSign request sent successfully`, 'success');
                }, 0);
            } catch (err) {
                closeModals();
                this.showToast('Error', `Failed to update document for e-sign request: ${err.message}`, 'error');
            }
        } else if (error) {
            console.error('@@E-sign request failed:', error);
            closeModals();
            this.showToast('Error', `E-sign request failed: ${error}`, 'error');
        } else {
            // No success, no error - something unexpected happened
            console.warn('@@Unexpected state in handleESignRequested:', event.detail);
            closeModals();
            this.showToast('Error', 'E-sign request completed but with unexpected state', 'error');
        }
    }

    // Called after waiver submission is created
    async handleWaiverRequested(event) {
        const { success, submissionId, templateName, error } = event.detail || {};

        if (success && submissionId) {
            // Show loading while we process the waiver request
            this.isLoading = true;

            try {
                console.log('@@Waiver requested - submissionId:', submissionId, 'templateName:', templateName);
                
                // For waivers, we need to find or create a document item
                // Since waiver doesn't have a specific document type in the mapper,
                // we'll create a generic waiver document item
                // First, try to find an existing waiver document item
                // Check by Source__c === 'Waiver' instead of genCode
                let documentData = this.allDocumentTypes.find(doc => {
                    // Check if it's a waiver by looking at the item's Source__c
                    const item = this.documentItems?.find(item => item.Id === doc.itemId);
                    return (item?.Source__c === 'Waiver') || doc.name?.toLowerCase().includes('waiver');
                });

                console.log('@@Found existing waiver document:', documentData);

                // If no existing waiver document found, create a new one
                let itemId;
                if (!documentData) {
                    console.log('@@Creating new waiver document item');
                    // Create a document item for waiver
                    itemId = await this.ensureDocumentItemExists({
                        genCode: 'WAIVER',
                        name: templateName || 'Waiver Form',
                        needsESign: false,
                        isRequired: false,
                        isCustomerFacing: true,
                        itemId: null // Ensure we create a new one
                    }, 'Waiver');
                    console.log('@@Created waiver document item with ID:', itemId);
                } else {
                    console.log('@@Using existing waiver document item:', documentData.itemId);
                    itemId = await this.ensureDocumentItemExists(documentData, 'Waiver');
                }
                
                // Mark as waiver requested (this updates status and sets submission ID)
                console.log('@@Marking waiver as requested - itemId:', itemId, 'submissionId:', submissionId);
                await markAsWaiverRequested({
                    itemId: itemId,
                    waiverSubmissionId: submissionId
                });
                console.log('@@Waiver marked as requested successfully');

                // Refresh to show the new/updated document
                await refreshApex(this.wiredDocumentItemsResult);
                console.log('@@Refreshed document items');
                
                // Use setTimeout to batch all updates in the same render cycle
                setTimeout(() => {
                    // Stop inner modal loading first
                    const waiverComponent = this.template.querySelector('c-ri-_-docu-seal-submission-handler');
                    if (waiverComponent) {
                        waiverComponent.stopLoading();
                    }
                    // Do all three simultaneously: stop loading, close modal, show success
                    this.isLoading = false;
                    this.showWaiverModal = false;
                    this.showToast('Success', `Waiver request sent successfully`, 'success');
                }, 0);
            } catch (err) {
                // Stop inner modal loading on error
                const waiverComponent = this.template.querySelector('c-ri-_-docu-seal-submission-handler');
                if (waiverComponent) {
                    waiverComponent.stopLoading();
                }
                this.isLoading = false;
                this.showToast('Error', `Failed to update document for waiver request: ${err.message}`, 'error');
            }
        } else if (error) {
            // Stop inner modal loading on error
            const waiverComponent = this.template.querySelector('c-ri-_-docu-seal-submission-handler');
            if (waiverComponent) {
                waiverComponent.stopLoading();
            }
            this.isLoading = false;
            this.showToast('Error', `Waiver request failed: ${error}`, 'error');
        }
    }

    // Handle individual document request
    async handleRequestDocument(event) {
        const tempId = event.currentTarget.dataset.id;
        const documentData = this.allDocumentTypes.find(doc => doc._tempId === tempId);

        if (!documentData) {
            this.showToast('Error', 'Document not found', 'error');
            return;
        }

        // Open request modal with this document's GenCode preselected
        // Also pass item ID and status if it exists
        const requestItemsByGenCode = new Map();
        if (documentData.genCode) {
            this.selectedRequestGenCodes = [documentData.genCode];
            if (documentData.itemId && documentData.status) {
                requestItemsByGenCode.set(documentData.genCode, {
                    itemId: documentData.itemId,
                    status: documentData.status
                });
            }
        } else {
            this.selectedRequestGenCodes = [];
        }
        this.selectedRequestItemsByGenCode = requestItemsByGenCode;
        this.showRequestModal = true;
    }

    // Handle document preview
    async handlePreviewDocument(event) {
        const tempId = event.currentTarget.dataset.id;
        const documentData = this.allDocumentTypes.find(doc => doc._tempId === tempId);

        // For eSign and waiver documents, prefer VDocs URL if available (after upload to VDocs)
        // Otherwise fall back to eSign completed URL
        if (documentData?.isESignDocument || documentData?.isWaiverDocument) {
            // If VDocs ID exists, use VDocs preview (document was uploaded to VDocs after completion)
            if (documentData?.vdocsDocId) {
                const fileName = documentData.uploadedFileName || documentData.name;
                const extension = fileName.split('.').pop().toLowerCase();
                
                if (!ENABLE_PREVIEW_LIST.includes(extension)) {
                    this.showToast('Warning', `${fileName} cannot be previewed. Please download the file.`, 'warning');
                    return;
                }
                
                this.isLoading = true;
                try {
                    const blob = await this.downloadVdocs(documentData.vdocsDocId);
                    // Determine MIME type from file extension
                    const mimeTypeMap = {
                        'pdf': 'application/pdf',
                        'jpg': 'image/jpeg',
                        'jpeg': 'image/jpeg',
                        'png': 'image/png'
                    };
                    const fileType = mimeTypeMap[extension] || 'application/pdf';
                    const previewBlobUrl = URL.createObjectURL(new Blob([blob], { type: fileType }));
                    window.open(`${previewBlobUrl}#filename=${fileName}`, '_blank');
                } catch (error) {
                    console.error('Preview error:', error);
                    this.showToast('Error', `Document preview failed: ${error.message}`, 'error');
                } finally {
                    setTimeout(() => {
                        this.isLoading = false;
                    }, 2000);
                }
                return;
            }
            // Fallback to eSign URL if VDocs not available yet
            if (documentData?.eSignDocumentUrl) {
                window.open(documentData.eSignDocumentUrl, '_blank');
                return;
            }
            this.showToast('Error', 'Document not available for preview', 'error');
            return;
        }

        if (!documentData || !documentData.vdocsDocId) {
            this.showToast('Error', 'Document not available for preview', 'error');
            return;
        }

        const fileName = documentData.uploadedFileName || documentData.name;
        const extension = fileName.split('.').pop().toLowerCase();

        if (!ENABLE_PREVIEW_LIST.includes(extension)) {
            this.showToast('Warning', `${fileName} cannot be previewed. Please download the file.`, 'warning');
            return;
        }

        this.isLoading = true;
        try {
            const blob = await this.downloadVdocs(documentData.vdocsDocId);
            const previewBlobUrl = URL.createObjectURL(new Blob([blob], { type: this.getFileType(fileName) }));
            window.open(`${previewBlobUrl}#filename=${fileName}`, '_blank');
        } catch (error) {
            console.error('Preview error:', error);
            this.showToast('Error', `Document preview failed: ${error.message}`, 'error');
        } finally {
            setTimeout(() => {
                this.isLoading = false;
            }, 2000);
        }
    }

    async handleDownloadDocument(event) {
        const tempId = event.currentTarget.dataset.id;
        const documentData = this.allDocumentTypes.find(doc => doc._tempId === tempId);

        // For eSign and waiver documents, prefer VDocs URL if available (after upload to VDocs)
        // Otherwise fall back to eSign completed URL
        if (documentData?.isESignDocument || documentData?.isWaiverDocument) {
            // If VDocs ID exists, use VDocs download (document was uploaded to VDocs after completion)
            if (documentData?.vdocsDocId) {
                this.downloadDocument(documentData);
                return;
            }
            // Fallback to eSign URL if VDocs not available yet
            if (documentData?.eSignDocumentUrl) {
                window.open(documentData.eSignDocumentUrl, '_blank');
                return;
            }
            this.showToast('Error', 'Document not available for download', 'error');
            return;
        }

        if (!documentData || !documentData.vdocsDocId) {
            this.showToast('Error', 'Document not found', 'error');
            return;
        }

        this.downloadDocument(documentData);
    }

    async downloadVdocs(docId) {
        const url = await getSynergyVDocsBaseUrl();
        const downloadUrl = `${url}/download?docId=${docId}`;

        const token = await getSynergyToken();
        const headers = {
            Authorization: `Bearer ${token}`
        };

        const response = await fetch(downloadUrl, { headers });

        if (!response.ok) {
            throw new Error(`HTTP error! status: ${response.status}`);
        }

        return await response.blob();
    }

    async downloadDocument(documentData) {
        if (!documentData?.vdocsDocId) {
            this.showToast('Error', 'Document not available for download', 'error');
            return;
        }

        this.isLoading = true;
        const fileName = documentData.uploadedFileName || documentData.name || 'Document';

        try {
            const blob = await this.downloadVdocs(documentData.vdocsDocId);
            const blobUrl = URL.createObjectURL(blob);
            this.triggerDownload(blobUrl, fileName);
        } catch (error) {
            console.error('Download error:', error);
            this.showToast('Error', `Document download failed: ${error.message}`, 'error');
        } finally {
            setTimeout(() => {
                this.isLoading = false;
            }, 2000);
        }
    }

    // Toggle custom action dropdown for a specific row
    handleToggleRowActions(event) {
        // Prevent global click handler from immediately closing the menu
        event.stopPropagation();

        const tempId = event.currentTarget.dataset.id;
        // If clicking the already-open menu, close it
        if (this.openActionMenuId === tempId) {
            this.handleCloseRowActions();
            return;
        }

        // Open this row's menu and compute a fixed position so it renders outside the table overflow
        this.openActionMenuId = tempId;

        const rect = event.currentTarget.getBoundingClientRect();
        const top = rect.bottom + window.scrollY;
        const left = rect.left + window.scrollX;
        this.openActionMenuStyle = `position:fixed; top:${top}px; left:${left}px;`;
    }

    // Close the action dropdown when clicking anywhere outside the dropdown/button
    handleGlobalClick(event) {
        if (!this.openActionMenuId) {
            return;
        }

        // If the click is inside the dropdown or its button, do nothing
        const path = event.composedPath ? event.composedPath() : [];
        const clickedInside = path.some((el) => {
            try {
                return (
                    el &&
                    el.classList &&
                    (el.classList.contains('custom-dropdown') ||
                        el.classList.contains('custom-dropdown-button') ||
                        el.classList.contains('custom-dropdown-menu'))
                );
            } catch (e) {
                return false;
            }
        });

        if (!clickedInside) {
            this.handleCloseRowActions();
        }
    }

    handleCloseRowActions() {
        this.openActionMenuId = null;
        this.openActionMenuStyle = '';
    }

    // Handle click on a custom dropdown item
    handleRowActionClick(event) {
        const action = event.currentTarget.dataset.value;
        const tempId = event.currentTarget.dataset.id;
        this.runRowAction(action, tempId);
        // Close menu after action
        this.handleCloseRowActions();
    }

    // Centralized handler for row action dropdown (also used by legacy lightning-button-menu if needed)
    handleActionMenuSelect(event) {
        const action = event.detail.value;
        const tempId = event.currentTarget.dataset.id;
        this.runRowAction(action, tempId);
    }

    // Execute a named action for a given row (by tempId)
    runRowAction(action, tempId) {
        // Fake event object for existing handlers that expect currentTarget/target.dataset.id
        const datasetWrapper = { dataset: { id: tempId } };
        const proxyEvent = {
            currentTarget: datasetWrapper,
            target: datasetWrapper
        };

        switch (action) {
            case 'preview':
                this.handlePreviewDocument(proxyEvent);
                break;
            case 'download':
                this.handleDownloadDocument(proxyEvent);
                break;
            case 'delete':
                this.handleDeleteDocument(proxyEvent);
                break;
            case 'send_reminder':
                this.handleSendReminder(proxyEvent);
                break;
            case 'cancel_request':
            case 'cancel_esign':
                // Cancel eSign request (waivers cannot be cancelled)
                this.handleCancelRequest(proxyEvent);
                break;
            case 'request_upload':
                this.handleRequestDocument(proxyEvent);
                break;
            case 'request_esign': {
                // Open e-sign modal with document type preselected
                const documentData = this.allDocumentTypes.find(doc => doc._tempId === tempId);
                if (documentData && documentData.genCode) {
                    this.preselectedEsignDocumentType = documentData.genCode;
                    this.disableEsignDocumentTypeSelection = true;
                } else {
                    this.preselectedEsignDocumentType = null;
                    this.disableEsignDocumentTypeSelection = false;
                }
                this.showEsignModal = true;
                break;
            }
            case 'view_notes':
                this.handleViewNotes(proxyEvent);
                break;
            case 'upload': {
                // Open upload modal with this document's GenCode and name preselected
                const documentData = this.allDocumentTypes.find(doc => doc._tempId === tempId);
                if (documentData && documentData.genCode) {
                    this.preselectedUploadGenCode = documentData.genCode;
                    this.preselectedUploadDocumentName = documentData.name;
                } else {
                    this.preselectedUploadGenCode = null;
                    this.preselectedUploadDocumentName = null;
                }
                this.showUploadModal = true;
                break;
            }
            default:
                // No-op for unknown actions
                break;
        }
    }

    triggerDownload(url, fileName) {
        const link = document.createElement('a');
        link.href = url;
        link.download = fileName;
        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
    }

    canPreviewDocument(fileName) {
        if (!fileName) {
            return false;
        }
        const extension = fileName.split('.').pop().toLowerCase();
        return ENABLE_PREVIEW_LIST.includes(extension);
    }

    getFileType(fileName) {
        const extension = fileName.split('.').pop().toLowerCase();
        switch (extension) {
            case 'pdf':
                return 'application/pdf';
            case 'png':
                return 'image/png';
            case 'jpg':
            case 'jpeg':
                return 'image/jpeg';
            case 'txt':
                return 'text/plain';
            default:
                return 'application/octet-stream';
        }
    }

    // Handle delete/cancel document
    async handleDeleteDocument(event) {
        const tempId = event.currentTarget.dataset.id;
        const documentData = this.allDocumentTypes.find(doc => doc._tempId === tempId);

        if (!documentData || !documentData.itemId) {
            this.showToast('Error', 'Document not found', 'error');
            return;
        }

        // Check if this is an uploaded file that might have an E&O event
        const isUploadedFile = documentData.vdocsDocId && (documentData.status === 'Uploaded' || documentData.status === 'E-Sign Completed');
        
        if (isUploadedFile && documentData.vdocsDocId) {
            // Check for E&O event before allowing deletion
            try {
                const hasEAndOEvent = await isEAndOEvent({ 
                    whatId: this.recordId, 
                    documentId: documentData.vdocsDocId 
                });
                
                if (hasEAndOEvent) {
                    this.showToast('Error', 'Error and Omission related documents cannot be deleted.', 'error');
                    return;
                }
            } catch (error) {
                console.error('Error checking E&O event:', error);
                // Continue with deletion if check fails (don't block user)
            }
        }

        // Show confirmation modal
        this.documentToDelete = documentData;
        this.showDeleteConfirmModal = true;
        this.deleteReason = '';
    }

    handleDeleteReasonChange(event) {
        this.deleteReason = event.detail.value || '';
    }

    handleConfirmDelete() {
        if (this.isDeleteButtonDisabled) {
            this.showToast('Warning', 'Please provide a reason of at least 20 characters.', 'warning');
            return;
        }
        this.showDeleteConfirmModal = false;
        if (this.documentToDelete) {
            this.performDelete(this.documentToDelete, this.deleteReason);
        }
    }

    handleCancelDelete() {
        this.showDeleteConfirmModal = false;
        this.documentToDelete = null;
        this.deleteReason = '';
    }

    async performDelete(documentData, reason) {
        // Set loading state for this specific document
        this.deletingDocumentId = documentData.itemId;
        try {
            // Determine if this is a delete (uploaded file) or cancel (request)
            const isUploadedFile = documentData.vdocsDocId && (documentData.status === 'Uploaded' || documentData.status === 'E-Sign Completed');

            if (isUploadedFile) {
                // Delete uploaded file from VDocs first
                try {
                    await deleteDocument({ docId: documentData.vdocsDocId });
                } catch (vdocsError) {
                    console.error('VDocs deletion failed:', vdocsError);
                    this.showToast('Error', 'Failed to delete document from VDocs. Please try again.', 'error');
                    return;
                }

                // Mark as Deleted (file was removed)
                await updateDocumentStatusWithReason({
                    itemId: documentData.itemId,
                    status: 'Deleted',
                    vdocsDocId: null,
                    fileName: null,
                    eSignSubmissionId: null,
                    reason: reason
                });
                this.showToast('Success', 'Document deleted successfully. You can re-upload if needed.', 'success');
            } else {
                // Cancel request (no file uploaded yet)
                await markAsCancelledWithReason({ itemId: documentData.itemId, reason: reason });
                this.showToast('Success', 'Request cancelled successfully.', 'success');
            }

            await refreshApex(this.wiredDocumentItemsResult);
        } catch (error) {
            this.showToast('Error', `Failed to process deletion: ${error.message}`, 'error');
        } finally {
            this.deletingDocumentId = null; // Clear loading state
            this.documentToDelete = null;
            this.deleteReason = '';
        }
    }

    // Handle checkbox selection
    handleDocumentSelection(event) {
        const tempId = event.currentTarget.dataset.id;
        const isChecked = event.target.checked;

        if (isChecked) {
            this.selectedDocumentIds = [...this.selectedDocumentIds, tempId];
        } else {
            this.selectedDocumentIds = this.selectedDocumentIds.filter(id => id !== tempId);
        }
    }

    // Bulk request selected documents
    async handleRequestSelectedDocuments() {
        if (this.selectedDocumentIds.length === 0) {
            this.showToast('Warning', 'Please select at least one document to request', 'warning');
            return;
        }

        // Build list of VDocs GenCodes for selected documents to preselect in request modal
        const selectedDocs = this.allDocumentTypes.filter(doc =>
            this.selectedDocumentIds.includes(doc._tempId)
        );
        const genCodes = selectedDocs
            .map(doc => doc.genCode)
            .filter(code => !!code);

        this.selectedRequestGenCodes = Array.from(new Set(genCodes));
        this.showRequestModal = true;
    }

    // Handle send reminder for requested documents
    async handleSendReminder(event) {
        const tempId = event.currentTarget.dataset.id;
        const documentData = this.allDocumentTypes.find(doc => doc._tempId === tempId);

        if (!documentData || !documentData.itemId) {
            this.showToast('Error', 'Document not found', 'error');
            return;
        }

        try {
            // Get reminder information
            this.reminderDocumentItem = documentData;
            this.reminderInfo = await getReminderInfo({ 
                parentId: String(this.recordId),
                parentType: this.parentType,
                documentType: documentData.name
            });
            this.showReminderModal = true;
        } catch (error) {
            this.showToast('Error', `Failed to load reminder info: ${error.body?.message || error.message}`, 'error');
        }
    }

    // Handle reminder modal cancel
    handleCancelReminder() {
        this.showReminderModal = false;
        this.reminderDocumentItem = null;
        this.reminderInfo = null;
    }

    // Handle reminder confirmation and send email
    async handleConfirmReminder() {
        if (!this.reminderDocumentItem || !this.reminderDocumentItem.itemId) {
            this.showToast('Error', 'Document not found', 'error');
            return;
        }

        try {
            this.isLoading = true;
            const success = await sendReminder({ itemId: this.reminderDocumentItem.itemId });
            
            if (success) {
                this.showReminderModal = false;
                await refreshApex(this.wiredDocumentItemsResult);
                this.showToast('Success', `Reminder email sent for ${this.reminderDocumentItem.name}`, 'success');
            } else {
                this.showReminderModal = false;
            }
        } catch (error) {
            this.showReminderModal = false;
            this.showToast('Error', `Failed to send reminder: ${error.body?.message || error.message}`, 'error');
        } finally {
            this.isLoading = false;
            this.reminderDocumentItem = null;
            this.reminderInfo = null;
        }
    }

    // Get reminder message text
    get reminderMessage() {
        if (!this.reminderInfo) return '';
        
        // Check if ANY document item for this parent was already reminded today
        // If ANY item was reminded today, show this message for ALL items
        if (this.reminderInfo.alreadyRemindedToday) {
            return `A document request reminder was already sent today. Please avoid sending duplicate reminders.`;
        }
        
        // Show message based on reminder date or request date
        if (this.reminderInfo.reminderDate) {
            const reminderDate = new Date(this.reminderInfo.reminderDate);
            const formattedDate = reminderDate.toLocaleDateString('en-US', { 
                year: 'numeric', 
                month: 'long', 
                day: 'numeric' 
            });
            return `This document was reminded on ${formattedDate}. Do you want to send another reminder?`;
        }
        
        if (this.reminderInfo.requestDate) {
            const requestDate = new Date(this.reminderInfo.requestDate);
            const formattedDate = requestDate.toLocaleDateString('en-US', { 
                year: 'numeric', 
                month: 'long', 
                day: 'numeric' 
            });
            return `This document was requested on ${formattedDate}. Do you want to send the reminder?`;
        }
        
        return 'Do you want to send the reminder?';
    }

    // Check if reminder button should be disabled
    get isReminderButtonDisabled() {
        return this.isLoading || (this.reminderInfo && this.reminderInfo.alreadyRemindedToday);
    }

    handleCancelRequest(event) {
        const tempId = event.currentTarget.dataset.id;
        const documentData = this.allDocumentTypes.find(doc => doc._tempId === tempId);

        if (!documentData || !documentData.itemId) {
            this.showToast('Error', 'Document not found', 'error');
            return;
        }

        // Check if eSign cancellation is allowed (waivers cannot be cancelled)
        if (documentData.isESignDocument && !documentData.canCancelESign) {
            this.showToast('Error', 'Cannot cancel eSign request. One or more signers have already completed their submission.', 'error');
            return;
        }

        // Waivers cannot be cancelled
        if (documentData.isWaiverDocument) {
            this.showToast('Error', 'Waiver requests cannot be cancelled.', 'error');
            return;
        }

        // Show confirmation modal
        this.documentToCancel = documentData;
        this.showCancelConfirmModal = true;
        this.cancelReason = '';
    }

    handleCancelCancelRequest() {
        this.showCancelConfirmModal = false;
        this.documentToCancel = null;
        this.cancelReason = '';
    }

    handleCancelReasonChange(event) {
        this.cancelReason = event.detail.value || '';
    }

    async handleConfirmCancelRequest() {
        if (this.isCancelButtonDisabled) {
            this.showToast('Warning', 'Please provide a reason of at least 20 characters.', 'warning');
            return;
        }

        if (!this.documentToCancel || !this.documentToCancel.itemId) {
            this.showToast('Error', 'Document not found', 'error');
            return;
        }

        // Set loading state immediately before closing modal
        this.deletingDocumentId = this.documentToCancel.itemId;
        this.showCancelConfirmModal = false;

        try {
            // If it's an e-sign request, recall from DocuSeal first (waivers cannot be cancelled)
            if (this.documentToCancel.isESignRequested && this.documentToCancel.eSignSubmissionId) {
                await recallSubmission({ submissionId: this.documentToCancel.eSignSubmissionId });
            }
            // Mark as cancelled with reason
            await markAsCancelledWithReason({ itemId: this.documentToCancel.itemId, reason: this.cancelReason });
            await refreshApex(this.wiredDocumentItemsResult);
            this.showToast('Success', 'Request cancelled successfully', 'success');
        } catch (error) {
            this.showToast('Error', `Failed to cancel request: ${error.message}`, 'error');
        } finally {
            this.deletingDocumentId = null; // Clear loading state
            this.documentToCancel = null;
            this.cancelReason = '';
        }
    }

    // Upload additional documents modal
    handleOpenUploadModal() {
        this.preselectedUploadGenCode = null; // Clear preselection for "Upload Additional Documents"
        this.preselectedUploadDocumentName = null;
        this.showUploadModal = true;
    }

    handleCloseUploadModal() {
        // Reset uploader form before closing
        const uploader = this.template.querySelector('c-ri_document-manager-uploader');
        if (uploader) {
            uploader.resetForm();
        }
        
        this.showUploadModal = false;
        this.preselectedUploadGenCode = null;
        this.preselectedUploadDocumentName = null;
        // Refresh document items when modal closes (in case items were created/updated)
        if (this.wiredDocumentItemsResult) {
            refreshApex(this.wiredDocumentItemsResult);
        }
    }

    get uploadModalTitle() {
        if (this.preselectedUploadDocumentName) {
            return `Upload - ${this.preselectedUploadDocumentName}`;
        }
        return 'Upload New Document';
    }

    handleCloseRequestModal() {
        this.showRequestModal = false;
        this.selectedRequestGenCodes = [];
        this.selectedRequestItemsByGenCode = new Map();
    }

    // Handle document request created event
    async handleRequestCreated(event) {
        // Show loading while we refresh document items
        this.isLoading = true;

        try {
            // Refresh document items to show the newly created requests
            await refreshApex(this.wiredDocumentItemsResult);
            
            // Use setTimeout to batch all updates in the same render cycle
            setTimeout(() => {
                // Stop inner modal loading first, then close outer modal
                const requestComponent = this.template.querySelector('c-ri_document-request-page');
                if (requestComponent) {
                    requestComponent.isLoading = false;
                }
                
                // Do all three simultaneously: stop loading, close modal
                // Success message is already shown by the document request page component
                this.isLoading = false;
                this.showRequestModal = false;
                
                // Clear the item selection after successful document request
                this.selectedDocumentIds = [];
            }, 0);
        } catch (error) {
            console.error('Error refreshing document items:', error);
            this.isLoading = false;
            this.showToast('Error', 'Failed to refresh document list', 'error');
        }
    }

    handleOpenRequestModal() {
        this.selectedRequestGenCodes = [];
        this.selectedRequestItemsByGenCode = new Map();
        this.showRequestModal = true;
    }

    handleOpenWaiverModal() {
        this.showWaiverModal = true;
    }

    handleCloseWaiverModal() {
        this.showWaiverModal = false;
    }

    handleOpenEsignModal() {
        this.showEsignModal = true;
    }

    handleCloseEsignModal() {
        this.showEsignModal = false;
        // Reset preselected values when modal closes
        this.preselectedEsignDocumentType = null;
        this.disableEsignDocumentTypeSelection = false;
        // Refresh document items when modal closes (in case items were created/updated)
        if (this.wiredDocumentItemsResult) {
            refreshApex(this.wiredDocumentItemsResult);
        }
    }

    // Notes modal
    handleViewNotes(event) {
        const tempId = event.currentTarget.dataset.id;
        const documentData = this.allDocumentTypes.find(doc => doc._tempId === tempId);

        if (documentData) {
            // Use formatted notes if available, otherwise fall back to raw notes
            this.selectedDocumentNotes = documentData.formattedNotes || documentData.notes || '';
            this.showNotesModal = true;
        }
    }

    handleCloseNotesModal() {
        this.showNotesModal = false;
        this.selectedDocumentNotes = '';
    }

    async handleUploadSuccess(event) {
        const { uploads, successCount, failureCount } = event.detail;

        // Handle new format with multiple uploads
        if (uploads && Array.isArray(uploads)) {
            if (uploads.length === 0) {
                return;
            }

            // Show loading while we create/track all Document_Item__c records
            this.isLoading = true;

            try {
                const requests = [];
                const uploadDataMap = new Map(); // Map to track upload data for each request

                // Process each upload
                for (const upload of uploads) {
                    const { documentId, documentType, documentName, fileName, notes } = upload;

                    if (!documentId || !fileName) {
                        continue;
                    }

                    const genCode = String(documentType || 'OTH');
                    const labelFromUploader = (documentName || '').trim();

                    // Try to align this upload with an existing Document_Mapper__c by VDocs GenCode
                    const candidateMappers = (this.documentMappers || []).filter(
                        (mapper) => mapper.genCode === genCode
                    );

                    let matchingMapper = null;

                    if (candidateMappers.length === 1) {
                        matchingMapper = candidateMappers[0];
                    } else if (candidateMappers.length > 1) {
                        const dept = this.departmentType;
                        const sobj = this.objectApiName;

                        matchingMapper =
                            candidateMappers.find((mapper) => {
                                const deptVal = mapper.applicableDepartmentType || '';
                                const sobjVal = mapper.applicableSObjectType || '';

                                const deptMatches =
                                    !dept ||
                                    !deptVal ||
                                    deptVal.split(';').map((v) => v.trim()).includes(dept);

                                const sobjMatches =
                                    !sobj ||
                                    !sobjVal ||
                                    sobjVal.split(';').map((v) => v.trim()).includes(sobj);

                                return deptMatches && sobjMatches;
                            }) ||
                            candidateMappers.find((mapper) => mapper.isApplicableForAllTypes) ||
                            candidateMappers[0];
                    }

                    // Base request defaults
                    let request = {
                        mapperId: null,
                        documentType: labelFromUploader !== '' ? labelFromUploader : genCode,
                        vdocsGenCode: genCode,
                        description: 'Manually uploaded document',
                        isInternal: true,
                        needsESign: false,
                        parentFieldApiName: null,
                        isRequired: false,
                        agentLabel: String(fileName),
                        customerLabel: null,
                        notes: String(notes || '')
                    };

                    // If a mapper exists, use its properties
                    if (matchingMapper) {
                        request = {
                            ...request,
                            mapperId: matchingMapper.mapperId ? String(matchingMapper.mapperId) : null,
                            documentType: matchingMapper.name ? String(matchingMapper.name) : genCode,
                            vdocsGenCode: matchingMapper.genCode ? String(matchingMapper.genCode) : genCode,
                            description:
                                matchingMapper.description != null
                                    ? String(matchingMapper.description)
                                    : request.description,
                            isInternal: Boolean(!matchingMapper.isCustomerFacing),
                            needsESign: Boolean(matchingMapper.needsESign),
                            parentFieldApiName: matchingMapper.parentFieldApiName
                                ? String(matchingMapper.parentFieldApiName)
                                : null,
                            isRequired: Boolean(matchingMapper.isRequired),
                            agentLabel:
                                matchingMapper.agentLabel && matchingMapper.agentLabel.trim().length > 0
                                    ? String(matchingMapper.agentLabel)
                                    : String(fileName),
                            customerLabel:
                                matchingMapper.customerLabel && matchingMapper.customerLabel.trim().length > 0
                                    ? String(matchingMapper.customerLabel)
                                    : null
                        };
                    }

                    requests.push(request);
                    uploadDataMap.set(requests.length - 1, upload); // Store upload data by index
                }

                // Create all document items at once
                if (requests.length > 0) {
                    const params = {
                        parentId: String(this.recordId),
                        parentType: String(this.parentType),
                        requests: requests,
                        source: 'Agent - Manual'
                    };

                    const createdItems = await createDocumentItems(params);

                    // Mark all as uploaded in parallel
                    const uploadPromises = [];
                    for (let i = 0; i < createdItems.length && i < requests.length; i++) {
                        const createdItem = createdItems[i];
                        const upload = uploadDataMap.get(i);
                        
                        if (upload) {
                            uploadPromises.push(
                                markAsUploadedWithNote({
                                    itemId: createdItem.Id,
                                    vdocsDocId: upload.documentId,
                                    fileName: upload.fileName,
                                    reason: upload.notes || 'Document uploaded by ' + this.currentUserName
                                })
                            );
                        }
                    }

                    await Promise.all(uploadPromises);
                }

                await refreshApex(this.wiredDocumentItemsResult);

                // Build success message with document type labels (not gen codes)
                const documentLabels = requests
                    .map(r => r.documentType)
                    .filter((label, index, self) => self.indexOf(label) === index); // Unique labels
                
                let successMessage;
                if (documentLabels.length === 1) {
                    successMessage = `${documentLabels[0]} uploaded successfully`;
                } else if (documentLabels.length <= 3) {
                    successMessage = `${documentLabels.join(', ')} uploaded successfully`;
                } else {
                    successMessage = `${successCount} document(s) uploaded successfully`;
                }

                // Clear form first (while loading is still showing)
                const uploader = this.template.querySelector('c-ri_document-manager-uploader');
                if (uploader) {
                    uploader.resetForm();
                }

                // Use setTimeout to batch all updates in the same render cycle
                setTimeout(() => {
                    // Do all three simultaneously: stop loading, close modal, show success
                    this.isLoading = false;
                    this.showUploadModal = false;
                    this.showToast('Success', successMessage, 'success');
                }, 0);
            } catch (error) {
                console.error('Error tracking uploaded documents:', error);
                this.isLoading = false;
                this.showToast('Error', 'Failed to track uploaded documents', 'error');
            }
        } else {
            // Legacy single upload format (for backward compatibility)
        const { documentId, documentType, documentName, fileName, notes } = event.detail;

        if (!documentId || !fileName) {
            return;
        }

        this.isLoading = true;

        try {
            const genCode = String(documentType || 'OTH');
            const labelFromUploader = (documentName || '').trim();

            const candidateMappers = (this.documentMappers || []).filter(
                (mapper) => mapper.genCode === genCode
            );

            let matchingMapper = null;

            if (candidateMappers.length === 1) {
                matchingMapper = candidateMappers[0];
            } else if (candidateMappers.length > 1) {
                const dept = this.departmentType;
                const sobj = this.objectApiName;

                matchingMapper =
                    candidateMappers.find((mapper) => {
                        const deptVal = mapper.applicableDepartmentType || '';
                        const sobjVal = mapper.applicableSObjectType || '';

                        const deptMatches =
                            !dept ||
                            !deptVal ||
                            deptVal.split(';').map((v) => v.trim()).includes(dept);

                        const sobjMatches =
                            !sobj ||
                            !sobjVal ||
                            sobjVal.split(';').map((v) => v.trim()).includes(sobj);

                        return deptMatches && sobjMatches;
                    }) ||
                    candidateMappers.find((mapper) => mapper.isApplicableForAllTypes) ||
                    candidateMappers[0];
            }

            let request = {
                mapperId: null,
                documentType: labelFromUploader !== '' ? labelFromUploader : genCode,
                vdocsGenCode: genCode,
                description: 'Manually uploaded document',
                isInternal: true,
                needsESign: false,
                parentFieldApiName: null,
                isRequired: false,
                    agentLabel: String(fileName),
                customerLabel: null,
                notes: String(notes || '')
            };

            if (matchingMapper) {
                request = {
                    ...request,
                    mapperId: matchingMapper.mapperId ? String(matchingMapper.mapperId) : null,
                    documentType: matchingMapper.name ? String(matchingMapper.name) : genCode,
                    vdocsGenCode: matchingMapper.genCode ? String(matchingMapper.genCode) : genCode,
                    description:
                        matchingMapper.description != null
                            ? String(matchingMapper.description)
                            : request.description,
                    isInternal: Boolean(!matchingMapper.isCustomerFacing),
                    needsESign: Boolean(matchingMapper.needsESign),
                    parentFieldApiName: matchingMapper.parentFieldApiName
                        ? String(matchingMapper.parentFieldApiName)
                        : null,
                    isRequired: Boolean(matchingMapper.isRequired),
                    agentLabel:
                        matchingMapper.agentLabel && matchingMapper.agentLabel.trim().length > 0
                            ? String(matchingMapper.agentLabel)
                            : String(fileName),
                    customerLabel:
                        matchingMapper.customerLabel && matchingMapper.customerLabel.trim().length > 0
                            ? String(matchingMapper.customerLabel)
                            : null
                };
            }

            const params = {
                parentId: String(this.recordId),
                parentType: String(this.parentType),
                requests: [request],
                source: 'Agent - Manual'
            };

            const createdItems = await createDocumentItems(params);

            if (createdItems && createdItems.length > 0) {
                await markAsUploadedWithNote({
                    itemId: createdItems[0].Id,
                    vdocsDocId: documentId,
                    fileName: fileName,
                    reason: notes || 'Document uploaded by ' + this.currentUserName
                });
            }

            await refreshApex(this.wiredDocumentItemsResult);
                
                // Clear form first (while loading is still showing)
                const uploader = this.template.querySelector('c-ri_document-manager-uploader');
                if (uploader) {
                    uploader.resetForm();
                }
                
                // Use setTimeout to batch all updates in the same render cycle
                setTimeout(() => {
                    // Do all three simultaneously: stop loading, close modal, show success
                    this.isLoading = false;
                    this.showUploadModal = false;
                    this.showToast('Success', `${request.documentType} uploaded successfully`, 'success');
                }, 0);
        } catch (error) {
                console.error('Error tracking uploaded document:', error);
                this.isLoading = false;
                this.showToast('Error', 'Failed to track uploaded document', 'error');
            }
        }
    }

    // Helper: Create Document_Item__c from mapper
    async createDocumentItemForMapper(documentData, source) {
        // Create clean parameter object without any proxy/reactive wrapping
        const params = {
            parentId: String(this.recordId),
            parentType: String(this.parentType),
            requests: [{
                mapperId: documentData.mapperId ? String(documentData.mapperId) : null,
                documentType: documentData.name ? String(documentData.name) : null,
                vdocsGenCode: documentData.genCode ? String(documentData.genCode) : null,
                description: documentData.description ? String(documentData.description) : null,
                isInternal: Boolean(!documentData.isCustomerFacing),
                needsESign: Boolean(documentData.needsESign),
                parentFieldApiName: documentData.parentFieldApiName ? String(documentData.parentFieldApiName) : null,
                isRequired: Boolean(documentData.isRequired)
            }],
            source: String(source)
        };

        const items = await createDocumentItems(params);
        return items[0].Id;
    }

    // Validation
    @api
    validateDocuments() {
        const requiredDocs = this.requiredDocuments;
        
        // Get the set of gen codes that are required (from required documents)
        const requiredGenCodes = new Set();
        requiredDocs.forEach(doc => {
            const genCode = doc.genCode || 'UNKNOWN';
            requiredGenCodes.add(genCode);
        });
        
        const docsByGenCode = new Map();
        this.allDocumentTypes.forEach(doc => {
            const genCode = doc.genCode || 'UNKNOWN';
            // Only include documents for gen codes that are required
            if (requiredGenCodes.has(genCode)) {
                if (!docsByGenCode.has(genCode)) {
                    docsByGenCode.set(genCode, []);
                }
                docsByGenCode.get(genCode).push(doc);
            }
        });

        // For each unique gen code, check if at least one document is in a valid state
        // Valid states: In Progress, E-Sign In Progress, Requested, Uploaded, Received, Completed, E-Sign Completed, Waiver Completed
        const missingGenCodes = [];
        
        docsByGenCode.forEach((docs, genCode) => {
            // Check ALL documents (including deleted) - don't filter anything out
            const validStatuses = [
                'In Progress',
                'E-Sign In Progress',
                'Waiver In Progress',
                'Requested',
                'Uploaded',
                'Received',
                'Completed',
                'E-Sign Completed',
                'Waiver Completed'
            ];
            
            // Check if at least one document in this gen code group has a valid status
            const hasAtLeastOnePresent = docs.some(doc => {
                const status = (doc.status || '').trim();
                
                // Check status (case-insensitive) against valid statuses
                const statusMatches = validStatuses.some(validStatus => 
                    status.toLowerCase() === validStatus.toLowerCase()
                );
                
                // Also check the boolean flags - these are set based on status, so they're reliable
                // isRequested is set when status === 'Requested', so this should catch it
                const hasValidFlag = doc.isUploaded || doc.isRequested || doc.isESignRequested || 
                                    doc.isESignInProgress || doc.isWaiverInProgress;
                
                // Return true if either status string matches OR boolean flag is set
                // This ensures "Requested" status is recognized both ways
                return statusMatches || hasValidFlag;
            });
            
            // Debug: Log result for HOMEPONP
            if (genCode === 'HOMEPONP') {
                console.log(`HOMEPONP Validation Result: hasAtLeastOnePresent=${hasAtLeastOnePresent}, totalDocs=${docs.length}`);
                docs.forEach((doc, idx) => {
                    console.log(`  Doc ${idx + 1}: name="${doc.name}", status="${doc.status}", genCode="${doc.genCode}"`);
                });
            }
            
            if (!hasAtLeastOnePresent) {
                // Use the first document's name as representative for this gen code
                missingGenCodes.push({
                    genCode: genCode,
                    name: docs[0].name,
                    count: docs.length
                });
            }
        });

        const isValid = missingGenCodes.length === 0;
        let message;

        if (isValid) {
            message = 'All required documents are present';
        } else if (missingGenCodes.length === 1) {
            message = `Missing required document: ${missingGenCodes[0].name}`;
        } else {
            message = `Missing ${missingGenCodes.length} required documents`;
        }

        // Return missing documents for backward compatibility (flatten the missing gen codes)
        const missingDocuments = missingGenCodes.flatMap(mgc => 
            docsByGenCode.get(mgc.genCode).filter(doc => {
                const status = doc.status || '';
                // Check for all valid statuses that indicate document is present or in progress
                const validStatuses = [
                    'In Progress',
                    'E-Sign In Progress',
                    'Waiver In Progress',
                    'Requested',
                    'Uploaded',
                    'Received',
                    'Completed',
                    'E-Sign Completed',
                    'Waiver Completed'
                ];
                const isInValidState = validStatuses.includes(status) || doc.isUploaded || doc.isRequested || doc.isESignRequested;
                return !isInValidState;
            })
        );

        return { isValid, missingDocuments, message };
    }

    handleBackClick() {
        this.dispatchEvent(new CustomEvent('backclick'));
    }

    handleSaveAndExit() {
        this.dispatchEvent(new CustomEvent('saveandexit', { bubbles: true, composed: true }));
    }

    // Handle toggle submitter details
    async handleToggleSubmitters(event) {
        const tempId = event.currentTarget.dataset.id;
        const documentData = this.allDocumentTypes.find(doc => doc._tempId === tempId);

        if (!documentData || !documentData.eSignSubmissionId) {
            return;
        }

        // Toggle expansion
        if (this.expandedDocuments.has(tempId)) {
            this.expandedDocuments.delete(tempId);
        } else {
            this.expandedDocuments.add(tempId);

            // Fetch submitters if not already cached
            if (!this.submittersByDocId.has(tempId)) {
                try {
                    const submitters = await getESignSubmitters({ submissionId: documentData.eSignSubmissionId });
                    if (!submitters || !Array.isArray(submitters)) {
                        this.submittersByDocId.set(tempId, []);
                        return;
                    }
                    // Process submitters to add display properties
                    const processedSubmitters = submitters.map(sub => {
                        return {
                            ...sub,
                            statusClass: this.getSubmitterStatusClass(sub.Status__c),
                            statusText: this.getSubmitterStatusText(sub.Status__c),
                            formattedSentDate: this.formatDateForDisplay(sub.Sent_At__c),
                        formattedOpenedDate: this.formatDateForDisplay(sub.Opened_At__c),
                        formattedCompletedDate: this.formatDateForDisplay(sub.Completed_At__c),
                        formattedDeclinedDate: this.formatDateForDisplay(sub.Declined_At__c),
                        isCompleted: sub.Status__c === 'Completed',
                        isDeclined: sub.Status__c === 'Declined',
                        isPending: sub.Status__c === 'Sent' || sub.Status__c === 'Opened' || sub.Status__c === 'Viewed'
                        };
                    });

                    this.submittersByDocId.set(tempId, processedSubmitters);
                } catch (error) {
                    console.error('Error fetching submitters:', error);
                    this.showToast('Error', 'Failed to load submitter details', 'error');
                    this.expandedDocuments.delete(tempId);
                }
            }
        }

        // Force re-render
        this.expandedDocuments = new Set(this.expandedDocuments);
        this.submittersByDocId = new Map(this.submittersByDocId);
    }

    getSubmitterStatusClass(status) {
        switch (status) {
            case 'Completed':
                return 'submitter-status-completed';
            case 'Declined':
                return 'submitter-status-declined';
            case 'Opened':
            case 'Viewed':
                return 'submitter-status-opened';
            case 'Sent':
                return 'submitter-status-sent';
            default:
                return 'submitter-status-pending';
        }
    }

    getSubmitterStatusText(status) {
        switch (status) {
            case 'Completed':
                return 'Completed';
            case 'Declined':
                return 'Declined';
            case 'Opened':
            case 'Viewed':
                return 'Viewed';
            case 'Sent':
                return 'Sent';
            default:
                return 'Pending';
        }
    }

    handleCompleteSubmission() {
        // Dispatch event to parent to handle completion
        this.dispatchEvent(new CustomEvent('completesubmission'));
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    // Load eSign submitters for status computation (doesn't update records)
    async loadESignSubmittersForStatusCheck(documentItems) {
        if (!documentItems || documentItems.length === 0) {
            return;
        }

        // Process items that have eSign submission IDs (including waivers)
        // Include waivers even if status is 'Pending' to check if all submitters are completed
        const itemsToCheck = documentItems.filter(item => {
            if (!item.ESign_Submission_ID__c) {
                return false;
            }
            const isESignOrWaiverStatus = item.Status__c === 'In Progress' || item.Status__c === 'E-Sign In Progress' || item.Status__c === 'E-Sign Requested' || item.Status__c === 'E-Sign Completed' ||
                item.Status__c === 'Waiver Requested' || item.Status__c === 'Waiver In Progress' || item.Status__c === 'Waiver Completed';
            const isWaiver = item.Source__c === 'Waiver';
            // Include if it's an eSign/waiver status OR if it's a waiver (even with Pending status)
            return isESignOrWaiverStatus || (isWaiver && item.Status__c === 'Pending');
        });

        if (itemsToCheck.length === 0) {
            return;
        }

        // Load submitters for each item (for display status computation)
        for (const item of itemsToCheck) {
            try {
                // Find the mapper temp ID for this item
                const mapper = this.documentMappers.find(m => 
                    (m.name === item.Document_Type__c && m.genCode === item.VDocs_GenCode__c) ||
                    (m.genCode === item.VDocs_GenCode__c && item.ESign_Submission_ID__c)
                );
                
                const tempId = mapper?._tempId || item.Id;
                
                // Only fetch if not already cached
                if (!this.submittersByDocId.has(tempId)) {
                    const submitters = await getESignSubmitters({ submissionId: item.ESign_Submission_ID__c });
                    if (submitters && submitters.length > 0) {
                        // Process submitters to add display properties
                        const processedSubmitters = submitters.map(sub => {
                            return {
                                ...sub,
                                statusClass: this.getSubmitterStatusClass(sub.Status__c),
                                statusText: this.getSubmitterStatusText(sub.Status__c),
                                formattedSentDate: this.formatDateForDisplay(sub.Sent_At__c),
                                formattedOpenedDate: this.formatDateForDisplay(sub.Opened_At__c),
                                formattedCompletedDate: this.formatDateForDisplay(sub.Completed_At__c),
                                formattedDeclinedDate: this.formatDateForDisplay(sub.Declined_At__c),
                                isCompleted: sub.Status__c === 'Completed',
                                isDeclined: sub.Status__c === 'Declined',
                                isPending: sub.Status__c === 'Sent' || sub.Status__c === 'Opened' || sub.Status__c === 'Viewed'
                            };
                        });
                        this.submittersByDocId.set(tempId, processedSubmitters);
                    }
                }
            } catch (error) {
                console.error(`Error loading submitters for document item ${item.Id}:`, error);
            }
        }
    }

    // Get eSign document URL from cached submitters
    getESignDocumentUrlFromSubmitters(tempId) {
        const submitters = this.submittersByDocId.get(tempId) || [];
        // Find first completed submission with a completed document URL
        for (const submitter of submitters) {
            if ((submitter.Status__c === 'Completed' || submitter.Status__c === 'completed') && 
                submitter.Completed_Document_URL__c) {
                return submitter.Completed_Document_URL__c;
            }
        }
        return null;
    }

    // Get eSign document URL from submission (fetches if not cached)
    async getESignDocumentUrlFromSubmission(submissionId) {
        if (!submissionId) {
            return null;
        }

        // First check if we have cached submitters
        for (const [tempId, submitters] of this.submittersByDocId.entries()) {
            if (submitters.length > 0 && submitters[0].Submission_ID__c === submissionId) {
                for (const submitter of submitters) {
                    if ((submitter.Status__c === 'Completed' || submitter.Status__c === 'completed') && 
                        submitter.Completed_Document_URL__c) {
                        return submitter.Completed_Document_URL__c;
                    }
                }
            }
        }

        // If not cached, fetch submitters
        try {
            const submitters = await getESignSubmitters({ submissionId: submissionId });
            if (submitters && submitters.length > 0) {
                // Find first completed submission with a completed document URL
                for (const submitter of submitters) {
                    if ((submitter.Status__c === 'Completed' || submitter.Status__c === 'completed') && 
                        submitter.Completed_Document_URL__c) {
                        return submitter.Completed_Document_URL__c;
                    }
                }
            }
        } catch (error) {
            console.error('Error fetching submission URL:', error);
        }

        return null;
    }
}

