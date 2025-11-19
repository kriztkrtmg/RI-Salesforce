/**
 * @description       : Filter component for Lead Pipeline
 * @author            : Auto-generated
 * @group             : LeadBank
 * @last modified on  : 01-15-2025
 * @last modified by  : Auto-generated
**/
import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import RISK_STATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c';

export default class Ri_LeadPipelineFilters extends LightningElement {
    @api 
    get filters() {
        return this._filters;
    }
    set filters(value) {
        this._filters = value;
        // Update local filters when filters prop changes
        this.resetLocalFilters();
    }
    _filters = {};
    
    @api activeFilterSections = [];
    @track localFilters = {};
    @track lobOptions = [];
    @track riskStateOptions = [];
    @track tagOptions = [];
    @track statusOptions = [];
    
    allLobOptions = [];
    allRiskStateOptions = [];
    recordTypeId;
    
    // Master record type ID to get all picklist values across all record types
    static MASTER_RECORD_TYPE_ID = '012000000000000AAA';

    defaultTagOptions = [
        { label: 'Hot', value: 'Hot' },
        { label: 'Warm', value: 'Warm' },
        { label: 'Cold', value: 'Cold' },
        { label: 'Follow-up', value: 'Follow-up' },
        { label: 'Qualified', value: 'Qualified' }
    ];

    defaultStatusOptions = [
        { label: 'New', value: 'New' },
        { label: 'Contacted', value: 'Contacted' },
        { label: 'Qualified', value: 'Qualified' },
        { label: 'Converted', value: 'Converted' },
        { label: 'Lost', value: 'Lost' }
    ];

    // Get object info to retrieve default record type ID
    @wire(getObjectInfo, { objectApiName: POLICY_OBJECT })
    wiredObjectInfo({ data, error }) {
        if (data) {
            this.recordTypeId = data.defaultRecordTypeId;
        } else if (error) {
            console.error('Error getting object info for VRNA__Policy__c:', error);
        }
    }

    // Fetch LOB picklist values - using MASTER_RECORD_TYPE_ID to get all values across all record types
    @wire(getPicklistValues, { recordTypeId: Ri_LeadPipelineFilters.MASTER_RECORD_TYPE_ID, fieldApiName: POLICY_TYPE_FIELD })
    wiredLobPicklistValues({ error, data }) {
        if (data) {
            this.allLobOptions = this.lobOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error('Error getting picklist values for VRNA__Policy_Type__c:', error);
        }
    }

    // Fetch Risk State picklist values - using MASTER_RECORD_TYPE_ID to get all values across all record types
    @wire(getPicklistValues, { recordTypeId: Ri_LeadPipelineFilters.MASTER_RECORD_TYPE_ID, fieldApiName: RISK_STATE_FIELD })
    wiredRiskStatePicklistValues({ error, data }) {
        if (data) {
            this.allRiskStateOptions = this.riskStateOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error('Error getting picklist values for VRNA__Policy_Issuing_State_picklist__c:', error);
        }
    }

    connectedCallback() {
        // Initialize options (Risk State and LOB are fetched via wire service)
        this.tagOptions = [...this.defaultTagOptions];
        this.statusOptions = [...this.defaultStatusOptions];
        
        // Initialize localFilters with current filter values
        this.resetLocalFilters();
    }

    @api
    get currentFilters() {
        return this.localFilters;
    }

    resetLocalFilters() {
        if (this.filters && Object.keys(this.filters).length > 0) {
            this.localFilters = {
                effectiveDateFromFilter: this.filters.effectiveDateFromFilter || '',
                effectiveDateToFilter: this.filters.effectiveDateToFilter || '',
                addedDateFromFilter: this.filters.addedDateFromFilter || '',
                addedDateToFilter: this.filters.addedDateToFilter || '',
                lobFilter: Array.isArray(this.filters.lobFilter) ? [...this.filters.lobFilter] : [],
                riskStateFilter: Array.isArray(this.filters.riskStateFilter) ? [...this.filters.riskStateFilter] : [],
                tagFilter: Array.isArray(this.filters.tagFilter) ? [...this.filters.tagFilter] : [],
                statusFilter: Array.isArray(this.filters.statusFilter) ? [...this.filters.statusFilter] : []
            };
        } else {
            this.localFilters = {
                effectiveDateFromFilter: '',
                effectiveDateToFilter: '',
                addedDateFromFilter: '',
                addedDateToFilter: '',
                lobFilter: [],
                riskStateFilter: [],
                tagFilter: [],
                statusFilter: []
            };
        }
    }

    handleFilterChange(event) {
        const fieldName = event.target.name;
        let fieldValue = event.detail?.value || event.target.value;

        // Handle dual listboxes and multi-select
        if (['lobFilter', 'riskStateFilter', 'tagFilter', 'statusFilter'].includes(fieldName)) {
            fieldValue = Array.isArray(fieldValue) ? [...fieldValue] : (fieldValue ? [fieldValue] : []);
        }

        if (fieldName) {
            this.localFilters[fieldName] = fieldValue;
        }
    }

    handleLobSearch(event) {
        const searchTerm = event.target.value.toLowerCase();
        if (searchTerm) {
            this.lobOptions = this.allLobOptions.filter(option =>
                option.label.toLowerCase().includes(searchTerm)
            );
        } else {
            this.lobOptions = [...this.allLobOptions];
        }
    }

    handleRiskStateSearch(event) {
        const searchTerm = event.target.value.toLowerCase();
        if (searchTerm) {
            this.riskStateOptions = this.allRiskStateOptions.filter(option =>
                option.label.toLowerCase().includes(searchTerm)
            );
        } else {
            this.riskStateOptions = [...this.allRiskStateOptions];
        }
    }

    handleTagSearch(event) {
        const searchTerm = event.target.value.toLowerCase();
        if (searchTerm) {
            this.tagOptions = this.defaultTagOptions.filter(option =>
                option.label.toLowerCase().includes(searchTerm)
            );
        } else {
            this.tagOptions = [...this.defaultTagOptions];
        }
    }

    handleStatusSearch(event) {
        const searchTerm = event.target.value.toLowerCase();
        if (searchTerm) {
            this.statusOptions = this.defaultStatusOptions.filter(option =>
                option.label.toLowerCase().includes(searchTerm)
            );
        } else {
            this.statusOptions = [...this.defaultStatusOptions];
        }
    }

    handleSectionToggle(event) {
        const activeSectionsChangedEvent = new CustomEvent('activesectionschange', {
            detail: {
                activeSections: event.detail.openSections
            }
        });
        this.dispatchEvent(activeSectionsChangedEvent);
    }

    handleApplyFilters() {
        // Validate date ranges
        if (this.localFilters.effectiveDateFromFilter && this.localFilters.effectiveDateToFilter) {
            const fromDate = new Date(this.localFilters.effectiveDateFromFilter);
            const toDate = new Date(this.localFilters.effectiveDateToFilter);
            if (fromDate > toDate) {
                this.dispatchEvent(new CustomEvent('error', {
                    detail: {
                        message: 'Effective Date: From date cannot be greater than To date'
                    }
                }));
                return;
            }
        }

        if (this.localFilters.addedDateFromFilter && this.localFilters.addedDateToFilter) {
            const fromDate = new Date(this.localFilters.addedDateFromFilter);
            const toDate = new Date(this.localFilters.addedDateToFilter);
            if (fromDate > toDate) {
                this.dispatchEvent(new CustomEvent('error', {
                    detail: {
                        message: 'Added Date: From date cannot be greater than To date'
                    }
                }));
                return;
            }
        }

        // Dispatch filter change event
        const filterChangeEvent = new CustomEvent('filterchange', {
            detail: {
                filters: { ...this.localFilters }
            }
        });
        this.dispatchEvent(filterChangeEvent);
        
        // Dispatch close modal event
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    handleResetFilters() {
        this.localFilters = {
            effectiveDateFromFilter: '',
            effectiveDateToFilter: '',
            addedDateFromFilter: '',
            addedDateToFilter: '',
            lobFilter: [],
            riskStateFilter: [],
            tagFilter: [],
            statusFilter: []
        };

        // Reset search options
        this.lobOptions = [...this.allLobOptions];
        this.riskStateOptions = [...this.allRiskStateOptions];
        this.tagOptions = [...this.defaultTagOptions];
        this.statusOptions = [...this.defaultStatusOptions];

        // Dispatch reset event
        const filterChangeEvent = new CustomEvent('filterchange', {
            detail: {
                filters: { ...this.localFilters }
            }
        });
        this.dispatchEvent(filterChangeEvent);
    }

    // Getter for filter summary chips
    get filterSummaryChips() {
        const chips = [];
        
        // Effective Date
        if (this.localFilters.effectiveDateFromFilter || this.localFilters.effectiveDateToFilter) {
            const from = this.localFilters.effectiveDateFromFilter || 'Any';
            const to = this.localFilters.effectiveDateToFilter || 'Any';
            chips.push({
                label: `Effective Date: ${from} - ${to}`,
                key: 'effectiveDate',
                type: 'dateRange'
            });
        }

        // Added Date
        if (this.localFilters.addedDateFromFilter || this.localFilters.addedDateToFilter) {
            const from = this.localFilters.addedDateFromFilter || 'Any';
            const to = this.localFilters.addedDateToFilter || 'Any';
            chips.push({
                label: `Added Date: ${from} - ${to}`,
                key: 'addedDate',
                type: 'dateRange'
            });
        }

        // LOB
        if (this.localFilters.lobFilter && this.localFilters.lobFilter.length > 0) {
            chips.push({
                label: `LOB: ${this.localFilters.lobFilter.join(', ')}`,
                key: 'lob',
                type: 'multiSelect'
            });
        }

        // Risk State
        if (this.localFilters.riskStateFilter && this.localFilters.riskStateFilter.length > 0) {
            chips.push({
                label: `Risk State: ${this.localFilters.riskStateFilter.join(', ')}`,
                key: 'riskState',
                type: 'multiSelect'
            });
        }

        // Tag
        if (this.localFilters.tagFilter && this.localFilters.tagFilter.length > 0) {
            chips.push({
                label: `Tag: ${this.localFilters.tagFilter.join(', ')}`,
                key: 'tag',
                type: 'multiSelect'
            });
        }

        // Status
        if (this.localFilters.statusFilter && this.localFilters.statusFilter.length > 0) {
            chips.push({
                label: `Status: ${this.localFilters.statusFilter.join(', ')}`,
                key: 'status',
                type: 'multiSelect'
            });
        }

        return chips;
    }

    get hasActiveFilters() {
        return this.filterSummaryChips.length > 0;
    }
}
