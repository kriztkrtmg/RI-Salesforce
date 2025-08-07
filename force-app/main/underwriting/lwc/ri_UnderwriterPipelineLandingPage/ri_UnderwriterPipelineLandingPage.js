/**
 * @description       : Landing page for underwriter pipeline with quick filters and data table
 * @author            : Navdisha Batra
 * @group             : Underwriter Pipeline
 * @accessibility     : VRNA-7380 - Converted interactive span elements to semantic button elements for better accessibility and keyboard support
 * @business-logic    : VRNA-7374 - Enhanced ownership filtering logic for status pill visibility
 */
import {
    LightningElement,
    track
} from 'lwc';
import getUnderwriterPipelineData from '@salesforce/apex/RI_UnderwriterPipelineController.getUnderwriterPipelineData';
import getUnderwriterPipelineCounts from '@salesforce/apex/RI_UnderwriterPipelineController.getUnderwriterPipelineCounts';
import {
    ShowToastEvent
} from 'lightning/platformShowToastEvent';
import {
    NavigationMixin
} from 'lightning/navigation';
import USER_ID from '@salesforce/user/Id';

const STATUS_OPTIONS = [{
        label: 'Submitted',
        value: 'Submitted',
        bg: '#c8f7c5',
        color: '#218c5a'
    },
    {
        label: 'Needs Info',
        value: 'Needs Info',
        bg: '#ffd600',
        color: '#795548'
    },
    {
        label: 'Decision Pending',
        value: 'Decision Pending',
        bg: '#ffe0b2',
        color: '#b26a00'
    },
    {
        label: 'Closed',
        value: 'Closed',
        bg: '#eceff1',
        color: '#263238'
    },
    {
        label: 'In Progress',
        value: 'In Progress',
        bg: '#a1d2fa',
        color: '#0056b3'
    },
    {
        label: 'Quoted',
        value: 'Quoted',
        bg: '#a8e8d4',
        color: '#218c5a'
    },
    {
        label: 'Declined',
        value: 'Declined',
        bg: '#ffcdd2',
        color: '#b71c1c'
    }
];

export default class Ri_UnderwriterPipelineLandingPage extends NavigationMixin(LightningElement) {
    @track submissions = [];
    @track summary = {};
    @track loading = false;
    @track error = null;
    @track filters = {
        ownership: '', // 'myQueue', 'unclaimed', or '' for all records
        statuses: [],
        search: ''
    };
    @track currentUserId = USER_ID;
    @track showFilters = true;
    @track showClaimModal = false;
    @track claimRecordId = null;
    @track searchDebounceTimeout = null; // Debounce timeout for search

    get statusOptions() {
        return STATUS_OPTIONS;
    }

    get ownershipOptions() {
        return [{
                label: 'All',
                value: '',
                bg: '#f5f7fa',
                color: '#333333'
            },
            {
                label: 'In My Queue',
                value: 'myQueue',
                bg: '#a1d2fa',
                color: '#0056b3'
            },
            {
                label: 'Unclaimed',
                value: 'unclaimed',
                bg: '#c8f7c5',
                color: '#218c5a'
            }
        ];
    }

    get ownershipOptionsWithSelection() {
        return this.ownershipOptions.map(opt => ({
            ...opt,
            isSelected: opt.value === this.filters.ownership,
            dynamicClass: this.getOwnershipClass(opt.value, opt.value === this.filters.ownership)
        }));
    }
    get statusOptionsWithSelection() {
        // VRNA-7374: Filter status options based on ownership selection
        let filteredOptions = this.statusOptions;

        if (this.filters.ownership === 'myQueue') {
            // "In My Queue" - hide "Submitted" status (all claimed submissions have status other than "Submitted")
            filteredOptions = this.statusOptions.filter(opt => opt.value !== 'Submitted');
        } else if (this.filters.ownership === 'unclaimed') {
            // "Unclaimed" - show only "Submitted" status (all unclaimed requests are only in "Submitted" state)
            filteredOptions = this.statusOptions.filter(opt => opt.value === 'Submitted');
        }
        // If ownership is blank, show all status options (default behavior)

        return filteredOptions.map(opt => ({
            ...opt,
            isSelected: this.filters.statuses.includes(opt.value),
            dynamicClass: this.getStatusClass(opt.value, this.filters.statuses.includes(opt.value))
        }));
    }

    get statusOptionsFirstRow() {
        const filteredOptions = this.statusOptionsWithSelection;
        return filteredOptions.slice(0, 4);
    }

    get statusOptionsSecondRow() {
        const filteredOptions = this.statusOptionsWithSelection;
        return filteredOptions.slice(4);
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

    get columns() {
        return [{
                label: 'Policy Name',
                fieldName: 'policyName',
                type: 'text'
            },
            {
                label: 'Status',
                fieldName: 'Status__c',
                type: 'text',
                cellAttributes: {
                    class: {
                        fieldName: 'statusClass'
                    }
                }
            },
            {
                label: 'Submission Reason',
                fieldName: 'Reason_for_Submitting_to_Underwriter__c',
                type: 'text'
            },
            {
                label: 'Estimated Premium',
                fieldName: 'estimatedPremium',
                type: 'currency',
                typeAttributes: {
                    currencyCode: 'USD'
                },
                cellAttributes: {
                    alignment: 'left'
                }
            },
            {
                label: 'Effective Date',
                fieldName: 'Effective_Date__c',
                type: 'date'
            },
            {
                label: 'Expiration Date',
                fieldName: 'expirationDate',
                type: 'date'
            },
            {
                label: 'Submitter',
                fieldName: 'submitterName',
                type: 'text'
            },
            {
                label: 'Owner Name',
                fieldName: 'ownerName',
                type: 'text'
            },
            {
                label: 'Actions',
                type: 'customAction',
                typeAttributes: {
                    rowId: {
                        fieldName: 'Id'
                    },
                    actionLabel: {
                        fieldName: 'actionLabel'
                    }
                }
            }
        ];
    }

    get toggleFiltersLabel() {
        return this.showFilters ? 'Hide Filters' : 'Show Filters';
    }

    get tableHeightClass() {
        return `table-container ${this.showFilters ? 'filters-open' : 'filters-closed'}`;
    }

    connectedCallback() {
        this.initData();
    }


    async initData() {
        this.loading = true;
        try {
            await Promise.all([
                this.loadData(),
                this.loadCounts()
            ]);
        } finally {
            this.loading = false;
        }
    }

    async loadData() {
        this.error = null;
        try {
            const params = {
                searchTerm: this.filters.search,
                ownership: this.filters.ownership,
                statuses: this.filters.statuses
            };
            console.log('refetching data', JSON.stringify(params));
            const data = await getUnderwriterPipelineData({
                params: params
            });
            console.log('data fetched', JSON.stringify(data));
            this.submissions = data.map(row => {
                return {
                    ...row,
                    statusClass: this.getStatusClass(row.Status__c),
                    actionLabel: this.getActionLabel(row),
                    actionDisabled: false
                };
            });
        } catch (e) {
            this.error = e.body ? e.body.message : e.message;
            this.showToast('Error', this.error, 'error');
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
            case 'Submitted':
                return 'pill-status-submitted';
            case 'In Progress':
                return 'pill-status-in-progress';
            case 'Needs Info':
                return 'pill-status-needs-info';
            case 'Quoted':
                return 'pill-status-quoted';
            case 'Decision Pending':
                return 'pill-status-decision-pending';
            case 'Closed':
                return 'pill-status-closed';
            case 'Declined':
                return 'pill-status-declined';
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
            case 'myQueue':
                return 'pill-ownership-my-queue';
            case 'unclaimed':
                return 'pill-ownership-unclaimed';
            default:
                return 'pill';
        }
    }

    getActionLabel(row) {
        if (row.Status__c === 'Submitted') return 'Claim';
        if (['Bound / Closed', 'No Quote / Closed', 'Rejected'].includes(row.Status__c)) return 'View';
        return 'Resume';
    }

    handleOwnershipFilter(event) {
        const value = event.target.dataset.value;
        if (value !== undefined && value !== this.filters.ownership) {
            this.filters.ownership = value;
            // VRNA-7374: Clear status filters when ownership changes since available status options will change
            this.filters.statuses = [];
            this.initData();
        }
    }

    handleStatusFilter(event) {
        const value = event.target.dataset.value;
        if (this.filters.statuses.includes(value)) {
            this.filters.statuses = this.filters.statuses.filter(s => s !== value);
        } else {
            this.filters.statuses = [...this.filters.statuses, value];
        }
        this.initData();
    }

    handleSearch(event) {
        const value = event.target.value;
        this.filters.search = value;
        if (this.searchDebounceTimeout) {
            clearTimeout(this.searchDebounceTimeout);
        }
        this.searchDebounceTimeout = setTimeout(() => {
            this.initData();
            this.searchDebounceTimeout = null;
        }, 300);
    }

    handleCustomActionClick(event) {
        const {
            label,
            rowId
        } = event.detail;
        if (label === 'Claim') {
            this.claimRecordId = rowId;
            this.showClaimModal = true;
        } else {
            this.navigateToRecord(rowId);
        }
    }

    // async claimSubmission(submissionId) {
    //     this.loading = true;
    //     try {
    //         await claimSubmission({
    //             submissionId
    //         });
    //         this.showToast('Success', 'Submission claimed!', 'success');
    //         this.loadData();
    //         this.loadCounts();
    //     } catch (e) {
    //         this.showToast('Error', e.body ? e.body.message : e.message, 'error');
    //     } finally {
    //         this.loading = false;
    //     }
    // }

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
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant
        }));
    }

    handleToggleFilters() {
        this.showFilters = !this.showFilters;
    }

    handleCloseClaimModal() {
        this.showClaimModal = false;
        this.claimRecordId = null;
    }

    async handleClaimSuccess(event) {
        event.preventDefault();
        console.log('handleClaimSuccess called', event.detail);

        // Close the modal
        this.showClaimModal = false;
        this.claimRecordId = null;

        // Reload data to show updated information
        console.log('Reloading data...');
        await this.initData();
        // Show success toast
        this.showToast('Success', 'Submission claimed successfully!', 'success');

        console.log('handleClaimSuccess completed');
    }
}