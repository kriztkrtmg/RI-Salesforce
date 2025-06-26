import { LightningElement, api, track } from 'lwc';
export default class Ri_PartnerBankFilters extends LightningElement {
    @api filters;
    @api activeFilterSections = []; // Controlled by parent component
    @track localFilters = {};

    // Define options directly in the component
    partnerTypeOptions = [
        { label: 'Real Estate Agent', value: 'Real Estate Agent' },
        { label: 'Mortgage Broker', value: 'Mortgage Broker' },
        { label: 'Financial Advisor', value: 'Financial Advisor' },
        { label: 'Accountants', value: 'Accountants' },
        { label: 'Auto Dealer', value: 'Auto Dealer' },
        { label: 'Contractor', value: 'Contractor' },
        { label: 'Captive Agent', value: 'Captive Agent' },
        { label: 'Local Business Owner', value: 'Local Business Owner' },
        { label: 'Non-Profit Organization', value: 'Non-Profit Organization' },
        { label: 'Other', value: 'Other' }
    ];

    leadPotentialOptions = [
        { label: 'Platinum', value: 'Platinum' },
        { label: 'Gold', value: 'Gold' },
        { label: 'Silver', value: 'Silver' },
        { label: 'Bronze', value: 'Bronze' },
        { label: 'Unknown', value: 'Unknown' }
    ];

    connectedCallback() {
        // Initialize localFilters with current filter values
        this.resetLocalFilters();
    }

    handleSectionToggle(event) {
        // Dispatch event to the parent to update active sections
        const activeSectionsChangedEvent = new CustomEvent('activesectionschange', {
            detail: {
                activeSections: event.detail.openSections
            }
        });
        this.dispatchEvent(activeSectionsChangedEvent);
    }

    resetLocalFilters() {
        if (this.filters) {
            this.localFilters = {
                searchTerm: this.filters.searchTerm || '',
                partnerTypeFilter: [...(this.filters.partnerTypeFilter || [])],
                leadPotentialFilter: [...(this.filters.leadPotentialFilter || [])],
                stateFilter: this.filters.stateFilter || '',
                cityFilter: this.filters.cityFilter || '',
                zipCodeFilter: this.filters.zipCodeFilter || ''
            };
        }
    }

    // Single handler for all filter changes
    handleFilterChange(event) {
        const fieldName = event.target.name || event.target.dataset.field;
        let fieldValue = event.target.value;

        // Special handling for dual-listbox components
        if (event.detail && (fieldName === 'partnerTypeFilter')) {
            fieldValue = event.detail.value;
        }

        // Update the local filter value
        if (fieldName) {
            this.localFilters[fieldName] = fieldValue;
        }
    }

    handleApplyFilters() {
        console.log('we are at handleApplyFilters');
        console.log('the local filters are', this.localFilters);
        // Dispatch a single event with all filter changes
        const filterChangeEvent = new CustomEvent('filterchange', {
            detail: this.localFilters
        });

        this.dispatchEvent(filterChangeEvent);

        // Dispatch an event to close the modal after applying filters
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    handleResetFilters() {
        // Reset local filters to empty values
        this.localFilters = {
            searchTerm: '',
            partnerTypeFilter: [],
            leadPotentialFilter: [],
            stateFilter: '',
            cityFilter: '',
            zipCodeFilter: ''
        };
        this.handleApplyFilters();
    }
}