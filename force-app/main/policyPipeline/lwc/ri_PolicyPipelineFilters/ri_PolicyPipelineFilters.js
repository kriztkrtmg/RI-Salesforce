import { LightningElement, api, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import NAME_FIELD from '@salesforce/schema/Account.Name';
import USER_NAME_FIELD from '@salesforce/schema/User.Name';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import BRANCH_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Branch__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import { logInteraction } from 'c/ri_PolicyPipelineUtils';

export default class Ri_PolicyPipelineFilters extends LightningElement {
    @api filters;
    @api activeFilterSections = []; // Controlled by parent component
    @track localFilters = {};
    @track selectedProducers = [];
    @track selectedAccountManagers = [];
    @track selectedCSRs = [];
    @track pendingUserRecordId = null;
    @track pendingUserType = null; // 'producer', 'accountManager', or 'csr'
    @track pendingUserQueue = []; // Queue for pending user requests
    @track branchOptions = [];
    @track departmentOptions = [];
    @track lobOptions = [];
    allBranchOptions = [];
    allDepartmentOptions = [];
    allLobOptions = [];

    static MASTER_RECORD_TYPE_ID = '012000000000000AAA';

    
    statusOptions = [
        { label: 'Pre-Qualification', value: 'Pre-Qualification' },
        { label: 'Quoting', value: 'Quoting' },
        { label: 'Submission to Carrier(s)', value: 'Submission to Carrier(s)' },
        { label: 'Proposal', value: 'Proposal' },
        { label: 'Pending', value: 'Pending' },
        { label: 'Not Written (Not Sold)', value: 'Not Written (Not Sold)' }
    ];

    @wire(getPicklistValues, { recordTypeId: Ri_PolicyPipelineFilters.MASTER_RECORD_TYPE_ID, fieldApiName: BRANCH_FIELD })
    wiredBranchPicklistValues({ error, data }) {
        if (data) {
            this.allBranchOptions = this.branchOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error('Error getting picklist values for VRNA__Branch__c:', error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: Ri_PolicyPipelineFilters.MASTER_RECORD_TYPE_ID, fieldApiName: DEPARTMENT_FIELD })
    wiredDepartmentPicklistValues({ error, data }) {
        if (data) {
            this.allDepartmentOptions = this.departmentOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error('Error getting picklist values for VRNA__Department__c:', error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: Ri_PolicyPipelineFilters.MASTER_RECORD_TYPE_ID, fieldApiName: POLICY_TYPE_FIELD })
    wiredLobPicklistValues({ error, data }) {
        if (data) {
            this.allLobOptions = this.lobOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error('Error getting picklist values for VRNA__Policy_Type__c:', error);
        }
    }

    // Filter for primary producers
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

    // Filter for CSRs
    get csrFilter() {
        return {
            criteria: [
                {
                    fieldPath: 'CSR__c',
                    operator: 'eq',
                    value: true
                }
            ]
        };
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
                    this.localFilters.primaryProducerFilter = this.selectedProducers.map(producer => ({
                        id: producer.name,
                        name: producer.label
                    }));
                }
            } else if (this.pendingUserType === 'accountManager') {
                // Check if account manager is already selected
                const isAlreadySelected = this.selectedAccountManagers.some(manager => manager.name === recordId);

                if (!isAlreadySelected) {
                    this.selectedAccountManagers = [...this.selectedAccountManagers, {
                        label: userName,
                        name: recordId
                    }];
                    this.localFilters.accountManagerFilter = this.selectedAccountManagers.map(manager => ({
                        id: manager.name,
                        name: manager.label
                    }));
                }
            } else if (this.pendingUserType === 'csr') {
                // Check if CSR is already selected
                const isAlreadySelected = this.selectedCSRs.some(csr => csr.name === recordId);

                if (!isAlreadySelected) {
                    this.selectedCSRs = [...this.selectedCSRs, {
                        label: userName,
                        name: recordId
                    }];
                    this.localFilters.csrFilter = this.selectedCSRs.map(csr => ({
                        id: csr.name,
                        name: csr.label
                    }));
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
        // Initialize localFilters with current filter values
        this.resetLocalFilters();
    }
    
    handleSectionToggle(event) {
        const openSections = event.detail.openSections || [];
        
        // Dispatch event to the parent to update active sections
        const activeSectionsChangedEvent = new CustomEvent('activesectionschange', {
            detail: {
                activeSections: openSections
            }
        });
        this.dispatchEvent(activeSectionsChangedEvent);

        // Auto-scroll to the expanded section when opened
        if (openSections.length > 0) {
            // Use setTimeout to ensure DOM has updated after expansion
            setTimeout(() => {
                // Get the last opened section (most recently clicked)
                const lastOpenedSection = openSections[openSections.length - 1];
                
                // Find the accordion section by its name attribute
                const accordionSections = this.template.querySelectorAll('lightning-accordion-section');
                for (const section of accordionSections) {
                    if (section.name === lastOpenedSection) {
                        section.scrollIntoView({
                            behavior: 'smooth',
                            block: 'start'
                        });
                        break;
                    }
                }
            }, 100);
        }
    }

    resetLocalFilters() {
        if (this.filters) {
            this.localFilters = {
                tagFilter: [...(this.filters.tagFilter || [])],
                statusFilter: [...(this.filters.statusFilter || [])],
                addedDateFromFilter: this.filters.addedDateFromFilter || '',
                addedDateToFilter: this.filters.addedDateToFilter || '',
                expirationDateFromFilter: this.filters.expirationDateFromFilter || '',
                expirationDateToFilter: this.filters.expirationDateToFilter || '',
                effectiveDateFromFilter: this.filters.effectiveDateFromFilter || '',
                effectiveDateToFilter: this.filters.effectiveDateToFilter || '',
                initialPremiumMinimumFilter: this.filters.initialPremiumMinimumFilter || '',
                initialPremiumMaximumFilter: this.filters.initialPremiumMaximumFilter || '',
                primaryProducerFilter: this.filters.primaryProducerFilter || [],
                accountManagerFilter: this.filters.accountManagerFilter || [],
                csrFilter: this.filters.csrFilter || [],
                houseFilter: this.filters.houseFilter || false,
                branchFilter: this.filters.branchFilter || [],
                departmentFilter: this.filters.departmentFilter || [],
                lobFilter: this.filters.lobFilter || []
            };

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

            // Initialize selected CSRs if they exist
            if (this.filters.csrFilter) {
                this.selectedCSRs = this.filters.csrFilter.map(csr =>
                    typeof csr === 'object'
                        ? { label: csr.name, name: csr.id }
                        : { label: csr, name: csr }
                );
            }

            // Convert branch and department filters from objects to strings for dual listbox
            if (this.filters.branchFilter && Array.isArray(this.filters.branchFilter)) {
                this.localFilters.branchFilter = this.filters.branchFilter.map(item => {
                    if (typeof item === 'object' && item !== null) {
                        return item.value || item.label || String(item);
                    }
                    return String(item);
                });
            }

            if (this.filters.departmentFilter && Array.isArray(this.filters.departmentFilter)) {
                this.localFilters.departmentFilter = this.filters.departmentFilter.map(item => {
                    if (typeof item === 'object' && item !== null) {
                        return item.value || item.label || String(item);
                    }
                    return String(item);
                });
            }
        }
    }

    handleFilterChange(event) {
        const fieldName = event.target.name;
        let fieldValue = event.detail?.value || event.target.value;

        // Handle dual listboxes
        if (['branchFilter', 'departmentFilter', 'lobFilter'].includes(fieldName)) {
            fieldValue = [...fieldValue]; // ensure it's an array

            // For branch and department filters, store as strings for dual listbox functionality
            // The conversion to objects will happen in handleApplyFilters
            if (fieldName === 'branchFilter' || fieldName === 'departmentFilter' || fieldName === 'lobFilter') {
                // Keep as strings for dual listbox, but ensure they're strings
                fieldValue = fieldValue.map(item => {
                    if (typeof item === 'object' && item !== null) {
                        return item.value || item.label || String(item);
                    }
                    return String(item);
                });
            }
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
        if (this.localFilters.addedDateFromFilter && this.localFilters.addedDateToFilter) {
            const fromDate = new Date(this.localFilters.addedDateFromFilter);
            const toDate = new Date(this.localFilters.addedDateToFilter);
            if (fromDate > toDate) {
                this.dispatchEvent(new CustomEvent('error', {
                    detail: {
                        message: 'From date cannot be greater than To date'
                    }
                }));
                return;
            }
        }

        if (this.localFilters.expirationDateFromFilter && this.localFilters.expirationDateToFilter) {
            const fromDate = new Date(this.localFilters.expirationDateFromFilter);
            const toDate = new Date(this.localFilters.expirationDateToFilter);
            if (fromDate > toDate) {
                this.dispatchEvent(new CustomEvent('error', {
                    detail: {
                        message: 'Expiration From date cannot be greater than To date'
                    }
                }));
                return;
            }
        }

        if (this.localFilters.effectiveDateFromFilter && this.localFilters.effectiveDateToFilter) {
            const fromDate = new Date(this.localFilters.effectiveDateFromFilter);
            const toDate = new Date(this.localFilters.effectiveDateToFilter);
            if (fromDate > toDate) {
                this.dispatchEvent(new CustomEvent('error', {
                    detail: {
                        message: 'Effective From date cannot be greater than To date'
                    }
                }));
                return;
            }
        }

        // Ensure correct structure for all user filters
        this.localFilters.primaryProducerFilter = this.selectedProducers.map(producer => ({
            id: producer.name,
            name: producer.label
        }));
        this.localFilters.accountManagerFilter = this.selectedAccountManagers.map(manager => ({
            id: manager.name,
            name: manager.label
        }));
        this.localFilters.csrFilter = this.selectedCSRs.map(csr => ({
            id: csr.name,
            name: csr.label
        }));

        // Convert branch filter from string array to BranchFilter objects if needed
        if (this.localFilters.branchFilter && Array.isArray(this.localFilters.branchFilter)) {
            if (this.localFilters.branchFilter.length > 0 && typeof this.localFilters.branchFilter[0] === 'string') {
                // Only convert if it's a string array
                this.localFilters.branchFilter = this.localFilters.branchFilter.map(branchValue => ({
                    value: branchValue,
                    label: branchValue
                }));
            }
            // If it's already an object array, leave it as is
        }

        // Convert department filter from string array to DepartmentFilter objects if needed
        if (this.localFilters.departmentFilter && Array.isArray(this.localFilters.departmentFilter)) {
            if (this.localFilters.departmentFilter.length > 0 && typeof this.localFilters.departmentFilter[0] === 'string') {
                // Only convert if it's a string array
                this.localFilters.departmentFilter = this.localFilters.departmentFilter.map(deptValue => ({
                    value: deptValue,
                    label: deptValue
                }));
            }
            // If it's already an object array, leave it as is
        }

        // LOB filter is already in the correct format (List<String>)
        // No conversion needed as it's handled as a simple string array

        this.dispatchEvent(new CustomEvent('filterchange', {
            detail: this.localFilters
        }));

        // Close modal if this component is within one
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    handleResetFilters() {
        this.localFilters = {
            tagFilter: [],
            statusFilter: [],
            addedDateFromFilter: '',
            addedDateToFilter: '',
            expirationDateFromFilter: '',
            expirationDateToFilter: '',
            effectiveDateFromFilter: '',
            effectiveDateToFilter: '',
            initialPremiumMinimumFilter: '',
            initialPremiumMaximumFilter: '',
            primaryProducerFilter: [],
            accountManagerFilter: [],
            csrFilter: [],
            houseFilter: false,
            branchFilter: [],
            departmentFilter: [],
            lobFilter: []
        };
        this.selectedProducers = [];
        this.selectedAccountManagers = [];
        this.selectedCSRs = [];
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

        // Clear the correct record picker
        const recordPicker = this.template.querySelector('.primary-producer-picker');
        if (recordPicker) {
            recordPicker.clearSelection();
        }
    }

    handleRemoveProducer(event) {
        const producerId = event.detail.item.name;
        this.selectedProducers = this.selectedProducers.filter(
            producer => producer.name !== producerId
        );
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

        // Clear the correct record picker
        const recordPicker = this.template.querySelector('.account-manager-picker');
        if (recordPicker) {
            recordPicker.clearSelection();
        }
    }

    handleRemoveAccountManager(event) {
        const managerId = event.detail.item.name;
        this.selectedAccountManagers = this.selectedAccountManagers.filter(
            manager => manager.name !== managerId
        );
        this.localFilters.accountManagerFilter = this.selectedAccountManagers.map(manager => ({
            id: manager.name,
            name: manager.label
        }));
    }

    handleCSRChange(event) {
        const recordId = event.detail.recordId;
        if (recordId) {
            // Check if CSR is already selected
            const isAlreadySelected = this.selectedCSRs.some(csr => csr.name === recordId);

            if (!isAlreadySelected) {
                // Add to queue for fetching user name
                this.addToUserQueue(recordId, 'csr');
            }
        }

        // Clear the correct record picker
        const recordPicker = this.template.querySelector('.csr-picker');
        if (recordPicker) {
            recordPicker.clearSelection();
        }
    }

    handleRemoveCSR(event) {
        const removedCSR = event.detail.item;
        this.selectedCSRs = this.selectedCSRs.filter(csr => csr.name !== removedCSR.name);
        this.localFilters.csrFilter = this.selectedCSRs.map(csr => ({
            id: csr.name,
            name: csr.label
        }));
    }
}