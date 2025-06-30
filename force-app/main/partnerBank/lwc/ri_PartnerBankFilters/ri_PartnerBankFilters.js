import { LightningElement, api, track, wire } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import PARTNER_OBJECT from '@salesforce/schema/Partner__c';
import PARTNER_TYPE_FIELD from '@salesforce/schema/Partner__c.Partner_Type__c';
import PARTNER_SOURCE_FIELD from '@salesforce/schema/Partner__c.Source__c';
import LEAD_POTENTIAL_FIELD from '@salesforce/schema/Partner__c.Lead_Potential__c';

export default class Ri_PartnerBankFilters extends LightningElement {
    @api filters;
    @api activeFilterSections = []; // Controlled by parent component
    @track localFilters = {};
    @track partnerTypeOptions = [];
    @track leadPotentialOptions = [];

    buildFieldsObject() {
        const fields = {};
        fields[PARTNER_TYPE_FIELD.fieldApiName] = this.partnerType;
        fields[LEAD_POTENTIAL_FIELD.fieldApiName] = this.leadPotential;
    }

    @wire(getObjectInfo, { objectApiName: PARTNER_OBJECT })
    partnerObjectInfo;

    @wire(getPicklistValues, { recordTypeId: '$partnerObjectInfo.data.defaultRecordTypeId', fieldApiName: PARTNER_TYPE_FIELD })
    wiredPartnerTypePicklistValues({ error, data }) {
        if (data) {
            this.partnerTypeOptions = data.values;
        } else if (error) {
            console.error('Error fetching partner type picklist values', error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: '$partnerObjectInfo.data.defaultRecordTypeId', fieldApiName: LEAD_POTENTIAL_FIELD })
    wiredLeadPotentialPicklistValues({ error, data }) {
        if (data) {
            this.leadPotentialOptions = data.values;
        } else if (error) {
            console.error('Error fetching lead potential picklist values', error);
        }
    }

    // Define options directly in the component
    // partnerTypeOptions = [
    //     { label: 'Real Estate Agent', value: 'Real Estate Agent' },
    //     { label: 'Mortgage Broker', value: 'Mortgage Broker' },
    //     { label: 'Financial Advisor', value: 'Financial Advisor' },
    //     { label: 'Accountants', value: 'Accountants' },
    //     { label: 'Auto Dealer', value: 'Auto Dealer' },
    //     { label: 'Contractor', value: 'Contractor' },
    //     { label: 'Captive Agent', value: 'Captive Agent' },
    //     { label: 'Local Business Owner', value: 'Local Business Owner' },
    //     { label: 'Non-Profit Organization', value: 'Non-Profit Organization' },
    //     { label: 'Other', value: 'Other' }
    // ];

    // leadPotentialOptions = [
    //     { label: 'Platinum', value: 'Platinum' },
    //     { label: 'Gold', value: 'Gold' },
    //     { label: 'Silver', value: 'Silver' },
    //     { label: 'Bronze', value: 'Bronze' },
    //     { label: 'Unknown', value: 'Unknown' }
    // ];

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