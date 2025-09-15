/**
 * @description       : Landing page for underwriter pipeline with quick filters and data table
 * @author            : Navdisha Batra
 * @group             : Underwriter Pipeline
 * @accessibility     : VRNA-7380 - Converted interactive span elements to semantic button elements for better accessibility and keyboard support
 * @business-logic    : VRNA-7374 - Enhanced ownership filtering logic for status pill visibility
 */
import { LightningElement, track } from 'lwc';
import getUnderwriterPipelineData from '@salesforce/apex/RI_UnderwriterPipelineController.getUnderwriterPipelineData';
import getUnderwriterPipelineCounts from '@salesforce/apex/RI_UnderwriterPipelineController.getUnderwriterPipelineCounts';
import checkUWAdminAccess from '@salesforce/apex/RI_UnderwriterPipelineController.checkUWAdminAccess';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import USER_ID from '@salesforce/user/Id';

const STATUS_OPTIONS = [
    { label: 'Reviewing', value: 'Reviewing', bg: '#bbdefb', color: '#0d47a1' },
    { label: 'Needs Info', value: 'Needs Info', bg: '#e1bee7', color: '#4a148c' },
    { label: 'Quoting', value: 'Quoting', bg: '#fff3c4', color: '#856404' },
    { label: 'Presented', value: 'Presented', bg: '#f8bbd0', color: '#880e4f' },
    { label: 'Won', value: 'Won', bg: '#c8e6c9', color: '#1b5e20' },
    { label: 'Lost', value: 'Lost', bg: '#f0baba', color: '#571118' },
    { label: 'Unclaimed', value: 'Unclaimed', bg: '#ffecb3', color: '#e65100' },
];

export default class Ri_UnderwriterPipelineLandingPage extends NavigationMixin(LightningElement) {
    @track submissions = [];
    @track summary = {};
    @track loading = false;
    @track error = null;
    @track filters = {
        ownership: 'myQueue', // Will be updated after permission check
        statuses: [],
        search: ''
    };

    currentUserId = USER_ID;
    showFilters = true;
    showClaimModal = false;
    claimRecordId = null;
    searchDebounceTimeout = null; // Debounce timeout for search
    sortBy;
    sortDirection;
    
    get statusOptions() {
        return STATUS_OPTIONS;
    }

    get ownershipOptions() {
        const baseOptions = [
            { label: 'Claimed', value: 'myQueue', bg: '#c8e6c9', color: '#1b5e20' },
            { label: 'Unclaimed', value: 'unclaimed', bg: '#e1bee7', color: '#4a148c' }
        ];
        
        // Add "All" option for UW Admins
        if (this.hasUWAdminAccess) {
            baseOptions.unshift({ label: 'All', value: 'all', bg: '#bbdefb', color: '#0d47a1' });
        }
        
        return baseOptions;
    }

    get ownershipOptionsWithSelection() {
        return this.ownershipOptions.map(opt => ({
            ...opt,
            isSelected: opt.value === this.filters.ownership,
            dynamicClass: this.getOwnershipClass(opt.value, opt.value === this.filters.ownership),
            count: this.getOwnershipCount(opt.value)
        }));
    }
    
    get statusOptionsWithSelection() {
        // VRNA-7374: Filter status options based on ownership selection
        let filteredOptions = this.statusOptions;
        
        if (this.filters.ownership === 'all') {
            // "All" - show all statuses including "Unclaimed" for UW Admins
            filteredOptions = this.statusOptions;
        } else if (this.filters.ownership === 'myQueue') {
            // "In My Queue" - show all statuses except "Unclaimed" (since these are owned by current user)
            filteredOptions = this.statusOptions.filter(opt => opt.value !== 'Unclaimed');
        } else if (this.filters.ownership === 'unclaimed') {
            // "Unclaimed" - show only "Unclaimed" status (since these are unclaimed submissions)
            const unclaimedOption = this.statusOptions.find(opt => opt.value === 'Unclaimed');
            filteredOptions = unclaimedOption ? [unclaimedOption] : [];
        } else {
            // If ownership is blank, default to 'myQueue' behavior
            filteredOptions = this.statusOptions.filter(opt => opt.value !== 'Unclaimed');
        }
        
        return filteredOptions.map(opt => ({
            ...opt,
            isSelected: this.filters.statuses.includes(opt.value),
            dynamicClass: this.getStatusClass(opt.value, this.filters.statuses.includes(opt.value)),
            count: this.getStatusCount(opt.value)
        }));
    }

    get showStatusSection() {
        // VRNA-7374: Show status section only when there are status pills to display
        return this.statusOptionsWithSelection.length > 0;
    }

    get filtersString() {
        return JSON.stringify(this.filters, null, 2);
    }

    get collapsibleSectionClass() {
        return 'collapsible-section' + (this.showFilters ? ' open' : '');
    }

    get tableHeightClass() {
        return `table-container ${this.showFilters ? 'filters-open' : 'filters-closed'}`;
    }

    get columns() {
        return [
            { label: 'Account', fieldName: 'accountName', type: 'text', sortable: true },
            { label: 'Policy', fieldName: 'policyName', type: 'text', sortable: true },
            { label: 'Status', fieldName: 'Status__c', type: 'text', sortable: true, cellAttributes: { class: { fieldName: 'statusClass' } } },
            { label: 'LOB', fieldName: 'lob', type: 'text', sortable: true },
            { label: 'Industry', fieldName: 'industry', type: 'text', sortable: true },
            { label: 'Risk State', fieldName: 'riskState', type: 'text', sortable: true },
            { label: 'Target Premium', fieldName: 'targetPremium', type: 'currency', sortable: true, typeAttributes: { currencyCode: 'USD' }, cellAttributes: { alignment: 'left', class: 'target-premium-cell' } },
            { label: 'Effective Date', fieldName: 'Effective_Date__c', type: 'date', sortable: true },
            { label: 'Submitter', fieldName: 'submitterName', type: 'text', sortable: true },
            { label: 'Owner Name', fieldName: 'ownerName', type: 'text', sortable: true },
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
    }

    get toggleFiltersLabel() {
        return this.showFilters ? 'Hide Filters' : 'Show Filters';
    }

    get toggleFiltersIconName() {
        return this.showFilters ? 'utility:chevronup' : 'utility:chevrondown';
    }

    get actionMap() {
        return {
            'Unclaimed': [
                { label: 'Claim', eventName: 'claim' }
            ],
            'Reviewing': [
                { label: 'Resume', eventName: 'resume' }
            ],
            'Needs Info': [
                { label: 'Resume', eventName: 'resume' }
            ],
            'Quoting': [
                { label: 'Resume', eventName: 'resume' }
            ],
            'Presented': [
                { label: 'Resume', eventName: 'resume' }
            ],
            'Won': [
                { label: 'View', eventName: 'view' }
            ],
            'Lost': [
                { label: 'View', eventName: 'view' }
            ]
        };
    }

    get defaultActions() {
        return [
            { label: 'Resume', eventName: 'resume' }
        ];
    }

    getActionButtons(status) {
        return this.actionMap[status] || this.defaultActions;
    }

    async connectedCallback() {
        try {
            // Check UW Admin Access permission
            this.hasUWAdminAccess = await checkUWAdminAccess();
            
            // Set default ownership based on permission
            if (this.hasUWAdminAccess) {
                this.filters.ownership = 'all';
            }
            
            // Debug: Log permission status
            console.log('UW Admin Access Permission:', this.hasUWAdminAccess);
            console.log('Default ownership filter:', this.filters.ownership);
            console.log('Ownership options:', this.ownershipOptions);
            
            this.loadData();
            this.loadCounts();
        } catch (error) {
            console.error('Error checking UW Admin Access:', error);
            this.hasUWAdminAccess = false;
            this.loadData();
            this.loadCounts();
        }
    }

    disconnectedCallback() {
        // No scroll handler to remove
    }

    handleScroll() {
        // No scroll handler logic
    }

    handleActionEvent(event) {
        event.stopPropagation();
        const { rowId, eventName } = event.detail;
        
        switch (eventName) {
            case 'claim':
                this.claimSubmission(rowId);
                break;
            case 'resume':
                this.navigateToRecord(rowId);
                break;
            case 'view':
                this.navigateToRecord(rowId);
                break;
            default:
                // Unknown action - no logging needed
                break;
        }
    }

    handleSort(event) {
        const { fieldName, sortDirection } = event.detail;
        this.sortBy = fieldName;
        this.sortDirection = sortDirection;
        this.sortData(fieldName, sortDirection);
    }

    sortData(fieldName, direction) {
        // Clone the data to avoid mutating the original
        const data = [...this.submissions];
        
        // Sort the data
        data.sort((a, b) => {
            let aValue = a[fieldName];
            let bValue = b[fieldName];
            
            // Handle null/undefined values
            if (aValue === null || aValue === undefined) aValue = '';
            if (bValue === null || bValue === undefined) bValue = '';
            
            // Handle currency values (remove $ and commas)
            if (typeof aValue === 'string' && aValue.includes('$')) {
                aValue = parseFloat(aValue.replace(/[$,]/g, '')) || 0;
                bValue = parseFloat(bValue.replace(/[$,]/g, '')) || 0;
            }
            
            // Handle date values
            if (aValue instanceof Date) {
                aValue = aValue.getTime();
                bValue = bValue instanceof Date ? bValue.getTime() : 0;
            }
            
            // Handle string comparison
            if (typeof aValue === 'string') {
                aValue = aValue.toLowerCase();
                bValue = bValue.toLowerCase();
            }
            
            // Compare values
            if (aValue < bValue) {
                return direction === 'asc' ? -1 : 1;
            } else if (aValue > bValue) {
                return direction === 'asc' ? 1 : -1;
            }
            return 0;
        });
        
        this.submissions = data;
    }



    async loadData() {
        this.loading = true;
        this.error = null;
        try {
            const params = {
                searchTerm: this.filters.search,
                ownership: this.filters.ownership,
                statuses: this.filters.statuses
            };
            const data = await getUnderwriterPipelineData({ params: params });
            this.submissions = data.map(row => {
                return {
                    ...row,
                    statusClass: this.getStatusClass(row.Status__c),
                    actionButtons: this.getActionButtons(row.Status__c),
                    actionDisabled: false
                };
            });
        } catch (e) {
            this.error = e.body ? e.body.message : e.message;
            this.showToast('Error', this.error, 'error');
        } finally {
            this.loading = false;
        }
    }

    async loadCounts() {
        try {
            this.summary = await getUnderwriterPipelineCounts();
        } catch (e) {
            this.summary = {};
            this.showToast('Error', e.body ? e.body.message : e.message, 'error');
        }
    }

    getStatusClass(status, isSelected) {
        if (!isSelected) {
            return 'pill-outline';
        }
        
        // Return dynamic class based on status value
        switch (status) {
            case 'Presented':
                return 'pill-status-presented';
            case 'Reviewing':
                return 'pill-status-reviewing';
            case 'Needs Info':
                return 'pill-status-needs-info';
            case 'Quoting':
                return 'pill-status-quoting';
            case 'Won':
                return 'pill-status-won';
            case 'Lost':
                return 'pill-status-lost';
            case 'Unclaimed':
                return 'pill-status-unclaimed';
            default:
                return 'pill';
        }
    }

    getOwnershipClass(ownership, isSelected) {
        if (!isSelected) {
            return 'pill-outline';
        }
        
        // Return dynamic class based on ownership value
        switch (ownership) {
            case 'all':
                return 'pill-ownership-all';
            case 'myQueue':
                return 'pill-ownership-my-queue';
            case 'unclaimed':
                return 'pill-ownership-unclaimed';
            default:
                return 'pill';
        }
    }

    handleOwnershipFilter(event) {
        // Get the value from the clicked element or its parent button
        const value = event.target.dataset.value || event.target.closest('button')?.dataset.value;
        if (value !== undefined) {
            // Toggle the ownership filter - if it's already selected, clear it
            if (this.filters.ownership === value) {
                this.filters.ownership = '';
            } else {
                this.filters.ownership = value;
            }
            // VRNA-7374: Clear status filters when ownership changes since available status options will change
            this.filters.statuses = [];
            this.loadData();
            this.loadCounts();
        }
    }

    handleStatusFilter(event) {
        // Get the value from the clicked element or its parent button
        const value = event.target.dataset.value || event.target.closest('button')?.dataset.value;
        if (value !== undefined) {
            // Toggle the status filter - if it's already selected, remove it
            if (this.filters.statuses.includes(value)) {
                this.filters.statuses = this.filters.statuses.filter(s => s !== value);
            } else {
                this.filters.statuses = [...this.filters.statuses, value];
            }
            this.loadData();
            this.loadCounts();
        }
    }

    handleSearch(event) {
        const value = event.target.value;
        this.filters.search = value;
        if (this.searchDebounceTimeout) {
            clearTimeout(this.searchDebounceTimeout);
        }
        this.searchDebounceTimeout = setTimeout(() => {
            this.loadData();
            this.loadCounts();
            this.searchDebounceTimeout = null;
        }, 300);
    }



    claimSubmission(submissionId) {
        this.claimRecordId = submissionId;
        this.showClaimModal = true;
    }

    navigateToRecord(recordId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId,
                objectApiName: 'Underwriting_Submission__c',
                actionName: 'view'
            }
        });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    handleToggleFilters() {
        this.showFilters = !this.showFilters;
    }

    handleCloseClaimModal() {
        this.showClaimModal = false;
        this.claimRecordId = null;
        this.loadData();
        this.loadCounts();
    }

    handleClaimSuccess(event) {
        console.log('handleClaimSuccess', event);
        const { recordId } = event.detail;
        
        // Close the modal
        this.showClaimModal = false;
        this.claimRecordId = null;
        
        
        // Add a small delay to ensure server processes the changes, then refresh data
        setTimeout(() => {
            // Reload data to show updated information (loadData handles loading state)
            this.loadData();
            this.loadCounts();
        }, 500);
        this.navigateToRecord(recordId);
    }

    getOwnershipCount(ownership) {
        if (!this.summary) return 0;
        
        switch (ownership) {
            case 'all':
                // Count ALL submissions (claimed + unclaimed) for UW Admins
                return (this.summary.myQueue || 0) + (this.summary.openForClaim || 0);
            case 'myQueue':
                // Count submissions owned by current user (or all claimed for UW Admins)
                return this.summary.myQueue || 0;
            case 'unclaimed':
                // Count submissions with status "Unclaimed" and Claimed__c = false
                return this.summary.openForClaim || 0;
            default:
                return this.summary.total || 0;
        }
    }
    
    getStatusCount(status) {
        if (!this.summary) return 0;
        
        switch (status) {
            case 'Reviewing':
                return this.summary.underReview || 0;
            case 'Needs Info':
                return this.summary.needsInfo || 0;
            case 'Quoting':
                return this.summary.quoting || 0;
            case 'Presented':
                return this.summary.presented || 0;
            case 'Won':
                return this.summary.won || 0;
            case 'Lost':
                return this.summary.lost || 0;
            case 'Unclaimed':
                return this.summary.openForClaim || 0;
            default:
                return 0;
        }
    }
}