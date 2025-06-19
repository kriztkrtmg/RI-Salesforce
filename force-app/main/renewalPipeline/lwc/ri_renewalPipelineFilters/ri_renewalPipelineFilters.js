import { LightningElement, api, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import NAME_FIELD from '@salesforce/schema/Account.Name';

export default class RiRenewalPipelineFilters extends LightningElement {
    @api filters;
    @api activeFilterSections = []; // Controlled by parent component
    @track localFilters = {};
    @track selectedBillingCompanies = [];
    @track pendingRecordId = null;


    // Filter for billing companies
    get billingCompanyFilter() {
        return {
            criteria: [
                {
                    fieldPath: 'RecordType.DeveloperName',
                    operator: 'eq',
                    value: 'Carrier_Broker_Billing_Company'
                },
                {
                    fieldPath: 'VRNA__Billing_Company__c',
                    operator: 'eq',
                    value: true
                }
            ]
        };
    }

    // Options for dual listboxes
    lobOptions = [
        { label: 'Personal', value: 'Personal' },
        { label: 'Commercial', value: 'Commercial' },
        { label: 'Trucking', value: 'Trucking' },
        { label: 'Benefits', value: 'Benefits' }
    ];


    @wire(getRecord, { recordId: '$pendingRecordId', fields: [NAME_FIELD] })
    wiredAccount({ error, data }) {
        if (data) {
            const recordId = this.pendingRecordId;
            const recordName = data.fields.Name.value;
            
            // Check if the company is already selected
            const isAlreadySelected = this.selectedBillingCompanies.some(company => company.name === recordId);
            
            if (!isAlreadySelected) {
                this.selectedBillingCompanies = [...this.selectedBillingCompanies, {
                    label: recordName,
                    name: recordId
                }];
                this.localFilters.billingCompanyFilter = this.selectedBillingCompanies.map(company => ({
                    id: company.name,
                    name: company.label
                }));
            }
            
            // Reset pending record ID
            this.pendingRecordId = null;
        } else if (error) {
            console.error('Error fetching account:', error);
            this.pendingRecordId = null;
        }
    }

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
                billingCompanyFilter: this.filters.billingCompanyFilter || [],
                houseFilter: this.filters.houseFilter || false,
                expirationDateFromFilter: this.filters.expirationDateFromFilter || '',
                expirationDateToFilter: this.filters.expirationDateToFilter || '',
                lobFilter: [...(this.filters.lobFilter || [])],
                initialPremiumMinimumFilter: this.filters.initialPremiumMinimumFilter || '',
                initialPremiumMaximumFilter: this.filters.initialPremiumMaximumFilter || '',
                acceptanceCriteriaFilter: [...(this.filters.acceptanceCriteriaFilter || [])]
            };
            // Initialize selected billing companies if they exist
            if (this.filters.billingCompanyFilter) {
                this.selectedBillingCompanies = this.filters.billingCompanyFilter.map(company => ({
                    label: company.name,
                    name: company.id
                }));
            }
        }
    }

    handleBillingCompanyChange(event) {
        const recordId = event.detail.recordId;
        this.pendingRecordId = recordId; // This will trigger the wire service
        
        // Clear the record picker
        const recordPicker = this.template.querySelector('lightning-record-picker');
        if (recordPicker) {
            recordPicker.clearSelection();
        }
    }

    handleRemoveBillingCompany(event) {
        const companyId = event.detail.item.name;
        this.selectedBillingCompanies = this.selectedBillingCompanies.filter(
            company => company.name !== companyId
        );
        this.localFilters.billingCompanyFilter = this.selectedBillingCompanies.map(company => ({
            id: company.name,
            name: company.label
        }));
        console.log('selectedBillingCompanies', this.selectedBillingCompanies);
        console.log('localFilters', this.localFilters);
    }

    handleFilterChange(event) {
        const fieldName = event.target.name;
        let fieldValue = event.detail?.value || event.target.value;

        // Handle dual listboxes
        if (['lobFilter'].includes(fieldName)) {
            fieldValue = [...fieldValue]; // ensure it's an array
        }

        // Handle checkbox
        if (fieldName === 'houseFilter') {
            fieldValue = event.target.checked;
        }

        if (fieldName) {
            this.localFilters[fieldName] = fieldValue;
        }
    }

    handleApplyFilters() {
        // Validate date ranges
        if (this.localFilters.expirationDateFromFilter && this.localFilters.expirationDateToFilter) {
            const fromDate = new Date(this.localFilters.expirationDateFromFilter);
            const toDate = new Date(this.localFilters.expirationDateToFilter);
            if (fromDate > toDate) {
                this.dispatchEvent(new CustomEvent('error', {
                    detail: {
                        message: 'From date cannot be greater than To date'
                    }
                }));
                return;
            }
        }

        // Validate premium range
        if (this.localFilters.initialPremiumMinimumFilter && this.localFilters.initialPremiumMaximumFilter) {
            const minPremium = parseFloat(this.localFilters.initialPremiumMinimumFilter);
            const maxPremium = parseFloat(this.localFilters.initialPremiumMaximumFilter);
            if (minPremium > maxPremium) {
                this.dispatchEvent(new CustomEvent('error', {
                    detail: {
                        message: 'Minimum premium cannot be greater than Maximum premium'
                    }
                }));
                return;
            }
        }
        console.log('localFilters', this.localFilters);

        this.dispatchEvent(new CustomEvent('filterchange', {
            detail: this.localFilters
        }));

        // Close modal if this component is within one
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    handleResetFilters() {
        this.localFilters = {
            billingCompanyFilter: [],
            houseFilter: false,
            expirationDateFromFilter: '',
            expirationDateToFilter: '',
            lobFilter: [],
            initialPremiumMinimumFilter: '',
            initialPremiumMaximumFilter: '',
            acceptanceCriteriaFilter: []
        };
        this.selectedBillingCompanies = [];

        this.handleApplyFilters();
    }
} 