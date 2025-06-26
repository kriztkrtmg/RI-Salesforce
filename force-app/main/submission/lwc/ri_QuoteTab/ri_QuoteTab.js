import { LightningElement, api, track, wire } from 'lwc';
import getProposals from "@salesforce/apex/RI_QuickProposal.getProposals";
import createOrUpdateCoverages from "@salesforce/apex/RI_QuickProposal.createOrUpdateCoverages";
import getCoverages from "@salesforce/apex/RI_QuickProposal.getCoverages";
import deleteCoverage from "@salesforce/apex/RI_QuickProposal.deleteCoverage";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import { LightningConfirm } from 'lightning/confirm';
import { refreshApex } from '@salesforce/apex';
import PROPOSAL_OBJECT from '@salesforce/schema/Proposed_Carrier__c';
import PROPOSED_COVERAGE_OBJECT from '@salesforce/schema/Proposed_Coverage__c';
import COVERAGE_OPTION_FIELD from '@salesforce/schema/Proposed_Coverage__c.Option__c';
import COVERAGE_TYPE_FIELD from '@salesforce/schema/Proposed_Coverage__c.Coverage_Type__c';
import PROPOSAL_STATUS_TYPE_FIELD from '@salesforce/schema/Proposed_Carrier__c.Status__c';
import createQuote from "@salesforce/apex/RI_QuickProposal.createQuote";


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

    @track isProposalWon = false;
    @track modals = {
        isManualAddModalOpen: false,
        isCoveragePreviewModalOpen: false,
        isEditCoveragePreviewModalOpen: false
    };
    @track selectedCoverageRowId = null;
    @track currentProposalId = null;
    @track isQuoteAdded = false;
    @track isSuccess = false;
    @track isError = false;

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
        selectedCoverageOption: 'Coverage' 
    };
    
	@track recommendedQuote = false;

    @track fileAccept = '.pdf,.doc,.docx';
    @track proposalStatusOptions = [];
    
    @track coverageDetail = [];
    @track coverageOptions = [];
    @track coverageTypeOptions = [];

    @track proposalRecordTypeId;
    @track proposedCoverageRecordTypeId;
    @track coverageTypePicklistData = [];
    @track wiredCoverage;
    

    // Coverage columns for datatable
    @track coverageColumns = [
        { label: "Coverage Type", fieldName: "Coverage_Type__c" },
        { label: "Coverage Value", fieldName: "Coverage_Value__c" },
        {
            label: "Action",
            type: "action",
            typeAttributes: {
                rowActions: [{ label: "Remove", iconName: "utility:delete", name: "remove" }]
            }
        }
    ];

    @track coverageColumnsEdit = [
        {
            label: "Option",
            fieldName: "Option__c",
            type: "text"
        },
        {
            label: "Coverage Type",
            fieldName: "Coverage_Type__c",
            type: "text"
        },
        {
            label: "Coverage Value",
            fieldName: "Coverage_Value__c",
            type: "text"
        },
        {
            type: "action",
            typeAttributes: {
                rowActions: [
                    { label: "Edit", name: "edit" },
                    { label: "Delete", name: "delete" }
                ]
            }
        }
    ];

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

    // Wire method to fetch coverages when proposalId changes
    @wire(getCoverages, { quoteId: "$currentProposalId" })
    wiredGetCoverages(wireResult) {
        this.isLoading = true;
        console.log("proposalId coverage: " + this.currentProposalId);
        this.wiredCoverage = wireResult;

        // Handling the wire result
        const { data, error } = wireResult;

        if (error) {
            // Log the error and set it in the error property
            this.coverageDetail = [];
            console.error("Error fetching coverages:", error);
            this.error = error;
        } else if (data && data.length > 0) {
            // Successfully fetched data, process it
            this.coverageDetail = data.map((record) => {
                return {
                    Coverage_Type__c: record.Coverage_Type__c,
                    Coverage_Value__c: record.Coverage_Value__c,
                    Option__c: record.Option__c,
                    Id: record.Id
                };
            });
        } else {
            this.coverageDetail = [];
            // No coverage data found
            this.error = "No coverages found for the provided proposal ID.";
        }

        // Set loading to false at the end
        this.isLoading = false;
    }

    handleCloseManualAddModal() {
        this.modals.isManualAddModalOpen = false;
    }

    handleManualAdd() {
        this.modals.isManualAddModalOpen = true;
    }

    handleCarrierSelectChange(event) {
        this.formData.selectedCarrierAccountId = event.detail.value || event.detail.recordId;
        console.log("selectedCarrierAccountId:", this.formData.selectedCarrierAccountId);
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

    handleFileChange(event) {
		const file = event.target.files[0];
		console.log("file:", file);
		if (file) {
			this.fileName = file.name;
			this.fileData = file;
			this.fileExtension = file.name.split(".").pop();
		}
	}
    handleFileReupload(event) {
		const file = event.target.files[0];
		console.log("file:", file);
		if (file) {
			this.fileName = file.name;
			this.fileData = file;
			this.fileExtension = file.name.split(".").pop();
			if (this.fileData) {
				if (this.docId) {
					this.handleDeleteDocument();
				}
				this.handleFileUpload(this.proposalId);
			}
		}
	}

    handleFileUpload(id) {
		if (this.fileData) {
			const file = this.fileData;
			this.isLoading = true;
			const documentUploadRequest = {
				fileName: this.fileName,
				fileExtension: this.fileExtension,
				recordId: id,
				documentType: this.documentType,
				comments: this.comments,
				customDocumentTypeName: "Custom"
			}
			prepareUploadRequest({documentUploadRequest})
				.then((uploadFileRequestMeta) => {
					console.debug("uploadRequest:", uploadFileRequestMeta);
					this.fileUpload(file, uploadFileRequestMeta);
				})
				.catch((error) => {
					this.showToast("Error", error.body.message, "error");
				})
				.finally(() => {
					this.isLoading = false;
				});
		}
	}

    validateManualQuote() {
        let isValid = true;
        if (!this.formData.selectedCarrierAccountId) isValid = false;
        if (!this.formData.quotePremiumAmount || isNaN(this.formData.quotePremiumAmount)) isValid = false;
        if (!this.formData.policyTerm || isNaN(this.formData.policyTerm)) isValid = false;
        if (!this.formData.proposalStatus) isValid = false;
        return isValid;
    }

    // Computed property to check if Add Coverages button should be enabled
    get isAddCoveragesEnabled() {
        return this.formData.selectedCarrierAccountId && 
               this.formData.quotePremiumAmount && 
               !isNaN(this.formData.quotePremiumAmount) &&
               this.formData.policyTerm && 
               !isNaN(this.formData.policyTerm) &&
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

        this.isLoading = true;
        const quoteData = {
            Carrier_Name__c: this.formData.selectedCarrierAccountId,
            Premium__c: this.formData.quotePremiumAmount,
            Policy_Term__c: this.formData.policyTerm,
            Comments__c: this.formData.comments,
            Policy__c: this.recordId,
            Status__c: this.formData.proposalStatus,
            Competitive_Quote_Flag__c: this.recommendedQuote
        };

        try {
            const quoteId = await createQuote({ quoteData });

            if (this.coverageDetail && this.coverageDetail.length > 0) {
                await createOrUpdateCoverages({
                    coverages: this.coverageDetail,
                    quoteId: quoteId,
                    action: "insert"
                });
            }

            refreshApex(this.wiredProposal);
            this.dispatchEvent(new ShowToastEvent({
                title: 'Success',
                message: 'Quote created successfully.',
                variant: 'success'
            }));
            this.handleCloseManualAddModal();
            this.resetFormFields();
        } catch (error) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: error.body?.message || error.message,
                variant: 'error'
            }));
        } finally {
            this.isLoading = false;
        }
    }

    resetFormFields() {
        this.formData = {
            selectedCarrierAccountId: '',
            quotePremiumAmount: '',
            policyTerm: '',
            proposalStatus: '',
            comments: ''
        };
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

    // Coverage Modal Methods
    handleCoverageAdd() {
        // Check if there are any proposals available
        if (!this.proposals || this.proposals.length === 0) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: 'No proposals available. Please add a proposal first.',
                variant: 'error'
            }));
            return;
        }
        
        // Set the current proposal ID to the first proposal
        this.currentProposalId = this.proposals[0].Id;
        this.modals.isCoveragePreviewModalOpen = true;
    }

    handleCloseModal() {
        this.modals.isCoveragePreviewModalOpen = false;
        this.modals.isEditCoveragePreviewModalOpen = false;
        this.resetCoverageDetail();
    }

    handleCoverageRowAction(event) {
        const actionName = event.detail.action.name;
        const row = event.detail.row;

        if (actionName === "remove") {
            this.selectedCoverageRowId = row.Id;
            this.handleDeleteCoverage();
        }
    }

    handleCoverageAddMore() {
        if (this.validateCoverage()) {
            const coverageDetail = {
                Coverage_Type__c: this.formData.coverageType,
                Coverage_Value__c: this.formData.coverageValue,
                Option__c: this.formData.selectedCoverageOption,
                id: this.coverageDetail.length + 1
            };
            this.coverageDetail = [...this.coverageDetail, coverageDetail];
            this.resetCoverageDetail();
        }
    }

    handleSaveCoverage() {
        if (this.formData.coverageType && this.formData.coverageValue) {
            const coverageDetail = {
                Coverage_Type__c: this.formData.coverageType,
                Coverage_Value__c: this.formData.coverageValue,
                Option__c: this.formData.selectedCoverageOption,
                id: this.coverageDetail.length + 1
            };
            this.coverageDetail = [...this.coverageDetail, coverageDetail];
        }
        this.resetCoverageDetail();
        this.handleCloseModal();
        this.showToast("Success", "Coverages saved successfully", "success");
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

    // Edit Coverage Methods
    handleCoveragEditRowAction(event) {
        const actionName = event.detail.action.name;
        const row = event.detail.row;
        this.selectedCoverageRowId = row.Id;

        if (actionName === "edit") {
            this.formData.selectedCoverageOption = row.Option__c;
            this.formData.coverageType = row.Coverage_Type__c;
            this.formData.coverageValue = row.Coverage_Value__c;
            this.modals.isEditCoveragePreviewModalOpen = true;
            this.setCoverageTypeOptions(this.formData.selectedCoverageOption);
        } else if (actionName === "delete") {
            this.handleDeleteCoverage();
        }
    }

    handleCloseCoverageEditModal() {
        this.modals.isEditCoveragePreviewModalOpen = false;
        this.formData.selectedCoverageOption = null;
        this.formData.coverageType = null;
        this.formData.coverageValue = null;
        this.selectedCoverageRowId = null;
        refreshApex(this.wiredCoverage);
    }

    handleEditCoverage() {
        this.isLoading = true;

        const coverageList = [
            {
                Id: this.selectedCoverageRowId,
                Option__c: this.formData.selectedCoverageOption,
                Coverage_Type__c: this.formData.coverageType,
                Coverage_Value__c: this.formData.coverageValue
            }
        ];

        console.log("coverageList:", JSON.stringify(coverageList));

        createOrUpdateCoverages({
            coverages: coverageList,
            quoteId: this.currentProposalId,
            action: "update"
        })
            .then(() => {
                // Update local coverageDetail list without refetching
                this.coverageDetail = this.coverageDetail.map((item) => {
                    if (item.Id === this.selectedCoverageRowId) {
                        return {
                            ...item,
                            Option__c: this.formData.selectedCoverageOption,
                            Coverage_Type__c: this.formData.coverageType,
                            Coverage_Value__c: this.formData.coverageValue
                        };
                    }
                    return item;
                });

                this.handleCloseCoverageEditModal();
            })
            .catch((error) => {
                console.error("Error updating coverage:", error);
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    async handleDeleteCoverage() {
        console.log("Delete Coverage", this.selectedCoverageRowId);

        const result = await LightningConfirm.open({
            message: "Do you want to delete this coverage?",
            variant: "header",
            label: "Confirm"
        });

        if (!result) {
            return;
        }

        deleteCoverage({ coverageId: this.selectedCoverageRowId })
            .then(() => {
                // Remove the deleted proposal from the list
                this.coverageDetail = this.coverageDetail.filter(
                    (coverage) => coverage.Id !== this.selectedCoverageRowId
                );
                // Show success toast
                this.showToast("Success", "Coverage deleted successfully", "success");
            })
            .catch((error) => {
                console.error("Error during deleting coverage:", error);
                this.showToast("Error", "Error deleting coverage: " + error.body.message, "error");
            });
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
			// Dispatch event to parent with proposals data
			this.dispatchEvent(new CustomEvent('proposalsloaded', {
				detail: {
					proposals: this.proposals,
                    hasWonStatus: this.isProposalWon
				}
			}));
		}
	}
}