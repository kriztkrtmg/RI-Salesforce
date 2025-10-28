import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import { getRecord } from 'lightning/uiRecordApi';

// Document Mapper Controller
import getDocumentMapperForCustomer from '@salesforce/apex/RI_DocumentMapperController.getDocumentMapperForCustomer';

// Policy fields for mapper filtering
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';

// Document Item Service
import createRequestsFromMappers from '@salesforce/apex/RI_DocumentItemService.createRequestsFromMappers';
import createDocumentItems from '@salesforce/apex/RI_DocumentItemService.createDocumentItems';
import getDocumentItems from '@salesforce/apex/RI_DocumentItemService.getDocumentItems';
import markAsUploaded from '@salesforce/apex/RI_DocumentItemService.markAsUploaded';
import markAsESignRequested from '@salesforce/apex/RI_DocumentItemService.markAsESignRequested';
import markAsRequested from '@salesforce/apex/RI_DocumentItemService.markAsRequested';
import markAsCancelled from '@salesforce/apex/RI_DocumentItemService.markAsCancelled';

// VDocs Upload
import getSynergyToken from '@salesforce/apex/RI_DocumentUploadController.getSynergyToken';
import getUploadUrl from '@salesforce/apex/RI_DocumentUploadController.getUploadUrl';
import prepareUploadRequest from '@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest';
import deleteDocument from '@salesforce/apex/RI_VDocAPIService.deleteDocument';

export default class Ri_documentManager extends LightningElement {
    @api recordId;           // Parent record ID (Policy, Account, or Submission)
    @api objectApiName;      // Parent object type
    @api showBackButton = false;
    @api isSubmitting = false;

    @track documentMappers = [];      // From Document_Mapper__c
    @track documentItems = [];        // From Document_Item__c (single source of truth)
    @track uploadingDocuments = [];   // Array of document IDs currently uploading

    @track showUploadModal = false;
    @track isLoading = false;
    @track selectedDocumentIds = []; // For bulk request

    wiredDocumentItemsResult;
    wiredPolicyRecord;

    falseValue = false;
    fileAccept = '.pdf,.doc,.docx,.jpg,.jpeg,.png';

    // For Policy objects, fetch the record to get Department and Policy Type
    @wire(getRecord, {
        recordId: '$recordId',
        fields: [DEPARTMENT_FIELD, POLICY_TYPE_FIELD]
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
        policyType: '$policyType'
    })
    wiredDocumentMappers(result) {
        const { error, data } = result;

        if (data) {
            this.documentMappers = data.map(mapper => ({
                mapperId: mapper.Id,
                name: mapper.Document_Label__c,
                genCode: mapper.VDocs_GenCode__c,
                description: mapper.Description__c,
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
        } else if (error) {
            console.error('Error loading document items:', error);
            this.documentItems = [];
        }
    }

    // Combine mappers with document items to show current status
    get hasSelectedDocuments() {
        return this.selectedDocumentIds.length > 0;
    }

    get canRequestDocuments() {
        // Show request button if there are any pending customer-facing documents
        return this.allDocumentTypes.some(doc =>
            doc.status === 'Pending' && doc.isCustomerFacing === true
        );
    }

    get allDocumentTypes() {
        if (!this.documentMappers || this.documentMappers.length === 0) {
            return [];
        }

        const documents = this.documentMappers.map(mapper => {
            // Find matching Document_Item__c record
            const item = this.documentItems.find(di =>
                di.Document_Type__c === mapper.name &&
                di.VDocs_GenCode__c === mapper.genCode
            );

            const status = item ? item.Status__c : 'Pending';
            const isUploading = this.uploadingDocuments.includes(mapper._tempId);

            const lastUpdated = item?.Upload_Date__c || item?.Request_Date__c || item?.CreatedDate;

            return {
                ...mapper,
                itemId: item?.Id,
                status: isUploading ? 'Uploading' : status,
                statusClass: this.getStatusClass(isUploading ? 'Uploading' : status),
                statusText: this.getStatusText(isUploading ? 'Uploading' : status),
                lastUpdated: lastUpdated,
                formattedDate: this.formatDateForDisplay(lastUpdated),
                uploadedFileName: item?.Uploaded_File_Name__c,
                vdocsDocId: item?.VDocs_Document_ID__c,
                isRequired: item?.Is_Required__c || false,
                isInternal: item?.Is_Internal__c || !mapper.isCustomerFacing,
                eSignSubmissionId: item?.ESign_Submission_ID__c,

                // UI flags
                isPending: status === 'Pending',
                isUploading: isUploading,
                isUploaded: status === 'Uploaded' || status === 'E-Sign Completed',
                isRequested: status === 'Requested',
                isESignRequested: status === 'E-Sign Requested',
                isDeclined: status === 'Declined',
                isCancelled: status === 'Cancelled',
                showActionButtons: this.shouldShowActionButtons(isUploading ? 'Uploading' : status),

                // Row styling
                rowClass: mapper.isCustomerFacing ? 'customer-facing-row' : '',

                // Selection state for bulk request
                isSelectable: !item && mapper.isCustomerFacing, // Only pending customer-facing docs can be selected
                isSelected: this.selectedDocumentIds.includes(mapper._tempId)
            };
        });

        // Sort: customer-facing first, then required, then alphabetically
        return documents.sort((a, b) => {
            if (a.isCustomerFacing !== b.isCustomerFacing) {
                return b.isCustomerFacing - a.isCustomerFacing;
            }
            if (a.isRequired !== b.isRequired) {
                return b.isRequired - a.isRequired;
            }
            return a.name.localeCompare(b.name);
        });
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
        return status === 'Pending' || status === 'Declined' || status === 'Cancelled';
    }

    getStatusClass(status, wasRequested) {
        switch (status) {
            case 'Uploaded':
                return wasRequested ? 'status-received' : 'status-uploaded';
            case 'E-Sign Completed':
                return 'status-received';
            case 'Requested':
                return 'status-requested';
            case 'E-Sign Requested':
                return 'status-esign-requested';
            case 'Uploading':
                return 'status-uploading';
            case 'Declined':
                return 'status-declined';
            case 'Cancelled':
                return 'status-cancelled';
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
            case 'Requested':
                return 'Requested';
            case 'E-Sign Requested':
                return 'E-Sign Requested';
            case 'Uploading':
                return 'Uploading...';
            case 'Declined':
                return 'Declined';
            case 'Cancelled':
                return 'Cancelled';
            case 'Pending':
                return 'Pending';
            default:
                return 'Pending';
        }
    }

    formatDateForDisplay(dateInput) {
        if (!dateInput) return '';
        const date = new Date(dateInput);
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
            await markAsUploaded({
                itemId: itemId,
                vdocsDocId: uploadResult.docId,
                fileName: file.name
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
        const { success, documentType, error } = event.detail;

        if (success && documentType) {
            try {
                await refreshApex(this.wiredDocumentItemsResult);
                this.showToast('Success', 'E-Sign request sent successfully', 'success');
            } catch (err) {
                this.showToast('Error', `Failed to refresh document status: ${err.message}`, 'error');
            }
        } else if (error) {
            this.showToast('Error', `E-sign request failed: ${error}`, 'error');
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

        try {
            // Create Document_Item__c record if it doesn't exist
            const itemId = await this.ensureDocumentItemExists(documentData, 'Agent Request');

            // Mark as 'Requested' status
            await markAsRequested({ itemId: itemId });

            // Refresh to show updated status
            await refreshApex(this.wiredDocumentItemsResult);

            // TODO: Trigger email notification flow here
            this.showToast('Success', `Requested ${documentData.name} from customer`, 'success');

        } catch (error) {
            this.showToast('Error', `Failed to request document: ${error.message}`, 'error');
        }
    }

    // Handle document preview
    handlePreviewDocument(event) {
        const tempId = event.currentTarget.dataset.id;
        const documentData = this.allDocumentTypes.find(doc => doc._tempId === tempId);

        if (!documentData || !documentData.vdocsDocId) {
            this.showToast('Error', 'Document not available for preview', 'error');
            return;
        }

        // TODO: Implement preview functionality
        this.showToast('Info', 'Preview functionality coming soon', 'info');
    }

    // Handle delete/cancel document
    async handleDeleteDocument(event) {
        const tempId = event.currentTarget.dataset.id;
        const documentData = this.allDocumentTypes.find(doc => doc._tempId === tempId);

        if (!documentData || !documentData.itemId) {
            this.showToast('Error', 'Document not found', 'error');
            return;
        }

        try {
            // If document is in VDocs, delete from there first
            if (documentData.vdocsDocId) {
                try {
                    console.log('Deleting document from VDocs:', documentData.vdocsDocId);
                    await deleteDocument({ doctId: documentData.vdocsDocId });
                } catch (vdocsError) {
                    console.error('VDocs deletion failed:', vdocsError);
                    this.showToast('Error', 'Failed to delete document from VDocs. Please try again.', 'error');
                    return; // Don't proceed if VDocs deletion fails
                }
            }

            // Only cancel Document_Item__c if VDocs deletion succeeded (or no VDocs doc exists)
            await markAsCancelled({ itemId: documentData.itemId });
            await refreshApex(this.wiredDocumentItemsResult);

            this.showToast('Success', 'Document deleted successfully. You can re-upload if needed.', 'success');
        } catch (error) {
            this.showToast('Error', `Failed to cancel document: ${error.message}`, 'error');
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

        try {
            const requests = [];
            const itemIdsToRequest = [];

            for (const tempId of this.selectedDocumentIds) {
                const doc = this.allDocumentTypes.find(d => d._tempId === tempId);
                if (!doc) continue;

                // If document item doesn't exist, create it first
                if (!doc.itemId) {
                    const mapper = this.documentMappers.find(m => m._tempId === tempId);
                    if (mapper) {
                        requests.push({
                            mapperId: mapper.mapperId,
                            documentType: mapper.name,
                            vdocsGenCode: mapper.genCode,
                            description: mapper.description,
                            isInternal: mapper.isCustomerFacing === true ? false : true,
                            needsESign: mapper.needsESign === true ? true : false,
                            parentFieldApiName: mapper.parentFieldApiName,
                            agentLabel: mapper.agentLabel,
                            customerLabel: mapper.customerLabel,
                            isRequired: mapper.isRequired || false
                        });
                    }
                } else {
                    // Document item exists, just mark as requested
                    itemIdsToRequest.push(doc.itemId);
                }
            }

            // Create new document items if needed
            if (requests.length > 0) {
                const createdItems = await createDocumentItems({
                    parentId: this.recordId,
                    parentType: this.parentType,
                    requests: requests,
                    source: 'Customer Request'
                });
                itemIdsToRequest.push(...createdItems.map(item => item.Id));
            }

            // Mark all as requested
            for (const itemId of itemIdsToRequest) {
                await markAsRequested({ itemId: itemId });
            }

            await refreshApex(this.wiredDocumentItemsResult);
            this.selectedDocumentIds = [];
            this.showToast('Success', `Requested ${itemIdsToRequest.length} document(s) from customer`, 'success');

        } catch (error) {
            console.error('Error requesting documents:', error);
            this.showToast('Error', `Failed to request documents: ${error.message}`, 'error');
        }
    }

    // Upload additional documents modal
    handleOpenUploadModal() {
        this.showUploadModal = true;
    }

    handleCloseUploadModal() {
        this.showUploadModal = false;
    }

    async handleUploadSuccess(event) {
        const { documentId, documentType, fileName } = event.detail;

        // Validate that we actually have a file uploaded
        if (!documentId || !fileName) {
            return; // Exit silently if no actual upload occurred
        }

        try {
            // Create Document_Item__c for manual upload
            const params = {
                parentId: String(this.recordId),
                parentType: String(this.parentType),
                requests: [{
                    mapperId: null,
                    documentType: String(fileName),
                    vdocsGenCode: String(documentType || 'OTH'),
                    description: 'Manually uploaded document',
                    isInternal: true,
                    needsESign: false,
                    parentFieldApiName: null,
                    isRequired: false
                }],
                source: 'Agent - Manual'
            };

            await createDocumentItems(params);

            // Then mark as uploaded
            const items = await getDocumentItems({
                parentId: this.recordId,
                parentType: this.parentType
            });

            const newItem = items.find(i => i.Document_Type__c === fileName);
            if (newItem) {
                await markAsUploaded({
                    itemId: newItem.Id,
                    vdocsDocId: documentId,
                    fileName: fileName
                });
            }

            await refreshApex(this.wiredDocumentItemsResult);
            this.showToast('Success', 'Document uploaded successfully', 'success');
        } catch (error) {
            console.error('Error tracking uploaded document:', error);
        }

        this.handleCloseUploadModal();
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
        const missingDocuments = requiredDocs.filter(doc =>
            !doc.isUploaded && !doc.isRequested && !doc.isESignRequested
        );

        const isValid = missingDocuments.length === 0;
        let message;

        if (isValid) {
            message = 'All required documents are present';
        } else if (missingDocuments.length === 1) {
            message = `Missing required document: ${missingDocuments[0].name}`;
        } else {
            message = `Missing ${missingDocuments.length} required documents`;
        }

        return { isValid, missingDocuments, message };
    }

    handleBackClick() {
        this.dispatchEvent(new CustomEvent('backclick'));
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}

