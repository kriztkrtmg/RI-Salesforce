import { LightningElement, api, track, wire } from 'lwc';
import getProposals from "@salesforce/apex/RI_QuickProposal.getProposals";
import { ShowToastEvent } from "lightning/platformShowToastEvent";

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

    @track isManualAddModalOpen = false;
    @track isProposalWon = false;

    // Manual Add Form Fields
    @track selectedCarrierAccountId = '';
    @track quotePremiumAmount = '';
    @track policyTerm = '';
    @track proposalStatus = '';
    @track proposalStatusOptions = [];
    @track comments = '';
    @track fileName = '';
    @track fileData = null;
    @track fileExtension = '';
    @track fileAccept = '.pdf,.doc,.docx';
    @track coverageDetail = [];
    @track coverageType = '';
    @track coverageValue = '';
    @track selectedCoverageOption = '';
    @track coverageOptions = [];
    @track coverageTypeOptions = [];

    get getLineOfBusiness() {
        return this.actionRow?.VRNA__Policy_Type__c || '';
    }

    handleCloseManualAddModal() {
        this.isManualAddModalOpen = false;
    }

    handleManualAdd() {
        this.isManualAddModalOpen = true;
    }

    handleCarrierSelectChange(event) {
        this.selectedCarrierAccountId = event.detail.value || event.detail.recordId;
    }

    handleFieldChange(event) {
        const field = event.target.name;
        const value = event.target.value;
        if (field === "quotePremiumAmount") {
            this.quotePremiumAmount = value;
        } else if (field === "policyTerm") {
            this.policyTerm = value;
        } else if (field === "comments") {
            this.comments = value;
        } else if (field === "proposalStatus") {
            this.proposalStatus = value;
        } else if (field === "coverageType") {
            this.coverageType = value;
        } else if (field === "coverageValue") {
            this.coverageValue = value;
        } else if (field === "selectedCoverageOption") {
            this.selectedCoverageOption = value;
        }
    }

    handleFileUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        if (uploadedFiles && uploadedFiles.length > 0) {
            this.fileName = uploadedFiles[0].name;
            // Optionally store documentId: uploadedFiles[0].documentId
        }
        this.fileData = null;
        this.fileExtension = '';
    }

    validateManualQuote() {
        let isValid = true;
        if (!this.selectedCarrierAccountId) isValid = false;
        if (!this.quotePremiumAmount || isNaN(this.quotePremiumAmount)) isValid = false;
        if (!this.policyTerm || isNaN(this.policyTerm)) isValid = false;
        if (!this.proposalStatus) isValid = false;
        if (!this.comments) isValid = false;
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