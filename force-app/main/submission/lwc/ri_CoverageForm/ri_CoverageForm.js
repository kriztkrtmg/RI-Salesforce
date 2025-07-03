import { LightningElement, api, track, wire } from 'lwc';
import getCoverages from "@salesforce/apex/RI_QuickProposal.getCoverages";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import { refreshApex } from '@salesforce/apex';
import PROPOSED_COVERAGE_OBJECT from '@salesforce/schema/Proposed_Coverage__c';
import COVERAGE_OPTION_FIELD from '@salesforce/schema/Proposed_Coverage__c.Option__c';
import COVERAGE_TYPE_FIELD from '@salesforce/schema/Proposed_Coverage__c.Coverage_Type__c';

export default class Ri_CoverageForm extends LightningElement {
    @api editCoverage;

    @track isLoading = false;
    @track error;

    @track coverages = [];
    @track formData = {
        coverageType: '',
        coverageValue: '',
        selectedCoverageOption: null
    };
    @track proposedCoverageRecordTypeId;
    @track coverageTypePicklistData = [];
    @track coverageRecordTypeOptions = [];

    connectedCallback() {
        if (this.editCoverage) {
            this.formData = {
                coverageType: this.editCoverage.coverageType || '',
                coverageValue: this.editCoverage.coverageValue || '',
                selectedCoverageOption: this.editCoverage.selectedCoverageOption || null
            };
        }
    }

    get getFormTitle() {
        if(this.editCoverage) {
            return 'Edit Coverage';
        } else {
            return 'Coverages / Deductibles / Optionals / Exclusions';
        }
    }

    // Get Proposed Coverage Record Type Id
    @wire(getObjectInfo, { objectApiName: PROPOSED_COVERAGE_OBJECT })
    proposalCoverageResults({ error, data }) {
        if (data) {
            this.proposedCoverageRecordTypeId = data.defaultRecordTypeId;
            this.error = null;
        } else if (error) {
            this.error = error;
            this.proposedCoverageRecordTypeId = '';
        }
    }

    // Fetch Picklist Values for Coverage_Type__c
	@wire(getPicklistValues, {
		recordTypeId: "$proposedCoverageRecordTypeId",
		fieldApiName: COVERAGE_OPTION_FIELD
	})
	coverageOptionPickListResults({ error, data }) {
		if (data) {
			this.coverageRecordTypeOptions = data.values.map((item) => ({
				label: item.label,
				value: item.value
			}));
			this.error = null;
		} else if (error) {
			console.error("Error fetching picklist values for coverageOptions:", error);
			this.error = error;
			this.coverageRecordTypeOptions = [];
		}
	}

	@wire(getPicklistValues, {
		recordTypeId: "$proposedCoverageRecordTypeId",
		fieldApiName: COVERAGE_TYPE_FIELD
	})
	coverageTypePickListResults({ error, data }) {
		if (data) {
			this.coverageTypePicklistData = data;
            this.error = null;
		} else if (error) {
			console.error("Error fetching picklist values for coverageTypeOptions:", error);
			this.error = error;
		}
	}

    get coverageTypeOptions() {
        if (this.coverageTypePicklistData && this.formData.selectedCoverageOption) {
            const controllerValueIndex = this.coverageTypePicklistData.controllerValues[this.formData.selectedCoverageOption];
            
            if (controllerValueIndex !== undefined) {
                // Filter dependent picklist values based on selected option
                return this.coverageTypePicklistData.values
                    .filter((item) => item.validFor.includes(controllerValueIndex))
                    .map((item) => ({
                        label: item.label,
                        value: item.value
                    }));
            }
        }
        
        // If no option selected or no picklist data, return empty array
        return [];
    }

    // Wire method to fetch coverages when proposalId changes
    @wire(getCoverages, { quoteId: "$currentProposalId" })
    wiredGetCoverages(wireResult) {
        this.isLoading = true;
        this.wiredCoverage = wireResult;

        // Handling the wire result
        const { data, error } = wireResult;

        if (error) {
            // Log the error and set it in the error property
            this.coverages = [];
            console.error("Error fetching coverages:", error);
            this.error = error;
        } else if (data && data.length > 0) {
            // Successfully fetched data, process it
            this.coverages = data.map((record) => {
                return {
                    Id: record.Id,
                    Coverage_Type__c: record.Coverage_Type__c,
                    Coverage_Value__c: record.Coverage_Value__c,
                    Option__c: record.Option__c
                };
            });
        } else {
            this.coverages = [];
            // No coverage data found
            this.error = "No coverages found for the provided proposal ID.";
        }

        this.isLoading = false;
    }

    handleCarrierSelectChange(event) {
        this.formData.selectedCarrierAccountId = event.detail.value || event.detail.recordId;
    }


    handleCoverageFieldChange(event) {
        const field = event.target.name;
        const value = event.target.value;
        if (field in this.formData) {
            this.formData[field] = value;
            // Handle coverage option change to filter coverage types
            if (field === 'selectedCoverageOption') {
                // Reset coverage type when option changes
                this.formData.coverageType = '';
            }
        }
    }

    resetCoverageDetail() {
        this.formData.coverageType = "";
        this.formData.coverageValue = "";
        this.formData.selectedCoverageOption = "";
        refreshApex(this.wiredCoverage);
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

    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    handleSaveCoverage() {
        if (!this.validateCoverage()) {
            return;
        }

        const coverageFormData = {
            selectedCoverageOption: this.formData.selectedCoverageOption,
            coverageType: this.formData.coverageType,
            coverageValue: this.formData.coverageValue
        }
        this.dispatchEvent(new CustomEvent('save', {
            detail: {
                coverage: coverageFormData
            }
        }));
    }

}