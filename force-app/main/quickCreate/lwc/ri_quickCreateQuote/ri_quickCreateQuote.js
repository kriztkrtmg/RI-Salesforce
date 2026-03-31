/**
 * @description Quick Create Quote LWC - Form for adding a new quote/proposal
 * @author Renegade Insurance
 */
import { LightningElement, api, track, wire } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

// Schema - Proposed Coverage
import PROPOSED_COVERAGE_OBJECT from '@salesforce/schema/Proposed_Coverage__c';
import COVERAGE_OPTION_FIELD from '@salesforce/schema/Proposed_Coverage__c.Option__c';
import COVERAGE_TYPE_FIELD from '@salesforce/schema/Proposed_Coverage__c.Coverage_Type__c';

// Apex - Quote
import createQuote from '@salesforce/apex/RI_QuickCreateProposalController.createQuote';
import updateQuote from '@salesforce/apex/RI_QuickCreateProposalController.updateQuote';
import createOrUpdateCoverages from '@salesforce/apex/RI_QuickCreateProposalController.createOrUpdateCoverages';
import deleteCoverages from '@salesforce/apex/RI_QuickCreateProposalController.deleteCoverages';
import getCoverages from '@salesforce/apex/RI_QuickCreateProposalController.getCoverages';

// Apex - Document Upload (VDocs / Synergy)
import getSynergyToken from '@salesforce/apex/RI_DocumentUploadController.getSynergyToken';
import getUploadUrl from '@salesforce/apex/RI_DocumentUploadController.getUploadUrl';
import prepareUploadRequest from '@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest';
import getQuoteDocuments from '@salesforce/apex/RI_QuickCreateProposalController.getQuoteDocuments';
import deleteDocument from '@salesforce/apex/RI_VDocAPIService.deleteDocument';

export default class RiQuickCreateQuote extends LightningElement {
    // ============================================================
    // Public API Properties
    // ============================================================
    
    @api policyId;
    @api policyName = '';
    @api isEditMode = false;
    
    _proposalData = null;
    @api 
    get proposalData() {
        return this._proposalData;
    }
    set proposalData(value) {
        this._proposalData = value;
        if (value && this.isEditMode) {
            this.populateFormForEdit(value);
        }
    }

    // ============================================================
    // Tracked Properties
    // ============================================================
    
    @track isLoading = false;
    @track errorMessage = '';
    @track validationErrors = [];

    // Form fields
    @track selectedCarrierId = '';
    @track selectedBillingCompanyId = '';
    @track premium = '';
    @track term = '';
    @track comments = '';

    // Coverage section
    @track isCoverageSectionExpanded = false;
    @track coverageOptionOptions = [];
    @track coverageList = [];
    
    // Track original coverage IDs for deletion detection in edit mode
    _originalCoverageIds = [];


    // File upload
    @track fileData = null;
    @track fileName = '';
    @track fileExtension = '';
    @track existingFileName = '';
    @track existingDocId = '';
    @track isDragOver = false;

    // ============================================================
    // Private Properties
    // ============================================================

    proposedCoverageRecordTypeId = '';
    coverageTypePicklistData = null;
    _nextCoverageId = 1;

    // ============================================================
    // Filter Criteria (same as ri_quickProposal)
    // ============================================================
    
    carrierAccountFilterCriteria = {
        criteria: [
            {
                fieldPath: 'RecordType.DeveloperName',
                operator: 'eq',
                value: 'Carrier_Broker_Billing_Company'
            },
            {
                fieldPath: 'VRNA__Issuing_Carrier__c',
                operator: 'eq',
                value: true
            }
        ],
        filterLogic: '1 AND 2'
    };

    billingCompanyAccountFilterCriteria = {
        criteria: [
            {
                fieldPath: 'RecordType.DeveloperName',
                operator: 'eq',
                value: 'Carrier_Broker_Billing_Company'
            },
            {
                fieldPath: 'VRNA__Billing_Company__c',
                operator: 'eq',
                value: true
            },
            {
                fieldPath: 'VRNA__MGA_Broker_Checkbox__c',
                operator: 'eq',
                value: true
            }
        ],
        filterLogic: '1 AND (2 OR 3)'
    };

    // ============================================================
    // Lifecycle
    // ============================================================

    renderedCallback() {
        // Sync native <select> elements with coverage data values
        if (this.isCoverageSectionExpanded && this.coverageList.length > 0) {
            this.coverageList.forEach(coverage => {
                const optionSelect = this.template.querySelector(`select[data-id="${coverage.id}"][data-field="coverageOption"]`);
                if (optionSelect && optionSelect.value !== coverage.Option__c) {
                    optionSelect.value = coverage.Option__c;
                }
                const typeSelect = this.template.querySelector(`select[data-id="${coverage.id}"][data-field="coverageType"]`);
                if (typeSelect && typeSelect.value !== coverage.Coverage_Type__c) {
                    typeSelect.value = coverage.Coverage_Type__c;
                }
            });
        }
    }

    // ============================================================
    // Wire Adapters
    // ============================================================
    
    // Coverage Object Info
    @wire(getObjectInfo, { objectApiName: PROPOSED_COVERAGE_OBJECT })
    handleCoverageObjectInfo({ error, data }) {
        if (data) {
            this.proposedCoverageRecordTypeId = data.defaultRecordTypeId;
        } else if (error) {
            console.error('Error fetching Proposed_Coverage__c object info:', error);
        }
    }

    // Coverage Option Picklist
    @wire(getPicklistValues, {
        recordTypeId: '$proposedCoverageRecordTypeId',
        fieldApiName: COVERAGE_OPTION_FIELD
    })
    handleCoverageOptionPicklist({ error, data }) {
        if (data) {
            this.coverageOptionOptions = data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        } else if (error) {
            console.error('Error fetching coverage option picklist:', error);
        }
    }

    // Coverage Type Picklist (dependent on Option)
    @wire(getPicklistValues, {
        recordTypeId: '$proposedCoverageRecordTypeId',
        fieldApiName: COVERAGE_TYPE_FIELD
    })
    handleCoverageTypePicklist({ error, data }) {
        if (data) {
            this.coverageTypePicklistData = data;
            // Re-compute type options for any existing rows that have an option selected
            if (this.coverageList.length > 0) {
                this.coverageList = this.coverageList.map(coverage => ({
                    ...coverage,
                    coverageTypeOptions: this._buildTypeOptions(coverage.Option__c, coverage.Coverage_Type__c)
                }));
            }
        } else if (error) {
            console.error('Error fetching coverage type picklist:', error);
        }
    }

    // ============================================================
    // Getters
    // ============================================================
    
    get modalTitle() {
        const action = this.isEditMode ? 'Edit Quote' : 'Add Quote';
        return this.policyName ? `${action} - ${this.policyName}` : action;
    }

    get isSaveDisabled() {
        return this.isLoading || !this.selectedCarrierId || !this.premium || !this.term;
    }

    get saveButtonLabel() {
        return this.isEditMode ? 'Update Information' : 'Save Information';
    }

    get hasValidationErrors() {
        return this.validationErrors && this.validationErrors.length > 0;
    }

    get coverageSectionIcon() {
        return this.isCoverageSectionExpanded ? 'utility:chevrondown' : 'utility:chevronright';
    }

    get hasCoverages() {
        return this.coverageList && this.coverageList.length > 0;
    }

    get coverageCount() {
        return this.coverageList.length;
    }

    /**
     * Returns true if the coverage section should be disabled (required fields not populated)
     */
    get isCoverageSectionDisabled() {
        return !this.selectedCarrierId || !this.premium || !this.term;
    }

    /**
     * Returns the CSS class for the coverage section header
     */
    get coverageSectionHeaderClass() {
        return this.isCoverageSectionDisabled 
            ? 'coverage-section-header coverage-section-header-disabled' 
            : 'coverage-section-header';
    }

    get fileAccept() {
        return '.pdf,.doc,.docx,.xls,.xlsx,.png,.jpg,.jpeg';
    }

    get hasExistingFile() {
        return !!(this.existingFileName && !this.fileData);
    }

    get uploadAreaClass() {
        return this.isDragOver ? 'upload-area upload-area--dragover' : 'upload-area';
    }

    get displayFileName() {
        return this.fileName || this.existingFileName || '';
    }

    /**
     * Returns the title/tooltip for the coverage section header
     */
    get coverageSectionTitle() {
        return this.isCoverageSectionDisabled 
            ? 'Fill in required fields first' 
            : 'Click to expand';
    }

    // ============================================================
    // Event Handlers
    // ============================================================
    
    handleCarrierChange(event) {
        this.selectedCarrierId = event.detail.recordId;
    }

    handleBillingCompanyChange(event) {
        this.selectedBillingCompanyId = event.detail.recordId;
    }

    handleFieldChange(event) {
        const field = event.target.name;
        const value = event.target.value;

        switch (field) {
            case 'premium':
                this.premium = value;
                break;
            case 'term':
                this.term = value;
                break;
            case 'comments':
                this.comments = value;
                break;
            default:
                break;
        }
    }

    handleFileChange(event) {
        const file = event.target.files[0];
        if (file) {
            this.fileName = file.name;
            this.fileData = file;
            this.fileExtension = file.name.split('.').pop();
        }
    }

    handleDragOver(event) {
        event.preventDefault();
        this.isDragOver = true;
    }

    handleDragLeave() {
        this.isDragOver = false;
    }

    handleDrop(event) {
        event.preventDefault();
        this.isDragOver = false;
        const file = event.dataTransfer?.files[0];
        if (file) {
            this.fileName = file.name;
            this.fileData = file;
            this.fileExtension = file.name.split('.').pop();
        }
    }

    async handleClearFile() {
        // If the file is already persisted in VDocs, delete it from the server
        if (this.existingDocId) {
            try {
                this.isLoading = true;
                await deleteDocument({ docId: this.existingDocId });
                this.existingFileName = '';
                this.existingDocId = '';
                // Notify parent immediately so the table clears regardless of save/cancel/close
                this.dispatchEvent(new CustomEvent('filecleared', {
                    detail: { quoteId: this._proposalData?.id, policyId: this.policyId }
                }));
            } catch (error) {
                console.error('Error deleting document:', error);
                this.showToast('Error', 'Failed to remove file: ' + (error?.body?.message || error?.message), 'error');
                return;
            } finally {
                this.isLoading = false;
            }
        }
        // Clear any locally-selected (not yet uploaded) file
        this.fileData = null;
        this.fileName = '';
        this.fileExtension = '';
    }

    handleCoverageFieldChange(event) {
        const rowId = String(event.currentTarget.dataset.id);
        const field = event.target.name;
        const value = event.target.value;

        this.coverageList = this.coverageList.map(coverage => {
            if (String(coverage.id) !== rowId) return coverage;

            const updated = { ...coverage };
            if (field === 'coverageValue') {
                updated.Coverage_Value__c = value;
            }
            return updated;
        });
    }

    handleAddAnotherItem() {
        this.coverageList = [...this.coverageList, this.createEmptyCoverageItem()];
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            const addBtn = this.template.querySelector('.coverage-add-row');
            if (addBtn) {
                addBtn.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
            }
        }, 50);
    }

    /**
     * When a coverage select is focused, scroll the form so the coverage section
     * header is at the top — maximizing space below for the native dropdown popup.
     */
    handleSelectFocus() {
        const coverageSection = this.template.querySelector('.coverage-section');
        const formBody = this.template.querySelector('.form-body');
        if (coverageSection && formBody) {
            const sectionTop = coverageSection.offsetTop - formBody.offsetTop;
            formBody.scrollTo({ top: sectionTop, behavior: 'smooth' });
        }
    }

    /**
     * Handles native <select> change for Option and Type fields.
     */
    handleNativeSelectChange(event) {
        const rowId = String(event.target.dataset.id);
        const field = event.target.dataset.field;
        const value = event.target.value;

        this.coverageList = this.coverageList.map(coverage => {
            if (String(coverage.id) !== rowId) return coverage;

            const updated = { ...coverage };
            if (field === 'coverageOption') {
                updated.Option__c = value;
                updated.Coverage_Type__c = '';
                updated.coverageTypeOptions = this._buildTypeOptions(value, '');
                updated.isCoverageTypeDisabled = !value;
            } else if (field === 'coverageType') {
                updated.Coverage_Type__c = value;
                updated.coverageTypeOptions = this._buildTypeOptions(updated.Option__c, value);
            }
            updated.typeSelectClass = updated.isCoverageTypeDisabled ? 'native-select native-select--disabled' : 'native-select';
            return updated;
        });
    }

    /**
     * Builds type options with `selected` flag for the native <select>.
     */
    _buildTypeOptions(optionValue, selectedTypeValue) {
        return this.getCoverageTypeOptionsForOption(optionValue).map(opt => ({
            ...opt,
            selected: opt.value === selectedTypeValue
        }));
    }

    /**
     * Toggles the coverage section expansion
     */
    handleToggleCoverageSection() {
        // Prevent expansion if required fields are not populated
        if (this.isCoverageSectionDisabled) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Required Fields Missing',
                    message: 'Please fill in Issuing Carrier, Premium, and Term before adding coverages.',
                    variant: 'warning'
                })
            );
            return;
        }

        this.isCoverageSectionExpanded = !this.isCoverageSectionExpanded;

        // Add an initial empty row when expanding with no coverages
        if (this.isCoverageSectionExpanded && this.coverageList.length === 0) {
            this.coverageList = [this.createEmptyCoverageItem()];
        }

        // Scroll coverage section to the top of the modal so dropdowns have room
        if (this.isCoverageSectionExpanded) {
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            setTimeout(() => {
                const coverageSection = this.template.querySelector('.coverage-section');
                const formBody = this.template.querySelector('.form-body');
                if (coverageSection && formBody) {
                    const sectionTop = coverageSection.offsetTop - formBody.offsetTop;
                    formBody.scrollTo({ top: sectionTop, behavior: 'smooth' });
                }
            }, 50);
        }
    }

    /**
     * Returns coverage type options filtered by the selected option (dependent picklist)
     */
    getCoverageTypeOptionsForOption(selectedOption) {
        if (!this.coverageTypePicklistData || !selectedOption) return [];
        const controllerValueIndex = this.coverageTypePicklistData.controllerValues[selectedOption];
        return this.coverageTypePicklistData.values
            .filter(item => item.validFor.includes(controllerValueIndex))
            .map(item => ({ label: item.label, value: item.value }));
    }

    /**
     * Returns true only if all three coverage fields are filled
     */
    isCoverageComplete(coverage) {
        return !!(coverage.Option__c && coverage.Coverage_Type__c && coverage.Coverage_Value__c?.trim());
    }

    /**
     * Loads existing document for this quote from VDocs
     */
    async loadExistingFile(quoteId) {
        try {
            // Use non-cacheable getQuoteDocuments to always get fresh results from VDocs
            // (searchDocuments is cacheable and returns stale empty results within the same session)
            const docs = await getQuoteDocuments({ quoteId });
            if (docs && docs.length > 0) {
                this.existingFileName = docs[0].fileName;
                this.existingDocId = docs[0].docId;
            } else {
                this.existingFileName = '';
                this.existingDocId = '';
            }
        } catch (error) {
            console.error('Error loading file for quote:', error);
        }
    }

    /**
     * Uploads the selected file to VDocs, linked to the given quote record
     */
    async doFileUpload(quoteId) {
        if (!this.fileData) return;

        const documentUploadRequest = {
            fileName: this.fileName,
            fileExtension: this.fileExtension,
            recordId: quoteId,
            documentType: 'QUOTE',
            comments: '',
            customDocumentTypeName: 'Custom'
        };

        const uploadFileRequestMeta = await prepareUploadRequest({ documentUploadRequest });
        await this._performFileUpload(this.fileData, uploadFileRequestMeta);

        // After successful upload, fetch the doc metadata so we have the real docId
        // (needed for delete on the × button and for passing to parent via quotecreated)
        this.fileData = null;
        this.fileName = '';
        this.fileExtension = '';
        await this.loadExistingFile(quoteId);
    }

    _performFileUpload(file, uploadFileRequestMeta) {
        if (!file || !uploadFileRequestMeta) {
            return Promise.reject(new Error('File or metadata is missing'));
        }

        return Promise.all([getSynergyToken(), getUploadUrl()])
            .then(([token, url]) => {
                const myHeaders = new Headers();
                myHeaders.append('Authorization', 'Bearer ' + token);
                const formData = new FormData();
                formData.append('file', file);
                formData.append('uploadFileRequestMeta', uploadFileRequestMeta);
                return fetch(url, { method: 'POST', headers: myHeaders, body: formData, redirect: 'follow' });
            })
            .then(response => {
                if (!response.ok) throw new Error(`Upload failed: HTTP ${response.status}`);
                return response.json();
            })
            .then(result => {
                if (result && !Object.values(result).includes('Successfully linked file')) {
                    throw new Error('Upload failed: unexpected response');
                }
            });
    }

    /**
     * Creates a new empty coverage item for the list
     */
    createEmptyCoverageItem() {
        return {
            id: this._nextCoverageId++,
            existingId: null,
            Option__c: '',
            Coverage_Type__c: '',
            Coverage_Value__c: '',
            coverageTypeOptions: [],
            isCoverageTypeDisabled: true,
            typeSelectClass: 'native-select native-select--disabled'
        };
    }

    /**
     * Removes a coverage row from the list
     */
    handleRemoveCoverage(event) {
        const rowId = String(event.currentTarget.dataset.id);
        this.coverageList = this.coverageList.filter(c => String(c.id) !== rowId);
    }

    handleCancel() {
        this.resetForm();
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    async handleSave() {
        if (!this.validateForm()) {
            return;
        }

        this.isLoading = true;
        this.errorMessage = '';

        try {
            let quoteId;
            
            if (this.isEditMode && this._proposalData?.id) {
                // Update existing quote
                const quoteData = {
                    Id: this._proposalData.id,
                    Carrier_Name__c: this.selectedCarrierId,
                    Billing_Company__c: this.selectedBillingCompanyId || '',
                    Premium__c: String(this.premium),
                    Policy_Term__c: String(this.term),
                    Comments__c: this.comments || ''
                };

                quoteId = await updateQuote({ quoteData });

                // Handle coverages for edit mode
                // 1. Find coverages that were removed (in original but not in current list)
                const currentExistingIds = this.coverageList
                    .filter(c => c.existingId)
                    .map(c => c.existingId);
                
                const coverageIdsToDelete = this._originalCoverageIds.filter(
                    id => !currentExistingIds.includes(id)
                );
                
                // Delete removed coverages
                if (coverageIdsToDelete.length > 0) {
                    await deleteCoverages({ coverageIds: coverageIdsToDelete });
                }
                
                // 2. Update existing coverages (ones with existingId still in list, all fields filled)
                const coveragesToUpdate = this.coverageList
                    .filter(c => c.existingId && this.isCoverageComplete(c))
                    .map(c => ({
                        Id: c.existingId,
                        Option__c: c.Option__c,
                        Coverage_Type__c: c.Coverage_Type__c,
                        Coverage_Value__c: c.Coverage_Value__c
                    }));

                if (coveragesToUpdate.length > 0) {
                    await createOrUpdateCoverages({
                        coverages: coveragesToUpdate,
                        quoteId: quoteId,
                        action: 'update'
                    });
                }

                // 3. Insert new coverages (ones without existingId, all fields filled)
                const newCoverages = this.coverageList.filter(c => !c.existingId && this.isCoverageComplete(c)).map(c => ({
                    Option__c: c.Option__c,
                    Coverage_Type__c: c.Coverage_Type__c,
                    Coverage_Value__c: c.Coverage_Value__c
                }));

                if (newCoverages.length > 0) {
                    await createOrUpdateCoverages({
                        coverages: newCoverages,
                        quoteId: quoteId,
                        action: 'insert'
                    });
                }

                // Upload file if one was selected
                if (this.fileData) {
                    try {
                        await this.doFileUpload(quoteId);
                    } catch (fileError) {
                        console.error('File upload failed:', fileError);
                        this.showToast('Warning', 'Quote saved but file upload failed: ' + fileError.message, 'warning');
                    }
                }

                this.showToast('Success', 'Quote updated successfully', 'success');
            } else {
                // Create new quote — Status__c defaults to "Received from Carrier" via field metadata
                const quoteData = {
                    Carrier_Name__c: this.selectedCarrierId,
                    Billing_Company__c: this.selectedBillingCompanyId || null,
                    Premium__c: String(this.premium),
                    Policy_Term__c: String(this.term),
                    Comments__c: this.comments || '',
                    Policy__c: this.policyId
                };

                quoteId = await createQuote({ quoteData });

                const completeCoverages = this.coverageList.filter(c => this.isCoverageComplete(c));
                if (quoteId && completeCoverages.length > 0) {
                    const coveragesToCreate = completeCoverages.map(c => ({
                        Option__c: c.Option__c,
                        Coverage_Type__c: c.Coverage_Type__c,
                        Coverage_Value__c: c.Coverage_Value__c
                    }));

                    await createOrUpdateCoverages({
                        coverages: coveragesToCreate,
                        quoteId: quoteId,
                        action: 'insert'
                    });
                }

                // Upload file if one was selected
                if (this.fileData) {
                    try {
                        await this.doFileUpload(quoteId);
                    } catch (fileError) {
                        console.error('File upload failed:', fileError);
                        this.showToast('Warning', 'Quote saved but file upload failed: ' + fileError.message, 'warning');
                    }
                }

                this.showToast('Success', 'Quote created successfully', 'success');
            }

            if (quoteId) {
                // Capture file info before resetForm clears it (set by doFileUpload → loadExistingFile)
                const uploadedFileName = this.existingFileName;
                const uploadedDocId = this.existingDocId;
                this.resetForm();

                // Dispatch event to notify parent (include file info for immediate table update)
                this.dispatchEvent(new CustomEvent('quotecreated', {
                    detail: { quoteId, policyId: this.policyId, fileName: uploadedFileName, docId: uploadedDocId }
                }));
            } else {
                throw new Error('Failed to save quote');
            }
        } catch (error) {
            console.error('Error saving quote:', error);
            const message = error?.body?.message || error?.message || 'An unexpected error occurred';
            this.validationErrors = [];
            this.errorMessage = message;
            this.showToast('Error', message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // ============================================================
    // Helper Methods
    // ============================================================

    /**
     * Populates the form fields with existing proposal data for editing
     */
    async populateFormForEdit(data) {
        if (!data) return;
        
        this.selectedCarrierId = data.carrierId || '';
        this.selectedBillingCompanyId = data.billingCompanyId || '';
        this.premium = data.premium || '';
        this.term = data.policyTerm || '';
        this.comments = data.comments || '';
        
        // Reset original coverage IDs
        this._originalCoverageIds = [];
        
        // Load existing file and coverages if in edit mode
        if (data.id) {
            this.loadExistingFile(data.id); // non-blocking, updates UI when ready
            try {
                const existingCoverages = await getCoverages({ quoteId: data.id });
                if (existingCoverages && existingCoverages.length > 0) {
                    // Save original coverage IDs to track deletions
                    this._originalCoverageIds = existingCoverages.map(cov => cov.Id);
                    
                    this.coverageList = existingCoverages.map(cov => ({
                        id: this._nextCoverageId++,
                        existingId: cov.Id,
                        Option__c: cov.Option__c,
                        Coverage_Type__c: cov.Coverage_Type__c,
                        Coverage_Value__c: cov.Coverage_Value__c,
                        coverageTypeOptions: this._buildTypeOptions(cov.Option__c, cov.Coverage_Type__c),
                        isCoverageTypeDisabled: !cov.Option__c,
                        typeSelectClass: !cov.Option__c ? 'native-select native-select--disabled' : 'native-select'
                    }));
                    this.isCoverageSectionExpanded = true;
                }
            } catch (error) {
                console.error('Error loading existing coverages:', error);
            }
        }
    }
    
    validateForm() {
        let isValid = true;
        const errors = [];

        if (!this.selectedCarrierId) {
            errors.push('Issuing Carrier is required');
            isValid = false;
        }
        if (!this.premium && this.premium !== 0) {
            errors.push('Premium is required');
            isValid = false;
        } else if (parseFloat(this.premium) < 0) {
            errors.push('Premium cannot be negative');
            isValid = false;
        }
        if (!this.term) {
            errors.push('Term is required');
            isValid = false;
        }

        const coverageErrors = this.getCoverageValidationErrors();
        if (coverageErrors.length > 0) {
            errors.push(...coverageErrors);
            isValid = false;
        }

        this.validationErrors = isValid ? [] : errors;
        this.errorMessage = isValid ? '' : 'Please fix the following before saving:';

        return isValid;
    }

    /**
     * Validates coverage rows to prevent saving partial entries.
     * If any of Option/Type/Value is entered, all three are required.
     */
    getCoverageValidationErrors() {
        const errors = [];
        (this.coverageList || []).forEach((coverage, idx) => {
            const option = (coverage.Option__c || '').trim();
            const type = (coverage.Coverage_Type__c || '').trim();
            const value = (coverage.Coverage_Value__c || '').trim();
            const hasAnyField = !!(option || type || value);
            const isComplete = !!(option && type && value);

            if (hasAnyField && !isComplete) {
                const missingFields = [];
                if (!option) missingFields.push('Option');
                if (!type) missingFields.push('Type');
                if (!value) missingFields.push('Value');
                errors.push(`Coverage row ${idx + 1}: ${missingFields.join(', ')} ${missingFields.length > 1 ? 'are' : 'is'} required`);
            }
        });
        return errors;
    }

    resetForm() {
        this.selectedCarrierId = '';
        this.selectedBillingCompanyId = '';
        this.premium = '';
        this.term = '';
        this.comments = '';
        this.errorMessage = '';
        this.validationErrors = [];

        // Reset coverage fields
        this.isCoverageSectionExpanded = false;
        this.coverageList = [];
        this._originalCoverageIds = [];

        // Reset file fields
        this.fileData = null;
        this.fileName = '';
        this.fileExtension = '';
        this.existingFileName = '';
        this.existingDocId = '';
        this.isDragOver = false;

        // Clear record pickers
        const carrierPicker = this.template.querySelector('lightning-record-picker[data-id="carrierPicker"]');
        if (carrierPicker) {
            carrierPicker.clearSelection();
        }
        const billingPicker = this.template.querySelector('lightning-record-picker[data-id="billingPicker"]');
        if (billingPicker) {
            billingPicker.clearSelection();
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant
        }));
    }

    // ============================================================
    // Public Methods
    // ============================================================
    
    @api
    reset() {
        this.resetForm();
    }
}
