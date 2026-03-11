/**
 * @description Quick Create Quote LWC - Form for adding a new quote/proposal
 * @author Renegade Insurance
 */
import { LightningElement, api, track, wire } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

// Schema - Proposed Carrier
import PROPOSAL_OBJECT from '@salesforce/schema/Proposed_Carrier__c';
import STATUS_FIELD from '@salesforce/schema/Proposed_Carrier__c.Status__c';

// Schema - Proposed Coverage
import PROPOSED_COVERAGE_OBJECT from '@salesforce/schema/Proposed_Coverage__c';
import COVERAGE_OPTION_FIELD from '@salesforce/schema/Proposed_Coverage__c.Option__c';
import COVERAGE_TYPE_FIELD from '@salesforce/schema/Proposed_Coverage__c.Coverage_Type__c';

// Apex
import createQuote from '@salesforce/apex/RI_QuickCreateProposalController.createQuote';
import updateQuote from '@salesforce/apex/RI_QuickCreateProposalController.updateQuote';
import createOrUpdateCoverages from '@salesforce/apex/RI_QuickCreateProposalController.createOrUpdateCoverages';
import deleteCoverages from '@salesforce/apex/RI_QuickCreateProposalController.deleteCoverages';
import getCoverages from '@salesforce/apex/RI_QuickCreateProposalController.getCoverages';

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
    @track statusOptions = [];
    
    // Form fields
    @track selectedCarrierId = '';
    @track selectedBillingCompanyId = '';
    @track premium = '';
    @track term = '';
    @track status = '';
    @track comments = '';

    // Coverage section
    @track isCoverageSectionExpanded = false;
    @track coverageOptionOptions = [];
    @track coverageList = [];
    
    // Track original coverage IDs for deletion detection in edit mode
    _originalCoverageIds = [];

    // ============================================================
    // Private Properties
    // ============================================================

    proposalRecordTypeId = '';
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
    // Wire Adapters
    // ============================================================
    
    @wire(getObjectInfo, { objectApiName: PROPOSAL_OBJECT })
    handleProposalObjectInfo({ error, data }) {
        if (data) {
            this.proposalRecordTypeId = data.defaultRecordTypeId;
        } else if (error) {
            console.error('Error fetching Proposed_Carrier__c object info:', error);
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$proposalRecordTypeId',
        fieldApiName: STATUS_FIELD
    })
    handleStatusPicklist({ error, data }) {
        if (data) {
            this.statusOptions = data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        } else if (error) {
            console.error('Error fetching status picklist:', error);
        }
    }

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
                    coverageTypeOptions: this.getCoverageTypeOptionsForOption(coverage.Option__c)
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
        return this.isLoading || !this.selectedCarrierId || !this.premium || !this.term || !this.status;
    }

    get saveButtonLabel() {
        return this.isEditMode ? 'Update Information' : 'Save Information';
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
        return !this.selectedCarrierId || !this.premium || !this.term || !this.status;
    }

    /**
     * Returns the CSS class for the coverage section header
     */
    get coverageSectionHeaderClass() {
        return this.isCoverageSectionDisabled 
            ? 'coverage-section-header coverage-section-header-disabled' 
            : 'coverage-section-header';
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
            case 'status':
                this.status = value;
                break;
            case 'comments':
                this.comments = value;
                break;
            default:
                break;
        }
    }

    handleCoverageFieldChange(event) {
        const rowId = String(event.currentTarget.dataset.id);
        const field = event.target.name;
        const value = event.target.value;

        this.coverageList = this.coverageList.map(coverage => {
            if (String(coverage.id) !== rowId) return coverage;

            const updated = { ...coverage };
            if (field === 'coverageOption') {
                updated.Option__c = value;
                updated.Coverage_Type__c = '';
                updated.coverageTypeOptions = this.getCoverageTypeOptionsForOption(value);
                updated.isCoverageTypeDisabled = !value;
            } else if (field === 'coverageType') {
                updated.Coverage_Type__c = value;
            } else if (field === 'coverageValue') {
                updated.Coverage_Value__c = value;
            }
            return updated;
        });
    }

    handleAddAnotherItem() {
        this.coverageList = [...this.coverageList, this.createEmptyCoverageItem()];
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
                    message: 'Please fill in Issuing Carrier, Premium, Term, and Status before adding coverages.',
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

        // Auto-scroll to coverage section when expanded
        if (this.isCoverageSectionExpanded) {
            // Use setTimeout to wait for DOM to update
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            setTimeout(() => {
                const coverageSection = this.template.querySelector('.coverage-section');
                if (coverageSection) {
                    coverageSection.scrollIntoView({ behavior: 'smooth', block: 'start' });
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
            isCoverageTypeDisabled: true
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
                    Status__c: this.status,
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

                this.showToast('Success', 'Quote updated successfully', 'success');
            } else {
                // Create new quote
                const quoteData = {
                    Carrier_Name__c: this.selectedCarrierId,
                    Billing_Company__c: this.selectedBillingCompanyId || null,
                    Premium__c: String(this.premium),
                    Policy_Term__c: String(this.term),
                    Status__c: this.status,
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

                this.showToast('Success', 'Quote created successfully', 'success');
            }

            if (quoteId) {
                this.resetForm();
                
                // Dispatch event to notify parent
                this.dispatchEvent(new CustomEvent('quotecreated', {
                    detail: { quoteId, policyId: this.policyId }
                }));
            } else {
                throw new Error('Failed to save quote');
            }
        } catch (error) {
            console.error('Error saving quote:', error);
            const message = error?.body?.message || error?.message || 'An unexpected error occurred';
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
        this.status = data.status || '';
        this.comments = data.comments || '';
        
        // Reset original coverage IDs
        this._originalCoverageIds = [];
        
        // Load existing coverages if in edit mode
        if (data.id) {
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
                        coverageTypeOptions: this.getCoverageTypeOptionsForOption(cov.Option__c),
                        isCoverageTypeDisabled: !cov.Option__c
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
        const missingFields = [];

        if (!this.selectedCarrierId) {
            missingFields.push('Issuing Carrier');
            isValid = false;
        }
        if (!this.premium) {
            missingFields.push('Premium');
            isValid = false;
        }
        if (!this.term) {
            missingFields.push('Term');
            isValid = false;
        }
        if (!this.status) {
            missingFields.push('Status');
            isValid = false;
        }

        if (!isValid) {
            this.errorMessage = `Please fill in required fields: ${missingFields.join(', ')}`;
        }

        return isValid;
    }

    resetForm() {
        this.selectedCarrierId = '';
        this.selectedBillingCompanyId = '';
        this.premium = '';
        this.term = '';
        this.status = '';
        this.comments = '';
        this.errorMessage = '';

        // Reset coverage fields
        this.isCoverageSectionExpanded = false;
        this.coverageList = [];
        this._originalCoverageIds = [];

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
