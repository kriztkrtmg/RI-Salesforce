/**
 * @description       : Cancellation Pipeline Table
 * @author            : Sumee
 * @group             : Cancellation Pipeline
 * @last modified on  : 09-30-2025
 * @last modified by  : Arijeet
**/
import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { encodeDefaultFieldValues } from "lightning/pageReferenceUtils";
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { logInteraction } from 'c/ri_PolicyPipelineUtils';

// Import the Change Request Endorsement object
import CHANGE_REQUEST_ENDORSEMENT_OBJECT from '@salesforce/schema/VRNA__Change_Request_Endorsement__c';

// Import Apex methods
import createRemarketingShell from '@salesforce/apex/RI_RemarketController.createRemarketingShell';
import markAsLost from '@salesforce/apex/RI_PolicyPipelineExtractor.markAsLost';
import sendPortalLinks from '@salesforce/apex/RI_PolicyPipelineExtractor.sendPortalLinks';

const COLUMNS = [
    {
        label: 'Tag',
        fieldName: 'tag',
        type: 'customTag',
        sortable: true,
        initialWidth: 130,
        typeAttributes: {
            tagValue: { fieldName: 'tag' }
        }
    },
    {
        label: 'Status',
        fieldName: 'VRNA__Status__c',
        type: 'customStatus',
        sortable: true,
        initialWidth: 150,
        typeAttributes: {
            statusValue: { fieldName: 'VRNA__Status__c' }
        }
    },
    {
        label: 'Policy',
        fieldName: 'policyLink',
        type: 'url',
        wrapText: true,
        sortable: true,
        typeAttributes: {
            label: { fieldName: 'Name' },
            target: '_self',
        }
    },
    { label: 'Cancellation Type', fieldName: 'Latest_Cancellation_Reason__c', wrapText: true, sortable: true },
    { label: 'Producer', fieldName: 'primaryProducer', type: 'text' },
    {
        label: 'Billing Company',
        fieldName: 'carrierDisplay',
        type: 'carrierLink',
        sortable: true,
        typeAttributes: {
            carrierPortalUrl: { fieldName: 'carrierPortalUrl' },
            carrierDisplay: { fieldName: 'carrierDisplay' },
            policyNumber: { fieldName: 'policyNumber' },
        },
        wrapText: true
    },
    { label: 'Initial Premium Amount', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency', sortable: true, typeAttributes: { currencyCode: 'USD' } },
    { label: 'Cancellation Date', fieldName: 'VRNA__Cancellation_Date__c', type: 'text', sortable: true },
    { label: 'Remarket Policy',
        fieldName: 'Superseded_By_Deep_Link__c',
        type: 'url',
        typeAttributes: { label: 'View', target: '_blank' } },
    { label: 'Remarket Status', fieldName: 'supersededByStatus' },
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
        type: "customAction",
        wrapText: true,
        initialWidth: 210,
        hideDefaultActions: true,
        typeAttributes: {
            rowId: { fieldName: 'Id' },
            actionButtons: { fieldName: 'nextBestActions' }
        }
    }
];

export default class PolicyPipelineTable extends NavigationMixin(LightningElement) {
    @api policies
    @api loading
    @api isQuickFiltersCollapsed
    @track actionRow = null;
    @track selectedPolicies = [];
    @track isExploreMarketsOpen = false;
    @track selectedRows = [];
    // @track isCopyable = false;
    @track modals = {
        reinstate: false,
        markAsLost: false,
        rewrite: false,
        submitRewrite: false,
        communication: false,
        quoteAssist: false
    };
    @track recordTypeIds = {
        pl: null,
        cl: null
    };
    @track isCreatingRewriteShell = false;
    @track sortBy;
    @track sortDirection;

    _selectedRows = [];

    /**
     * @description Resets the sort state to default values
     */
    @api
    resetSortState() {
        this.sortBy = '';
        this.sortDirection = 'asc';
    }

    get tableHeightStyle() {
        return `height: ${this.isQuickFiltersCollapsed ? 'calc(100vh - 320px)' : 'calc(100vh - 550px)'}; position: relative;`;
    }

    @wire(getObjectInfo, { objectApiName: CHANGE_REQUEST_ENDORSEMENT_OBJECT })
    wiredObjectInfo({ error, data }) {
        if (data) {
            console.log('Data:', data);
            const recordTypes = data.recordTypeInfos;
            for (const recordTypeId in recordTypes) {
                const recordType = recordTypes[recordTypeId];
                const name = recordType.name || '';
                if (name.includes('PL')) {
                    this.recordTypeIds.pl = recordTypeId;
                } else if (name.includes('CL')) {
                    this.recordTypeIds.cl = recordTypeId;
                }
            }
            console.log('Record type IDs loaded:', this.recordTypeIds);
        } else if (error) {
            console.error('Error loading object info:', error);
        }
    }

    get supersedingPolicyId() {
        // Return the superseding policy ID if available, otherwise fall back to the action row ID
        if (this.actionRow && this.actionRow.VRNA__Superseded_By__r && this.actionRow.VRNA__Superseded_By__r.Id) {
            return this.actionRow.VRNA__Superseded_By__r.Id;
        }
        return this.actionRow ? this.actionRow.Id : null;
    }

    get selectedPolicyId() {
        // Return the ID of the first selected policy, used for submit rewrite modal
        return this.selectedPolicies && this.selectedPolicies.length > 0 ? this.selectedPolicies[0].Id : null;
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

        return true;
    }

    get columns() {
        return COLUMNS;
    }

    get processedPolicies() {
        if (!this.policies) return [];

        return this.policies.map(policy => {
            const processedPolicy = { ...policy };

            // Add next best actions based on policy status
            processedPolicy.nextBestActions = this.getNextBestActionsForPolicy(policy);

            // Carrier display logic
            const billingCompanyName = policy?.VRNA__Billing_Company__r?.Name || '';
            const policyNumber = policy?.VRNA__Policy_Number__c || '';
            const billingCarrierPortalUrl = policy?.VRNA__Billing_Company__r?.Carrier_Portal_URL__c || '';
            const remarketBillingCompanyName = policy?.VRNA__Superseded_By__r &&
                !policy.VRNA__Superseded_By__r.CCV_Policy__c
                ? policy.VRNA__Superseded_By__r.VRNA__Billing_Company__r?.Name || ""
                : "";
            const remarketCarrierPortalUrl = policy?.VRNA__Superseded_By__r?.VRNA__Billing_Company__r?.Carrier_Portal_URL__c || '';
            const remarketPolicyNumber = policy?.VRNA__Superseded_By__r?.VRNA__Policy_Number__c || '';

            // Create carrier display with billing company and policy number
            let carrierDisplay = billingCompanyName && policyNumber ? `${billingCompanyName} - ${policyNumber}` : '';

            // If no billing company, try remarket billing company
            if (!carrierDisplay && remarketBillingCompanyName && policyNumber) {
                carrierDisplay = `${remarketBillingCompanyName} - ${policyNumber}`;
            }

            // Create remarket carrier display with remarket policy number
            let remarketCarrierDisplay = remarketBillingCompanyName && remarketPolicyNumber ? `${remarketBillingCompanyName} - ${remarketPolicyNumber}` : '';

            processedPolicy.carrierDisplay = carrierDisplay;
            processedPolicy.carrierPortalUrl = billingCarrierPortalUrl;
            processedPolicy.remarketCarrierDisplay = remarketCarrierDisplay;
            processedPolicy.remarketCarrierPortalUrl = remarketCarrierPortalUrl;
            processedPolicy.policyNumber = policyNumber;
            processedPolicy.remarketPolicyNumber = remarketPolicyNumber;

            return processedPolicy;
        });
    }

    get actionMap() {
        return {
            'Saved': [
                { label: 'Explore Markets', eventName: 'exploremarket' },
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Send Portal Link', eventName: 'sendportallink' }
            ],
            'Lost': [
                { label: 'Explore Markets', eventName: 'exploremarket' },
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Send Portal Link', eventName: 'sendportallink' }
            ],
            'In Progress': [
                { label: 'Reinstate', eventName: 'reinstate' },
                { label: 'Rewrite', eventName: 'rewrite' },
                { label: 'Submit Rewrite', eventName: 'submitrewrite' },
                { label: 'Explore Markets', eventName: 'exploremarket' },
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Not Started': [
                { label: 'Reinstate', eventName: 'reinstate' },
                { label: 'Rewrite', eventName: 'rewrite' },
                { label: 'Submit Rewrite', eventName: 'submitrewrite' },
                { label: 'Explore Markets', eventName: 'exploremarket' },
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ]
        };
    }

    get defaultActions() {
        return [
            { label: 'Explore Markets', eventName: 'exploremarket' }
        ];
    }

    getNextBestActionsForPolicy(policy) {
        const cancellationTag = policy.Cancellation_Tag__c;
        const hasSupersedingShell = policy.VRNA__Superseded_By__r?.Id;
        const isSupersedingCCV = policy.VRNA__Superseded_By__r?.CCV_Policy__c;

        let actions = this.actionMap[cancellationTag] || this.defaultActions;

        // Helper for checking tag eligibility
        const isEligibleTag = cancellationTag === 'In Progress' || cancellationTag === 'Not Started';

        // Centralized rules for showing each action
        const actionVisibility = {
            submitrewrite: () => isEligibleTag && hasSupersedingShell && !isSupersedingCCV,
            rewrite:       () => isEligibleTag && !hasSupersedingShell,
            markaslost:    () => isEligibleTag && hasSupersedingShell && !isSupersedingCCV
        };

        // Apply filter based on visibility rules
        actions = actions.filter(action => {
            const rule = actionVisibility[action.eventName];
            return rule ? rule() : true; // Default to showing if no rule exists
        });

        return actions;
    }

    getCarrierAvailabilityActionsForPolicy(policy) {
        // Legacy method - keeping for backward compatibility
        return this.getNextBestActionsForPolicy(policy);
    }

    handleRowAction(event) {
        this.actionRow = event.detail.row;
    }

    handleRowSelection(event) {
        try {
            if (event.detail && event.detail.selectedRows) {
                // Update selectedRows for the datatable
                this.selectedRows = event.detail.selectedRows.map(row => row.Id);
                // Update selectedPolicies for parent communication
                this.selectedPolicies = event.detail.selectedRows.map(row => ({
                    Id: row.Id,
                }));
                // Dispatch event to parent component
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
            // Clear both arrays
            this.selectedRows = [];
            this.selectedPolicies = [];

            // Dispatch event to parent to clear selection
            this.dispatchEvent(new CustomEvent('rowselected', {
                detail: { dispatchedRows: [] }
            }));
        } catch (error) {
            console.error('Error clearing table selection:', error);
        }
    }

    handleActionEvent(event) {
        console.log('Action event received:', event.detail);

        // The action cell component sends eventName, not action
        const eventName = event.detail.eventName;
        const rowId = event.detail.rowId;

        if (!eventName || !rowId) {
            console.error('Missing eventName or rowId:', event.detail);
            return;
        }

        console.log('Processing eventName:', eventName, 'for rowId:', rowId);

        switch (eventName) {
            case 'reinstate':
                this.handleOpenReinstateModal(rowId);
                break;
            case 'markaslost':
                this.handleOpenMarkAsLostModal(rowId);
                break;
            case 'rewrite':
                this.handleOpenRewriteModal(rowId);
                break;
            case 'submitrewrite':
                this.handleOpenSubmitRewriteModal(rowId);
                break;
            case 'exploremarket':
                this.handleExploreMarket(rowId);
                break;
            case 'sendportallink':
                this.handleSendPortalLink(rowId);
                break;
            case 'communication':
                this.handleOpenCommunicationModal(rowId);
                break;
            case 'quoteassist':
                this.handleOpenQuoteAssistModal(rowId);
                break;
            default:
                console.warn('Unknown eventName:', eventName);
        }
    }

    handleOpenReinstateModal(rowId) {
        this.rowId = rowId;
        this.modals.reinstate = true;
    }

    handleCloseReinstateModal() {
        this.modals.reinstate = false;
    }

    handleReinstate() {
        // Find the policy to get the department
        const policy = this.processedPolicies.find(policy => policy.Id === this.rowId);

        // Determine record type based on department
        const recordTypeId = policy?.VRNA__Department__c === 'Personal'
            ? this.recordTypeIds.pl  // PL record type
            : this.recordTypeIds.cl; // CL record type

        if (!recordTypeId) {
            this.showToast('Error', 'Unable to determine record type. Please try again.', 'error');
            return;
        }

        const defaultValues = encodeDefaultFieldValues({
            VRNA__Policy__c: this.rowId,
            VRNA__Type__c: 'Reinstatement'
        });

        // Navigate to PCH Page with Type = Reinstatement
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'VRNA__Change_Request_Endorsement__c',
                actionName: 'new'
            },
            state: {
                defaultFieldValues: defaultValues,
                recordTypeId: recordTypeId
            }
        });
        this.handleCloseReinstateModal();
    }



    handleOpenMarkAsLostModal(rowId) {
        // Find the policy from processedPolicies to ensure all fields are available
        const policy = this.processedPolicies.find(policy => policy.Id === rowId);

        // "Mark as Lost" is only available when superseding shell exists, so always use superseding shell ID
        // Use the superseding policy data directly from the relationship
        const supersedingPolicy = policy.VRNA__Superseded_By__r;
        console.log('Superseding policy:', supersedingPolicy);

        // Since we now have all required fields from the Apex query, we can use the superseding policy directly
        this.selectedPolicies = [supersedingPolicy];
        this.modals.markAsLost = true;
    }

    handleCloseMarkAsLostModal() {
        this.modals.markAsLost = false;
        this.selectedPolicies = []; // Clear selected policies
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

    handleExploreMarket(rowId) {
        this.actionRow = this.processedPolicies.find(policy => policy.Id === rowId);
        this.isExploreMarketsOpen = true;
    }

    handleCloseExploreMarketsModal(event) {
        this.isExploreMarketsOpen = false;
        if (event && event.detail && event.detail.refresh) {
            this.refreshTable();
        }
    }

    handleOpenRewriteModal(rowId) {
        this.rowId = rowId;
        this.modals.rewrite = true;
    }

    handleCloseRewriteModal() {
        this.modals.rewrite = false;
    }

    handleRewrite() {
        this.isCreatingRewriteShell = true;

        // Call the Apex method to create the remarketing shell
        createRemarketingShell({ policyId: this.rowId })
            .then(() => {
                this.handleCloseRewriteModal();
                this.showToast('Success', 'Rewrite shell created successfully.', 'success');

                // Refresh the table data to show the new superseding shell
                this.refreshTable();
            })
            .catch(error => {
                this.showToast('Error', 'Failed to create rewrite shell: ' + error.body?.message || error.message, 'error');
            })
            .finally(() => {
                this.isCreatingRewriteShell = false;
            });
    }

    handleOpenSubmitRewriteModal(rowId) {
        // Find the policy from processedPolicies to ensure all fields are available
        const policy = this.processedPolicies.find(policy => policy.Id === rowId);

        // Use the superseding policy data directly from the relationship
        const supersedingPolicy = policy.VRNA__Superseded_By__r;

        if (!supersedingPolicy || !supersedingPolicy.Id) {
            this.showToast('Error', 'No superseding shell found for this policy.', 'error');
            return;
        }

        this.selectedPolicies = [supersedingPolicy];
        this.modals.submitRewrite = true;
    }

    handleCloseSubmitRewriteModal() {
        this.modals.submitRewrite = false;
        this.selectedPolicies = []; // Clear selected policies

        // Refresh the table data in case changes were made in the submit rewrite modal
        this.refreshTable();
    }

    handleOpenCommunicationModal(rowId) {
        this.rowId = rowId;
        this.modals.communication = true;
        logInteraction({ actionName: 'Communication Button', apiPath: 'Cancellation_Pipeline', description: 'Communication button clicked on the cancellation pipeline table.', policyId: this.rowId });
    }

    handleCloseCommunicationModal() {
        this.modals.communication = false;
    }

    handleOpenQuoteAssistModal(rowId) {
        this.rowId = rowId;
        this.modals.quoteAssist = true;
        logInteraction({ actionName: 'Quote Assist Button', apiPath: 'Cancellation_Pipeline', description: 'Quote Assist button clicked on the cancellation pipeline table.', policyId: this.rowId });
    }

    handleCloseQuoteAssistModal() {
        this.modals.quoteAssist = false;
    }

    async handleSendPortalLink(rowId) {
        this.loading = true;
        try {
            // Call the Apex method to send portal link for the single policy
            const result = await sendPortalLinks({ policyIds: [rowId] });            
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
                apiPath: 'Cancellation_Pipeline', 
                description: 'Send Portal Link button clicked on the cancellation pipeline table.', 
                policyId: rowId 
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
            bubbles: true,
            composed: true
        }));
    }

    handlePolicyRenewed(event) {
        const message = event.detail?.message || 'Policy renewed successfully';
        this.showToast(
            'Success',
            message,
            'success'
        );
        this.handleCloseSubmitRewriteModal();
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

    connectedCallback() {
        this.addEventListener('copypolicynumber', this.handleCopyPolicyNumberToast.bind(this));
    }

    handleCopyPolicyNumberToast(event) {
        this.showToast('Success', event.detail.message, 'success');
    }

    /**
     * @description Handles sort events from the Lightning Data Table
     * @param {Event} event - The sort event from the data table
     */
    handleSort(event) {
        const { fieldName, sortDirection } = event.detail;

        // Map UI field names to actual database field names for server-side sorting
        // Using relationship fields for efficient database-level sorting
        const fieldMapping = {
            'tag': 'Cancellation_Tag__c',
            'policyLink': 'Name',
            'accountLink': 'VRNA__Account__r.Name',
            'carrierDisplay': 'VRNA__Billing_Company__r.Name',    // Relationship field sorting
        };

        const mappedField = fieldMapping[fieldName] || fieldName;

        this.sortBy = fieldName;
        this.sortDirection = sortDirection;

        // Dispatch sort event to parent component for server-side sorting
        const sortEvent = new CustomEvent('sortchange', {
            detail: {
                sortBy: mappedField,
                sortDirection: sortDirection
            },
            bubbles: true,
            composed: true
        });
        this.dispatchEvent(sortEvent);
    }
}


