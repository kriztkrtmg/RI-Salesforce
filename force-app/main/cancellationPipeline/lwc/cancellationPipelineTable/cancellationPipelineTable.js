/**
 * @description       : Cancellation Pipeline Table
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 07-29-2025
 * @last modified by  : Sumee
**/
import { LightningElement, api, track } from 'lwc';

const COLUMNS = [
    {
        label: 'Tag',
        fieldName: 'tag',
        type: 'customTag',
        initialWidth: 160,
        typeAttributes: {
            tagValue: { fieldName: 'tag' }
        }
    },
    { label: 'Tier', fieldName: 'tier', type: 'text' },
    {
        label: 'Policy',
        fieldName: 'policyLink',
        type: 'url',
        wrapText: true,
        typeAttributes: {
            label: { fieldName: 'Name' },
            target: '_self',
        }
    },
    { label: 'Cancellation Type', fieldName: 'cancellationType', wrapText: true },
    { label: 'Producer', fieldName: 'primaryProducer', type: 'text' },
    { label: 'Billing Company', fieldName: 'billingCompany', type: 'text'},
    { label: 'Cancellation Date', fieldName: 'VRNA__Cancellation_Date__c', type: 'text' },
    { label: 'Premium', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency',
        initialWidth: 75,
        cellAttributes:{
                alignment:'left'
            }
    },
    { label: 'Remarket Policy',
        fieldName: 'Superseded_By_Deep_Link__c',
        type: 'url',
        initialWidth: 70,
        typeAttributes: { label: 'View', target: '_blank' } },
    { label: 'Remarket Billing', fieldName: 'remarketBillingCompany', type: 'text' },
    { label: 'Remarket Status', fieldName: 'supersededByStatus' },
    {
        label: 'Quick Action',
        fieldName: 'quickAction',
        type: 'quickActionCell',
        initialWidth: 160,
        hideDefaultActions: true,
        typeAttributes: {
            rowId: { fieldName: 'Id' }
        }
    },
    {
        label: "Carrier Availability",
        type: "customAction",
        wrapText: true,
        initialWidth: 200,
        hideDefaultActions: true,
        typeAttributes: {
            rowId: { fieldName: 'Id' },
            actionButtons: { fieldName: 'carrierAvailabilityActions' }
        }
    }
];

export default class PolicyPipelineTable extends LightningElement {
    @api policies
    @api loading
    @track actionRow = null;
    @track selectedPolicies = [];
    @track modals = {
        exploreMarkets: false
    };

    _selectedRows = [];

    get carrierAvailabilityActions() {
        // Only show "Explore Markets" button if superseding shell is present and in stage prior to proposal
        if (this.actionRow && this.shouldShowExploreMarkets(this.actionRow)) {
            return [
                { label: 'Explore Markets', eventName: 'exploremarket' }
            ];
        }
        return [];
    }

    shouldShowExploreMarkets(policy) {
        // Check if superseding shell exists
        if (!policy.VRNA__Superseded_By__r) {
            return false;
        }

        // Check if superseding shell is not a CCV policy
        if (policy.VRNA__Superseded_By__r.CCV_Policy__c) {
            return false;
        }

        // Get the status of the superseding shell
        const supersedingStatus = policy.VRNA__Superseded_By__r.VRNA__Status__c;
        if (!supersedingStatus) {
            return false;
        }

        // Stages prior to proposal: New, Pre-Qualification, Renewal Prep, Policy Review, Quoting
        const stagesPriorToProposal = ['New', 'Pre-Qualification', 'Renewal Prep', 'Policy Review', 'Quoting'];
        
        return stagesPriorToProposal.includes(supersedingStatus);
    }

    get columns() {
        return COLUMNS;
    }

    get processedPolicies() {
        if (!this.policies) return [];

        const processed = this.policies.map(policy => ({
            ...policy,
            carrierAvailabilityActions: this.getCarrierAvailabilityActionsForPolicy(policy)
        }));

        return processed;
    }

    getCarrierAvailabilityActionsForPolicy(policy) {
        // Check if superseding shell is present and in stage prior to proposal
        if (this.shouldShowExploreMarkets(policy)) {
            return [
                { label: 'Explore Markets', eventName: 'exploremarket' }
            ];
        }
        return [];
    }

    //This is for bulk actions
    handleRowAction(event) {
		//To be implemented
    }

    handleActionEvent(event) {
        event.stopPropagation();
        const rowId = event.detail.rowId;
        this.actionRow = this.policies ? this.policies.find(policy => policy.Id === rowId) : null;
        this.selectedPolicies = this.actionRow ? [this.actionRow] : [];

        switch (event.detail.eventName) {
            case 'exploremarket':
                this.handleExploreMarket();
                break;
        }
    }

    handleExploreMarket() {
        // Handle Explore Market action
        console.log('Explore Market clicked for policy:', this.actionRow?.Id);
        if (this.actionRow) {
            this.modals.exploreMarkets = true;
        }
    }

    handleCloseExploreMarketsModal() {
        this.modals.exploreMarkets = false;
        this.actionRow = null;
    }
}


