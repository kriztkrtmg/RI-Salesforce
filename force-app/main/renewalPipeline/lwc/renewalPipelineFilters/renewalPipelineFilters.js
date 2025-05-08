import { LightningElement, api, track } from 'lwc';

export default class RenewalPipelineFilters extends LightningElement {
    @api filters;
    @api activeFilterSections = []; // Controlled by parent component
    @track localFilters = {};

    // Options for dual listboxes
    lobOptions = [
        { label: 'Personal', value: 'Personal' },
        { label: 'Commercial', value: 'Commercial' },
        { label: 'Trucking', value: 'Trucking' },
        { label: 'Benefits', value: 'Benefits' }
    ];

    statusOptions = [
        { label: 'New', value: 'New' },
        { label: 'Renewal', value: 'Renewal' },
        { label: 'Non-Renewed', value: 'Non-Renewed' },
        { label: 'Expired', value: 'Expired' }
    ];

    // Example static tag options — you can fetch dynamically if needed
    tagOptions = [
        { label: 'Critical', value: 'Critical' },
        { label: 'High Risk', value: 'High Risk' },
        { label: 'High Premium Value', value: 'High Premium Value' },
        { label: 'Post Expiry', value: 'Post Expiry' },
        { label: 'Cross Sell Opportunities', value: 'Cross Sell Opportunities' },
        { label: 'Expiring Soon', value: 'Expiring Soon' },
    ];

    connectedCallback() {
        this.resetLocalFilters();
    }

    handleSectionToggle(event) {
        this.dispatchEvent(new CustomEvent('activesectionschange', {
            detail: {
                activeSections: event.detail.openSections
            }
        }));
    }

    resetLocalFilters() {
        if (this.filters) {
            this.localFilters = {
                searchTerm: this.filters.searchTerm || '',
                tagFilter: [...(this.filters.tagFilter || [])],
                lobFilter: [...(this.filters.lobFilter || [])],
                statusFilter: [...(this.filters.statusFilter || [])],
                effectiveDateFromFilter: this.filters.effectiveDateFromFilter || '',
                effectiveDateToFilter: this.filters.effectiveDateToFilter || '',
                expirationDateFromFilter: this.filters.expirationDateFromFilter || '',
                expirationDateToFilter: this.filters.expirationDateToFilter || '',
                addedDateFromFilter: this.filters.addedDateFromFilter || '',
                addedDateToFilter: this.filters.addedDateToFilter || '',
                initialPremiumMinimumFilter: this.filters.initialPremiumMinimumFilter || '',
                initialPremiumMaximumFilter: this.filters.initialPremiumMaximumFilter || ''
            };
        }
    }

    handleFilterChange(event) {
        const fieldName = event.target.name || event.target.dataset.field;
        let fieldValue = event.detail?.value || event.target.value;

        // Handle dual listboxes
        if (['lobFilter', 'statusFilter', 'tagFilter'].includes(fieldName)) {
            fieldValue = [...fieldValue]; // ensure it's an array
        }

        if (fieldName) {
            this.localFilters[fieldName] = fieldValue;
        }
    }

    handleApplyFilters() {
        this.dispatchEvent(new CustomEvent('filterchange', {
            detail: this.localFilters
        }));

        // Close modal if this component is within one
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    handleResetFilters() {
        this.localFilters = {
            searchTerm: '',
            tagFilter: [],
            lobFilter: [],
            statusFilter: [],
            effectiveDateFromFilter: '',
            effectiveDateToFilter: '',
            expirationDateFromFilter: '',
            expirationDateToFilter: '',
            addedDateFromFilter: '',
            addedDateToFilter: '',
            initialPremiumMinimumFilter: '',
            initialPremiumMaximumFilter: ''
        };

        this.handleApplyFilters();
    }
}