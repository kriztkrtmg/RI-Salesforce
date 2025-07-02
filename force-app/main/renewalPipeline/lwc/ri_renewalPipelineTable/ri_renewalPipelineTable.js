import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import markAsLost from '@salesforce/apex/RI_PolicyPipelineExtractor.markAsLost';
import { logInteraction } from 'c/ri_PolicyPipelineUtils';

export default class RenewalPipelineTable extends LightningElement {
    @api policies
    @api loading

    @track modals = {
        addQuote: false,
        renew: false,
        markAsLost: false
    };
    @track actionRow;
    @track selectedPolicies = [];
    get actionMap() {
        return {
            'Renewal Prep': [
                { label: 'Add Quote', eventName: 'addquote' },
                { label: 'Renew', eventName: 'renew' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Policy Review': [
                { label: 'Add Quote', eventName: 'addquote' },
                { label: 'Renew', eventName: 'renew' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Quoting': [
                { label: 'Renew', eventName: 'renew' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Proposal': [
                { label: 'Renew', eventName: 'renew' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Pending': [
                { label: 'Renew', eventName: 'renew' }
            ]
        };
    }

    get defaultActions() {
        return [
            { label: 'Renew', eventName: 'renew' },
            { label: 'Mark as Lost', eventName: 'markaslost' }
        ];
    }

    get columns() {
        return [
            {
                label: 'Tag',
                fieldName: 'tagValue',
                type: 'customTag',
                initialWidth: 160,
                typeAttributes: {
                    tagValue: { fieldName: 'tagValue' }
                },
                hideDefaultActions: true
            },
            {
                label: 'Stage',
                fieldName: 'VRNA__Status__c',
                type: 'customStage',
                initialWidth: 160,
                typeAttributes: {
                    stageValue: { fieldName: 'VRNA__Status__c' }
                },
                hideDefaultActions: true
            },
            {
                label: 'Policy',
                fieldName: 'policyLink',
                type: 'url',
                wrapText: true,
                initialWidth: 200,
                typeAttributes: { label: { fieldName: 'name' }, target: '_self' }
            },
            { label: 'Producer', fieldName: 'primaryProducer', type: 'text' },
            { label: 'Expiry Date', fieldName: 'priorExpiredPolicyExpirationDate', type: 'text'},
            {
                label: 'Expiring Premium', fieldName: 'priorExpiredPolicyPremium', type: 'currency', cellAttributes: {
                    alignment: 'left'
                }
            },
            {
                label: 'Renewal Premium', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency', cellAttributes: {
                    alignment: 'left'
                }
            },
            {
                label: 'Premium Increase',
                fieldName: 'premiumIncrease',
                type: 'percent',
                cellAttributes: {
                    alignment: 'left'
                },
                typeAttributes: {
                    minimumFractionDigits: 0, // Optional: set to 0, 1, 2, etc.
                    maximumFractionDigits: 0  // Optional
                }
            },
            {
                label: 'Risk Flags',
                fieldName: 'priorRiskFlags',
                type: 'text',
                wrapText: true,
                initialWidth: 250
            },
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
                label: "Next Actions",
                fieldName: "nextBestActions",
                type: "nextActionCell",
                wrapText: true,
                initialWidth: 160,
                hideDefaultActions: true,
                typeAttributes: {
                    rowId: { fieldName: 'Id' },
                    actionButtons: { fieldName: 'nextBestActions' }
                }
            },
            {
                label: 'Summary',
                fieldName: 'policySummary',
                type: 'policySummaryCell',
                hideDefaultActions: true,
                typeAttributes: {
                    policySummary: { fieldName: 'policySummary' },
                    renewalSummary: { fieldName: 'comparisonSummary' },
                    renewalSummaryReceived: { fieldName: 'renewalSummaryReceived' }
                }
            }
        ];
    }

    get processedPolicies() {
        if (!this.policies) return [];

        const processed = this.policies.map(policy => ({
            ...policy,
            nextBestActions: this.getNextBestActions(policy.VRNA__Status__c)
        }));

        return processed;
    }

    getNextBestActions(stage) {
        return this.actionMap[stage] || this.defaultActions;
    }

    handleActionEvent(event) {
        event.stopPropagation();
        this.rowId = event.detail.rowId;
        this.selectedPolicies = [this.policies.find(policy => policy.Id === event.detail.rowId)];

        switch (event.detail.eventName) {
            case 'addquote':
                this.handleOpenAddQuoteModal();
                break;
            case 'renew':
                this.handleOpenRenewModal();
                break;
            case 'markaslost':
                this.handleOpenMarkAsLostModal();
                break;
        }
    }

    handleOpenAddQuoteModal() {
        this.modals.addQuote = true;
        logInteraction({ actionName: 'Add Quote Button', description: 'Add Quote button clicked on the renewal pipeline table.', policyId: this.rowId });
    }

    handleCloseAddQuoteModal() {
        this.modals.addQuote = false;
    }

    handleOpenRenewModal() {
        this.modals.renew = true;
        logInteraction({ actionName: 'Renew Button', description: 'Renew button clicked on the renewal pipeline table.', policyId: this.rowId });
    }

    handleCloseRenewModal() {
        this.modals.renew = false;
    }

    handlePolicyRenewed(event) {
        const message = event.detail?.message || 'Policy renewed successfully';
        this.showToast(
            'Success',
            message,
            'success'
        );
        this.handleCloseRenewModal();
        this.refreshTable();
    }

    handleOpenMarkAsLostModal() {
        this.modals.markAsLost = true;
        logInteraction({ actionName: 'Mark as Lost Button', description: 'Mark as Lost button clicked on the renewal pipeline table.', policyId: this.rowId });
    }

    handleCloseMarkAsLostModal() {
        this.modals.markAsLost = false;
    }

    async handleMarkAsLost(event) {
        this.loading = true;
        const policies = event.detail.lostPoliciesData;
        try {
            await markAsLost({
                requestDto: policies,
            });

            this.showToast(
                'Success',
                'Policy marked as lost successfully',
                'success'
            );
            this.handleCloseMarkAsLostModal();
            this.refreshTable();
        } catch (error) {
            this.showToast(
                'Error',
                'Error marking policy as lost: ' +
                    (error?.message || error?.body?.message || 'unknown error'),
                'error'
            );
        } finally {
            this.loading = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }

    refreshTable() {
        // Dispatch a custom event to notify parent component to refresh data
        this.dispatchEvent(new CustomEvent('refreshdata', {
            detail: {
                message: 'Table data refresh requested'
            }
        }));
    }
}
