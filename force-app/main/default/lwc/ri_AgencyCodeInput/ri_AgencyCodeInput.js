import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getAgencyCodeOptions from '@salesforce/apex/RI_AgencyCodeLookupController.getAgencyCodeOptions';
import getPolicyDetails from '@salesforce/apex/RI_AgencyCodeLookupController.getPolicyDetails';
import saveAgencyCode from '@salesforce/apex/RI_AgencyCodeLookupController.saveAgencyCode';
import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import AGENCY_CODE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency_Code__c';
import PRIMARY_PRODUCER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Primary_Producer__c';
import ISSUING_CARRIER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__c';
import HOUSE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__House__c';
import BILLED_VIA_BROKER_FIELD from '@salesforce/schema/VRNA__Policy__c.Billed_Via_Broker__c';

export default class Ri_AgencyCodeInput extends LightningElement {
    @api recordId;
    @api label = 'Agency Code';
    @api placeholder = 'Search or select agency code';
    
    @track searchKey = '';
    @track options = [];
    @track filteredOptions = [];
    @track selectedOption = null;
    @track loading = false;
    @track showDropdown = false;
    @track isRequired = false;
    @track showSelectedValue = false;
    @track pendingValue = '';
    
    agencyCodeValue = '';
    policyDetails = null;
    wiredPolicyResult;
    blurTimeout;
    
    // Wire to get policy field values for reactive updates
    @wire(getRecord, { 
        recordId: '$recordId', 
        fields: [AGENCY_CODE_FIELD, PRIMARY_PRODUCER_FIELD, ISSUING_CARRIER_FIELD, HOUSE_FIELD, BILLED_VIA_BROKER_FIELD] 
    })
    wiredPolicy(result) {
        this.wiredPolicyResult = result;
        if (result.data) {
            const agencyCode = result.data.fields.VRNA__Agency_Code__c?.value;
            const billedViaBroker = result.data.fields.Billed_Via_Broker__c?.value;
            const primaryProducer = result.data.fields.VRNA__Primary_Producer__c?.value;
            const issuingCarrier = result.data.fields.VRNA__Issuing_Carrier__c?.value;
            const isHouse = result.data.fields.VRNA__House__c?.value;
            
            this.isRequired = !billedViaBroker;
            
            if (agencyCode) {
                this.agencyCodeValue = agencyCode;
                this.searchKey = agencyCode;
            }
            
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
                console.log('Agency Code Options received:', data);
                this.options = data || [];
                this.filteredOptions = this.options;
                
                console.log('Options count:', this.options.length);
                
                // If only one option, auto-select it
                if (this.options.length === 1 && !this.agencyCodeValue) {
                    this.selectOption(this.options[0]);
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
        
        this.showDropdown = this.filteredOptions.length > 0 && this.searchKey;
    }
    
    handleKeyDown(event) {
        // Set pending value on Enter key
        if (event.key === 'Enter') {
            event.preventDefault();
            this.pendingValue = this.searchKey;
            this.showDropdown = false;
            this.showSelectedValue = true;
        }
    }
    
    handleFocus() {
        if (this.filteredOptions.length > 0) {
            this.showDropdown = true;
        }
    }
    
    handleBlur() {
        // Delay hiding dropdown to allow click on option
        this.blurTimeout = setTimeout(() => {
            this.showDropdown = false;
            
            // Set pending value for manual entry
            if (this.searchKey !== this.agencyCodeValue && this.searchKey.trim() !== '') {
                this.pendingValue = this.searchKey;
                this.showSelectedValue = true;
            }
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
        this.selectedOption = option;
        this.searchKey = option.code;
        this.pendingValue = option.code;
        this.showDropdown = false;
        this.showSelectedValue = true;
    }
    
    clearSearch() {
        this.searchKey = '';
        this.agencyCodeValue = '';
        this.pendingValue = '';
        this.selectedOption = null;
        this.filteredOptions = this.options;
        this.showDropdown = false;
        this.showSelectedValue = false;
        
        // Clear value in database
        this.saveValue();
    }
    
    handleUpdate() {
        this.agencyCodeValue = this.pendingValue;
        this.showSelectedValue = false;
        this.saveValue();
    }
    
    handleCancelSelection() {
        this.pendingValue = '';
        this.selectedOption = null;
        this.showSelectedValue = false;
        this.searchKey = this.agencyCodeValue; // Reset to current saved value
    }
    
    saveValue() {
        if (!this.recordId) return;
        
        saveAgencyCode({ 
            policyId: this.recordId, 
            agencyCode: this.agencyCodeValue 
        })
        .then(() => {
            this.showToast('Success', 'Agency Code updated successfully', 'success');
            // Refresh the record
            return refreshApex(this.wiredPolicyResult);
        })
        .catch(error => {
            this.showToast('Error', 'Error saving agency code: ' + this.getErrorMessage(error), 'error');
        });
    }
    
    get isDisabled() {
        return this.loading || this.options.length === 0;
    }
    
    get inputClass() {
        return this.isRequired && !this.agencyCodeValue ? 'slds-input slds-has-error' : 'slds-input';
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
}

