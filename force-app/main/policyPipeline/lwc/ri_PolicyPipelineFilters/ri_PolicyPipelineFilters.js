import { LightningElement, api, track } from 'lwc';
import createLog from '@salesforce/apex/RI_PolicyPipelineExtractor.createLog';

export default class Ri_PolicyPipelineFilters extends LightningElement {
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
        { label: 'Pre-Qualification', value: 'Pre-Qualification' },
        { label: 'Quoting', value: 'Quoting' },
        { label: 'Submission to Carrier(s)', value: 'Submission to Carrier(s)' },
        { label: 'Proposal', value: 'Proposal' },
        { label: 'Pending', value: 'Pending' },
        { label: 'Not Written (Not Sold)', value: 'Not Written (Not Sold)' }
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

       /**
     * @description Filters non-empty values and creates a log entry for filter changes
     * @param {Object} filterChanges - The filter changes to process and log
     */
       logFilterChanges(filterChanges) {
        const nonEmptyValues = {};
        Object.entries(filterChanges).forEach(([key, value]) => {
            if (Array.isArray(value) && value.length > 0) {
                nonEmptyValues[key] = value;
            } else if (typeof value === 'string' && value.trim() !== '') {
                nonEmptyValues[key] = value;
            }
        });

        const loggerDto = {
            action: 'Filter Applied',
            sObjectType: 'VRNA__Policy__c',
            apiPath: 'Policy_Pipeline',
            status: 'Success',
            description: 'Filters applied: ' + JSON.stringify(nonEmptyValues),
        };
        createLog({ loggerDto });
    }
    
    handleApplyFilters() {
        // Dispatch a single event with all filter changes
        const filterChangeEvent = new CustomEvent('filterchange', {
            detail: this.localFilters
        });
        
        this.logFilterChanges(this.localFilters);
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
            initialPremiumMaximumFilter: ''
        };
        this.handleApplyFilters();
    }
}