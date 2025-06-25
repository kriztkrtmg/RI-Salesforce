import { LightningElement, api, track, wire } from 'lwc';
import getProposals from "@salesforce/apex/RI_QuickProposal.getProposals";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import PROPOSAL_OBJECT from '@salesforce/schema/Proposed_Carrier__c';
import PROPOSED_COVERAGE_OBJECT from '@salesforce/schema/Proposed_Coverage__c';
import COVERAGE_OPTION_FIELD from '@salesforce/schema/Proposed_Coverage__c.Option__c';
import COVERAGE_TYPE_FIELD from '@salesforce/schema/Proposed_Coverage__c.Coverage_Type__c';
import PROPOSAL_STATUS_TYPE_FIELD from '@salesforce/schema/Proposed_Carrier__c.Status__c';

export default class Ri_Quote extends LightningElement {
    @api recordId;
    @api actionRow;

    @track proposals = [];
    @track isLoading = false;
    @track proposalExists = false;
    @track error;
    @track wiredProposal;
    @track proposalColumns = [
		{
			label: "Issuing Carrier",
			fieldName: "IssuingCarrierUrl",
			type: "url",
			typeAttributes: {
				label: { fieldName: "CarrierName" },
				target: "_self"
			}
		},
		{ label: "Premium", fieldName: "Premium__c" },
		{ label: "Term (in months)", fieldName: "Policy_Term__c" },
		{ label: "Status", fieldName: "Status__c" },
		{ label: "Comments", fieldName: "Comments__c" },
		{
			type: "action",
			typeAttributes: {
				rowActions: [
					{ label: "Edit", iconName: "utility:edit", name: "edit" },
					{ label: "Delete", iconName: "utility:delete", name: "delete" }
				]
			}
		}
	];

    @track modals = {
        isManualAddModalOpen: false,
        isCoverageModalOpen: false
    };

    @track isProposalWon = false;

    @track formData = {
        selectedCarrierAccountId: '',
        quotePremiumAmount: '',
        policyTerm: '',
        proposalStatus: '',
        comments: '',
        fileName: '',
        fileData: null,
        fileExtension: '',
        coverageType: '',
        coverageValue: '',
        selectedCoverageOption: '' 
    };
    @track fileAccept = '.pdf,.doc,.docx';
    @track proposalStatusOptions = [];
    @track coverageDetail = [];
    @track coverageOptions = [];
    @track coverageTypeOptions = [];

    @track proposalRecordTypeId;
    @track proposedCoverageRecordTypeId;
    @track coverageTypePicklistData = [];

    get getLineOfBusiness() {
        return this.actionRow?.VRNA__Policy_Type__c || '';
    }

    // TODO:If there is no action row (i.e only policy ID is passed), then write a wire method to fetch LOB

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
            this.proposedCoverageRecordTypeId = '';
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

   // Fetch Picklist Values for Coverage_Type__c
	@wire(getPicklistValues, {
		recordTypeId: "$proposedCoverageRecordTypeId",
		fieldApiName: COVERAGE_OPTION_FIELD
	})
	coverageOptionPickListResults({ error, data }) {
		if (data) {
			this.coverageOptions = data.values.map((item) => ({
				label: item.label,
				value: item.value
			}));
			this.error = undefined;
		} else if (error) {
			console.error("Error fetching picklist values for coverageOptions:", error);
			this.error = error;
			this.coverageOptions = [];
		}
	}

	@wire(getPicklistValues, {
		recordTypeId: "$proposedCoverageRecordTypeId",
		fieldApiName: COVERAGE_TYPE_FIELD
	})
	coverageTypePickListResults({ error, data }) {
		if (data) {
			// Set picklist values and filter based on the selected coverage option
			this.coverageTypePicklistData = data;
			this.setCoverageTypeOptions(this.formData.selectedCoverageOption);
		} else if (error) {
			console.error("Error fetching picklist values for coverageTypeOptions:", error);
			this.error = error;
			this.coverageTypeOptions = [];
		}
	}

    handleCloseManualAddModal() {
        this.isManualAddModalOpen = false;
    }

    handleManualAdd() {
        this.isManualAddModalOpen = true;
    }

    handleCarrierSelectChange(event) {
        this.formData.selectedCarrierAccountId = event.detail.value || event.detail.recordId;
    }

    handleFieldChange(event) {
        const field = event.target.name;
        const value = event.target.value;
        if (field in this.formData) {
            this.formData[field] = value;
            
            // Handle coverage option change to filter coverage types
            if (field === 'selectedCoverageOption') {
                this.setCoverageTypeOptions(value);
                // Reset coverage type when option changes
                this.formData.coverageType = '';
            }
        }
    }

    /**
     * Sets the coverage type options based on the selected coverage option.
     * This method filters the dependent picklist values for Coverage_Type__c
     * based on the selected Option__c value.
     * @param {string} selectedOption - The selected coverage option value
     */
    setCoverageTypeOptions(selectedOption) {
        if (this.coverageTypePicklistData && selectedOption) {
            const controllerValueIndex = this.coverageTypePicklistData.controllerValues[selectedOption];

            // Filter dependent picklist values based on selected option
            this.coverageTypeOptions = this.coverageTypePicklistData.values
                .filter((item) => item.validFor.includes(controllerValueIndex))
                .map((item) => ({
                    label: item.label,
                    value: item.value
                }));
        }
    }

    handleFileUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        if (uploadedFiles && uploadedFiles.length > 0) {
            this.formData.fileName = uploadedFiles[0].name;
            // Optionally store documentId: uploadedFiles[0].documentId
        }
        this.formData.fileData = null;
        this.formData.fileExtension = '';
    }

    validateManualQuote() {
        let isValid = true;
        if (!this.formData.selectedCarrierAccountId) isValid = false;
        if (!this.formData.quotePremiumAmount || isNaN(this.formData.quotePremiumAmount)) isValid = false;
        if (!this.formData.policyTerm || isNaN(this.formData.policyTerm)) isValid = false;
        if (!this.formData.proposalStatus) isValid = false;
        if (!this.formData.comments) isValid = false;
        return isValid;
    }

    handleVerifyAndSave() {
        if (!this.validateManualQuote()) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: 'Please fill all required fields correctly.',
                variant: 'error'
            }));
            return;
        }
        // TODO: Add logic to save the manual quote (call Apex, refresh table, etc.)
        this.dispatchEvent(new ShowToastEvent({
            title: 'Success',
            message: 'Quote saved (mock).',
            variant: 'success'
        }));
        this.handleCloseManualAddModal();
    }

    /**
     * Handles row selection in the proposals datatable
     * @param {Event} event - The row selection event
     */
    handleProposalRowSelection(event) {
        const selectedRows = event.detail.selectedRows;
        console.log('Selected proposals:', selectedRows);
        // TODO: Add logic to handle selected proposals
    }

    /**
     * Handles row actions (edit/delete) in the proposals datatable
     * @param {Event} event - The row action event
     */
    handleProposalRowAction(event) {
        const actionName = event.detail.action.name;
        const row = event.detail.row;
        
        switch (actionName) {
            case 'edit':
                // TODO: Add edit logic
                break;
            case 'delete':
                // TODO: Add delete logic
                break;
            default:
                break;
        }
    }

    /**
     * Handles adding more coverage items to the form
     */
    handleCoverageAddMore() {
        // Validate current coverage entry
        if (!this.formData.coverageType || !this.formData.coverageValue) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: 'Please fill in both Coverage Type and Value before adding another item.',
                variant: 'error'
            }));
            return;
        }

        // Add current coverage to the list
        const newCoverage = {
            option: this.formData.selectedCoverageOption,
            type: this.formData.coverageType,
            value: this.formData.coverageValue,
            id: Date.now() // Simple unique ID
        };
        
        this.coverageDetail = [...this.coverageDetail, newCoverage];
        
        // Reset coverage form fields
        this.formData.coverageType = '';
        this.formData.coverageValue = '';
        
        this.dispatchEvent(new ShowToastEvent({
            title: 'Success',
            message: 'Coverage item added successfully.',
            variant: 'success'
        }));
    }

    @wire(getProposals, { policyId: "$recordId" })
	wiredProposedCarriers(wireResult) {
		this.isLoading = true;
		this.isProposalWon = false;
		try {
			const { data, error } = wireResult;
			this.wiredProposal = wireResult;
			if (data && data.length > 0) {
				this.proposalExists = true;
				this.proposals = data.map((record) => {
					if (record.Status__c === "Won") {
						this.isProposalWon = true;
					}
					return {
						Name: record.Name,
						IssuingCarrierUrl: `/lightning/r/${record.Carrier_Name__c}/view`,
						CarrierName: record.Carrier_Name__r ? record.Carrier_Name__r.Name : "N/A",
						Premium__c: "$" + record.Premium__c,
						Status__c: record.Status__c,
						Comments__c: record.Comments__c,
						Policy_Term__c: record.Policy_Term__c,
						Id: record.Id,
						CarrierShortName:
							record.Carrier_Name__r && record.Carrier_Name__r.Carrier_Short_Name__c
								? record.Carrier_Name__r.Carrier_Short_Name__c
								: record.Carrier_Name__r.Name,
						Carrier_Name__c: record.Carrier_Name__c,
						selected: false
					};
				});
			} else if (error) {
				this.error = error;
				this.proposalExists = false;
				this.proposals = [];
			} else {
				this.proposalExists = false;
				this.proposals = [];
			}
		} finally {
			this.isLoading = false;
		}
	}
}