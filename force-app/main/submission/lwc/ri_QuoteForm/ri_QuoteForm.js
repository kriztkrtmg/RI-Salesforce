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
    @track showFileNotes = true;
    @track currentProposalId = null;
    @track formData = {
        selectedCarrierAccountId: null,
        quotePremiumAmount: '',
        policyTerm: '',
        proposalStatus: '',
        comments: '',
    };

    @track recommendedQuote = false;

    @track fileAccept = '.pdf,.doc,.docx';
    @track proposalStatusOptions = [];
    @track coverages = [];
    @track additionalCoverages = [];
    @track uploadedFiles = [];
    @track proposalRecordTypeId;
    @track proposedCoverageRecordTypeId;
    @track wiredCoverage;
    @track carrierFilter = {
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
    ]};

    

    get allCoverages() {
        return [...this.coverages, ...this.additionalCoverages];
    }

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
            return 'Add a Quote';
        }
    }

    get getSubmitButtonText() {
        if(this.editProposal) {
            return 'Update Quote';
        } else {
            return 'Add Quote';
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

    handleDocumentUploadSuccess(event) {
        const { fileName } = event.detail;
        const isDuplicate = this.uploadedFiles.some(file => file.fileName === fileName);
        
        if (isDuplicate) {
            return;
        }
        
        const uploadedFile = {
            fileName: fileName,
            _tempId: crypto.randomUUID()
        };
        
        this.uploadedFiles = [...this.uploadedFiles, uploadedFile];
    }

    handleSaveCoverage(event) {
        const coverageData = event.detail.coverage;
        
        const newCoverage = {
            Coverage_Type__c: coverageData.coverageType,
            Coverage_Value__c: coverageData.coverageValue,
            Option__c: coverageData.selectedCoverageOption,
            _tempId: crypto.randomUUID()
        };

        // Check for duplicates across both arrays
        const isDuplicate = this.allCoverages.some(coverage => 
            coverage.Coverage_Type__c === newCoverage.Coverage_Type__c && 
            coverage.Coverage_Value__c === newCoverage.Coverage_Value__c
        );

        if (isDuplicate) {
            this.showToast("Error", "This coverage already exists", "error");
            return;
        }

        this.additionalCoverages = [...this.additionalCoverages, newCoverage];
    }

    get containsCoverages() {
        console.log('allCoverages', this.allCoverages);
        return this.allCoverages.length > 0;
    }

    async handleVerifyAndSave() {
        // Trigger native validation on all form elements
        const formElements = this.template.querySelectorAll('lightning-input, lightning-combobox, lightning-textarea, lightning-record-picker');
        let isValid = true;
        let invalidElement = null;
        
        formElements.forEach(element => {
            if (element.reportValidity) {
                const elementValid = element.reportValidity();
                if (!elementValid && !invalidElement) {
                    invalidElement = element;
                    isValid = false;
                }
            }
        });
        
        if (!isValid) {
            // Scroll to the first invalid element
            if (invalidElement) {
                this.scrollToElement(invalidElement);
            }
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

            // Handle additional coverages (manually added)
            if (this.additionalCoverages && this.additionalCoverages.length > 0) {
                const coveragesToInsert = this.additionalCoverages.map(coverage => ({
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
                message: 'Quote saved successfully.',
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

    scrollToElement(element) {
        // Use setTimeout to ensure the validation messages are rendered first
        setTimeout(() => {
            element.scrollIntoView({
                behavior: 'smooth',
                block: 'center',
                inline: 'nearest'
            });
        }, 100);
    }

    async handleDeleteCoverage(event) {
        const coverageId = event.currentTarget.dataset.id;
        
        const result = await LightningConfirm.open({
            message: "Do you want to delete this coverage?",
            variant: "header",
            label: "Confirm"
        });

        if (!result) {
            return;
        }

        // Find coverage from allCoverages
        const coverageToDelete = this.allCoverages.find(
            (coverage) => coverage._tempId === coverageId
        );

        if (!coverageToDelete) {
            return;
        }

        if (coverageToDelete.Id) {
            try {
                await deleteCoverage({ coverageId: coverageToDelete.Id });
                this.coverages = this.coverages.filter(
                    (coverage) => coverage.Id !== coverageToDelete.Id
                );
                this.showToast("Success", "Coverage deleted successfully", "success");
            } catch (error) {
                console.error("Error during deleting coverage:", error);
                this.showToast("Error", "Error deleting coverage: " + error.body.message, "error");
            }
        } else {
            this.additionalCoverages = this.additionalCoverages.filter(
                (coverage) => coverage._tempId !== coverageId
            );
        }
        refreshApex(this.wiredCoverage);
    }
}