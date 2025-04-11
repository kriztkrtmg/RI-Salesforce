import { LightningElement, api, track, wire } from 'lwc';
import { LightningConfirm } from 'lightning/confirm';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import getProposals from "@salesforce/apex/RI_QuickProposal.getProposals";
import updateProposal from "@salesforce/apex/RI_QuickProposal.updateProposal";
import deleteProposal from "@salesforce/apex/RI_QuickProposal.deleteProposal";

export default class Ri_NewBusinessCreateProposal extends NavigationMixin(LightningElement) {
    @api policyId;
    @track selectedPolicyId = "";
    @track policyId;
    @track showNBAddQuotes = false;
    @api quoteDetails;
    @api quoteColumns;
    @track proposals = [];
    @api proposalColumns;
    @track quotePremiumAmount = "";
    @track carrierName = '';
    @track policyTerm = "";
    @track comments = "";
    @track proposalStatus = "";
    @track selectedCarrierAccountId = '';
    @track isLoading = false;
    @track fileData;
    @track fileName;
    @track proposalPage = false;
    @track selectedProposal = [];
    @track isDisabledPreview = true;
    @track isEditModalOpen = false;
    @track currentProposal = {};
    @track proposalEditPremium = "";
    @track proposalEditComments = "";
    @track proposalEditTerm = "";
    @track proposalEditStatus = "";
    @track proposalEditCarrier = "";
    @track wiredProposalResult;
    @api proposalId = "";
    @track templateResponse = "";
    exploreMarketsImageUrl = "https://s3.us-east-1.amazonaws.com/ri.sage-image/new_business/explore_markets_sample.png"

    // Columns for proposal table
    proposalColumns = [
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

    connectedCallback() {
        this.selectedPolicyId = this.policyId;
    }

    @wire(getProposals, { policyId: "$selectedPolicyId" })
  wiredProposedCarriers(result) {
    this.isLoading = true;
    this.wiredProposalResult = result;

    try {
        const { data, error } = result; // ✅ FIXED here
        if (data && data.length > 0) {
            this.proposals = data.map((record) => ({
                Name: record.Name,
                IssuingCarrierUrl: `/lightning/r/${record.Carrier_Name__c}/view`,
                CarrierName: record.Carrier_Name__r ? record.Carrier_Name__r.Name : "N/A",
                Premium__c: "$" + record.Premium__c,
                Status__c: record.Status__c,
                Comments__c: record.Comments__c,
                Policy_Term__c: record.Policy_Term__c,
                Id: record.Id,
                CarrierShortName:
                    record.Carrier_Name__r?.Carrier_Short_Name__c || record.Carrier_Name__r?.Name,
                selected: false
            }));
        } else if (error) {
            this.error = error;
            this.proposals = [];
        } else {
            this.proposals = [];
        }
    } finally {
        this.isLoading = false;
    }
  }


    handleProposalRowSelection(event) {
        const selectedRows = event.detail.selectedRows;
        if (selectedRows.length > 0) {
            this.selectedProposal = selectedRows;
            this.isDisabledPreview = false;
        } else {
            this.isDisabledPreview = true;
            this.selectedProposal = null;
        }
    }

    handleProposalRowAction(event) {
        const actionName = event.detail.action.name;
        const row = event.detail.row;
        switch (actionName) {
            case "edit":
                this.proposalId = row.Id;
                this.openEditModal(row);
                break;
            case "delete":
                this.handleDeleteProposal({ detail: { row } });
                break;
            default:
        }
    }

    openEditModal(proposal) {
        this.currentProposal = { ...proposal };
        this.isEditModalOpen = true;
        this.proposalEditPremium = this.currentProposal.Premium__c;
        this.proposalEditComments = this.currentProposal.Comments__c;
        this.proposalEditTerm = this.currentProposal.Policy_Term__c;
        this.proposalEditStatus = this.currentProposal.Status__c;
        this.proposalEditCarrier = this.currentProposal.CarrierName;
    }

    closeEditModal() {
        this.isEditModalOpen = false;
        this.currentProposal = {};
        this.proposalId = null;
    }

    handleFieldChange(event) {
        const field = event.target.name;
        const value = event.target.value;
        
        if (field === "proposalEditPremium") {
            this.proposalEditPremium = value;
        } else if (field === "proposalEditTerm") {
            this.proposalEditTerm = value;
        } else if (field === "proposalEditComments") {
            this.proposalEditComments = value;
        } else if (field === "proposalEditStatus") {
            this.proposalEditStatus = event.detail.value;
        }
    }

    handleEditProposal() {
        this.isLoading = true;

        const editRecord = {
            Id: this.proposalId,
            Premium__c: this.proposalEditPremium.replace("$", ""),
            Policy_Term__c: this.proposalEditTerm,
            Comments__c: this.proposalEditComments,
            Status__c: this.proposalEditStatus
        };

        updateProposal({ quoteData: editRecord })
            .then((result) => {
                this.proposals = this.proposals.map((proposal) =>
                    proposal.Id === result
                        ? { ...proposal, ...editRecord, Premium__c: "$" + editRecord.Premium__c }
                        : proposal
                );

                this.showToast("Success", "Proposal updated successfully", "success");
                this.closeEditModal();
                refreshApex(this.wiredProposalResult);
            })
            .catch((error) => {
                console.error("Error during updating proposal:", error);
                this.showToast("Error", error.body?.message || "Error updating proposal", "error");
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    async handleDeleteProposal(event) {
        const result = await LightningConfirm.open({
            message: "Do you want to delete this quote?",
            variant: "header",
            label: "Confirm"
        });

        if (!result) return;

        const row = event.detail.row;
        deleteProposal({ proposalId: row.Id })
            .then(() => {
                this.proposals = this.proposals.filter((proposal) => proposal.Id !== row.Id);
                this.showToast("Success", "Proposal deleted successfully", "success");
            })
            .catch((error) => {
                console.error("Error during deleting proposal:", error);
                this.showToast("Error", "Error deleting proposal: " + error.body.message, "error");
            });
    }

    handleAddMore() {
        this.showNBAddQuotes = true;
        this.dispatchEvent(new CustomEvent('addmore'));
    }

    handleBackClick() {
        this.showNBAddQuotes = true;
    }

    handleProposal() {
        if (this.selectedProposal.length === 0) {
            this.showToast("Error", "Please select at least one proposal", "error");
            return;
        }
        this.dispatchEvent(new CustomEvent('createproposal', {
            detail: { selectedProposals: this.selectedProposal }
        }));
    }

    handleGoToPolicyPage() {
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant
        }));
    }
}