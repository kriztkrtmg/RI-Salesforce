import { LightningElement, api, track, wire } from 'lwc';
import createOrUpdateCoverages from "@salesforce/apex/RI_QuickProposal.createOrUpdateCoverages";
import getCoverages from "@salesforce/apex/RI_QuickProposal.getCoverages";
import deleteCoverage from "@salesforce/apex/RI_QuickProposal.deleteCoverage";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import LightningConfirm from 'lightning/confirm';
import { createRecord, updateRecord } from 'lightning/uiRecordApi';
import PROPOSAL_OBJECT from '@salesforce/schema/Proposed_Carrier__c';
import PROPOSED_COVERAGE_OBJECT from '@salesforce/schema/Proposed_Coverage__c';
import PROPOSAL_STATUS_TYPE_FIELD from '@salesforce/schema/Proposed_Carrier__c.Status__c';

export default class Ri_QuoteForm extends LightningElement {
    @api recordId;
    @api actionRow;
    @api editProposal;

    @track isSubmitting = false;
    @track isFetchingCoverages = false;
    @track error;
    @track editCoverageObj = null;
    @track isCoverageModalOpen = false;
    @track selectedCoverageRowId = null;
    @track currentProposalId = null;
    @track formData = {
        selectedCarrierAccountId: null,
        quotePremiumAmount: '',
        policyTerm: '',
        proposalStatus: '',
        comments: '',
    };

    @track coverageFormData = {
        coverageType: '',
        coverageValue: '',
        selectedCoverageOption: 'Coverage' 
    }
    @track recommendedQuote = false;

    @track fileAccept = '.pdf,.doc,.docx';
    @track proposalStatusOptions = [];
    @track coverages = [];
    @track proposalRecordTypeId;
    @track proposedCoverageRecordTypeId;
    @track wiredCoverage;

    @track carrierFilter = {
        criteria: [
        {
            fieldPath: 'RecordType.DeveloperName',
            operator: 'eq',
            value: 'Carrier_Broker_Billing_Company'
        }
    ]};

    // Coverage columns for datatable
    @track coverageColumns = [
        { label: "Coverage Type", fieldName: "Coverage_Type__c" },
        { label: "Coverage Value", fieldName: "Coverage_Value__c", type: "currency",  cellAttributes: { alignment: 'left' }},
        {
            label: "Action",
            type: "action",
            typeAttributes: {
                rowActions: [{ label: "Remove", iconName: "utility:delete", name: "remove" }]
            }
        }
    ];

    connectedCallback() {
        if(this.editProposal) {
            this.currentProposalId = this.editProposal.Id;
            this.formData = {
                ...this.formData,
                selectedCarrierAccountId: this.editProposal.Carrier_Name__c || '',
                quotePremiumAmount: this.editProposal.Premium__c || '',
                policyTerm: this.editProposal.Policy_Term__c || '',
                proposalStatus: this.editProposal.Status__c || '',
                comments: this.editProposal.Comments__c || '',
            }
        }
    }

    get getQuoteModalTitle() {
        if(this.editProposal) {
            return 'Edit Quote';
        } else {
            return 'Verify your quote information';
        }
    }

    get showDocumentType() {
        return false;
    }

    get uploadMultipleFiles() {
        return false;
    }

    // Get Proposal Record Type Id
    @wire(getObjectInfo, { objectApiName: PROPOSAL_OBJECT })
    proposalTypeResults({ error, data }) {
        if (data) {
            this.proposalRecordTypeId = data.defaultRecordTypeId;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.proposalRecordTypeId = '';
        }
    }

    // Get Proposed Coverage Record Type Id
    @wire(getObjectInfo, { objectApiName: PROPOSED_COVERAGE_OBJECT })
    proposalCoverageResults({ error, data }) {
        if (data) {
            this.proposedCoverageRecordTypeId = data.defaultRecordTypeId;
            this.error = undefined;
        } else if (error) {
            this.error = error;
        }
    }

    // Proposal Status Picklist
    @wire(getPicklistValues, {
        recordTypeId: '$proposalRecordTypeId',
        fieldApiName: PROPOSAL_STATUS_TYPE_FIELD
    })
    proposalStatusPickListResults({ error, data }) {
        if (data) {
            this.proposalStatusOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value
            }));
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.proposalStatusOptions = [];
        }
    }

    // Wire method to fetch coverages when proposalId changes
    @wire(getCoverages, { quoteId: "$currentProposalId" })
    wiredGetCoverages(wireResult) {
        this.isFetchingCoverages = true;
        this.wiredCoverage = wireResult;

        const { data, error } = wireResult;

        if (error) {
            this.coverages = [];
            console.error("Error fetching coverages:", error);
            this.error = error;
        } else if (data && data.length > 0) {
            this.coverages = data.map((record) => {
                return {
                    Id: record.Id,
                    Coverage_Type__c: record.Coverage_Type__c,
                    Coverage_Value__c: record.Coverage_Value__c,
                    Option__c: record.Option__c,
                    //Adding tempId to compensate for newly added coverages in the same table
                    _tempId: record.Id
                };
            });
        } else {
            this.coverages = [];
            // No coverage data found
            this.error = "No coverages found for the provided proposal ID.";
        }

        this.isFetchingCoverages = false;
    }

    handleCarrierSelectChange(event) {
        this.formData.selectedCarrierAccountId = event.detail.value || event.detail.recordId;
    }

    handleQuoteFieldChange(event) {
        const field = event.target.name;
        const value = event.target.value;
        if (field in this.formData) {
            this.formData[field] = value;
        }
    }

    handleDocumentUploadSuccess() {
        this.showToast("Success", "Quote document uploaded successfully", "success");
    }

    validateManualQuote() {
        return this.formData.selectedCarrierAccountId && 
            this.formData.quotePremiumAmount && 
            this.formData.policyTerm && 
            this.formData.proposalStatus;
    }

    get isCoveragesEmpty() {
        return !this.isFetchingCoverages && this.coverages.length === 0;
    }

    // Computed property to check if Add Coverages button should be enabled
    get isAddCoveragesEnabled() {
        return this.formData.selectedCarrierAccountId && 
               this.formData.quotePremiumAmount && 
               this.formData.policyTerm && 
               this.formData.proposalStatus;
    }

    // Computed property to check if Add Coverages button should be disabled
    get isAddCoveragesDisabled() {
        return !this.isAddCoveragesEnabled;
    }

    async handleVerifyAndSave() {
        if (!this.validateManualQuote()) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: 'Please fill all required fields correctly.',
                variant: 'error'
            }));
            return;
        }

        this.isSubmitting = true;
        const quoteData = {
            Carrier_Name__c: this.formData.selectedCarrierAccountId,
            Premium__c: this.formData.quotePremiumAmount,
            Policy_Term__c: this.formData.policyTerm,
            Comments__c: this.formData.comments,
            Status__c: this.formData.proposalStatus,
            Policy__c: this.recordId,
            Competitive_Quote_Flag__c: this.recommendedQuote
        };

        try {
            let quoteId;
            if(this.editProposal) {
                quoteData.Id = this.editProposal.Id;
                await updateRecord({ fields: quoteData });
                quoteId = this.editProposal.Id;
            } else {
                const result = await createRecord({ apiName: PROPOSAL_OBJECT.objectApiName, fields: quoteData });
                quoteId = result.id;
            }

            // // Upload documents if any are selected
            // const documentUploader = this.template.querySelector('c-ri_document-uploader');
            // if (documentUploader) {
            //     documentUploader.recordId = quoteId;
            //     await documentUploader.uploadAllFiles();
            // }

            if (this.coverages && this.coverages.length > 0) {
                const coveragesToInsert = this.coverages.filter(coverage => !coverage.Id).map(coverage => ({
                    Coverage_Type__c: coverage.Coverage_Type__c,
                    Coverage_Value__c: coverage.Coverage_Value__c,
                    Option__c: coverage.Option__c
                }));
                await createOrUpdateCoverages({
                    coverages: coveragesToInsert,
                    quoteId: quoteId,
                    action: "insert"
                });
            }

            this.dispatchEvent(new ShowToastEvent({
                title: 'Success',
                message: 'Quote created successfully.',
                variant: 'success'
            }));
            this.dispatchEvent(new CustomEvent('quoteadded', {
                detail: {
                    quoteId: quoteId
                }
            }));
        } catch (error) {
            console.error("error:", error);
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: error.body?.message || error.message,
                variant: 'error'
            }));
        } finally {
            this.isSubmitting = false;
        }
    }

    // Coverage Modal Methods
    handleCoverageAdd() {
        this.isCoverageModalOpen = true;
    }

    handleCloseModal() {
        this.isCoverageModalOpen = false;
    }

    handleCoverageRowAction(event) {
        const actionName = event.detail.action.name;
        const row = event.detail.row;

        if (actionName === "remove") {
            this.selectedCoverageRowId = row._tempId;
            this.handleDeleteCoverage();
        }
    }

    handleSaveCoverage(event) {
        this.addCoverageDetail(event.detail.coverage);
        this.handleCloseModal();
    }

    addCoverageDetail(coverage) {
        const newCoverage = {
            Coverage_Type__c: coverage.coverageType,
            Coverage_Value__c: coverage.coverageValue,
            Option__c: coverage.selectedCoverageOption,
            _tempId: crypto.randomUUID()
        };

        // Check for duplicates
        const isDuplicate = this.coverages.some(coverage => 
            coverage.Coverage_Type__c === newCoverage.Coverage_Type__c && 
            coverage.Coverage_Value__c === newCoverage.Coverage_Value__c
        );

        if (isDuplicate) {
            this.showToast("Error", "This coverage already exists", "error");
            return;
        }

        this.coverages = [...this.coverages, newCoverage];
    }

    validateCoverage() {
        let isValid = true;
        let missingFields = [];
        if (!this.formData.coverageType) {
            isValid = false;
            missingFields.push("Coverage Type");
        }
        if (!this.formData.coverageValue) {
            isValid = false;
            missingFields.push("Coverage Value");
        }
        if (!isValid) {
            this.showToast("Error", `Please fill in the following fields: ${missingFields.join(", ")}`, "error");
        }
        return isValid;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }

    handleCloseManualAddModal() {
        // This method is called when the Cancel button is clicked
        // The parent component should handle closing the modal
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    async handleDeleteCoverage() {
        const result = await LightningConfirm.open({
            message: "Do you want to delete this coverage?",
            variant: "header",
            label: "Confirm"
        });

        if (!result) {
            return;
        }

        const coverageToDelete = this.coverages.find(
            (coverage) => coverage._tempId === this.selectedCoverageRowId
        );

        if(coverageToDelete.Id) {
            await deleteCoverage({ coverageId: coverageToDelete.Id })
                .then(() => {
                    this.coverages = this.coverages.filter(
                        (coverage) => coverage.Id !== coverageToDelete.Id
                    );
                    this.showToast("Success", "Coverage deleted successfully", "success");
                })
                .catch((error) => {
                    console.error("Error during deleting coverage:", error);
                    this.showToast("Error", "Error deleting coverage: " + error.body.message, "error");
                });
        } 
        this.coverages = this.coverages.filter(
            (coverage) => coverage._tempId !== this.selectedCoverageRowId
        );
        
    }
}