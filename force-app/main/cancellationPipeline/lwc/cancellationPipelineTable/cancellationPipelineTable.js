/**
 * @description       : Cancellation Pipeline Table
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 08-07-2025
 * @last modified by  : Sumee
**/
import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { encodeDefaultFieldValues } from "lightning/pageReferenceUtils";
import { getObjectInfo } from 'lightning/uiObjectInfoApi';

// Import the Change Request Endorsement object
import CHANGE_REQUEST_ENDORSEMENT_OBJECT from '@salesforce/schema/VRNA__Change_Request_Endorsement__c';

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
    { 
        label: 'Status', 
        fieldName: 'VRNA__Status__c', 
        type: 'customStatus',
        initialWidth: 200,
        typeAttributes: {
            statusValue: { fieldName: 'VRNA__Status__c' }
        }
    },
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
    {
        label: 'Billing Company',
        fieldName: 'carrierDisplay',
        type: 'carrierLink',
        typeAttributes: {
            carrierPortalUrl: { fieldName: 'carrierPortalUrl' },
            carrierDisplay: { fieldName: 'carrierDisplay' },
            policyNumber: { fieldName: 'policyNumber' },
            isCopyable: { fieldName: 'isCopyable' }
        },
        wrapText: true,
        initialWidth: 180
    },
    { label: 'Cancellation Date', fieldName: 'VRNA__Cancellation_Date__c', type: 'text' },
    { label: 'Remarket Policy',
        fieldName: 'Superseded_By_Deep_Link__c',
        type: 'url',
        initialWidth: 70,
        typeAttributes: { label: 'View', target: '_blank' } },
    {
        label: 'Remarket Billing',
        fieldName: 'remarketCarrierDisplay',
        type: 'carrierLink',
        typeAttributes: {
            carrierPortalUrl: { fieldName: 'remarketCarrierPortalUrl' },
            carrierDisplay: { fieldName: 'remarketCarrierDisplay' },
            policyNumber: { fieldName: 'remarketPolicyNumber' },
            isCopyable: { fieldName: 'isCopyable' }
        },
        wrapText: true,
        initialWidth: 180
    },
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
        label: "Next Actions",
        type: "customAction",
        wrapText: true,
        initialWidth: 200,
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
    @track isCopyable = false;
    @track modals = {
        reinstate: false,
        markAsLost: false
    };
    @track recordTypeIds = {
        pl: null,
        cl: null
    };

    _selectedRows = [];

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
            if(remarketBillingCompanyName){
                this.isCopyable = true;
            }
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
            processedPolicy.carrierPortalUrl = billingCarrierPortalUrl || remarketCarrierPortalUrl;
            processedPolicy.remarketCarrierDisplay = remarketCarrierDisplay;
            processedPolicy.remarketCarrierPortalUrl = remarketCarrierPortalUrl;
            processedPolicy.policyNumber = policyNumber;
            processedPolicy.remarketPolicyNumber = remarketPolicyNumber;
            
            return processedPolicy;
        });
    }

    get actionMap() {
        return {
            'Pending Cancellation': [
                { label: 'Reinstate', eventName: 'reinstate' },
                { label: 'Mark as Lost', eventName: 'markaslost' },
                { label: 'Explore Markets', eventName: 'exploremarket' }
            ],
            'Cancelled': [
                { label: 'Reinstate', eventName: 'reinstate' },
                { label: 'Mark as Lost', eventName: 'markaslost' },
                { label: 'Explore Markets', eventName: 'exploremarket' }
            ],
            'Flat Cancelled': [
                { label: 'Mark as Lost', eventName: 'markaslost' },
                { label: 'Explore Markets', eventName: 'exploremarket' }
            ]
        };
    }

    get defaultActions() {
        return [
            { label: 'Explore Markets', eventName: 'exploremarket' }
        ];
    }

    getNextBestActionsForPolicy(policy) {
        const status = policy.VRNA__Status__c;
        return this.actionMap[status] || this.defaultActions;
    }

    getCarrierAvailabilityActionsForPolicy(policy) {
        // Legacy method - keeping for backward compatibility
        return this.getNextBestActionsForPolicy(policy);
    }

    handleRowAction(event) {
        this.actionRow = event.detail.row;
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
            case 'exploremarket':
                this.handleExploreMarket(rowId);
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
        this.selectedPolicies = policy ? [policy] : [];
        this.modals.markAsLost = true;
    }

    handleCloseMarkAsLostModal() {
        this.modals.markAsLost = false;
        this.selectedPolicies = []; // Clear selected policies
    }

    handleMarkAsLost() {
        this.showToast('Success', 'Policy marked as lost successfully.', 'success');
        this.handleCloseMarkAsLostModal();
    }

    handleExploreMarket(rowId) {
        this.actionRow = this.processedPolicies.find(policy => policy.Id === rowId);
        this.isExploreMarketsOpen = true;
    }

    handleCloseExploreMarketsModal() {
        this.isExploreMarketsOpen = false;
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
}


