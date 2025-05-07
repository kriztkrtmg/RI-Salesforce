import { LightningElement, api, track } from 'lwc';

export default class CancellationPipelineFilters extends LightningElement {
    @api filters;
    @api activeFilterSections = []; // Controlled by parent component
    @track localFilters = {};

    // Define options directly in the component
    lobOptions = [
        { label: 'Personal', value: 'Personal' },
        { label: 'Commercial', value: 'Commercial' },
        { label: 'Trucking', value: 'Trucking' },
        { label: 'Benefits', value: 'Benefits' }
    ];
    
    statusOptions = [
        { label: 'Pending Cancellation', value: 'Pending Cancellation' },
        { label: 'Save Pending Cancellation', value: 'Save Pending Cancellation' },
        { label: 'Cancelled', value: 'Cancelled' }
       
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
    
    @api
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
                initialPremiumMaximumFilter: this.filters.initialPremiumMaximumFilter || '',
                cancellationDateFromFilter: this.filters.cancellationDateFromFilter || '',
                cancellationDateToFilter: this.filters.cancellationDateToFilter || ''
            };
            console.log('Local filters reset in filter component:', JSON.stringify(this.localFilters));
        }
    }
    
    // Single handler for all filter changes
    handleFilterChange(event) {
        const fieldName = event.target.name || event.target.dataset.field;
        let fieldValue = event.target.value;
        
        // Special handling for dual-listbox components
        if (event.detail && (fieldName === 'lobFilter' || fieldName === 'statusFilter')) {
            fieldValue = event.detail.value;
        }
        
        // Update the local filter value
        if (fieldName) {
            this.localFilters[fieldName] = fieldValue;
        }
    }
    
    handleApplyFilters() {
        // Add console log to debug filter values
        console.log('Applying filters:', JSON.stringify(this.localFilters));
        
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
            initialPremiumMaximumFilter: '',
            cancellationDateFromFilter: '',
            cancellationDateToFilter: ''
        };
        
        // Log reset filter values
        console.log('Reset filters:', JSON.stringify(this.localFilters));
        
        // Make sure to call handleApplyFilters to dispatch the event with reset values
        this.handleApplyFilters();
    }
}