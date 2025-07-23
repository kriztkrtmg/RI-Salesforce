import { LightningElement, track } from 'lwc';
import getUnderwriterPipelineData from '@salesforce/apex/UnderwriterPipelineController.getUnderwriterPipelineData';
import getUnderwriterPipelineCounts from '@salesforce/apex/UnderwriterPipelineController.getUnderwriterPipelineCounts';
import claimSubmission from '@salesforce/apex/UnderwriterPipelineController.claimSubmission';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import USER_ID from '@salesforce/user/Id';

const STATUS_OPTIONS = [
    { label: 'Submitted', value: 'Submitted', bg: '#c8f7c5', color: '#218c5a' },
    { label: 'Needs Info', value: 'Needs Info', bg: '#ffd600', color: '#795548' },
    { label: 'Decision Pending', value: 'Decision Pending', bg: '#ffe0b2', color: '#b26a00' },
    { label: 'Closed', value: 'Closed', bg: '#eceff1', color: '#263238' },
    { label: 'In Progress', value: 'In Progress', bg: '#a1d2fa', color: '#0056b3' },
    { label: 'Quoted', value: 'Quoted', bg: '#a8e8d4', color: '#218c5a' },
    { label: 'Declined', value: 'Declined', bg: '#ffcdd2', color: '#b71c1c' }
];

export default class Ri_UnderwriterPipelineLandingPage extends NavigationMixin(LightningElement) {
    @track submissions = [];
    @track summary = {};
    @track loading = false;
    @track error = null;
    @track filters = {
        ownership: 'myQueue', // 'myQueue' or 'unclaimed'
        statuses: [],
        search: ''
    };
    @track selectedRows = [];
    currentUserId = USER_ID;
    showFilters = true;
    showClaimModal = false;
    claimRecordId = null;

    get statusOptions() {
        return STATUS_OPTIONS;
    }

    get ownershipOptions() {
        return [
            { label: 'In My Queue', value: 'myQueue', bg: '#a1d2fa', color: '#0056b3' },
            { label: 'Unclaimed', value: 'unclaimed', bg: '#c8f7c5', color: '#218c5a' }
        ];
    }

    get ownershipOptionsWithSelection() {
        return this.ownershipOptions.map(opt => ({
            ...opt,
            isSelected: opt.value === this.filters.ownership
        }));
    }
    get statusOptionsWithSelection() {
        return this.statusOptions.map(opt => ({
            ...opt,
            isSelected: this.filters.statuses.includes(opt.value)
        }));
    }

    get statusOptionsFirstRow() {
        return this.statusOptionsWithSelection.slice(0, 4);
    }
    get statusOptionsSecondRow() {
        return this.statusOptionsWithSelection.slice(4);
    }

    get collapsibleSectionClass() {
        return 'collapsible-section' + (this.showFilters ? ' open' : '');
    }

    get columns() {
        return [
            { label: 'Policy Name', fieldName: 'policyName', type: 'text' },
            { label: 'Status', fieldName: 'Status__c', type: 'text', cellAttributes: { class: { fieldName: 'statusClass' } } },
            { label: 'Submission Reason', fieldName: 'Reason_for_Submitting_to_Underwriter__c', type: 'text' },
            { label: 'Estimated Premium', fieldName: 'estimatedPremium', type: 'currency', typeAttributes: { currencyCode: 'USD' } },
            { label: 'Effective Date', fieldName: 'Effective_Date__c', type: 'date' },
            { label: 'Expiration Date', fieldName: 'expirationDate', type: 'date' },
            { label: 'Submitter', fieldName: 'submitterName', type: 'text' },
            { label: 'Owner Name', fieldName: 'ownerName', type: 'text' },
            {
                label: 'Actions',
                type: 'button',
                typeAttributes: {
                    label: { fieldName: 'actionLabel' },
                    name: 'rowAction',
                    variant: 'brand',
                    disabled: { fieldName: 'actionDisabled' }
                }
            }
        ];
    }

    get toggleFiltersLabel() {
        return this.showFilters ? 'Hide Filters' : 'Show Filters';
    }

    connectedCallback() {
        this.loadData();
        this.loadCounts();
    }

    async loadData() {
        this.loading = true;
        this.error = null;
        try {
            const data = await getUnderwriterPipelineData({
                searchTerm: this.filters.search,
                ownership: this.filters.ownership,
                statuses: this.filters.statuses
            });
            this.submissions = data.map(row => ({
                ...row,
                statusClass: this.getStatusClass(row.Status__c),
                actionLabel: this.getActionLabel(row),
                actionDisabled: false
            }));
            this.submissions.forEach((submission, idx) => {
                console.log(`Submission[${idx}]:`);
                console.log('  Policy Name:', submission.policyName);
                console.log('  Status:', submission.Status__c);
                console.log('  Submission Reason:', submission.Reason_for_Submitting_to_Underwriter__c);
                console.log('  Estimated Premium:', submission.estimatedPremium);
                console.log('  Effective Date:', submission.Effective_Date__c);
                console.log('  Expiration Date:', submission.expirationDate);
                console.log('  Submitter:', submission.submitterName);
                console.log('  Owner:', submission.ownerName);
                console.log('  Action Label:', submission.actionLabel);
                console.log('  Status Class:', submission.statusClass);
            });
        } catch (e) {
            this.error = e.body ? e.body.message : e.message;
        } finally {
            this.loading = false;
        }
    }

    async loadCounts() {
        try {
            this.summary = await getUnderwriterPipelineCounts();
        } catch (e) {
            this.summary = {};
        }
    }

    getStatusClass(status) {
        const opt = STATUS_OPTIONS.find(o => o.value === status);
        return opt ? `custom-status-pill` : '';
    }

    getActionLabel(row) {
        if (row.Status__c === 'Submitted' && !row.Owner_Name__c) return 'Claim';
        if (['Bound / Closed', 'No Quote / Closed', 'Rejected'].includes(row.Status__c)) return 'View';
        return 'Resume';
    }

    handleOwnershipFilter(event) {
        const value = event.target.dataset.value;
        if (value && value !== this.filters.ownership) {
            this.filters.ownership = value;
            this.loadData();
            this.loadCounts();
        }
    }

    handleStatusFilter(event) {
        const value = event.target.dataset.value;
        if (this.filters.statuses.includes(value)) {
            this.filters.statuses = this.filters.statuses.filter(s => s !== value);
        } else {
            this.filters.statuses = [...this.filters.statuses, value];
        }
        this.loadData();
        this.loadCounts();
    }

    handleSearch(event) {
        this.filters.search = event.target.value;
        this.loadData();
    }

    handleRowAction(event) {
        const row = event.detail.row;
        const label = row.actionLabel;
        if (label === 'Claim') {
            this.claimRecordId = row.Id;
            this.showClaimModal = true;
        } else {
            this.navigateToRecord(row.Id);
        }
    }

    async claimSubmission(submissionId) {
        this.loading = true;
        try {
            await claimSubmission({ submissionId });
            this.showToast('Success', 'Submission claimed!', 'success');
            this.loadData();
            this.loadCounts();
        } catch (e) {
            this.showToast('Error', e.body ? e.body.message : e.message, 'error');
        } finally {
            this.loading = false;
        }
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
}