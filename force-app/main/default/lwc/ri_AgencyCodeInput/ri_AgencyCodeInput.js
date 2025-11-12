import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getRecordNotifyChange } from 'lightning/uiRecordApi';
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
    @track currentBillingCompanyName = '';
    initialBillingCompanyId = null;
    initialBillingCompanyName = '';
    
    // Billing company fields
    @track showCarrierSelector = true;
    @track selectedCarrierId = null;
    @track selectedCarrier = null;
    @track carrierOptions = [];
    @track filteredCarrierOptions = [];
    @track carrierSearchKey = '';
    @track showCarrierDropdown = false;
    
    // Manual agency code input
    @track manualAgencyCode = '';
    @track showManualInput = false;
    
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
            const billingCompanyField = result.data.fields.VRNA__Billing_Company__c;
            const billingCompany = billingCompanyField?.value;
            const isHouse = result.data.fields.VRNA__House__c?.value;
            const billingCompanyDisplay = billingCompanyField?.displayValue || '';
            
            // Store billedViaBroker value
            this.billedViaBroker = billedViaBroker;
            this.currentBillingCompanyName = billingCompanyDisplay;
            this.initialBillingCompanyId = billingCompany;
            this.initialBillingCompanyName = billingCompanyDisplay;
            
            // If billed via broker, don't perform any operations
            if (billedViaBroker) {
                return;
            }
            
            // Update agencyCodeValue from the record (this is our source of truth)
            this.agencyCodeValue = agencyCode || '';
            
            // Always show carrier selector
            this.showCarrierSelector = true;
            this.syncSelectedCarrierWithInitial();
            
            if (this.carrierOptions.length === 0) {
                this.loadAvailableCarriers();
            } else if (this.initialBillingCompanyId) {
                this.loadAgencyCodesForCarrier();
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
                
                // Show manual input ONLY if no options are available
                if (this.options.length === 0) {
                    // Only show manual input when carrier selector is NOT required
                    this.showManualInput = !this.showCarrierSelector;
                    this.manualAgencyCode = '';
                } else {
                    // Options available, hide manual input
                    this.showManualInput = false;
                }
            })
            .catch(error => {
                console.error('Error loading agency codes:', error);
                this.showToast('Error', 'Error loading agency codes: ' + this.getErrorMessage(error), 'error');
                this.options = [];
                this.filteredOptions = [];
                // Only show manual input when carrier selector is NOT required
                this.showManualInput = !this.showCarrierSelector;
                this.manualAgencyCode = '';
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
        this.showManualInput = false; // Hide manual input when option is selected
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
        if (this.billedViaBroker) return;
        
        // If called from manual input with carrier selector, delegate to handleSaveBoth
        if (this.showCarrierSelector && this.showManualInput && this.manualAgencyCode) {
            this.handleSaveBoth();
            return;
        }
        
        if (!this.selectedOption) return;
        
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
            getRecordNotifyChange([{ recordId: this.recordId }]);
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
        // For manual input when carrier selector is visible
        if (this.showCarrierSelector && this.showManualInput) {
            return this.isManualSaveDisabled;
        }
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

                this.syncSelectedCarrierWithInitial(true);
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
            this.currentBillingCompanyName = carrier.name;
            this.carrierSearchKey = '';
            this.showCarrierDropdown = false;
            this.loadAgencyCodesForCarrier();
        }
    }
    
    clearCarrierSearch() {
        this.carrierSearchKey = '';
        this.selectedCarrierId = null;
        this.selectedCarrier = null;
        this.currentBillingCompanyName = '';
        this.filteredCarrierOptions = this.carrierOptions.slice(0, 3);
        this.options = [];
        this.filteredOptions = [];
        this.showManualInput = false; // Hide manual input when carrier is cleared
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
            
            // Show manual input ONLY if no options are available
            if (this.options.length === 0) {
                this.showManualInput = true;
                this.manualAgencyCode = '';
            } else {
                // Options available, hide manual input
                this.showManualInput = false;
            }
        })
        .catch(error => {
            this.showToast('Error', 'Error loading agency codes: ' + this.getErrorMessage(error), 'error');
            this.options = [];
            this.filteredOptions = [];
            this.showManualInput = true;
            this.manualAgencyCode = '';
        })
        .finally(() => {
            this.loading = false;
        });
    }
    
    handleChangeBillingCompany() {
        this.showCarrierSelector = true;
        this.selectedCarrierId = this.initialBillingCompanyId;
        this.selectedCarrier = this.initialBillingCompanyName ? { id: this.initialBillingCompanyId, name: this.initialBillingCompanyName, label: this.initialBillingCompanyName } : null;
        this.carrierSearchKey = '';
        this.options = [];
        this.filteredOptions = [];
        this.showManualInput = false;
        this.manualAgencyCode = '';
        if (this.carrierOptions.length === 0) {
            this.loadAvailableCarriers();
        } else if (this.selectedCarrierId) {
            this.loadAgencyCodesForCarrier();
        }
    }
    
    handleSaveBoth() {
        if (this.billedViaBroker) return;
        
        if (!this.selectedCarrierId) {
            this.showToast('Error', 'Please select a Billing Company', 'error');
            return;
        }
        
        // Get agency code from either selected option or manual input
        const agencyCodeToSave = this.selectedOption 
            ? this.selectedOption.code 
            : (this.manualAgencyCode ? this.manualAgencyCode.trim() : null);
        
        if (!agencyCodeToSave) {
            this.showToast('Error', 'Please select or enter an Agency Code', 'error');
            return;
        }
        
        this.loading = true;
        
        saveBillingCompanyAndAgencyCode({
            policyId: this.recordId,
            billingCompanyId: this.selectedCarrierId,
            agencyCode: agencyCodeToSave
        })
        .then(() => {
            this.showToast('Success', 'Billing Company and Agency Code updated successfully', 'success');
            this.agencyCodeValue = agencyCodeToSave;
            this.showManualInput = false;
            getRecordNotifyChange([{ recordId: this.recordId }]);
            return refreshApex(this.wiredPolicyResult);
        })
        .then(() => {
            this.clearSelection();
            this.manualAgencyCode = '';
            this.carrierSearchKey = '';
            this.syncSelectedCarrierWithInitial();
            if (this.selectedCarrierId) {
                this.loadAgencyCodesForCarrier();
            }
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
    
    syncSelectedCarrierWithInitial(forceLoadCodes = false) {
        if (!this.initialBillingCompanyId) {
            this.selectedCarrierId = null;
            this.selectedCarrier = null;
            this.currentBillingCompanyName = '';
            return;
        }

        const matchedCarrier = this.carrierOptions.find(carrier => carrier.id === this.initialBillingCompanyId);
        if (matchedCarrier) {
            this.selectedCarrierId = matchedCarrier.id;
            this.selectedCarrier = matchedCarrier;
            this.currentBillingCompanyName = matchedCarrier.name;
            if (forceLoadCodes) {
                this.loadAgencyCodesForCarrier();
            }
        } else {
            this.selectedCarrierId = this.initialBillingCompanyId;
            this.selectedCarrier = this.initialBillingCompanyName
                ? { id: this.initialBillingCompanyId, name: this.initialBillingCompanyName, label: this.initialBillingCompanyName }
                : null;
            this.currentBillingCompanyName = this.initialBillingCompanyName || '';
        }
    }
    
    // Manual agency code handlers
    handleManualAgencyCodeChange(event) {
        this.manualAgencyCode = event.target.value;
    }
    
    handleManualAgencyCodeSave() {
        if (this.billedViaBroker) return;
        
        if (!this.manualAgencyCode || this.manualAgencyCode.trim() === '') {
            this.showToast('Error', 'Please enter an Agency Code', 'error');
            return;
        }
        
        // If carrier selector is visible, reuse handleSaveBoth for both billing company and agency code
        if (this.showCarrierSelector && this.selectedCarrierId) {
            this.handleSaveBoth();
            return;
        }
        
        const newAgencyCode = this.manualAgencyCode.trim();
        
        // Check if the value has actually changed
        if (newAgencyCode === this.agencyCodeValue) {
            this.showToast('Info', 'No changes to save', 'info');
            this.manualAgencyCode = '';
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
            this.manualAgencyCode = '';
            getRecordNotifyChange([{ recordId: this.recordId }]);
            return refreshApex(this.wiredPolicyResult);
        })
        .catch(error => {
            this.showToast('Error', 'Error saving agency code: ' + this.getErrorMessage(error), 'error');
        })
        .finally(() => {
            this.loading = false;
        });
    }
    
    get isManualSaveDisabled() {
        const hasAgencyCode = this.manualAgencyCode && this.manualAgencyCode.trim() !== '';
        
        // If carrier selector is visible, also check that a carrier is selected
        if (this.showCarrierSelector) {
            return this.loading || !hasAgencyCode || !this.selectedCarrierId;
        }
        
        return this.loading || !hasAgencyCode;
    }
}