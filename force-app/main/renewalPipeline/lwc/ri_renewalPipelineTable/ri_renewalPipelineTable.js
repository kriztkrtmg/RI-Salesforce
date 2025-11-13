/**
 * @description       : Table component for the Renewal Pipeline
 * @author            : Sumee
 * @group             : Renewal Pipeline
 * @last modified on  : 09-30-2025
 * @last modified by  : Arijeet
**/
import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { NavigationMixin } from 'lightning/navigation';
import markAsLost from '@salesforce/apex/RI_PolicyPipelineExtractor.markAsLost';
import updateFollowUp from '@salesforce/apex/RI_PolicyPipelineExtractor.updateFollowUp';
import sendPortalLinks from '@salesforce/apex/RI_PolicyPipelineExtractor.sendPortalLinks';
import { logInteraction } from 'c/ri_PolicyPipelineUtils';

const DUE_TODAY_COLUMNS = [
    {
        label: 'Status',
        fieldName: 'VRNA__Status__c',
        type: 'customStage',
        sortable: true,
        initialWidth: 150,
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
        sortable: true,
        typeAttributes: { label: { fieldName: 'Name' }, target: '_self' }
    },
    {
        label: 'Producer / AM',
        fieldName: 'producerAM',
        type: 'producerAndAccountManager',
        wrapText: true,
        typeAttributes: {
            producer: { fieldName: 'primaryProducer' },
            accountManager: { fieldName: 'accountManager' }
        }
    },
    { label: 'Expiry Date', fieldName: 'priorExpiredPolicyExpirationDate', type: 'text', sortable: true },
    {
        label: 'Follow Up Reason',
        fieldName: 'followUpReason',
        type: 'text',
        sortable: true
    },
    {
        label: 'Renewal Premium',
        fieldName: 'premiumAmount',
        type: 'premiumCell',
        wrapText: true,
        cellAttributes: { alignment: 'right' },
        typeAttributes: {
            premiumAmount: { fieldName: 'premiumAmount' },
            premiumChange: { fieldName: 'premiumChange' },
            changeClass: { fieldName: 'changeClass' },
            premiumAmountClass: { fieldName: 'premiumAmountClass' }
        }
    },
    {
        label: 'Carrier',
        fieldName: 'carrierDisplay',
        type: 'carrierLink', // custom type for hyperlink logic
        sortable: true,
        typeAttributes: {
            carrierPortalUrl: { fieldName: 'carrierPortalUrl' },
            carrierDisplay: { fieldName: 'carrierDisplay' },
            policyNumber: { fieldName: 'policyNumber' } // Pass policy number
        },
        wrapText: true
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
        fieldName: 'communication',
        type: 'communicationButton',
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
        initialWidth: 210,
        hideDefaultActions: true,
        typeAttributes: {
            rowId: { fieldName: 'Id' },
            actionButtons: { fieldName: 'nextBestActions' }
        }
    }
];

const OVERDUE_COLUMNS = [
    {
        label: 'Status',
        fieldName: 'VRNA__Status__c',
        type: 'customStage',
        sortable: true,
        initialWidth: 150,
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
        sortable: true,
        typeAttributes: { label: { fieldName: 'Name' }, target: '_self' }
    },
    {
        label: 'Producer / AM',
        fieldName: 'producerAM',
        type: 'producerAndAccountManager',
        wrapText: true,
        typeAttributes: {
            producer: { fieldName: 'primaryProducer' },
            accountManager: { fieldName: 'accountManager' }
        }
    },
    { label: 'Expiry Date', fieldName: 'priorExpiredPolicyExpirationDate', type: 'text', sortable: true },
    {
        label: 'Follow Up Date',
        fieldName: 'followUpDate',
        type: 'text',
        sortable: true
    },
    {
        label: 'Follow Up Reason',
        fieldName: 'followUpReason',
        type: 'text',
        sortable: true
    },
    {
        label: 'Renewal Premium',
        fieldName: 'premiumAmount',
        type: 'premiumCell',
        wrapText: true,
        cellAttributes: { alignment: 'right' },
        typeAttributes: {
            premiumAmount: { fieldName: 'premiumAmount' },
            premiumChange: { fieldName: 'premiumChange' },
            changeClass: { fieldName: 'changeClass' },
            premiumAmountClass: { fieldName: 'premiumAmountClass' }
        }
    },
    {
        label: 'Carrier',
        fieldName: 'carrierDisplay',
        type: 'carrierLink', // custom type for hyperlink logic
        sortable: true,
        typeAttributes: {
            carrierPortalUrl: { fieldName: 'carrierPortalUrl' },
            carrierDisplay: { fieldName: 'carrierDisplay' },
            policyNumber: { fieldName: 'policyNumber' } // Pass policy number
        },
        wrapText: true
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
        fieldName: 'communication',
        type: 'communicationButton',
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
        initialWidth: 210,
        hideDefaultActions: true,
        typeAttributes: {
            rowId: { fieldName: 'Id' },
            actionButtons: { fieldName: 'nextBestActions' }
        }
    }
];

const FUTURE_DUE_COLUMNS = [
    {
        label: 'Status',
        fieldName: 'VRNA__Status__c',
        type: 'customStage',
        sortable: true,
        initialWidth: 150,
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
        sortable: true,
        typeAttributes: { label: { fieldName: 'Name' }, target: '_self' }
    },
    {
        label: 'Producer / AM',
        fieldName: 'producerAM',
        type: 'producerAndAccountManager',
        wrapText: true,
        typeAttributes: {
            producer: { fieldName: 'primaryProducer' },
            accountManager: { fieldName: 'accountManager' }
        }
    },
    {
        label: 'Expiry Date',
        fieldName: 'priorExpiredPolicyExpirationDate',
        type: 'text',
        sortable: true
    },
    {
        label: 'Follow Up Date',
        fieldName: 'followUpDate',
        type: 'text',
        sortable: true
    },
    {
        label: 'Follow Up Reason',
        fieldName: 'followUpReason',
        type: 'text',
        sortable: true
    },
    {
        label: 'Renewal Premium',
        fieldName: 'premiumAmount',
        type: 'premiumCell',
        wrapText: true,
        cellAttributes: { alignment: 'right' },
        typeAttributes: {
            premiumAmount: { fieldName: 'premiumAmount' },
            premiumChange: { fieldName: 'premiumChange' },
            changeClass: { fieldName: 'changeClass' },
            premiumAmountClass: { fieldName: 'premiumAmountClass' }
        }
    },
    {
        label: 'Carrier',
        fieldName: 'carrierDisplay',
        type: 'carrierLink', // custom type for hyperlink logic
        sortable: true,
        typeAttributes: {
            carrierPortalUrl: { fieldName: 'carrierPortalUrl' },
            carrierDisplay: { fieldName: 'carrierDisplay' },
            policyNumber: { fieldName: 'policyNumber' } // Pass policy number
        },
        wrapText: true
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
        fieldName: 'communication',
        type: 'communicationButton',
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
        initialWidth: 210,
        hideDefaultActions: true,
        typeAttributes: {
            rowId: { fieldName: 'Id' },
            actionButtons: { fieldName: 'nextBestActions' }
        }
    }
];

export default class RenewalPipelineTable extends NavigationMixin(LightningElement) {
    @api policies
    @api loading
    @api isQuickFiltersCollapsed
    @api tableSelector;

    @track modals = {
        addQuote: false,
        renew: false,
        markAsLost: false,
        renewalPrep: false,
        productOfferings: false,
        communication: false,
        remarket: false,
        updateFollowUp: false
    };
    @track actionRow;
    @track selectedPolicies = [];
    @track selectedRows = [];

    @track sortBy;
    @track sortDirection;

    @api
    resetSortState() {
        this.sortBy = '';
        this.sortDirection = 'asc';
    }

    // get tableHeightStyle() {
    //     // return `height: ${this.isQuickFiltersCollapsed ? 'calc(100vh - 100px)' : 'calc(100vh - 200px)'}; position: relative;`;
    //     return 'position: relative;';
    // }

    get actionMap() {
        return {
            'Renewal Prep': [
                { label: 'Review Renewal', eventName: 'renewalpreparation' },
                { label: 'Update Follow Up', eventName: 'updatefollowup' },
                { label: 'Add a Quote', eventName: 'addquote' },
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Policy Review': [
                { label: 'Add a Quote', eventName: 'addquote' },
                { label: 'Update Follow Up', eventName: 'updatefollowup' },
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Quoting': [
                { label: 'Add a Proposal', eventName: 'addquote' },
                { label: 'Update Follow Up', eventName: 'updatefollowup' },
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Proposal': [
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Update Follow Up', eventName: 'updatefollowup' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Pending': [
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Update Follow Up', eventName: 'updatefollowup' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Submission to Carrier(s)': [
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Non-Renewed': [
                { label: 'Remarket', eventName: 'remarket' },
                { label: 'Update Follow Up', eventName: 'updatefollowup' },
                { label: 'Send Portal Link', eventName: 'sendportallink' }
            ]
        };
    }

    get defaultActions() {
        return [
            { label: 'Update Follow Up', eventName: 'updatefollowup' },
            { label: 'Send Portal Link', eventName: 'sendportallink' }
        ];
    }

    get columns() {
        switch(this.tableSelector) {
            case 'dueToday':
                return DUE_TODAY_COLUMNS;
            case 'futureDue':
                return FUTURE_DUE_COLUMNS;
            case 'overDue':
                return OVERDUE_COLUMNS;
            default:
                return DUE_TODAY_COLUMNS;
        }
    }

    get processedPolicies() {
        if (!this.policies) return [];

        const processed = this.policies.map(policy => {
            // Format premium display
            const premiumAmount = policy.VRNA__Initial_Premium_Amount__c; // Renewal premium
            const premiumIncrease = policy.premiumIncrease;

            let formattedPremium = '';
            let formattedChange = '';
            let changeClass = 'neutral';
            let premiumAmountClass = '';

            // Handle Non-Renewed status - show empty(-)
            if (policy.VRNA__Status__c === 'Non-Renewed') {
                formattedPremium = '-';
                premiumAmountClass = 'na';
                formattedChange = '';
                changeClass = 'na';
            }
            // Handle renewal premium (new value)
            else if (premiumAmount !== null && premiumAmount !== undefined && premiumAmount !== 0) {
                formattedPremium = new Intl.NumberFormat('en-US', {
                    style: 'currency',
                    currency: 'USD',
                    minimumFractionDigits: 2,
                    maximumFractionDigits: 2
                }).format(premiumAmount);
                premiumAmountClass = '';

                // Handle premium increase calculation only if we have a valid premium amount
                if (premiumIncrease !== null && premiumIncrease !== undefined) {
                    // Convert string back to number if needed, then to percentage
                    const changeValue = parseFloat(premiumIncrease) * 100; // Convert to percentage

                    if (changeValue === 0) {
                        formattedChange = 'No Change';
                        changeClass = 'neutral';
                    } else {
                        const sign = changeValue > 0 ? '+' : '';
                        formattedChange = `${sign}${changeValue.toFixed(0)}%`;

                        if (changeValue > 0) {
                            changeClass = 'positive';
                        } else {
                            changeClass = 'negative';
                        }
                    }
                } else {
                    // If we can't calculate the increase, show N/A
                    formattedChange = '(N/A)';
                    changeClass = 'na';
                }
            } else {
                // If premium amount is missing, show just N/A (no percentage)
                formattedPremium = 'N/A';
                premiumAmountClass = 'na';
                formattedChange = ''; // Empty string instead of (N/A)
                changeClass = 'na';
            }

            const result = {
                ...policy,
                nextBestActions: this.getNextBestActions(policy.VRNA__Status__c, policy),
                premiumDisplay: 'premium-cell', // This is required for the custom cell to work
                premiumAmount: formattedPremium,
                premiumChange: formattedChange,
                changeClass: changeClass,
                premiumAmountClass: premiumAmountClass
            };

            return result;
        });

        return processed;
    }

    getNextBestActions(stage, policy) {
        // For Non-Renewed policies with a superseded policy, show only "View Superseded Policy"
        if (stage === 'Non-Renewed' && policy?.VRNA__Superseded_By__c) {
            return [
                { label: 'View Superseded Policy', eventName: 'viewsuperseded', supersededPolicyId: policy.VRNA__Superseded_By__c }
            ];
        }
        
        // For other cases, return the default actions for the stage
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
            case 'sendportallink':
                this.handleSendPortalLink();
                break;
            case 'productofferings':
                this.handleOpenProductOfferingsModal();
                break;
            case 'markaslost':
                this.handleOpenMarkAsLostModal();
                break;
            case 'communication':
                this.handleOpenCommunicationModal();
                break;
            case 'remarket':
                this.handleOpenRemarketModal();
                break;
            case 'viewsuperseded':
                // Get the policy from the row to find the superseded policy ID
                const policy = this.policies.find(p => p.Id === event.detail.rowId);
                if (policy?.VRNA__Superseded_By__c) {
                    this.handleViewSupersededPolicy(policy.VRNA__Superseded_By__c, event.detail.rowId);
                }
                break;
            case 'updatefollowup':
                this.handleOpenUpdateFollowUpModal();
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

    handleOpenUpdateFollowUpModal() {
        this.modals.updateFollowUp = true;
        logInteraction({ actionName: 'Update Follow Up Button', apiPath: 'Renewal_Pipeline', description: 'Update Follow Up button clicked on the renewal pipeline table.', policyId: this.rowId });
    }

    handleCloseUpdateFollowUpModal() {
        this.modals.updateFollowUp = false;
        this.refreshTable();
    }

    handleOpenProductOfferingsModal() {
        this.modals.productOfferings = true;
        logInteraction({ actionName: 'Cross-Sell Opportunities Button', apiPath: 'Renewal_Pipeline', description: 'Cross-Sell Opportunities button clicked on the renewal pipeline table.', policyId: this.rowId });
    }

    handleCloseProductOfferingsModal() {
        this.modals.productOfferings = false;
    }

    handleOpenRenewalPrepModal() {
        this.modals.renewalPrep = true;
        logInteraction({ actionName: 'Renewal Prep Button', apiPath: 'Renewal_Pipeline', description: 'Renewal Prep button clicked on the renewal pipeline table.', policyId: this.rowId });
    }

    handleCloseRenewalPrepModal() {
        this.modals.renewalPrep = false;
        this.refreshTable();
    }

    handleOpenCommunicationModal() {
        this.modals.communication = true;
        logInteraction({ actionName: 'Communication Button', apiPath: 'Renewal_Pipeline', description: 'Communication button clicked on the renewal pipeline table.', policyId: this.rowId });
    }

    handleCloseCommunicationModal() {
        this.modals.communication = false;
    }

    handleOpenRemarketModal() {
        this.modals.remarket = true;
        logInteraction({ actionName: 'Remarket Button', apiPath: 'Renewal_Pipeline', description: 'Remarket button clicked on the renewal pipeline table.', policyId: this.rowId });
    }

    handleViewSupersededPolicy(supersededPolicyId, currentPolicyId) {
        // Navigate to the superseded policy record page
        this[NavigationMixin.GenerateUrl]({
            type: 'standard__recordPage',
            attributes: {
                recordId: supersededPolicyId,
                objectApiName: 'VRNA__Policy__c',
                actionName: 'view'
            }
        }).then(url => {
            window.open(url, "_blank");
        });
    }

    handleCloseRemarketModal() {
        this.modals.remarket = false;
        this.refreshTable();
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

    async handleUpdateFollowUp(event) {
        this.loading = true;
        const updateFollowUpData = event.detail.updateFollowUpData;
        try {
            await updateFollowUp({
                requestDto: updateFollowUpData,
            });
            this.showToast(
                'Success',
                'Follow up updated successfully',
                'success'
            );
            this.handleCloseUpdateFollowUpModal();
        } catch (error) {
            this.showToast(
                'Error',
                'Error updating follow up: ' + (error?.body?.message || error?.message || 'Unknown error'),
                'error'
            );
        } finally {
            this.loading = false;
        }
    }

    async handleSendPortalLink() {
        this.loading = true;
        try {
            // Call the Apex method to send portal link for the single policy
            const result = await sendPortalLinks({ policyIds: [this.rowId] });            
            // Show toast based on result
            if (result.success) {
                this.showToast(
                    'Success',
                    `Portal link sent successfully.`,
                    'success'
                );
            } else {
                this.showToast(
                    'Error',
                    result.policyResults[0].reason || 'Failed to send portal link',
                    'error'
                );
            }
            
            // Log interaction
            logInteraction({ 
                actionName: 'Send Portal Link Button', 
                apiPath: 'Renewal_Pipeline', 
                description: 'Send Portal Link button clicked on the renewal pipeline table.', 
                policyId: this.rowId 
            });
            
            // Refresh the table to show updated data
            this.refreshTable();
            
        } catch (error) {
            this.showToast(
                'Error',
                'Error sending portal link: ' + (error?.body?.message || error?.message || 'Unknown error'),
                'error'
            );
            console.error('Error sending portal link:', error);
        } finally {
            this.loading = false;
        }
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

    /**
     * @description Handles sort events from the Lightning Data Table
     * @param {Event} event - The sort event from the data table
     */
    handleSort(event) {
        const { fieldName, sortDirection } = event.detail;

        // Map field names to actual database field names for server-side sorting
        const fieldMapping = {
            'tagValue': 'Renewal_Stage__c',
            'policyLink': 'Name',
            'accountLink': 'VRNA__Account__r.Name',
            'priorExpiredPolicyExpirationDate': 'VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c',
            'priorExpiredPolicyPremium': 'VRNA__Prior_Expired_Policy__r.VRNA__Initial_Premium_Amount__c',
            'carrierDisplay': 'VRNA__Billing_Company__r.Name',
            'followUpDate': 'Policy_Follow_Up_Date__c',
            'followUpReason': 'Policy_Follow_Up_Reason__c',
        };

        const mappedField = fieldMapping[fieldName] || fieldName;

        this.sortBy = fieldName;
        this.sortDirection = sortDirection;
        // Dispatch sort event to parent component
        const sortEvent = new CustomEvent('sortchange', {
            bubbles: true,
            composed: true,
            detail: {
                sortBy: mappedField,
                sortDirection: sortDirection
            }
        });
        this.dispatchEvent(sortEvent);
    }

    /**
     * @description Handles row selection events from the Lightning Data Table
     * @param {Event} event - The row selection event from the data table
     */
    handleRowSelection(event) {
        try {
            if (event.detail && event.detail.selectedRows) {
                this.selectedRows = event.detail.selectedRows.map(row => row.Id);
                this.selectedPolicies = event.detail.selectedRows.map(row => ({
                    Id: row.Id,
                }));
                this.dispatchEvent(new CustomEvent('rowselected', {
                    detail: { dispatchedRows: this.selectedPolicies }
                }));
            } else {
                console.error('Invalid row selection event structure:', event.detail);
            }
        } catch (error) {
            console.error('Error in handleRowSelection:', error);
        }
    }

    /**
     * @description Clears the table selection
     */
    @api
    clearSelection() {
        try {
            this.selectedRows = [];
            this.selectedPolicies = [];
            this.dispatchEvent(new CustomEvent('rowselected', {
                detail: { dispatchedRows: [] }
            }));
        } catch (error) {
            console.error('Error clearing table selection:', error);
        }
    }
}