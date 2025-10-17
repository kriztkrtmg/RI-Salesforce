import { LightningElement, api, wire, track } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getAgencyCodeOptions from '@salesforce/apex/RI_AgencyCodeLookupController.getAgencyCodeOptions';
import saveAgencyCode from '@salesforce/apex/RI_AgencyCodeLookupController.saveAgencyCode';
import getAvailableCarriers from '@salesforce/apex/RI_AgencyCodeLookupController.getAvailableCarriers';
import getAgencyCodesForCarrier from '@salesforce/apex/RI_AgencyCodeLookupController.getAgencyCodesForCarrier';
import saveBillingCompanyAndAgencyCode from '@salesforce/apex/RI_AgencyCodeLookupController.saveBillingCompanyAndAgencyCode';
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
    
    // Billing company fields
    @track showCarrierSelector = false;
    @track selectedCarrierId = null;
    @track selectedCarrier = null;
    @track carrierOptions = [];
    @track filteredCarrierOptions = [];
    @track carrierSearchKey = '';
    @track showCarrierDropdown = false;
    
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
            
            // Check if we need to show carrier selector
            // Show selector when: billing company is missing AND (it's a house account OR has a producer)
            this.showCarrierSelector = !billingCompany && (isHouse || primaryProducer);
            
            // Load carrier options if needed
            if (this.showCarrierSelector && this.carrierOptions.length === 0) {
                this.loadAvailableCarriers();
            }
            
            // Load agency code options when both producer and billing company exist, or when it's a house account
            if ((primaryProducer && billingCompany) || isHouse) {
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
    
    get carrierInputValue() {
        return this.selectedCarrier ? this.selectedCarrier.name : this.carrierSearchKey;
    }
    
    get showCarrierClearButton() {
        return this.selectedCarrier || this.carrierSearchKey;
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
    
    get needsCarrier() {
        return this.showCarrierSelector;
    }
    
    // Billing company methods
    loadAvailableCarriers() {
        this.loading = true;
        
        getAvailableCarriers({ policyId: this.recordId })
            .then(data => {
                this.carrierOptions = (data || []).map(carrier => ({
                    id: carrier.id,
                    name: carrier.name,
                    label: carrier.label
                }));
                // Limit to 3 items for initial display
                this.filteredCarrierOptions = this.carrierOptions.slice(0, 3);
            })
            .catch(error => {
                this.showToast('Error', 'Error loading carriers: ' + this.getErrorMessage(error), 'error');
                this.carrierOptions = [];
                this.filteredCarrierOptions = [];
            })
            .finally(() => {
                this.loading = false;
            });
    }
    
    handleCarrierSearchChange(event) {
        this.carrierSearchKey = event.target.value;
        
        // If user is typing and we have a selected carrier, clear the selection
        if (this.carrierSearchKey && this.selectedCarrier) {
            this.selectedCarrier = null;
            this.selectedCarrierId = null;
        }
        
        let filtered = [];
        if (!this.carrierSearchKey) {
            filtered = this.carrierOptions;
        } else {
            const searchLower = this.carrierSearchKey.toLowerCase();
            filtered = this.carrierOptions.filter(carrier =>
                carrier.name.toLowerCase().includes(searchLower)
            );
        }
        
        // Limit to 3 items for display
        this.filteredCarrierOptions = filtered.slice(0, 3);
    }
    
    handleCarrierFocus() {
        this.showCarrierDropdown = true;
    }
    
    handleCarrierBlur() {
        // Delay to allow click event to fire
        setTimeout(() => {
            this.showCarrierDropdown = false;
        }, 200);
    }
    
    handleCarrierOptionClick(event) {
        const carrierId = event.currentTarget.dataset.id;
        const carrier = this.carrierOptions.find(c => c.id === carrierId);
        
        if (carrier) {
            this.selectedCarrierId = carrierId;
            this.selectedCarrier = carrier;
            this.carrierSearchKey = ''; // Clear search key to show carrier name in input
            this.showCarrierDropdown = false;
            
            // Load agency codes for selected carrier
            this.loadAgencyCodesForCarrier();
        }
    }
    
    clearCarrierSearch() {
        this.carrierSearchKey = '';
        this.selectedCarrierId = null;
        this.selectedCarrier = null;
        this.filteredCarrierOptions = this.carrierOptions.slice(0, 3);
        this.options = [];
        this.filteredOptions = [];
    }
    
    loadAgencyCodesForCarrier() {
        this.loading = true;
        
        getAgencyCodesForCarrier({ 
            policyId: this.recordId, 
            billingCompanyId: this.selectedCarrierId 
        })
        .then(data => {
            this.options = (data || []).map(option => ({
                ...option,
                formattedState: this.formatState(option.state)
            }));
            this.filteredOptions = this.options;
        })
        .catch(error => {
            this.showToast('Error', 'Error loading agency codes: ' + this.getErrorMessage(error), 'error');
            this.options = [];
            this.filteredOptions = [];
        })
        .finally(() => {
            this.loading = false;
        });
    }
    
    handleSaveBoth() {
        if (!this.selectedCarrierId) {
            this.showToast('Error', 'Please select a Billing Company', 'error');
            return;
        }
        
        if (!this.selectedOption) {
            this.showToast('Error', 'Please select an Agency Code', 'error');
            return;
        }
        
        this.loading = true;
        
        saveBillingCompanyAndAgencyCode({
            policyId: this.recordId,
            billingCompanyId: this.selectedCarrierId,
            agencyCode: this.selectedOption.code
        })
        .then(() => {
            this.showToast('Success', 'Billing Company and Agency Code updated successfully', 'success');
            this.agencyCodeValue = this.selectedOption.code;
            this.showCarrierSelector = false;
            
            return refreshApex(this.wiredPolicyResult);
        })
        .then(() => {
            this.searchKey = '';
            this.selectedOption = null;
            this.selectedCarrierId = null;
            this.selectedCarrier = null;
            this.carrierSearchKey = '';
            this.showSelectedValue = false;
            this.showDropdown = false;
        })
        .catch(error => {
            this.showToast('Error', 'Error updating policy: ' + this.getErrorMessage(error), 'error');
        })
        .finally(() => {
            this.loading = false;
        });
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

    get carrierIconName() {
        return this.selectedCarrier ? 'standard:account' : 'utility:search';
    }
}

