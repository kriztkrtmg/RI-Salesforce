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
    billedViaBroker = false;
    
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
            
            // Store billedViaBroker value
            this.billedViaBroker = billedViaBroker;
            
            // If billed via broker, don't perform any operations
            if (billedViaBroker) {
                return;
            }
            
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
    
    loadAgencyCodeOptions() {
        if (!this.recordId) return;
        
        this.loading = true;
        getAgencyCodeOptions({ policyId: this.recordId })
            .then(data => {
                this.options = (data || []).map(option => ({
                    ...option,
                    formattedState: this.formatState(option.state)
                }));
                this.filteredOptions = this.options;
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
        const searchLower = this.searchKey.toLowerCase();
        
        // Filter options based on search key
        this.filteredOptions = this.searchKey 
            ? this.options.filter(option => 
                option.code.toLowerCase().includes(searchLower) ||
                option.label.toLowerCase().includes(searchLower)
              )
            : this.options;
        
        this.showDropdown = this.filteredOptions.length > 0;
    }
    
    handleKeyDown(event) {
        if (event.key === 'Enter' && this.filteredOptions.length > 0) {
            event.preventDefault();
            this.selectOption(this.filteredOptions[0]);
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
        const option = this.options.find(opt => opt.id === event.currentTarget.dataset.id);
        if (option) this.selectOption(option);
    }
    
    selectOption(option) {
        clearTimeout(this.blurTimeout);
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
    
    clearSelection() {
        this.searchKey = '';
        this.selectedOption = null;
        this.showSelectedValue = false;
        this.showDropdown = false;
    }
    
    handleUpdate() {
        if (this.billedViaBroker || !this.selectedOption) return;
        
        const newAgencyCode = this.selectedOption.code;
        
        // Check if the value has actually changed
        if (newAgencyCode === this.agencyCodeValue) {
            this.showToast('Info', 'No changes to save', 'info');
            this.clearSelection();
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
        .then(() => this.clearSelection())
        .catch(error => {
            this.showToast('Error', 'Error saving agency code: ' + this.getErrorMessage(error), 'error');
        })
        .finally(() => {
            this.loading = false;
        });
    }
    
    get hasOptions() {
        return this.options.length > 0;
    }
    
    get isDisabled() {
        return this.loading || !this.hasOptions;
    }
    
    get carrierInputValue() {
        return this.selectedCarrier ? this.selectedCarrier.name : this.carrierSearchKey;
    }
    
    get showCarrierClearButton() {
        return this.selectedCarrier || this.carrierSearchKey;
    }
    
    get isUpdateDisabled() {
        return !this.selectedOption || this.loading;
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
        
        // Clear selection if user is typing
        if (this.carrierSearchKey && this.selectedCarrier) {
            this.selectedCarrier = null;
            this.selectedCarrierId = null;
        }
        
        const searchLower = this.carrierSearchKey.toLowerCase();
        const filtered = this.carrierSearchKey
            ? this.carrierOptions.filter(carrier => carrier.name.toLowerCase().includes(searchLower))
            : this.carrierOptions;
        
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
        const carrier = this.carrierOptions.find(c => c.id === event.currentTarget.dataset.id);
        
        if (carrier) {
            this.selectedCarrierId = carrier.id;
            this.selectedCarrier = carrier;
            this.carrierSearchKey = '';
            this.showCarrierDropdown = false;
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
        if (this.billedViaBroker) return;
        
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
            this.clearSelection();
            this.selectedCarrierId = null;
            this.selectedCarrier = null;
            this.carrierSearchKey = '';
        })
        .catch(error => {
            this.showToast('Error', 'Error updating policy: ' + this.getErrorMessage(error), 'error');
        })
        .finally(() => {
            this.loading = false;
        });
    }
    
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
    
    getErrorMessage(error) {
        return error?.body?.message || error?.message || 'Unknown error';
    }
    
    formatState(state) {
        if (!state) return 'All States';
        
        const states = state.split(';');
        return states.length > 10
            ? `${states.slice(0, 10).join(', ')}... (+${states.length - 10} more)`
            : states.join(', ');
    }

    get carrierIconName() {
        return this.selectedCarrier ? 'standard:account' : 'utility:search';
    }
    
    get shouldShowComponent() {
        // Hide component if billed via broker
        return !this.billedViaBroker;
    }
}