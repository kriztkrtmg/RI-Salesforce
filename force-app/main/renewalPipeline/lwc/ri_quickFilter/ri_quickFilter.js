/**
 * @description       : Quick Filter component for Renewal Pipeline
 * @author            : Renegade
 * @group             : Renewal Pipeline
 * @last modified on  : 01-09-2026
 * @last modified by  : Renegade
 **/
import { LightningElement, api, track, wire } from 'lwc';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import BRANCH_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Branch__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import CUSTOMER_TIER_FIELD from '@salesforce/schema/Account.Customer_Tier__c';

export default class Ri_quickFilter extends LightningElement {
    @api filters = {};
    @track localFilters = {};
    @track stageOptions = [];
    @track riskFlagOptions = [];
    @track billingTypeOptions = [];
    @track customerTierOptions = [];
    @track lobOptions = [];
    @track branchOptions = [];
    @track departmentOptions = [];
    @track moreFiltersExpanded = true;

    static MASTER_RECORD_TYPE_ID = '012000000000000AAA';

    connectedCallback() {
        this.initializeStageOptions();
        this.initializeRiskFlagOptions();
        this.resetLocalFilters();
    }

    initializeStageOptions() {
        this.stageOptions = [
            { label: 'Renewal Prep', value: 'Renewal Prep' },
            { label: 'Policy Review', value: 'Policy Review' },
            { label: 'Quoting', value: 'Quoting' },
            { label: 'Submission to Carrier(s)', value: 'Submission to Carrier(s)' },
            { label: 'Proposal', value: 'Proposal' },
            { label: 'Pending', value: 'Pending' },
            { label: 'Lost', value: 'Lost' },
            { label: 'Non-Renewed', value: 'Non-Renewed' }
        ];
    }

    initializeRiskFlagOptions() {
        this.riskFlagOptions = [
            { label: 'Carrier Non Renewal', value: 'Carrier Non Renewal' },
            { label: 'Price Increase', value: 'Price Increase' },
            { label: 'Direct Billed', value: 'Direct' },
            { label: 'Agency Billed', value: 'Agency' },
            { label: 'Broker', value: 'Broker' }
        ];
    }

    @wire(getPicklistValues, { recordTypeId: Ri_quickFilter.MASTER_RECORD_TYPE_ID, fieldApiName: POLICY_TYPE_FIELD })
    wiredLobPicklistValues({ error, data }) {
        if (data) {
            this.lobOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error('Error getting picklist values for VRNA__Policy_Type__c:', error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: Ri_quickFilter.MASTER_RECORD_TYPE_ID, fieldApiName: BRANCH_FIELD })
    wiredBranchPicklistValues({ error, data }) {
        if (data) {
            this.branchOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error('Error getting picklist values for VRNA__Branch__c:', error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: Ri_quickFilter.MASTER_RECORD_TYPE_ID, fieldApiName: DEPARTMENT_FIELD })
    wiredDepartmentPicklistValues({ error, data }) {
        if (data) {
            this.departmentOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error('Error getting picklist values for VRNA__Department__c:', error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: Ri_quickFilter.MASTER_RECORD_TYPE_ID, fieldApiName: BILLING_TYPE_FIELD })
    wiredBillingTypePicklistValues({ error, data }) {
        if (data) {
            this.billingTypeOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error('Error getting picklist values for VRNA__Billing_Type__c:', error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: Ri_quickFilter.MASTER_RECORD_TYPE_ID, fieldApiName: CUSTOMER_TIER_FIELD })
    wiredCustomerTierPicklistValues({ error, data }) {
        if (data) {
            this.customerTierOptions = data.values
                .map(({ label, value }) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error('Error getting picklist values for Customer_Tier__c:', error);
        }
    }

    resetLocalFilters() {
        if (this.filters) {
            this.localFilters = {
                stageFilter: this.filters.stageFilter || [],
                riskFlagFilter: this.filters.riskFlagFilter || [],
                dueTodayFilter: this.filters.dueTodayFilter || false,
                overdueFilter: this.filters.overdueFilter || false,
                futureDueFilter: this.filters.futureDueFilter || false,
                renewalQuoteAvailable: this.filters.renewalQuoteAvailable || 'All',
                paymentMode: this.filters.paymentMode || 'Autopay',
                billingTypeFilter: this.filters.billingTypeFilter || [],
                customerTierFilter: this.filters.customerTierFilter || [],
                downloadableCarrier: this.filters.downloadableCarrier || 'All',
                expirationDateFilter: this.filters.expirationDateFilter || '',
                followUpDateFilter: this.filters.followUpDateFilter || '',
                billingCompanyFilter: this.filters.billingCompanyFilter || [],
                branchFilter: this.filters.branchFilter || [],
                departmentFilter: this.filters.departmentFilter || [],
                lobFilter: this.filters.lobFilter || [],
                primaryProducerFilter: this.filters.primaryProducerFilter || [],
                accountManagerFilter: this.filters.accountManagerFilter || [],
                csrFilter: this.filters.csrFilter || []
            };
        }
    }

    // Getters for selected values
    get selectedStage() {
        return this.localFilters.stageFilter?.length > 0 
            ? this.localFilters.stageFilter.join(';') 
            : 'All Stages';
    }

    get selectedRiskFlag() {
        return this.localFilters.riskFlagFilter?.length > 0 
            ? this.localFilters.riskFlagFilter.join(';') 
            : 'All';
    }

    get selectedBillingType() {
        return this.localFilters.billingTypeFilter?.length > 0 
            ? this.localFilters.billingTypeFilter.join(';') 
            : 'Direct';
    }

    get selectedCustomerTier() {
        return this.localFilters.customerTierFilter?.length > 0 
            ? this.localFilters.customerTierFilter.join(';') 
            : 'All Tiers';
    }

    get selectedDepartment() {
        return this.localFilters.departmentFilter?.length > 0 
            ? this.localFilters.departmentFilter.join(';') 
            : 'Select Department';
    }

    get selectedLob() {
        return this.localFilters.lobFilter?.length > 0 
            ? this.localFilters.lobFilter.join(';') 
            : 'Select Line of Business';
    }

    // Checkbox getters
    get isDueTodayChecked() {
        return this.localFilters.dueTodayFilter === true;
    }

    get isOverdueChecked() {
        return this.localFilters.overdueFilter === true;
    }

    get isFutureDueChecked() {
        return this.localFilters.futureDueFilter === true;
    }

    get isAutopaySelected() {
        return this.localFilters.paymentMode === 'Autopay';
    }

    get isManualPaySelected() {
        return this.localFilters.paymentMode === 'Manual';
    }

    // Button group getters
    get isRenewalQuoteAll() {
        return this.localFilters.renewalQuoteAvailable === 'All';
    }

    get isRenewalQuoteYes() {
        return this.localFilters.renewalQuoteAvailable === 'Yes';
    }

    get isRenewalQuoteNo() {
        return this.localFilters.renewalQuoteAvailable === 'No';
    }

    get isDownloadableCarrierAll() {
        return this.localFilters.downloadableCarrier === 'All';
    }

    get isDownloadableCarrierYes() {
        return this.localFilters.downloadableCarrier === 'Yes';
    }

    get isDownloadableCarrierNo() {
        return this.localFilters.downloadableCarrier === 'No';
    }

    // Event handlers
    handleStageChange(event) {
        this.localFilters.stageFilter = event.detail.value;
    }

    handleRiskFlagChange(event) {
        this.localFilters.riskFlagFilter = event.detail.value;
    }

    handleDueTodayChange(event) {
        this.localFilters.dueTodayFilter = event.target.checked;
    }

    handleOverdueChange(event) {
        this.localFilters.overdueFilter = event.target.checked;
    }

    handleFutureDueChange(event) {
        this.localFilters.futureDueFilter = event.target.checked;
    }

    handleRenewalQuoteChange(event) {
        this.localFilters.renewalQuoteAvailable = event.currentTarget.dataset.value;
    }

    handlePaymentModeChange(event) {
        this.localFilters.paymentMode = event.currentTarget.dataset.value;
    }

    handleBillingTypeChange(event) {
        this.localFilters.billingTypeFilter = event.detail.value;
    }

    handleCustomerTierChange(event) {
        this.localFilters.customerTierFilter = event.detail.value;
    }

    handleDownloadableCarrierChange(event) {
        this.localFilters.downloadableCarrier = event.currentTarget.dataset.value;
    }

    handleExpirationDateChange(event) {
        this.localFilters.expirationDateFilter = event.target.value;
    }

    handleFollowUpDateChange(event) {
        this.localFilters.followUpDateFilter = event.target.value;
    }

    handleDepartmentChange(event) {
        this.localFilters.departmentFilter = event.detail.value;
    }

    handleLobChange(event) {
        this.localFilters.lobFilter = event.detail.value;
    }

    handleMoreFiltersToggle() {
        this.moreFiltersExpanded = !this.moreFiltersExpanded;
    }

    handleApplyFilters() {
        this.dispatchEvent(new CustomEvent('filterchange', {
            detail: this.localFilters
        }));
    }

    handleResetFilters() {
        this.localFilters = {
            stageFilter: [],
            riskFlagFilter: [],
            dueTodayFilter: false,
            overdueFilter: false,
            futureDueFilter: false,
            renewalQuoteAvailable: 'All',
            paymentMode: 'Autopay',
            billingTypeFilter: [],
            customerTierFilter: [],
            downloadableCarrier: 'All',
            expirationDateFilter: '',
            followUpDateFilter: '',
            billingCompanyFilter: [],
            branchFilter: [],
            departmentFilter: [],
            lobFilter: [],
            primaryProducerFilter: [],
            accountManagerFilter: [],
            csrFilter: []
        };
        this.handleApplyFilters();
    }
}
