import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { logInteraction, formatPolicyLabel } from 'c/ri_PolicyPipelineUtils';
import markAsLost from '@salesforce/apex/RI_PolicyPipelineExtractor.markAsLost';
import sendPortalLinks from '@salesforce/apex/RI_PolicyPipelineExtractor.sendPortalLinks';

export default class Ri_PolicyPipelineTable extends LightningElement {
    @api policies;
    @api loading;
    @api isAppending;
    @api isQuickFiltersCollapsed;

    @track modals = {
        addQuote: false,
        documentRequest: false,
        exploreMarkets: false,
        esign: false,
        markAsLost: false,
        productOfferings: false,
        submitPolicy: false,
        activities: false,
        quoteAssist: false
    };
    @track actionRow;
    @track selectedPolicies = [];
    @track accountId; // Add this line
    @track rowId; // Add this line if not already present

    @track sortBy;
    @track sortDirection;

    @api
    resetSortState() {
        this.sortBy = '';
        this.sortDirection = 'asc';
    }

    _selectedRows = [];
    @track selectedRows = [];

    get tableHeightStyle() {
        return `height: ${this.isQuickFiltersCollapsed ? 'calc(100vh - 320px)' : 'calc(100vh - 420px)'}; position: relative;`;
    }

    get actionMap() {
        return {
            'Pre-Qualification': [
                { label: 'Explore Markets', eventName: 'exploremarkets' },
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Create Proposal', eventName: 'addquote' },
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Quoting': [
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Create Proposal', eventName: 'addquote' },
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Submission to Carrier(s)': [
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Create Proposal', eventName: 'addquote' },
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Proposal': [
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Pending': [
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ]
        };
    }

    get defaultActions() {
        return [{ label: 'Send Portal Link', eventName: 'sendportallink' }];
    }

    get columns() {
        return [
            {
                label: 'Tag',
                fieldName: 'tag',
                type: 'customTag',
                initialWidth: 130,
                typeAttributes: {
                    tagValue: { fieldName: 'tag' }
                }
            },
            {
                label: 'Status',
                fieldName: 'VRNA__Status__c',
                type: 'customStatus',
                initialWidth: 200,
                sortable: true,
                typeAttributes: {
                    statusValue: { fieldName: 'VRNA__Status__c' }
                }
            },
            {
                label: 'Account',
                fieldName: 'accountLink',
                type: 'url',
                initialWidth: 250,
                wrapText: true,
                sortable: true,
                typeAttributes: { label: { fieldName: 'accountName' }, target: '_self' }
            },
            {
                label: 'Policy',
                fieldName: 'policyLink',
                type: 'url',
                initialWidth: 350,
                wrapText: true,
                sortable: true,
                typeAttributes: { label: { fieldName: 'Name' }, target: '_self' }
            },
            { label: 'Added Date', fieldName: 'CreatedDate', type: 'date', sortable: true, initialWidth: 120 },
            { label: 'Effective Date', fieldName: 'VRNA__Effective_Date__c', type: 'text', sortable: true, initialWidth: 130 },
            { label: 'Premium', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency', sortable: true, initialWidth: 120 },
            {
                label: 'Source',
                fieldName: 'ReferralSource',
                type: 'text',
                initialWidth: 180,
                wrapText: true
            },
            {
                label: 'Activities',
                type: 'communicationButton',
                initialWidth: 110,
                hideDefaultActions: true,
                typeAttributes: {
                    rowId: { fieldName: 'Id' }
                }
            },
            {
                label: "Next Actions",
                type: "customAction",
                wrapText: true,
                initialWidth: 220,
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
            nextBestActions: this.getNextBestActions(policy.VRNA__Status__c),
            // Format policy label with Account Name and Coverage Type (consistent with Renewals pipeline)
            formattedPolicyLabel: formatPolicyLabel(policy.accountName, policy.VRNA__Policy_Type__c)
        }));

        return processed;
    }

    getNextBestActions(stage) {
        return this.actionMap[stage] || this.defaultActions;
    }

    /**
     * @description Resets all selected rows in the data table
     * @api
     */
    @api
    resetSelection() {
        // Get a reference to the datatable
        const datatable = this.template.querySelector('c-ri-_-policy-pipeline-datatable');

        // Reset the datatable's selectedRows
        if (datatable && typeof datatable.selectedRows !== 'undefined') {
            try {
                datatable.selectedRows = [];
            } catch (error) {
                // Error resetting datatable selection - silently continue
            }
        }

        this.dispatchEvent(new CustomEvent('rowselected', {
            detail: {
                selectedRows: []
            }
        }));
    }

    handleRowSelection(event) {
        // Update selectedRows for the datatable
        this.selectedRows = event.detail.selectedRows.map(row => row.Id);

        // Update _selectedRows for parent communication
        this._selectedRows = event.detail.selectedRows.map(row => ({
            Id: row.Id,
            Name: row.Name,
            tag: row.tag,
            VRNA__Expiration_Date__c: row.VRNA__Expiration_Date__c
        }));

        this.dispatchEvent(new CustomEvent('rowselected', {
            detail: {
                dispatchedRows: this._selectedRows
            }
        }));
    }

    /**
     * @description Clears the table selection
     */
    @api
    clearSelection() {
        try {
            // Clear both arrays
            this.selectedRows = [];
            this._selectedRows = [];

            // Dispatch event to parent to clear selection
            this.dispatchEvent(new CustomEvent('rowselected', {
                detail: { dispatchedRows: [] }
            }));
            console.log('Policy pipeline table selection cleared');
        } catch (error) {
            console.error('Error clearing policy pipeline table selection:', error);
        }
    }

    handleCloseDocumentRequestModal() {
        this.modals.documentRequest = false;
    }

    handleOpenDocumentRequestModal() {
        this.modals.documentRequest = true;
        logInteraction({ actionName: 'Document Request Button', description: 'Document Request button clicked.', policyId: this.rowId });
    }

    handleOpenExploreMarketsModal() {
        this.modals.exploreMarkets = true;
        logInteraction({ actionName: 'Explore Markets Button', description: 'Explore Markets button clicked.', policyId: this.rowId });
    }

    handleCloseExploreMarketsModal(event) {
        this.modals.exploreMarkets = false;
        
        // Check if refresh is needed
        if (event && event.detail && event.detail.refresh) {
            this.refreshTable();
        }
    }

    handleOpenEsignModal() {
        this.modals.esign = true;
        logInteraction({ actionName: 'E-Sign Request Button', description: 'E-Sign Request button clicked.', policyId: this.rowId });
    }

    handleCloseEsignModal() {
        this.modals.esign = false;
    }

    handleOpenSubmitPolicyModal() {
        this.modals.submitPolicy = true;
    }

    handleCloseSubmitPolicyModal() {
        this.modals.submitPolicy = false;
    }

    handleActionEvent(event) {
        event.stopPropagation();
        this.rowId = event.detail.rowId;
        this.actionRow = this.policies.find(policy => policy.Id === event.detail.rowId);
        this.selectedPolicies = [this.policies.find(policy => policy.Id === event.detail.rowId)];
        
        // Extract account ID from actionRow - check both relationship and direct field
        this.accountId = this.actionRow?.VRNA__Account__r?.Id || 
                        this.actionRow?.VRNA__Account__c || 
                        null;

        switch (event.detail.eventName) {
            case 'documentrequest':
                this.handleOpenDocumentRequestModal();
                break;
            case 'exploremarkets':
                this.handleOpenExploreMarketsModal();
                break;
            case 'esign':
                this.handleOpenEsignModal();
                break;
            case 'submitpolicy':
                // Ensure accountId is available before opening modal
                if (!this.accountId) {
                    console.error('Account ID not found for policy:', this.rowId);
                    // Optionally show error toast here
                }
                this.handleOpenSubmitPolicyModal();
                break;
            case 'addquote':
                this.handleOpenAddQuoteModal();
                break;
            case 'sendportallink':
                this.handleSendPortalLink();
                break;
            case 'markaslost':
                this.handleOpenMarkAsLostModal();
                break;
            case 'productofferings':
                this.handleOpenProductOfferingsModal();
                break;
            case 'communication':
                this.handleOpenActivitiesModal();
                break;
            case 'quoteassist':
                this.handleOpenQuoteAssistModal();
                break;
        }
    }

    handleOpenAddQuoteModal() {
        this.modals.addQuote = true;
        logInteraction({ actionName: 'Add Quote Button', apiPath: 'Policy_Pipeline', description: 'Add Quote button clicked on the policy pipeline table.', policyId: this.rowId });
    }

    handleCloseAddQuoteModal() {
        this.modals.addQuote = false;
    }

    handleOpenQuoteAssistModal() {
        this.modals.quoteAssist = true;
        logInteraction({ actionName: 'Quote Assist Button', apiPath: 'Policy_Pipeline', description: 'Quote Assist button clicked on the policy pipeline table.', policyId: this.rowId });
    }

    handleCloseQuoteAssistModal() {
        this.modals.quoteAssist = false;
    }

    handleOpenMarkAsLostModal() {
        this.modals.markAsLost = true;
        logInteraction({ actionName: 'Mark as Lost Button', apiPath: 'Policy_Pipeline', description: 'Mark as Lost button clicked on the policy pipeline table.', policyId: this.rowId });
    }

    handleCloseMarkAsLostModal() {
        this.modals.markAsLost = false;
    }

    handleOpenProductOfferingsModal() {
        this.modals.productOfferings = true;
        logInteraction({ actionName: 'Cross-Sell Opportunities Button', apiPath: 'Policy_Pipeline', description: 'Cross-Sell Opportunities button clicked on the policy pipeline table.', policyId: this.rowId });
    }

    handleCloseProductOfferingsModal() {
        this.modals.productOfferings = false;
    }

    handleOpenActivitiesModal() {
        this.modals.activities = true;
        logInteraction({ actionName: 'Communication Button', apiPath: 'Policy_Pipeline', description: 'Communication button clicked on the policy pipeline table.', policyId: this.rowId });
    }

    handleCloseActivitiesModal() {
        this.modals.activities = false;
    }

    handleDocumentRequest() {
        this.handleCloseDocumentRequestModal();
        // This event is bubbled up to the parent component from the child component
        // and the parent component will handle the document request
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
                apiPath: 'Policy_Pipeline', 
                description: 'Send Portal Link button clicked on the policy pipeline table.', 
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
        this.dispatchEvent(new CustomEvent('refresh', { bubbles: true, composed: true }));
    }

    handleLoadMore() {
        this.dispatchEvent(new CustomEvent('loadmore', { bubbles: true, composed: true }));
    }

    /**
     * @description Handles sort events from the Lightning Data Table
     * @param {Event} event - The sort event from the data table
     */
    handleSort(event) {
        const { fieldName, sortDirection } = event.detail;

        // Map field names to actual database field names for server-side sorting
        const fieldMapping = {
            'policyLink': 'Name',
            'accountLink': 'VRNA__Account__r.Name'
        };

        const mappedField = fieldMapping[fieldName] || fieldName;

        this.sortBy = fieldName;
        this.sortDirection = sortDirection;

        // Dispatch sort event to parent component
        const sortEvent = new CustomEvent('sortchange', {
            detail: {
                sortBy: mappedField,
                sortDirection: sortDirection
            }
        });
        this.dispatchEvent(sortEvent);
    }
}
