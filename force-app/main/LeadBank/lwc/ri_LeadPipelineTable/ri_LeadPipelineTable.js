import { LightningElement, api, track } from 'lwc';

// Admin Unassigned View Columns
const ADMIN_UNASSIGNED_COLUMNS = [
    {
        label: 'Tag',
        fieldName: 'leadBankTag',
        type: 'customTag',
        initialWidth: 130,
        sortable: false,
        typeAttributes: {
            tagValue: { fieldName: 'leadBankTag' }
        }
    },
    {
        label: 'Policy',
        fieldName: 'policyUrl',
        type: 'url',
        initialWidth: 150,
        sortable: false,
        typeAttributes: {
            label: { fieldName: 'Name' },
            target: '_blank'
        }
    },
    {
        label: 'Department',
        fieldName: 'department',
        type: 'text',
        initialWidth: 130,
        sortable: false,
        cellAttributes: { alignment: 'left' }
    },
    { label: 'Risk State', fieldName: 'riskState', type: 'text', sortable: false },
    { label: 'Effective Date', fieldName: 'Effective_Date__c', type: 'date', sortable: true },
    { label: 'Email', fieldName: 'email', type: 'email', sortable: false },
    { label: 'Phone', fieldName: 'phone', type: 'phone', sortable: false },
    { 
        label: 'Target Premium', 
        fieldName: 'targetPremium', 
        type: 'currency', 
        sortable: true, 
        typeAttributes: { currencyCode: 'USD' }, 
        cellAttributes: { alignment: 'right' }
    },
    { label: 'Added Date', fieldName: 'createdDate', type: 'date', sortable: true },
    { label: 'Source', fieldName: 'ReferralSource', type: 'text', sortable: false },
    { label: 'Status', fieldName: 'Status__c', type: 'text', sortable: false },
    { label: 'Owner', fieldName: 'ownerName', type: 'text', sortable: false },
    { 
        label: 'Actions', 
        type: 'customAction', 
        fixedWidth: 100, 
        sortable: false, 
        typeAttributes: { 
            rowId: { fieldName: 'Id' }, 
            actionButtons: { fieldName: 'actionButtons' } 
        } 
    }
];

// Admin Assigned View Columns
const ADMIN_ASSIGNED_COLUMNS = [
    {
        label: 'Tag',
        fieldName: 'leadBankTag',
        type: 'customTag',
        initialWidth: 130,
        sortable: false,
        typeAttributes: {
            tagValue: { fieldName: 'leadBankTag' }
        }
    },
    {
        label: 'Policy',
        fieldName: 'policyUrl',
        type: 'url',
        initialWidth: 150,
        sortable: false,
        typeAttributes: {
            label: { fieldName: 'Name' },
            target: '_blank'
        }
    },
    {
        label: 'Department',
        fieldName: 'department',
        type: 'text',
        initialWidth: 130,
        sortable: false,
        cellAttributes: { alignment: 'left' }
    },
    { label: 'Risk State', fieldName: 'riskState', type: 'text', sortable: false },
    { label: 'Effective Date', fieldName: 'Effective_Date__c', type: 'date', sortable: true },
    { label: 'Email', fieldName: 'email', type: 'email', sortable: false },
    { label: 'Phone', fieldName: 'phone', type: 'phone', sortable: false },
    { 
        label: 'Target Premium', 
        fieldName: 'targetPremium', 
        type: 'currency', 
        sortable: true, 
        typeAttributes: { currencyCode: 'USD' }, 
        cellAttributes: { alignment: 'right' }
    },
    { label: 'Added Date', fieldName: 'createdDate', type: 'date', sortable: true },
    { label: 'Source', fieldName: 'ReferralSource', type: 'text', sortable: false },
    { label: 'Status', fieldName: 'Status__c', type: 'text', sortable: false },
    {
        label: 'Lead Status',
        fieldName: 'isClaimed',
        type: 'customStatus',
        initialWidth: 150,
        sortable: false,
        typeAttributes: {
            isClaimed: { fieldName: 'isClaimed' },
            claimDate: { fieldName: 'claimDate' }
        }
    },
    { label: 'Owner', fieldName: 'ownerName', type: 'text', sortable: false },
    { label: 'Assigned To', fieldName: 'assignedToName', type: 'text', sortable: false },
    {
        label: 'Assigned Window',
        fieldName: 'assignedWindow',
        type: 'date',
        sortable: false,
        initialWidth: 130
    },
    { 
        label: 'Actions', 
        type: 'customAction', 
        fixedWidth: 100, 
        sortable: false, 
        typeAttributes: { 
            rowId: { fieldName: 'Id' }, 
            actionButtons: { fieldName: 'actionButtons' } 
        } 
    }
];

// User (Non-Admin) Assigned View Columns
const USER_ASSIGNED_COLUMNS = [
    {
        label: 'Tag',
        fieldName: 'leadBankTag',
        type: 'customTag',
        initialWidth: 130,
        sortable: false,
        typeAttributes: {
            tagValue: { fieldName: 'leadBankTag' }
        }
    },
    {
        label: 'Policy Type',
        fieldName: 'policyType',
        type: 'text',
        sortable: false
    },
    {
        label: 'Department',
        fieldName: 'department',
        type: 'text',
        initialWidth: 130,
        sortable: false,
        cellAttributes: { alignment: 'left' }
    },
    { label: 'Risk State', fieldName: 'riskState', type: 'text', sortable: false },
    { label: 'Effective Date', fieldName: 'Effective_Date__c', type: 'date', sortable: true },
    { 
        label: 'Target Premium', 
        fieldName: 'targetPremium', 
        type: 'currency', 
        sortable: true, 
        typeAttributes: { currencyCode: 'USD' }, 
        cellAttributes: { alignment: 'right' }
    },
    {
        label: 'Assigned Window',
        fieldName: 'assignedWindow',
        type: 'date',
        sortable: false,
        initialWidth: 130
    },
    { 
        label: 'Actions', 
        type: 'customAction', 
        fixedWidth: 100, 
        sortable: false, 
        typeAttributes: { 
            rowId: { fieldName: 'Id' }, 
            actionButtons: { fieldName: 'actionButtons' } 
        } 
    }
];

// User (Non-Admin) Claimed View Columns
const USER_CLAIMED_COLUMNS = [
    {
        label: 'Tag',
        fieldName: 'leadBankTag',
        type: 'customTag',
        initialWidth: 130,
        sortable: false,
        typeAttributes: {
            tagValue: { fieldName: 'leadBankTag' }
        }
    },
    {
        label: 'Policy',
        fieldName: 'policyUrl',
        type: 'url',
        initialWidth: 150,
        sortable: false,
        typeAttributes: {
            label: { fieldName: 'Name' },
            target: '_blank'
        }
    },
    {
        label: 'Department',
        fieldName: 'department',
        type: 'text',
        initialWidth: 130,
        sortable: false,
        cellAttributes: { alignment: 'left' }
    },
    { label: 'Risk State', fieldName: 'riskState', type: 'text', sortable: false },
    { label: 'Effective Date', fieldName: 'Effective_Date__c', type: 'date', sortable: true },
    { label: 'Email', fieldName: 'email', type: 'email', sortable: false },
    { label: 'Phone', fieldName: 'phone', type: 'phone', sortable: false },
    { 
        label: 'Target Premium', 
        fieldName: 'targetPremium', 
        type: 'currency', 
        sortable: true, 
        typeAttributes: { currencyCode: 'USD' }, 
        cellAttributes: { alignment: 'right' }
    },
    // Added Date hidden for non-admin claimed view
    { label: 'Source', fieldName: 'ReferralSource', type: 'text', sortable: false },
    { label: 'Status', fieldName: 'Status__c', type: 'text', sortable: false },
    { 
        label: 'Actions', 
        type: 'customAction', 
        fixedWidth: 100, 
        sortable: false, 
        typeAttributes: { 
            rowId: { fieldName: 'Id' }, 
            actionButtons: { fieldName: 'actionButtons' } 
        } 
    }
];


export default class Ri_LeadPipelineTable extends LightningElement {

    @api isLeadAdmin;
    @api showCategory;
    @api policies;
    @api loading;
    @api pageSize;
    @api pageNumber;
    @api totalCount;

    @api sortedBy;
    @api sortedDirection;

    get totalPages() {
        return Math.ceil(this.totalCount / this.pageSize);
    }

    get hasTable() {
        return this.policies && this.policies.length > 0;
    }

    get isPreviousPageDisabled() {
        return this.pageNumber <= 1 || this.loading;
    }

    get isNextPageDisabled() {
        return this.pageNumber >= this.totalPages || this.loading;
    }

    handlePreviousPage() {
        this.dispatchEvent(new CustomEvent('itempagenavigate', {
            detail: { 
                category: this.showCategory,
                method: 'previousPage'
            }
        }));
    }

    handleNextPage() {
        this.dispatchEvent(new CustomEvent('itempagenavigate', {
            detail: { 
                category: this.showCategory,
                method: 'nextPage'
            }
        }));
    }

    get columns() {
        const columnMap = {
            'true-partial': ADMIN_UNASSIGNED_COLUMNS,
            'true-full': ADMIN_ASSIGNED_COLUMNS,
            'false-partial': USER_ASSIGNED_COLUMNS,
            'false-full': USER_CLAIMED_COLUMNS
        };
        
        return columnMap[`${this.isLeadAdmin}-${this.showCategory}`];
    }

    // NEW: Process policies with action buttons
    get processedPolicies() {
        if (!this.policies || this.policies.length === 0) {
            return [];
        }
        
        return this.policies.map(lead => ({
            ...lead,
            actionButtons: this.getActionButtons(lead)
        }));
    }

    // NEW: Determine category from showCategory + isLeadAdmin
    get currentCategory() {
        if (this.isLeadAdmin) {
            return this.showCategory === 'partial' ? 'unassigned' : 'assigned';
        } else {
            return this.showCategory === 'partial' ? 'assigned' : 'claimed';
        }
    }

    handleSort(event) {
        const { fieldName, sortDirection } = event.detail;
        this.sortedBy = fieldName;
        this.sortedDirection = sortDirection;

        const fieldMapping = {
            'targetPremium': 'VRNA__Target_Premium__c',
            'createdDate': 'CreatedDate',
            'Effective_Date__c': 'VRNA__Effective_Date__c',
        };

        const mappedField = fieldMapping[fieldName] || fieldName;

        this.dispatchEvent(new CustomEvent('sortchange', {
            bubbles: true,
            composed: true,
            detail: {
                sortBy: mappedField,
                sortDirection: sortDirection
            }
        }));
    }

    // MOVED: getActionButtons method
    getActionButtons(lead) {
        const buttons = [];
        const category = this.currentCategory;
        
        if (this.isLeadAdmin) {
            // Lead Admin: Show "Assign" button for unassigned leads
            if (category === 'unassigned') {
                buttons.push({
                    label: 'Assign',
                    eventName: 'assign'
                });
            } else if (category === 'assigned') {
                // In "Assigned" view: Check if lead is claimed
                if (lead.isClaimed) {
                    // If claimed, show "View" button instead of "Re-Assign"
                    buttons.push({
                        label: 'View',
                        eventName: 'view'
                    });
                } else {
                    // If not claimed, show "Re-Assign" button
                    buttons.push({
                        label: 'Re-Assign',
                        eventName: 're-assign'
                    });
                }
            }
        } else {
            // Producer view
            if (category === 'assigned') {
                // In "Assigned" view: Show "Claim" button for all leads
                buttons.push({
                    label: 'Claim',
                    eventName: 'claim'
                });
            } else if (category === 'claimed') {
                // In "Claimed" view: Show "View" button for all leads
                buttons.push({
                    label: 'View',
                    eventName: 'view'
                });
            }
        }
        
        return buttons;
    }

}