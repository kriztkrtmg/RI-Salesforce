import { LightningElement, api, wire, track } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getAgencyCodeOptions from '@salesforce/apex/RI_AgencyCodeLookupController.getAgencyCodeOptions';
import saveAgencyCode from '@salesforce/apex/RI_AgencyCodeLookupController.saveAgencyCode';
import AGENCY_CODE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency_Code__c';
import PRIMARY_PRODUCER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Primary_Producer__c';
import BILLING_COMPANY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__c';
import HOUSE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__House__c';
import BILLED_VIA_BROKER_FIELD from '@salesforce/schema/VRNA__Policy__c.Billed_Via_Broker__c';

export default class Ri_AgencyCodeInput extends LightningElement {
    @api recordId;
    
    @track searchKey = '';
    @track options = [];
    @track filteredOptions = [];
    @track selectedOption = null;
    @track loading = false;
    @track showDropdown = false;
    @track isRequired = false;
    @track showSelectedValue = false;
    
    agencyCodeValue = '';
    wiredPolicyResult;
    blurTimeout;
    
    // Wire to get policy field values for reactive updates
    @wire(getRecord, { 
        recordId: '$recordId', 
        fields: [
            AGENCY_CODE_FIELD, 
            PRIMARY_PRODUCER_FIELD, 
            BILLING_COMPANY_FIELD, 
            HOUSE_FIELD, 
            BILLED_VIA_BROKER_FIELD
        ] 
    })
    wiredPolicy(result) {
        this.wiredPolicyResult = result;
        if (result.data) {
            const agencyCode = result.data.fields.VRNA__Agency_Code__c?.value;
            const billedViaBroker = result.data.fields.Billed_Via_Broker__c?.value;
            const primaryProducer = result.data.fields.VRNA__Primary_Producer__c?.value;
            const billingCompany = result.data.fields.VRNA__Billing_Company__c?.value;
            const isHouse = result.data.fields.VRNA__House__c?.value;
            
            this.isRequired = !billedViaBroker;
            
            // Update agencyCodeValue from the record (this is our source of truth)
            this.agencyCodeValue = agencyCode || '';
            
            // Load options when primary producer or carrier changes
            if (primaryProducer || isHouse) {
                this.loadAgencyCodeOptions();
            }
        } else if (result.error) {
            this.showToast('Error', 'Error loading policy details: ' + this.getErrorMessage(result.error), 'error');
        }
    }
    
    connectedCallback() {
        this.loadAgencyCodeOptions();
    }
    
    loadAgencyCodeOptions() {
        if (!this.recordId) return;
        
        this.loading = true;
        getAgencyCodeOptions({ policyId: this.recordId })
            .then(data => {

                // Add formatted state for each option
                this.options = (data || []).map(option => ({
                    ...option,
                    formattedState: this.formatState(option.state)
                }));
                this.filteredOptions = this.options;
                
                
                // If only one option, auto-select and auto-save it (only if value is different)
                if (this.options.length === 1) {
                    const singleOption = this.options[0];
                    
                    // Only auto-save if the value has changed
                    if (singleOption.code !== this.agencyCodeValue) {
                        this.selectedOption = singleOption;
                        this.showSelectedValue = true;
                        this.agencyCodeValue = singleOption.code;
                        
                        // Auto-save silently without toast notification
                        saveAgencyCode({ 
                            policyId: this.recordId, 
                            agencyCode: this.agencyCodeValue 
                        })
                        .then(() => {
                            return refreshApex(this.wiredPolicyResult);
                        })
                        .then(() => {
                            // Clear the selection display after auto-save
                            this.searchKey = '';
                            this.selectedOption = null;
                            this.showSelectedValue = false;
                            this.showDropdown = false;
                        })
                        .catch(error => {
                            this.showToast('Error', 'Error auto-saving agency code: ' + this.getErrorMessage(error), 'error');
                        });
                    }
                }
            })
            .catch(error => {
                console.error('Error loading agency codes:', error);
                this.showToast('Error', 'Error loading agency codes: ' + this.getErrorMessage(error), 'error');
                this.options = [];
                this.filteredOptions = [];
            })
            .finally(() => {
                this.loading = false;
            });
    }
    
    handleSearchKeyChange(event) {
        this.searchKey = event.target.value;
        
        // Filter options based on search key
        if (this.searchKey) {
            const searchLower = this.searchKey.toLowerCase();
            this.filteredOptions = this.options.filter(option => 
                option.code.toLowerCase().includes(searchLower) ||
                option.label.toLowerCase().includes(searchLower)
            );
        } else {
            this.filteredOptions = this.options;
        }
        
        // Show dropdown if we have filtered options
        this.showDropdown = this.filteredOptions.length > 0;
    }
    
    handleKeyDown(event) {
        // Handle Enter key - if there's a filtered option, select the first one
        if (event.key === 'Enter') {
            event.preventDefault();
            if (this.filteredOptions.length > 0) {
                this.selectOption(this.filteredOptions[0]);
            }
        }
    }
    
    handleFocus() {
        // Initialize filtered options with all options if not already set
        if (this.filteredOptions.length === 0 && this.options.length > 0) {
            this.filteredOptions = this.options;
        }
        
        // Show dropdown if we have options
        if (this.filteredOptions.length > 0) {
            this.showDropdown = true;
        }
    }
    
    handleBlur() {
        // Delay hiding dropdown to allow click on option
        this.blurTimeout = setTimeout(() => {
            this.showDropdown = false;
        }, 300);
    }
    
    handleOptionClick(event) {
        const selectedId = event.currentTarget.dataset.id;
        const option = this.options.find(opt => opt.id === selectedId);
        
        if (option) {
            this.selectOption(option);
        }
    }
    
    selectOption(option) {
        if (this.blurTimeout) {
            clearTimeout(this.blurTimeout);
        }
        this.selectedOption = option;
        this.searchKey = '';
        this.showDropdown = false;
        this.showSelectedValue = true;
    }
    
    clearSearch() {
        this.searchKey = '';
        this.filteredOptions = this.options;
        this.showDropdown = false;
    }
    
    handleUpdate() {
        if (!this.selectedOption) {
            return;
        }
        
        const newAgencyCode = this.selectedOption.code;
        
        // Check if the value has actually changed
        if (newAgencyCode === this.agencyCodeValue) {
            this.showToast('Info', 'No changes to save', 'info');
            this.selectedOption = null;
            this.showSelectedValue = false;
            return;
        }
        
        this.loading = true;
        this.agencyCodeValue = newAgencyCode;
        
        saveAgencyCode({ 
            policyId: this.recordId, 
            agencyCode: this.agencyCodeValue 
        })
        .then(() => {
            this.showToast('Success', 'Agency Code updated successfully', 'success');
            return refreshApex(this.wiredPolicyResult);
        })
        .then(() => {
            // Clear the selection display after save
            this.searchKey = '';
            this.selectedOption = null;
            this.showSelectedValue = false;
            this.showDropdown = false;
        })
        .catch(error => {
            this.showToast('Error', 'Error saving agency code: ' + this.getErrorMessage(error), 'error');
        })
        .finally(() => {
            this.loading = false;
        });
    }
    
    
    get isDisabled() {
        return this.loading || this.options.length === 0;
    }
    
    get hasOptions() {
        return this.options.length > 0;
    }
    
    get hasNoOptions() {
        return this.options.length === 0;
    }
    
    get noOptionsMessage() {
        return 'No agency codes available. Please ensure Primary Producer and Billing Carrier are set.';
    }
    
    get isUpdateDisabled() {
        return !this.selectedOption || this.loading;
    }
    
    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
    
    getErrorMessage(error) {
        if (error.body && error.body.message) {
            return error.body.message;
        } else if (error.message) {
            return error.message;
        }
        return 'Unknown error';
    }
    
    formatState(state) {
        if (!state) {
            return '';
        }
        
        // Handle multiple states - show first few with truncation
        const states = state.split(';');
        
        if (states.length > 10) {
            // Show first 10 states and add "..."
            const displayStates = states.slice(0, 10).join(', ');
            return `${displayStates}... (+${states.length - 10} more)`;
        } else {
            // Show all states separated by comma
            return states.join(', ');
        }
    }
}

