/**
 * @description       : Table component for the Renewal Pipeline
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 07-23-2025
 * @last modified by  : Sumee
**/
import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import markAsLost from '@salesforce/apex/RI_PolicyPipelineExtractor.markAsLost';
import { logInteraction } from 'c/ri_PolicyPipelineUtils';

export default class RenewalPipelineTable extends LightningElement {
    @api policies
    @api loading
    @api isQuickFiltersCollapsed

    @track modals = {
        addQuote: false,
        renew: false,
        markAsLost: false,
        renewalPrep: false,
        productOfferings: false,
        activities: false
    };
    @track actionRow;
    @track selectedPolicies = [];

    get tableHeightStyle() {
        return `height: ${this.isQuickFiltersCollapsed ? 'calc(100vh - 320px)' : 'calc(100vh - 550px)'}; position: relative;`;
    }

    get actionMap() {
        return {
            'Renewal Prep': [
                { label: 'Review Renewal', eventName: 'renewalpreparation' },
                { label: 'Add a Quote', eventName: 'addquote' },
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Mark as Lost', eventName: 'markaslost' },
                { label: 'Log a Cross-Sell', eventName: 'productofferings' }
            ],
            'Policy Review': [
                { label: 'Add a Quote', eventName: 'addquote' },
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Mark as Lost', eventName: 'markaslost' },
                { label: 'Log a Cross-Sell', eventName: 'productofferings' }
            ],
            'Quoting': [
                { label: 'Add a Proposal', eventName: 'addquote' },
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Mark as Lost', eventName: 'markaslost' },
                { label: 'Log a Cross-Sell', eventName: 'productofferings' }
            ],
            'Proposal': [
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Mark as Lost', eventName: 'markaslost' },
                { label: 'Log a Cross-Sell', eventName: 'productofferings' }
            ],
            'Pending': [
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Mark as Lost', eventName: 'markaslost' },
                { label: 'Log a Cross-Sell', eventName: 'productofferings' }
            ],
            'Renewal': [
                { label: 'Log a Cross-Sell', eventName: 'productofferings' }
            ]
        };
    }

    get defaultActions() {
        return [
            { label: 'Log a Cross-Sell', eventName: 'productofferings' }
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
                label: 'Status',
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
            { label: 'Expiry Date', fieldName: 'priorExpiredPolicyExpirationDate', type: 'text' },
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
                label: 'Carrier',
                fieldName: 'carrierDisplay',
                type: 'carrierLink', // custom type for hyperlink logic
                typeAttributes: {
                    carrierPortalUrl: { fieldName: 'carrierPortalUrl' },
                    carrierDisplay: { fieldName: 'carrierDisplay' },
                    policyNumber: { fieldName: 'policyNumber' } // Pass policy number
                },
                wrapText: true,
                initialWidth: 180
            },
            {
                label: 'Summary',
                fieldName: 'policySummary',
                type: 'policySummaryCell',
                hideDefaultActions: true,
                wrapText: true,
                typeAttributes: {
                    policySummary: { fieldName: 'policySummary' },
                    renewalSummary: { fieldName: 'comparisonSummary' },
                    renewalSummaryReceived: { fieldName: 'renewalSummaryReceived' }
                }
            },
            {
                label: 'Activities',
                type: 'communicationButton',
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
                initialWidth: 200,
                hideDefaultActions: true,
                typeAttributes: {
                    rowId: { fieldName: 'Id' },
                    actionButtons: { fieldName: 'nextBestActions' }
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
            case 'renewalpreparation':
                this.handleOpenRenewalPrepModal();
                break;
            case 'addquote':
                this.handleOpenAddQuoteModal();
                break;
            case 'renew':
                this.handleOpenRenewModal();
                break;
            case 'productofferings':
                this.handleOpenProductOfferingsModal();
                break;
            case 'markaslost':
                this.handleOpenMarkAsLostModal();
                break;
            case 'communication':
                this.handleOpenActivitiesModal();
                break;
        }
    }

    handleOpenAddQuoteModal() {
        this.modals.addQuote = true;
        logInteraction({ actionName: 'Add Quote Button', apiPath: 'Renewal_Pipeline', description: 'Add Quote button clicked on the renewal pipeline table.', policyId: this.rowId });
    }

    handleCloseAddQuoteModal() {
        this.modals.addQuote = false;
        this.refreshTable();
    }

    handleOpenRenewModal() {
        this.modals.renew = true;
        logInteraction({ actionName: 'Renew Button', apiPath: 'Renewal_Pipeline', description: 'Renew button clicked on the renewal pipeline table.', policyId: this.rowId });
    }

    handleCloseRenewModal() {
        this.modals.renew = false;
        this.refreshTable();
    }

    handlePolicyRenewed(event) {
        const message = event.detail?.message || 'Policy renewed successfully';
        this.showToast(
            'Success',
            message,
            'success'
        );
        this.handleCloseRenewModal();
    }

    handleOpenMarkAsLostModal() {
        this.modals.markAsLost = true;
        logInteraction({ actionName: 'Mark as Lost Button', apiPath: 'Renewal_Pipeline', description: 'Mark as Lost button clicked on the renewal pipeline table.', policyId: this.rowId });
    }

    handleCloseMarkAsLostModal() {
        this.modals.markAsLost = false;
        this.refreshTable();
    }

    handleOpenProductOfferingsModal() {
        this.modals.productOfferings = true;
        logInteraction({ actionName: 'Cross-Sell Opportunities Button', apiPath: 'Renewal_Pipeline', description: 'Cross-Sell Opportunities button clicked on the renewal pipeline table.', policyId: this.rowId });
    }

    handleCloseProductOfferingsModal() {
        this.modals.productOfferings = false;
        this.refreshTable();
    }

    handleOpenRenewalPrepModal() {
        this.modals.renewalPrep = true;
        logInteraction({ actionName: 'Renewal Prep Button', apiPath: 'Renewal_Pipeline', description: 'Renewal Prep button clicked on the renewal pipeline table.', policyId: this.rowId });
    }

    handleCloseRenewalPrepModal() {
        this.modals.renewalPrep = false;
        this.refreshTable();
    }

    handleOpenActivitiesModal() {
        this.modals.activities = true;
        logInteraction({ actionName: 'Communication Button', apiPath: 'Policy_Pipeline', description: 'Communication button clicked on the policy pipeline table.', policyId: this.rowId });
    }

    handleCloseActivitiesModal() {
        this.modals.activities = false;
    }

    handleRenewalPrepCompleted(event) {
        const message = event.detail?.message || 'Renewal preparation completed successfully';
        this.showToast(
            'Success',
            message,
            'success'
        );
        this.handleCloseRenewalPrepModal();
    }

    handleOpenRenewModalFromPrep(event) {
        // Close the renewal prep modal and open the renew modal
        this.handleCloseRenewalPrepModal();
        this.rowId = event.detail.policyId;
        this.handleOpenRenewModal();
        logInteraction({ actionName: 'Renew Button from Prep', apiPath: 'Renewal_Pipeline', description: 'Renew button clicked from renewal preparation form.', policyId: this.rowId });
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
                message: 'Table data refresh requested',
                timestamp: new Date().toISOString()
            },
            bubbles: true,
            composed: true
        }));
    }

    connectedCallback() {
        this.addEventListener('copypolicynumber', this.handleCopyPolicyNumberToast.bind(this));
    }

    handleCopyPolicyNumberToast(event) {
        this.showToast('Success', event.detail.message, 'success');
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
}