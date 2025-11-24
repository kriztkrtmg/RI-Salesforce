import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getRecordNotifyChange } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getAvailableCarriers from '@salesforce/apex/RI_AgencyCodeLookupController.getAvailableCarriers';
import getAgencyCodesForCarrier from '@salesforce/apex/RI_AgencyCodeLookupController.getAgencyCodesForCarrier';
import saveBillingCompanyAgencyCodeAndUWContact from '@salesforce/apex/RI_AgencyCodeLookupController.saveBillingCompanyAgencyCodeAndUWContact';
import createUWContact from '@salesforce/apex/RI_UWContactLookupController.createUWContact';
import getUWContacts from '@salesforce/apex/RI_UWContactLookupController.getUWContacts';
import AGENCY_CODE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency_Code__c';
import BILLING_COMPANY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__c';
import UW_CONTACT_FIELD from '@salesforce/schema/VRNA__Policy__c.UW_Contact__c';
import BILLED_VIA_BROKER_FIELD from '@salesforce/schema/VRNA__Policy__c.Billed_Via_Broker__c';
import BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import RECORD_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.RecordTypeId';

// Constants
const BLUR_DELAY = 300;
const MESSAGE_SCROLL_DELAY = 100;
const MESSAGE_AUTO_HIDE_DELAY = 3000;
const INITIAL_CARRIER_DISPLAY_LIMIT = 3;
const MAX_STATE_DISPLAY = 10;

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
    @track selectedCarrierId = null;
    @track selectedCarrier = null;
    @track carrierOptions = [];
    @track filteredCarrierOptions = [];
    @track carrierSearchKey = '';
    @track showCarrierDropdown = false;
    userClearedBillingCompany = false;
    
    // Manual agency code input
    @track manualAgencyCode = '';
    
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
    wiredPolicyResult;
    blurTimeout;
    uwContactBlurTimeout;
    messageTimeout;
    
    // Policy metadata for validation
    @track billedViaBroker = false;
    initialBilledViaBroker = false;
    billingType = '';
    policyStatus = '';
    recordTypeName = '';
    
    // UI message properties
    @track submitError = '';
    @track successMessage = '';
    
    // Collapsible section states
    @track isAgencyCodeSectionExpanded = false;
    @track isUWContactSectionExpanded = false;
    
    // Wire to get policy field values for reactive updates
    @wire(getRecord, { 
        recordId: '$recordId', 
        fields: [
            AGENCY_CODE_FIELD, 
            BILLING_COMPANY_FIELD, 
            UW_CONTACT_FIELD,
            BILLED_VIA_BROKER_FIELD,
            BILLING_TYPE_FIELD,
            STATUS_FIELD,
            RECORD_TYPE_FIELD
        ] 
    })
    wiredPolicy(result) {
        this.wiredPolicyResult = result;
        if (result.data) {
            const agencyCode = result.data.fields.VRNA__Agency_Code__c?.value;
            const billingCompanyField = result.data.fields.VRNA__Billing_Company__c;
            const billingCompany = billingCompanyField?.value;
            const billingCompanyDisplay = billingCompanyField?.displayValue || '';
            const uwContactField = result.data.fields.UW_Contact__c;
            const uwContact = uwContactField?.value;
            
            // Store policy metadata for validation
            this.billedViaBroker = result.data.fields.Billed_Via_Broker__c?.value || false;
            this.initialBilledViaBroker = this.billedViaBroker;
            this.billingType = result.data.fields.VRNA__Billing_Type__c?.value || '';
            this.policyStatus = result.data.fields.VRNA__Status__c?.value || '';
            
            // Get RecordType name from recordTypeInfo
            if (result.data.recordTypeInfo) {
                this.recordTypeName = result.data.recordTypeInfo.name || '';
            }
            
            this.currentBillingCompanyName = billingCompanyDisplay;
            this.initialBillingCompanyId = billingCompany;
            this.initialBillingCompanyName = billingCompanyDisplay;
            this.agencyCodeValue = agencyCode || '';
            this.uwContactId = uwContact;
            
            this.syncSelectedCarrierWithInitial();
            
            // Load billing company options
            if (this.carrierOptions.length === 0) {
                this.loadAvailableCarriers();
            }
            
            // Load agency codes and contacts if billing company exists
            if (billingCompany) {
                this.loadAgencyCodesForCarrier();
                this.loadContactsForBillingCompany(billingCompany);
            }
        } else if (result.error) {
            this.handleApexError(result.error, 'loading policy details');
        }
    }
    
    handleSearchKeyChange(event) {
        this.searchKey = event.target.value;
        this.filterOptions(this.searchKey, this.options, 'filteredOptions');
        this.showDropdown = this.filteredOptions.length > 0;
    }
    
    filterOptions(searchKey, sourceArray, targetProperty) {
        if (!searchKey) {
            this[targetProperty] = sourceArray;
            return;
        }
        const searchLower = searchKey.toLowerCase();
        this[targetProperty] = sourceArray.filter(item => {
            if (item.code) {
                // Agency code filtering
                return item.code.toLowerCase().includes(searchLower) ||
                       (item.label && item.label.toLowerCase().includes(searchLower));
            }
            if (item.name) {
                // Contact filtering
                return item.name.toLowerCase().includes(searchLower) ||
                       (item.email && item.email.toLowerCase().includes(searchLower));
            }
            return false;
        });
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
        }, BLUR_DELAY);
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
    
    get carrierInputValue() {
        return this.selectedCarrier ? this.selectedCarrier.name : this.carrierSearchKey;
    }
    
    get showCarrierClearButton() {
        return this.selectedCarrier || this.carrierSearchKey;
    }
    
    get isSaveAllDisabled() {
        // Disable if loading
        if (this.loading) {
            return true;
        }
        
        // Check if there are any changes to save
        const billingCompanyId = this.selectedCarrierId || this.initialBillingCompanyId;
        const billingCompanyChanged = this.selectedCarrierId && this.selectedCarrierId !== this.initialBillingCompanyId;
        
        // Get agency code values
        const agencyCodeToSave = this.selectedOption 
            ? this.selectedOption.code 
            : (this.manualAgencyCode ? this.manualAgencyCode.trim() : null);
        const agencyCodeChanged = agencyCodeToSave && agencyCodeToSave !== this.agencyCodeValue;
        
        // Get UW contact - either selected or being created
        const uwContactChanged = this.selectedContact && this.selectedContact.id !== this.uwContactId;
        const isCreatingNewContact = this.showCreateForm && this.firstName && this.lastName;
        const billedViaBrokerChanged = this.billedViaBroker !== this.initialBilledViaBroker;
        
        // Enable if there are any changes (billing company, agency code, UW contact, or billed via broker)
        const hasChanges = billingCompanyChanged || agencyCodeChanged || uwContactChanged || isCreatingNewContact || billedViaBrokerChanged;
        
        // Also enable if billing company exists and at least one field is selected (even if not changed)
        const hasSelections = billingCompanyId && (agencyCodeToSave || this.selectedContact || isCreatingNewContact);
        
        return !hasChanges && !hasSelections;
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
                // Limit to initial display count
                this.filteredCarrierOptions = this.carrierOptions.slice(0, INITIAL_CARRIER_DISPLAY_LIMIT);

                this.syncSelectedCarrierWithInitial(true);
            })
            .catch(error => {
                this.handleApexError(error, 'loading carriers');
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
        
        this.filteredCarrierOptions = filtered.slice(0, INITIAL_CARRIER_DISPLAY_LIMIT);
    }
    
    handleCarrierFocus() {
        this.showCarrierDropdown = true;
    }
    
    handleCarrierBlur() {
        // Delay to allow click event to fire
        setTimeout(() => {
            this.showCarrierDropdown = false;
        }, BLUR_DELAY);
    }
    
    handleCarrierOptionClick(event) {
        const carrier = this.carrierOptions.find(c => c.id === event.currentTarget.dataset.id);
        
        if (carrier) {
            this.selectedCarrierId = carrier.id;
            this.selectedCarrier = carrier;
            this.currentBillingCompanyName = carrier.name;
            this.carrierSearchKey = '';
            this.userClearedBillingCompany = false; // User selected a company, reset cleared flag
            this.showCarrierDropdown = false;
            // Load agency codes and contacts for the selected billing company
            this.loadAgencyCodesForCarrier();
            this.loadContactsForBillingCompany(carrier.id);
        }
    }
    
    clearCarrierSearch() {
        this.carrierSearchKey = '';
        this.selectedCarrierId = null;
        this.selectedCarrier = null;
        this.currentBillingCompanyName = '';
        this.userClearedBillingCompany = true; // Track that user explicitly cleared
        this.filteredCarrierOptions = this.carrierOptions.slice(0, INITIAL_CARRIER_DISPLAY_LIMIT);
        
        // Clear agency code data
        this.options = [];
        this.filteredOptions = [];
        this.selectedOption = null;
        this.showSelectedValue = false;
        this.showDropdown = false;
        this.searchKey = '';
        this.manualAgencyCode = '';
        
        // Clear UW contact data
        this.contacts = [];
        this.filteredContacts = [];
        this.selectedContact = null;
        this.showSelectedUWContact = false;
        this.showUWContactDropdown = false;
        this.uwContactSearchKey = '';
        
        // Clear create form if open
        this.resetForm();
    }
    
    // Billed via Broker handler
    handleBilledViaBrokerChange(event) {
        this.billedViaBroker = event.target.checked;
    }
    
    loadAgencyCodesForCarrier() {
        const carrierId = this.selectedCarrierId || this.initialBillingCompanyId;
        if (!carrierId) return;
        
        this.loading = true;
        
        getAgencyCodesForCarrier({ 
            policyId: this.recordId, 
            billingCompanyId: carrierId 
        })
        .then(data => {
            this.options = (data || []).map(option => ({
                ...option,
                formattedState: this.formatState(option.state)
            }));
            this.filteredOptions = this.options;
            
            // Auto-select if only one option is available
            if (this.options.length === 1) {
                this.selectOption(this.options[0]);
            }
        })
        .catch(error => {
            this.handleApexError(error, 'loading agency codes');
            this.options = [];
            this.filteredOptions = [];
        })
        .finally(() => {
            this.loading = false;
        });
    }
    
    /**
     * @description Unified save method that saves billing company, agency code, and UW contact together
     * If a new contact is being created, it creates the contact first, then updates the policy
     */
    handleSave() {
        // Clear any previous messages
        this.clearMessages();
        
        // Validate billing company is selected
        const billingCompanyId = this.selectedCarrierId || this.initialBillingCompanyId;
        if (!billingCompanyId) {
            this.showUIMessage('Please select a Billing Company', 'error');
            return;
        }
        
        // Get agency code from either selected option or manual input
        const agencyCodeToSave = this.selectedOption 
            ? this.selectedOption.code 
            : (this.manualAgencyCode ? this.manualAgencyCode.trim() : null);
        
        // Check if we need to create a new contact
        const isCreatingNewContact = this.showCreateForm && this.firstName && this.lastName;
        
        // Get UW Contact - either selected existing contact or will be created
        let uwContactToSave = this.selectedContact ? this.selectedContact.id : null;
        
        // Check if there are any changes to save
        const billingCompanyChanged = billingCompanyId !== this.initialBillingCompanyId;
        const agencyCodeChanged = agencyCodeToSave && agencyCodeToSave !== this.agencyCodeValue;
        const uwContactChanged = uwContactToSave && uwContactToSave !== this.uwContactId;
        const billedViaBrokerChanged = this.billedViaBroker !== this.initialBilledViaBroker;
        
        // ========== AGENCY CODE UI VALIDATION ==========
        const finalAgencyCode = this.validateAgencyCode(
            billingCompanyChanged,
            agencyCodeToSave,
            agencyCodeChanged
        );
        if (finalAgencyCode === false) {
            return; // Validation failed, error already shown
        }
        
        // ========== UW CONTACT UI VALIDATION ==========
        const finalUWContact = this.validateUWContact(
            billingCompanyChanged,
            uwContactToSave,
            uwContactChanged,
            isCreatingNewContact
        );
        if (finalUWContact === false) {
            return; // Validation failed, error already shown
        }
        uwContactToSave = finalUWContact;
        
        // Recalculate changes after auto-clearing logic
        const finalAgencyCodeChanged = finalAgencyCode !== this.agencyCodeValue;
        const finalUWContactChanged = uwContactToSave !== this.uwContactId;
        
        if (!billingCompanyChanged && !finalAgencyCodeChanged && !finalUWContactChanged && !isCreatingNewContact && !billedViaBrokerChanged) {
            this.showUIMessage('No changes to save', 'info');
            return;
        }
        
        this.loading = true;
        
        // If creating a new contact, create it first, then save all fields
        let savePromise;
        if (isCreatingNewContact) {
            savePromise = createUWContact({
                policyId: this.recordId,
                billingCompanyId: billingCompanyId,
                firstName: this.firstName,
                lastName: this.lastName,
                email: this.email,
                phone: this.phone
            }).then(contactId => {
                // Now save all fields together with the newly created contact
                return saveBillingCompanyAgencyCodeAndUWContact({
                    policyId: this.recordId,
                    billingCompanyId: billingCompanyId,
                    agencyCode: finalAgencyCode,
                    uwContactId: contactId,
                    billedViaBroker: this.billedViaBroker
                }).then(() => {
                    return contactId; // Return contact ID for later use
                });
            });
        } else {
            savePromise = saveBillingCompanyAgencyCodeAndUWContact({
                policyId: this.recordId,
                billingCompanyId: billingCompanyId,
                agencyCode: finalAgencyCode,
                uwContactId: uwContactToSave,
                billedViaBroker: this.billedViaBroker
            }).then(() => {
                return uwContactToSave; // Return contact ID for later use
            });
        }
        
        savePromise
        .then(finalContactId => {
            const message = isCreatingNewContact 
                ? 'Contact created and all fields updated successfully'
                : 'Billing Company, Agency Code, and UW Contact updated successfully';
            this.showUIMessage(message, 'success');
            
            // Update local values
            if (finalAgencyCode) {
                this.agencyCodeValue = finalAgencyCode;
            } else {
                this.agencyCodeValue = ''; // Clear if null
            }
            if (finalContactId) {
                this.uwContactId = finalContactId;
            } else {
                this.uwContactId = null; // Clear if null
            }
            this.initialBilledViaBroker = this.billedViaBroker;
            this.resetForm();
            getRecordNotifyChange([{ recordId: this.recordId }]);
            return refreshApex(this.wiredPolicyResult);
        })
        .then(() => {
            this.resetAfterSave(billingCompanyId);
        })
        .catch(error => {
            this.handleApexError(error, 'saving policy');
        })
        .finally(() => {
            this.loading = false;
        });
    }
    
    /**
     * @description Cancel button handler - refreshes component and resets all state
     */
    handleCancel() {
        // Clear messages
        this.clearMessages();
        
        // Reset all selections and form state
        this.clearSelection();
        this.clearUWContactSelection();
        this.manualAgencyCode = '';
        this.carrierSearchKey = '';
        this.uwContactSearchKey = '';
        this.searchKey = '';
        this.resetForm();
        this.userClearedBillingCompany = false; // Reset cleared flag
        
        // Refresh the policy record data
        if (this.wiredPolicyResult) {
            refreshApex(this.wiredPolicyResult)
                .then(() => {
                    // After refresh, sync with initial values
                    this.syncSelectedCarrierWithInitial();
                    
                    // Reload options based on current billing company
                    const billingCompanyId = this.selectedCarrierId || this.initialBillingCompanyId;
                    if (billingCompanyId) {
                        this.loadAgencyCodesForCarrier();
                        this.loadContactsForBillingCompany(billingCompanyId);
                    }
                })
                .catch(error => {
                    this.handleApexError(error, 'refreshing component');
                });
        } else {
            // If no wired result yet, just sync with initial
            this.syncSelectedCarrierWithInitial();
            const billingCompanyId = this.selectedCarrierId || this.initialBillingCompanyId;
            if (billingCompanyId) {
                this.loadAgencyCodesForCarrier();
                this.loadContactsForBillingCompany(billingCompanyId);
            }
        }
    }
    
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
    
    showUIMessage(message, type) {
        // Clear any existing messages and timeouts
        this.clearMessages();
        if (this.messageTimeout) {
            clearTimeout(this.messageTimeout);
            this.messageTimeout = null;
        }
        
        if (type === 'error' || type === 'info') {
            this.submitError = message;
            this.scheduleMessageScroll('error');
            this.scheduleMessageHide('error');
        } else if (type === 'success') {
            this.successMessage = message;
            this.scheduleMessageScroll('success');
            this.scheduleMessageHide('success');
        }
    }
    
    scheduleMessageScroll(type) {
        setTimeout(() => {
            this.scrollToMessage(type);
        }, MESSAGE_SCROLL_DELAY);
    }
    
    scheduleMessageHide(type) {
        this.messageTimeout = setTimeout(() => {
            if (type === 'error') {
                this.submitError = '';
            } else {
                this.successMessage = '';
            }
            this.messageTimeout = null;
        }, MESSAGE_AUTO_HIDE_DELAY);
    }
    
    scrollToMessage(type) {
        const messageElement = this.template.querySelector(`.${type === 'error' ? 'submission-error' : 'submission-success'}`);
        if (messageElement) {
            messageElement.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
        }
    }
    
    clearMessages() {
        this.submitError = '';
        this.successMessage = '';
        if (this.messageTimeout) {
            clearTimeout(this.messageTimeout);
            this.messageTimeout = null;
        }
    }
    
    getErrorMessage(error) {
        // Check for validation rule errors and field errors
        if (error?.body) {
            // Check for page-level errors (validation rules)
            if (error.body.pageErrors && error.body.pageErrors.length > 0) {
                return error.body.pageErrors.map(e => e.message).join(' ');
            }
            
            // Check for field-level errors
            if (error.body.output?.fieldErrors) {
                const fieldErrors = error.body.output.fieldErrors;
                const errorMessages = [];
                Object.keys(fieldErrors).forEach(field => {
                    fieldErrors[field].forEach(err => {
                        errorMessages.push(err.message);
                    });
                });
                if (errorMessages.length > 0) {
                    return errorMessages.join(' ');
                }
            }
            
            // Check for output errors
            if (error.body.output?.errors && error.body.output.errors.length > 0) {
                return error.body.output.errors.map(e => e.message).join(' ');
            }
            
            // Standard error message
            if (error.body.message) {
                return error.body.message;
            }
        }
        
        // Fallback to error message or unknown
        return error?.message || 'Unknown error';
    }
    
    formatState(state) {
        if (!state) {
            return 'All States';
        }
        
        const states = state.split(';');
        if (states.length > MAX_STATE_DISPLAY) {
            return `${states.slice(0, MAX_STATE_DISPLAY).join(', ')}... (+${states.length - MAX_STATE_DISPLAY} more)`;
        }
        return states.join(', ');
    }

    get carrierIconName() {
        return this.selectedCarrier ? 'standard:account' : 'utility:search';
    }
    
    syncSelectedCarrierWithInitial(forceLoadCodes = false) {
        // Don't reset if user has explicitly cleared the selection
        if (this.userClearedBillingCompany) {
            return;
        }
        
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
                this.handleApexError(error, 'loading contacts');
                this.contacts = [];
                this.filteredContacts = [];
            })
            .finally(() => {
                this.loading = false;
            });
    }
    
    handleUWContactSearchChange(event) {
        this.uwContactSearchKey = event.target.value;
        this.filterOptions(this.uwContactSearchKey, this.contacts, 'filteredContacts');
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
        }, BLUR_DELAY);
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
    
    resetForm() {
        this.firstName = '';
        this.lastName = '';
        this.email = '';
        this.phone = '';
        this.showCreateForm = false;
    }
    
    get canCreateContact() {
        return this.firstName && this.lastName && this.email && !this.loading;
    }
    
    get hasAgencyCodeOptions() {
        const billingCompanyId = this.selectedCarrierId || this.initialBillingCompanyId;
        return billingCompanyId && this.options && this.options.length > 0;
    }
    
    get showManualAgencyCodeInput() {
        // Show manual input only if no agency code options are available
        const billingCompanyId = this.selectedCarrierId || this.initialBillingCompanyId;
        return billingCompanyId && (!this.options || this.options.length === 0);
    }
    
    get hasUWContactOptions() {
        const billingCompanyId = this.selectedCarrierId || this.initialBillingCompanyId;
        return billingCompanyId && this.contacts && this.contacts.length > 0;
    }
    
    get showAgencyCodeDropdown() {
        return this.showDropdown && this.filteredOptions && this.filteredOptions.length > 0;
    }
    
    get showUWContactDropdownResults() {
        return this.showUWContactDropdown && this.filteredContacts && this.filteredContacts.length > 0;
    }
    
    get showLoadingSpinner() {
        return this.loading && this.hasAgencyCodeOptions;
    }
    
    get showSections() {
        // Hide sections when loading (during save)
        return !this.loading;
    }
    
    get hasBillingCompany() {
        // Show sections only if there's an active billing company selection
        // selectedCarrierId will be set when user selects or when synced with initial value
        // If user clears it, selectedCarrierId becomes null and sections should hide
        return !!this.selectedCarrierId;
    }
    
    get agencyCodeToggleIcon() {
        return this.isAgencyCodeSectionExpanded ? 'utility:chevronup' : 'utility:chevrondown';
    }
    
    get uwContactToggleIcon() {
        return this.isUWContactSectionExpanded ? 'utility:chevronup' : 'utility:chevrondown';
    }
    
    // ========== VALIDATION METHODS ==========
    
    /**
     * @description Validates agency code based on billing company change and billed via broker status
     * @param {boolean} billingCompanyChanged - Whether billing company changed
     * @param {string} agencyCodeToSave - Agency code to save
     * @param {boolean} agencyCodeChanged - Whether agency code changed
     * @returns {string|null|false} Final agency code to save, or false if validation failed
     */
    validateAgencyCode(billingCompanyChanged, agencyCodeToSave, agencyCodeChanged) {
        if (!billingCompanyChanged) {
            return agencyCodeToSave;
        }
        
        if (!this.billedViaBroker) {
            // If billed via broker is false: agency code must be changed and non-empty
            if (!agencyCodeChanged || !agencyCodeToSave) {
                this.showUIMessage(
                    'Agency Code must be changed and cannot be empty when Billing Company is changed (Billed Via Broker is false)',
                    'error'
                );
                return false;
            }
            return agencyCodeToSave;
        } else {
            // If billed via broker is true:
            // - Agency code can be empty
            // - If user did not select any agency code, then empty the agency code
            // - If the agency code is not empty, it must change
            if (!agencyCodeToSave) {
                return null; // Clear existing agency code
            }
            if (this.agencyCodeValue && !agencyCodeChanged) {
                this.showUIMessage(
                    'Agency Code must be changed when Billing Company is changed (Billed Via Broker is true)',
                    'error'
                );
                return false;
            }
            return agencyCodeToSave;
        }
    }
    
    /**
     * @description Validates UW contact based on billing company change and policy criteria
     * @param {boolean} billingCompanyChanged - Whether billing company changed
     * @param {string} uwContactToSave - UW contact ID to save
     * @param {boolean} uwContactChanged - Whether UW contact changed
     * @param {boolean} isCreatingNewContact - Whether creating a new contact
     * @returns {string|null|false} Final UW contact ID to save, or false if validation failed
     */
    validateUWContact(billingCompanyChanged, uwContactToSave, uwContactChanged, isCreatingNewContact) {
        if (!billingCompanyChanged) {
            return uwContactToSave;
        }
        
        const isAgencyBrokerBilledCL = this.isAgencyBrokerBilledCLPolicy();
        
        if (isAgencyBrokerBilledCL) {
            // If billed via broker is true, billing type is Agency or Broker, and record type is CL:
            // UW contact must be changed and non-empty
            if (isCreatingNewContact) {
                return uwContactToSave; // Creating new contact counts as change
            }
            if (!uwContactChanged || !uwContactToSave) {
                this.showUIMessage(
                    'UW Contact must be changed and cannot be empty when Billing Company is changed (Agency/Broker billed CL policy with Billed Via Broker)',
                    'error'
                );
                return false;
            }
            return uwContactToSave;
        } else {
            // For everything else:
            // - UW contact can be empty
            // - If user did not select any UW contact, then empty the UW contact
            // - If the UW contact is not empty, it must change
            if (isCreatingNewContact) {
                return uwContactToSave; // Creating new contact counts as change
            }
            if (!uwContactToSave) {
                return null; // Clear existing UW contact
            }
            if (this.uwContactId && !uwContactChanged) {
                this.showUIMessage(
                    'UW Contact must be changed when Billing Company is changed',
                    'error'
                );
                return false;
            }
            return uwContactToSave;
        }
    }
    
    /**
     * @description Determines if policy is Agency/Broker billed CL with Billed_Via_Broker__c true
     * @returns {boolean} True if policy meets criteria
     */
    isAgencyBrokerBilledCLPolicy() {
        return this.billingType &&
            (this.billingType === 'Agency' || this.billingType === 'Broker') &&
            this.billedViaBroker &&
            this.recordTypeName &&
            this.recordTypeName.includes('CL') &&
            !this.recordTypeName.includes('LOB');
    }
    
    // ========== HELPER METHODS ==========
    
    /**
     * @description Handles Apex call errors consistently
     * @param {Error} error - The error object
     * @param {string} context - Context for error message
     */
    handleApexError(error, context) {
        this.showUIMessage(`Error ${context}: ${this.getErrorMessage(error)}`, 'error');
    }
    
    /**
     * @description Resets all component state after successful save
     * @param {string} billingCompanyId - Current billing company ID
     */
    resetAfterSave(billingCompanyId) {
        this.clearSelection();
        this.clearUWContactSelection();
        this.manualAgencyCode = '';
        this.carrierSearchKey = '';
        // Collapse both sections after save
        this.isAgencyCodeSectionExpanded = false;
        this.isUWContactSectionExpanded = false;
        this.syncSelectedCarrierWithInitial();
        if (billingCompanyId) {
            this.loadAgencyCodesForCarrier();
            this.loadContactsForBillingCompany(billingCompanyId);
        }
    }
    
    // ========== COLLAPSIBLE SECTION METHODS ==========
    
    /**
     * @description Toggles the Agency Code section expanded/collapsed state
     */
    toggleAgencyCodeSection() {
        this.isAgencyCodeSectionExpanded = !this.isAgencyCodeSectionExpanded;
    }
    
    /**
     * @description Handles keyboard events for Agency Code section toggle
     */
    handleAgencyCodeToggleKeydown(event) {
        if (event.key === 'Enter' || event.key === ' ') {
            event.preventDefault();
            this.toggleAgencyCodeSection();
        }
    }
    
    /**
     * @description Toggles the UW Contact section expanded/collapsed state
     */
    toggleUWContactSection() {
        this.isUWContactSectionExpanded = !this.isUWContactSectionExpanded;
    }
    
    /**
     * @description Handles keyboard events for UW Contact section toggle
     */
    handleUWContactToggleKeydown(event) {
        if (event.key === 'Enter' || event.key === ' ') {
            event.preventDefault();
            this.toggleUWContactSection();
        }
    }
}