import { LightningElement, api, track, wire } from 'lwc';
import getProposals from "@salesforce/apex/RI_QuickProposal.getProposals";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import LightningConfirm from 'lightning/confirm';
import { deleteRecord } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';

export default class Ri_Quote extends LightningElement {
    @api recordId;
    @api actionRow;

    @track proposals = [];
    @track isLoading = false;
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
		{ label: "Premium", fieldName: "Premium__c", type: "currency", cellAttributes: { alignment: 'left' }},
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

    @track editProposalObj = null;
    @track isProposalWon = false;
    @track isManualAddModalOpen = false;

    get getLineOfBusiness() {
        return this.actionRow?.VRNA__Policy_Type__c? `for ${this.actionRow.VRNA__Policy_Type__c}`: '';
    }

    handleManualAdd() {
        this.isManualAddModalOpen = true;
    }

    handleCloseManualAddModal() {
        this.isManualAddModalOpen = false;
        this.editProposalObj = null;
    }

    handleQuoteAdded() {
        this.handleCloseManualAddModal();
        refreshApex(this.wiredProposal);
    }

    get isAddProposalButtonDisabled() {
        return this.isProposalWon;
    }

    get quoteButtonLabel() {
        return this.isProposalWon ?  "You've marked a quote as 'Won'. Change its status to add more, or proceed with submission.":"Add Quote Information Manually";
    }

    /**
     * Handles row actions (edit/delete) in the proposals datatable
     * @param {Event} event - The row action event
     */
    async handleProposalRowAction(event) {
        const actionName = event.detail.action.name;
        const row = event.detail.row;

        switch (actionName) {
            case 'edit': {
                this.editProposalObj = this.proposals.find(proposal => proposal.Id === row.Id);
                this.handleManualAdd();
                break;
            }
            case 'delete': {
                const result = await LightningConfirm.open({
                    message: "Do you want to delete this quote?",
                    variant: "header",
                    label: "Confirm"
                });
                if (!result) {
                    return;
                }
                deleteRecord(row.Id)
                    .then(() => {
                        this.proposals = this.proposals.filter(proposal => proposal.Id !== row.Id);
                        this.showToast("Success", "Quote deleted successfully", "success");
                        refreshApex(this.wiredProposal);
                    })
                    .catch((error) => {
                        this.showToast("Error", "Error deleting quote: " + error.body.message, "error");
                    });
                break;
            }
            default:
                break;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }

    @wire(getProposals, { policyId: "$recordId" })
    wiredProposedCarriers(wireResult) {
        this.isLoading = true;
        this.isProposalWon = false;
        this.wiredProposal = wireResult;
        try {
            const { data, error } = wireResult;
            if (data && data.length > 0) {
                this.proposals = data.map((record) => {
                    if (record.Status__c === "Won") {
                        this.isProposalWon = true;
                    }
                    return {
                        Name: record.Name,
                        IssuingCarrierUrl: `/lightning/r/${record.Carrier_Name__c}/view`,
                        CarrierName: record.Carrier_Name__r ? record.Carrier_Name__r.Name : "N/A",
                        Premium__c: record.Premium__c,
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
                this.proposals = [];
            } else {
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

    // Method to refresh proposals data
    async refreshProposals() {
        try {
            await refreshApex(this.wiredProposal);
            
            // After refresh, dispatch the proposals loaded event to update parent state
            this.dispatchEvent(new CustomEvent('proposalsloaded', {
                detail: {
                    proposals: this.proposals,
                    hasWonStatus: this.isProposalWon
                }
            }));
        } catch (error) {
            console.error('Error refreshing proposals:', error);
        }
    }
}