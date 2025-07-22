/**
 * @description       : 
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 07-22-2025
 * @last modified by  : Sumee
**/
import { LightningElement, api, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import NAME_FIELD from '@salesforce/schema/Account.Name';
import USER_NAME_FIELD from '@salesforce/schema/User.Name';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';

export default class RiRenewalPipelineFilters extends LightningElement {
    @api filters;
    @api activeFilterSections = []; // Controlled by parent component
    @track localFilters = {};
    @track selectedBillingCompanies = [];
    @track selectedProducers = [];
    @track selectedAccountManagers = [];
    @track pendingRecordId = null;
    @track pendingUserRecordId = null;
    @track pendingUserType = null; // 'producer' or 'accountManager'
    @track pendingUserQueue = []; // Queue for pending user requests
    @track lobOptions = [];
    allLobOptions = [];

    static MASTER_RECORD_TYPE_ID = '012000000000000AAA';

    @wire(getPicklistValues, { recordTypeId: RiRenewalPipelineFilters.MASTER_RECORD_TYPE_ID, fieldApiName: POLICY_TYPE_FIELD })
    wiredPicklistValues({ error, data }) {
        if (data) {
            this.allLobOptions = this.lobOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error('Error getting picklist values for VRNA__Policy_Type__c:', error);
        }
    }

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

    // Filter for producers
    get primaryProducerFilter() {
        return {
            criteria: [
                {
                    fieldPath: 'VRNA__Producer__c',
                    operator: 'eq',
                    value: true
                }
            ]
        };
    }

    // Filter for account managers
    get accountManagerFilter() {
        return {
            criteria: [
                {
                    fieldPath: 'VRNA__Account_Manager__c',
                    operator: 'eq',
                    value: true
                }
            ]
        };
    }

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

    @wire(getRecord, { recordId: '$pendingUserRecordId', fields: [USER_NAME_FIELD] })
    wiredUser({ error, data }) {
        if (data) {
            const recordId = this.pendingUserRecordId;
            const userName = data.fields.Name.value;
            
            if (this.pendingUserType === 'producer') {
                // Check if producer is already selected
                const isAlreadySelected = this.selectedProducers.some(producer => producer.name === recordId);
                
                if (!isAlreadySelected) {
                    this.selectedProducers = [...this.selectedProducers, {
                        label: userName,
                        name: recordId
                    }];
                    this.localFilters.primaryProducerFilter = this.selectedProducers.map(producer => producer.name);
                }
            } else if (this.pendingUserType === 'accountManager') {
                // Check if account manager is already selected
                const isAlreadySelected = this.selectedAccountManagers.some(manager => manager.name === recordId);
                
                if (!isAlreadySelected) {
                    this.selectedAccountManagers = [...this.selectedAccountManagers, {
                        label: userName,
                        name: recordId
                    }];
                    this.localFilters.accountManagerFilter = this.selectedAccountManagers.map(manager => manager.name);
                }
            }
            
            // Process next item in queue
            this.processNextUserInQueue();
        } else if (error) {
            console.error('Error fetching user:', error);
            this.processNextUserInQueue();
        }
    }

    processNextUserInQueue() {
        if (this.pendingUserQueue.length > 0) {
            const nextUser = this.pendingUserQueue.shift();
            this.pendingUserRecordId = nextUser.recordId;
            this.pendingUserType = nextUser.type;
        } else {
            this.pendingUserRecordId = null;
            this.pendingUserType = null;
        }
    }

    addToUserQueue(recordId, type) {
        this.pendingUserQueue.push({ recordId, type });
        if (!this.pendingUserRecordId) {
            this.processNextUserInQueue();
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
                primaryProducerFilter: this.filters.primaryProducerFilter || [],
                accountManagerFilter: this.filters.accountManagerFilter || [],
            };
            // Initialize selected billing companies if they exist
            if (this.filters.billingCompanyFilter) {
                this.selectedBillingCompanies = this.filters.billingCompanyFilter.map(company => ({
                    label: company.name,
                    name: company.id
                }));
            }
            // Initialize selected producers if they exist
            if (this.filters.primaryProducerFilter) {
                this.selectedProducers = this.filters.primaryProducerFilter.map(producer =>
                    typeof producer === 'object'
                        ? { label: producer.name, name: producer.id }
                        : { label: producer, name: producer }
                );
            }
            // Initialize selected account managers if they exist
            if (this.filters.accountManagerFilter) {
                this.selectedAccountManagers = this.filters.accountManagerFilter.map(manager =>
                    typeof manager === 'object'
                        ? { label: manager.name, name: manager.id }
                        : { label: manager, name: manager }
                );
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

        // Ensure correct structure for primaryProducerFilter and accountManagerFilter
        this.localFilters.primaryProducerFilter = this.selectedProducers.map(producer => ({
            id: producer.name,
            name: producer.label
        }));
        this.localFilters.accountManagerFilter = this.selectedAccountManagers.map(manager => ({
            id: manager.name,
            name: manager.label
        }));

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
            primaryProducerFilter: [],
            accountManagerFilter: [],
        };
        this.selectedBillingCompanies = [];
        this.selectedProducers = [];
        this.selectedAccountManagers = [];
        // Ensure filters are empty arrays of objects for consistency
        this.localFilters.primaryProducerFilter = [];
        this.localFilters.accountManagerFilter = [];
        this.handleApplyFilters();
    }

    handleLobSearch(event) {
        const searchTerm = (event.target.value || '').toLowerCase();
        const selectedValues = new Set(this.localFilters.lobFilter || []);

        this.lobOptions = this.allLobOptions.filter(option => 
            option.label.toLowerCase().includes(searchTerm) || selectedValues.has(option.value)
        );
    }

    handlePrimaryProducerChange(event) {
        const recordId = event.detail.recordId;
        if (recordId) {
            // Check if producer is already selected
            const isAlreadySelected = this.selectedProducers.some(producer => producer.name === recordId);
            
            if (!isAlreadySelected) {
                // Add to queue for fetching user name
                this.addToUserQueue(recordId, 'producer');
            }
        }
        
        // Clear the record picker
        const recordPicker = this.template.querySelector('lightning-record-picker[name="primaryProducerFilter"]');
        if (recordPicker) {
            recordPicker.clearSelection();
        }
    }

    handleRemoveProducer(event) {
        const producerId = event.detail.item.name;
        this.selectedProducers = this.selectedProducers.filter(
            producer => producer.name !== producerId
        );
        // Update the filter to match backend expectations
        this.localFilters.primaryProducerFilter = this.selectedProducers.map(producer => ({
            id: producer.name,
            name: producer.label
        }));
    }

    handleAccountManagerChange(event) {
        const recordId = event.detail.recordId;
        if (recordId) {
            // Check if account manager is already selected
            const isAlreadySelected = this.selectedAccountManagers.some(manager => manager.name === recordId);
            
            if (!isAlreadySelected) {
                // Add to queue for fetching user name
                this.addToUserQueue(recordId, 'accountManager');
            }
        }
        
        // Clear the record picker
        const recordPicker = this.template.querySelector('lightning-record-picker[name="accountManagerFilter"]');
        if (recordPicker) {
            recordPicker.clearSelection();
        }
    }

    handleRemoveAccountManager(event) {
        const managerId = event.detail.item.name;
        this.selectedAccountManagers = this.selectedAccountManagers.filter(
            manager => manager.name !== managerId
        );
        // Update the filter to match backend expectations
        this.localFilters.accountManagerFilter = this.selectedAccountManagers.map(manager => ({
            id: manager.name,
            name: manager.label
        }));
    }
} 