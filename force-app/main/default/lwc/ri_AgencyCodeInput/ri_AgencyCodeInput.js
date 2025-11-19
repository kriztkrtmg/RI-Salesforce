import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getRecordNotifyChange } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getAgencyCodeOptions from '@salesforce/apex/RI_AgencyCodeLookupController.getAgencyCodeOptions';
import saveAgencyCode from '@salesforce/apex/RI_AgencyCodeLookupController.saveAgencyCode';
import getAvailableCarriers from '@salesforce/apex/RI_AgencyCodeLookupController.getAvailableCarriers';
import getAgencyCodesForCarrier from '@salesforce/apex/RI_AgencyCodeLookupController.getAgencyCodesForCarrier';
import saveBillingCompanyAndAgencyCode from '@salesforce/apex/RI_AgencyCodeLookupController.saveBillingCompanyAndAgencyCode';
import saveBillingCompanyAgencyCodeAndUWContact from '@salesforce/apex/RI_AgencyCodeLookupController.saveBillingCompanyAgencyCodeAndUWContact';
import createUWContact from '@salesforce/apex/RI_UWContactLookupController.createUWContact';
import getUWContacts from '@salesforce/apex/RI_UWContactLookupController.getUWContacts';
import AGENCY_CODE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency_Code__c';
import PRIMARY_PRODUCER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Primary_Producer__c';
import BILLING_COMPANY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__c';
import HOUSE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__House__c';
import BILLED_VIA_BROKER_FIELD from '@salesforce/schema/VRNA__Policy__c.Billed_Via_Broker__c';
import UW_CONTACT_FIELD from '@salesforce/schema/VRNA__Policy__c.UW_Contact__c';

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
    
    // UW Contact fields
    @track uwContactSearchKey = '';
    @track contacts = [];
    @track filteredContacts = [];
    @track selectedContact = null;
    @track showUWContactDropdown = false;
    @track showSelectedUWContact = false;
    
    // Create new contact form
    @track showCreateForm = false;
    @track firstName = '';
    @track lastName = '';
    @track email = '';
    @track phone = '';
    
    agencyCodeValue = '';
    uwContactId = null;
    uwContactName = null;
    wiredPolicyResult;
    blurTimeout;
    uwContactBlurTimeout;
    billedViaBroker = false;
    
    // Wire to get policy field values for reactive updates
    @wire(getRecord, { 
        recordId: '$recordId', 
        fields: [
            AGENCY_CODE_FIELD, 
            PRIMARY_PRODUCER_FIELD, 
            BILLING_COMPANY_FIELD, 
            HOUSE_FIELD, 
            BILLED_VIA_BROKER_FIELD,
            UW_CONTACT_FIELD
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
            const uwContactField = result.data.fields.UW_Contact__c;
            const uwContact = uwContactField?.value;
            const uwContactDisplay = uwContactField?.displayValue || '';
            
            // Store billedViaBroker value
            this.billedViaBroker = billedViaBroker;
            this.currentBillingCompanyName = billingCompanyDisplay;
            this.initialBillingCompanyId = billingCompany;
            this.initialBillingCompanyName = billingCompanyDisplay;
            // Update agencyCodeValue from the record (this is our source of truth)
            this.agencyCodeValue = agencyCode || '';
            // Update UW Contact values
            this.uwContactId = uwContact;
            this.uwContactName = uwContactDisplay;
            
            // Always show carrier selector
            this.showCarrierSelector = true;
            this.syncSelectedCarrierWithInitial();
            
            if (this.carrierOptions.length === 0) {
                this.loadAvailableCarriers();
            } else if (this.initialBillingCompanyId) {
                this.loadAgencyCodesForCarrier();
                this.loadContactsForBillingCompany(this.initialBillingCompanyId);
            }
            
            // Load agency code options when both producer and billing company exist, or when it's a house account
            if ((primaryProducer && billingCompany) || isHouse) {
                this.loadAgencyCodeOptions();
            }
            
            // Load contacts if billing company exists
            if (billingCompany) {
                this.loadContactsForBillingCompany(billingCompany);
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
            this.loadContactsForBillingCompany(carrier.id);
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
        this.contacts = [];
        this.filteredContacts = [];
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
        if (!this.selectedCarrierId) {
            this.showToast('Error', 'Please select a Billing Company', 'error');
            return;
        }
        
        // Get agency code from either selected option or manual input
        const agencyCodeToSave = this.selectedOption 
            ? this.selectedOption.code 
            : (this.manualAgencyCode ? this.manualAgencyCode.trim() : null);
        
        // Get UW Contact if selected
        const uwContactToSave = this.selectedContact ? this.selectedContact.id : null;
        
        // If we have both agency code and UW contact, or if billing company changed, save all three together
        const hasAgencyCode = agencyCodeToSave && agencyCodeToSave !== '';
        const hasUWContact = uwContactToSave !== null;
        const billingCompanyChanged = this.selectedCarrierId !== this.initialBillingCompanyId;
        
        // If billing company changed and we have either agency code or UW contact, save all together
        if (billingCompanyChanged && (hasAgencyCode || hasUWContact)) {
            this.loading = true;
            
            saveBillingCompanyAgencyCodeAndUWContact({
                policyId: this.recordId,
                billingCompanyId: this.selectedCarrierId,
                agencyCode: agencyCodeToSave || null,
                uwContactId: uwContactToSave
            })
            .then(() => {
                this.showToast('Success', 'Billing Company, Agency Code, and UW Contact updated successfully', 'success');
                if (agencyCodeToSave) {
                    this.agencyCodeValue = agencyCodeToSave;
                }
                if (uwContactToSave) {
                    this.uwContactId = uwContactToSave;
                }
                this.showManualInput = false;
                getRecordNotifyChange([{ recordId: this.recordId }]);
                return refreshApex(this.wiredPolicyResult);
            })
            .then(() => {
                this.clearSelection();
                this.clearUWContactSelection();
                this.manualAgencyCode = '';
                this.carrierSearchKey = '';
                this.syncSelectedCarrierWithInitial();
                if (this.selectedCarrierId) {
                    this.loadAgencyCodesForCarrier();
                    this.loadContactsForBillingCompany(this.selectedCarrierId);
                }
            })
            .catch(error => {
                this.showToast('Error', 'Error updating policy: ' + this.getErrorMessage(error), 'error');
            })
            .finally(() => {
                this.loading = false;
            });
            return;
        }
        
        // Otherwise, save just billing company and agency code (backward compatibility)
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
        return true;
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
        if (!this.manualAgencyCode || this.manualAgencyCode.trim() === '') {
            this.showToast('Error', 'Please enter an Agency Code', 'error');
            return;
        }
        
        // If carrier selector is visible, reuse handleSaveBoth for all three fields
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
    
    // UW Contact methods
    loadContactsForBillingCompany(accountId) {
        if (!accountId) return;
        
        this.loading = true;
        getUWContacts({ billingCompanyId: accountId })
            .then(data => {
                this.contacts = data || [];
                this.filteredContacts = this.contacts;
            })
            .catch(error => {
                this.showToast('Error', 'Error loading contacts: ' + this.getErrorMessage(error), 'error');
                this.contacts = [];
                this.filteredContacts = [];
            })
            .finally(() => {
                this.loading = false;
            });
    }
    
    handleUWContactSearchChange(event) {
        this.uwContactSearchKey = event.target.value;
        const searchLower = this.uwContactSearchKey.toLowerCase();
        
        this.filteredContacts = this.uwContactSearchKey
            ? this.contacts.filter(contact => 
                contact.name.toLowerCase().includes(searchLower) ||
                (contact.email && contact.email.toLowerCase().includes(searchLower))
              )
            : this.contacts;
        
        this.showUWContactDropdown = this.filteredContacts.length > 0;
    }
    
    handleUWContactKeyDown(event) {
        if (event.key === 'Enter' && this.filteredContacts.length > 0) {
            event.preventDefault();
            this.selectUWContact(this.filteredContacts[0]);
        }
    }
    
    handleUWContactFocus() {
        if (this.filteredContacts.length === 0 && this.contacts.length > 0) {
            this.filteredContacts = this.contacts;
        }
        if (this.filteredContacts.length > 0) {
            this.showUWContactDropdown = true;
        }
    }
    
    handleUWContactBlur() {
        this.uwContactBlurTimeout = setTimeout(() => {
            this.showUWContactDropdown = false;
        }, 300);
    }
    
    handleUWContactClick(event) {
        const contact = this.contacts.find(c => c.id === event.currentTarget.dataset.id);
        if (contact) {
            this.selectUWContact(contact);
        }
    }
    
    selectUWContact(contact) {
        clearTimeout(this.uwContactBlurTimeout);
        this.selectedContact = contact;
        this.uwContactSearchKey = '';
        this.showUWContactDropdown = false;
        this.showSelectedUWContact = true;
        this.showCreateForm = false;
    }
    
    clearUWContactSearch() {
        this.uwContactSearchKey = '';
        this.filteredContacts = this.contacts;
        this.showUWContactDropdown = false;
    }
    
    clearUWContactSelection() {
        this.uwContactSearchKey = '';
        this.selectedContact = null;
        this.showSelectedUWContact = false;
        this.showUWContactDropdown = false;
    }
    
    handleFirstNameChange(event) {
        this.firstName = event.target.value;
    }
    
    handleLastNameChange(event) {
        this.lastName = event.target.value;
    }
    
    handleEmailChange(event) {
        this.email = event.target.value;
    }
    
    handlePhoneChange(event) {
        this.phone = event.target.value;
    }
    
    handleToggleCreateForm() {
        this.showCreateForm = !this.showCreateForm;
        if (this.showCreateForm) {
            this.clearUWContactSelection();
        }
    }
    
    handleCreateContact() {
        if (!this.firstName || !this.lastName) {
            this.showToast('Error', 'First Name and Last Name are required', 'error');
            return;
        }
        
        const billingCompanyId = this.selectedCarrierId || this.initialBillingCompanyId;
        
        if (!billingCompanyId) {
            this.showToast('Error', 'Please select a Billing Company first', 'error');
            return;
        }
        
        this.loading = true;
        
        createUWContact({
            policyId: this.recordId,
            billingCompanyId: billingCompanyId,
            firstName: this.firstName,
            lastName: this.lastName,
            email: this.email,
            phone: this.phone
        })
        .then(contactId => {
            this.showToast('Success', 'UW Contact created and linked successfully', 'success');
            this.resetForm();
            getRecordNotifyChange([{ recordId: this.recordId }]);
            return refreshApex(this.wiredPolicyResult);
        })
        .then(() => {
            if (billingCompanyId) {
                this.loadContactsForBillingCompany(billingCompanyId);
            }
        })
        .catch(error => {
            this.showToast('Error', 'Error creating contact: ' + this.getErrorMessage(error), 'error');
        })
        .finally(() => {
            this.loading = false;
        });
    }
    
    resetForm() {
        this.firstName = '';
        this.lastName = '';
        this.email = '';
        this.phone = '';
        this.showCreateForm = false;
    }
    
    get hasContacts() {
        return this.contacts.length > 0;
    }
    
    get isUWContactDisabled() {
        return this.loading || !this.hasContacts;
    }
    
    get canCreateContact() {
        return this.firstName && this.lastName && !this.loading;
    }
    
    get isCreateDisabled() {
        return !this.canCreateContact;
    }
    
    get displayBillingCompanyName() {
        return this.currentBillingCompanyName || this.selectedCarrier?.name || 'the selected Billing Company';
    }
}