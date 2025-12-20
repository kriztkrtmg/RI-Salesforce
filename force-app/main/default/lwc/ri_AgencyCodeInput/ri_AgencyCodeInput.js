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
import PACKAGE_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Package_Type__c';

// Constants
const BLUR_DELAY = 300;
const MESSAGE_SCROLL_DELAY = 100;
const MESSAGE_AUTO_HIDE_DELAY = 3000;
const INITIAL_CARRIER_DISPLAY_LIMIT = 3;
const MAX_STATE_DISPLAY = 10;

// Status constants for validation
const VALID_STATUSES = ['Written (Sold)', 'New', 'Renewal'];
const AGENCY_BILLING_TYPES = ['Agency', 'Broker'];
const AGENCY_CODE_ERROR_MSG = 'Agency Code is required for policies that are agency-billed. If you change the billing company, please update the Agency Code as well.';
const UW_CONTACT_ERROR_MSG = 'UW Contact is required for CL policies that are Agency/Broker billed. If you change the Billing Company, please update the UW Contact as well.';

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
    pendingScrollType = null;
    
    // Policy metadata for validation
    @track billedViaBroker = false;
    initialBilledViaBroker = false;
    billingType = '';
    policyStatus = '';
    recordTypeName = '';
    packageType = '';
    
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
            RECORD_TYPE_FIELD,
            PACKAGE_TYPE_FIELD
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
            this.packageType = result.data.fields.VRNA__Package_Type__c?.value || '';
            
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
            // Agency code filtering
            if (item.code) {
                return item.code.toLowerCase().includes(searchLower) ||
                       item.label?.toLowerCase().includes(searchLower);
            }
            // Contact filtering
            if (item.name) {
                return item.name.toLowerCase().includes(searchLower) ||
                       item.email?.toLowerCase().includes(searchLower);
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
        // Clear manual input when selecting from dropdown
        this.manualAgencyCode = '';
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
        if (this.loading) return true;
        
        const billingCompanyId = this.selectedCarrierId || this.initialBillingCompanyId;
        const billingCompanyChanged = this.selectedCarrierId && this.selectedCarrierId !== this.initialBillingCompanyId;
        const agencyCodeToSave = this.selectedOption?.code || (this.manualAgencyCode?.trim() || null);
        const agencyCodeChanged = agencyCodeToSave && agencyCodeToSave !== this.agencyCodeValue;
        const uwContactChanged = this.selectedContact?.id !== this.uwContactId;
        const isCreatingNewContact = this.showCreateForm && this.firstName && this.lastName;
        const billedViaBrokerChanged = this.billedViaBroker !== this.initialBilledViaBroker;
        
        const hasChanges = billingCompanyChanged || agencyCodeChanged || uwContactChanged || isCreatingNewContact || billedViaBrokerChanged;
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
        
        const filtered = this.carrierSearchKey
            ? this.carrierOptions.filter(c => c.name.toLowerCase().includes(this.carrierSearchKey.toLowerCase()))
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
        const carrierId = this.currentBillingCompanyId;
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
        const billingCompanyId = this.currentBillingCompanyId;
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
        // Properly detect if UW contact changed, including when cleared (set to null)
        const uwContactChanged = uwContactToSave !== this.uwContactId;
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
            this.agencyCodeValue = finalAgencyCode || '';
            this.uwContactId = finalContactId || null;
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
            // Execute any pending scroll that was deferred during loading
            this.executePendingScroll();
        });
    }
    
    /**
     * @description Cancel button handler - refreshes component and resets all state
     */
    handleCancel() {
        this.clearMessages();
        this.clearSelection();
        this.clearUWContactSelection();
        this.manualAgencyCode = '';
        this.carrierSearchKey = '';
        this.uwContactSearchKey = '';
        this.searchKey = '';
        this.resetForm();
        this.userClearedBillingCompany = false;
        
        const refreshAndReload = () => {
            this.syncSelectedCarrierWithInitial();
            if (this.currentBillingCompanyId) {
                this.loadAgencyCodesForCarrier();
                this.loadContactsForBillingCompany(this.currentBillingCompanyId);
            }
        };
        
        if (this.wiredPolicyResult) {
            refreshApex(this.wiredPolicyResult)
                .then(refreshAndReload)
                .catch(error => this.handleApexError(error, 'refreshing component'));
        } else {
            refreshAndReload();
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
        // If loading, defer scroll until loading completes to prevent overlay positioning issues
        if (this.loading) {
            this.pendingScrollType = type;
        } else {
            setTimeout(() => {
                this.scrollToMessage(type);
            }, MESSAGE_SCROLL_DELAY);
        }
    }
    
    /**
     * @description Executes pending scroll if one was deferred during loading
     */
    executePendingScroll() {
        if (this.pendingScrollType) {
            const scrollType = this.pendingScrollType;
            this.pendingScrollType = null;
            setTimeout(() => {
                this.scrollToMessage(scrollType);
            }, MESSAGE_SCROLL_DELAY);
        }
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
        if (!error?.body) {
            return error?.message || 'Unknown error';
        }
        
        const { body } = error;
        
        // Page-level errors (validation rules)
        if (body.pageErrors?.length > 0) {
            return body.pageErrors.map(e => e.message).join(' ');
        }
        
        // Field-level errors
        if (body.output?.fieldErrors) {
            const errorMessages = [];
            Object.values(body.output.fieldErrors).forEach(fieldErrors => {
                fieldErrors.forEach(err => errorMessages.push(err.message));
            });
            if (errorMessages.length > 0) {
                return errorMessages.join(' ');
            }
        }
        
        // Output errors
        if (body.output?.errors?.length > 0) {
            return body.output.errors.map(e => e.message).join(' ');
        }
        
        // Standard error message
        return body.message || error?.message || 'Unknown error';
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
        // Clear selected option when user starts typing manually
        if (this.manualAgencyCode && this.selectedOption) {
            this.clearSelection();
        }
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
            
            // Scroll to create form when it opens
            setTimeout(() => {
                const createForm = this.template.querySelector('[data-section="create-contact-form"]');
                if (createForm) {
                    createForm.scrollIntoView({ behavior: 'smooth', block: 'start' });
                }
            }, 100);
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
    
    get currentBillingCompanyId() {
        return this.selectedCarrierId || this.initialBillingCompanyId;
    }
    
    get hasAgencyCodeOptions() {
        return this.currentBillingCompanyId && this.options?.length > 0;
    }
    
    get showManualAgencyCodeInput() {
        // Always show manual input even when billing company is selected
        return !!this.currentBillingCompanyId;
    }
    
    get hasUWContactOptions() {
        return this.currentBillingCompanyId && this.contacts?.length > 0;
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
     * @description Helper to check if a value is non-blank
     * @param {any} value - Value to check
     * @returns {boolean} True if value is non-blank
     */
    isNonBlank(value) {
        if (!value) return false;
        return typeof value === 'string' ? value.trim() !== '' : value !== null && value !== undefined;
    }
    
    /**
     * @description Helper to check if status is valid for validation
     * @returns {boolean} True if status is valid
     */
    isValidStatus() {
        return VALID_STATUSES.includes(this.policyStatus);
    }
    
    /**
     * @description Validates agency code based on exact backend validation rule: Require_Agency_Code_on_Sold_Policy
     * @param {boolean} billingCompanyChanged - Whether billing company changed
     * @param {string} agencyCodeToSave - Agency code to save
     * @param {boolean} agencyCodeChanged - Whether agency code changed
     * @returns {string|null|false} Final agency code to save, or false if validation failed
     */
    validateAgencyCode(billingCompanyChanged, agencyCodeToSave, agencyCodeChanged) {
        const isMainEnforcement = this.isAgencyCodeMainEnforcementCondition();
        
        if (isMainEnforcement) {
            const isBlank = !this.isNonBlank(agencyCodeToSave);
            const notUpdated = billingCompanyChanged && !agencyCodeChanged;
            
            if (isBlank || notUpdated) {
                this.showUIMessage(AGENCY_CODE_ERROR_MSG, 'error');
                return false;
            }
            return agencyCodeToSave;
        }
        
        if (billingCompanyChanged) {
            const priorExisted = this.isNonBlank(this.agencyCodeValue);
            const notChanged = !agencyCodeChanged;
            const valueNonBlank = this.isNonBlank(agencyCodeToSave);
            
            if (priorExisted && notChanged && valueNonBlank) {
                this.showUIMessage(AGENCY_CODE_ERROR_MSG, 'error');
                return false;
            }
        }
        
        return agencyCodeToSave;
    }
    
    /**
     * @description Checks if main enforcement condition for agency code validation is met
     * @returns {boolean} True if main enforcement condition is met
     */
    isAgencyCodeMainEnforcementCondition() {
        return this.isValidStatus() &&
               !this.billedViaBroker &&
               this.packageType !== 'Package LOB' &&
               !this.recordTypeName?.includes('Benefits');
    }
    
    /**
     * @description Validates UW contact based on exact backend validation rule
     * @param {boolean} billingCompanyChanged - Whether billing company changed
     * @param {string} uwContactToSave - UW contact ID to save
     * @param {boolean} uwContactChanged - Whether UW contact changed
     * @param {boolean} isCreatingNewContact - Whether creating a new contact
     * @returns {string|null|false} Final UW contact ID to save, or false if validation failed
     */
    validateUWContact(billingCompanyChanged, uwContactToSave, uwContactChanged, isCreatingNewContact) {
        const isMainEnforcement = this.isUWContactMainEnforcementCondition();
        
        if (isMainEnforcement) {
            const isBlank = !uwContactToSave;
            const notUpdated = billingCompanyChanged && !uwContactChanged && !isCreatingNewContact;
            
            if (isBlank || notUpdated) {
                this.showUIMessage(UW_CONTACT_ERROR_MSG, 'error');
                return false;
            }
            return uwContactToSave;
        }
        
        if (billingCompanyChanged) {
            const priorExisted = this.isNonBlank(this.uwContactId);
            const notChanged = !uwContactChanged && !isCreatingNewContact;
            const valueNonBlank = this.isNonBlank(uwContactToSave);
            
            if (priorExisted && notChanged && valueNonBlank) {
                this.showUIMessage(UW_CONTACT_ERROR_MSG, 'error');
                return false;
            }
        }
        
        return uwContactToSave;
    }
    
    /**
     * @description Checks if main enforcement condition for UW contact validation is met
     * @returns {boolean} True if main enforcement condition is met
     */
    isUWContactMainEnforcementCondition() {
        return this.isValidStatus() &&
               this.recordTypeName?.includes('Written') &&
               this.recordTypeName.includes('CL') &&
               !this.recordTypeName.includes('LOB') &&
               this.billedViaBroker &&
               AGENCY_BILLING_TYPES.includes(this.billingType);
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
    
    toggleAgencyCodeSection() {
        this.isAgencyCodeSectionExpanded = !this.isAgencyCodeSectionExpanded;
        
        // Scroll to expanded section
        if (this.isAgencyCodeSectionExpanded) {
            setTimeout(() => {
                const section = this.template.querySelector('[data-section="agency-code"]');
                if (section) {
                    section.scrollIntoView({ behavior: 'smooth', block: 'start' });
                }
            }, 100);
        }
    }

    toggleUWContactSection() {
        this.isUWContactSectionExpanded = !this.isUWContactSectionExpanded;
        
        // Scroll to expanded section
        if (this.isUWContactSectionExpanded) {
            setTimeout(() => {
                const section = this.template.querySelector('[data-section="uw-contact"]');
                if (section) {
                    section.scrollIntoView({ behavior: 'smooth', block: 'start' });
                }
            }, 100);
        }
    }
    
    handleAgencyCodeToggleKeydown(event) {
        if (event.key === 'Enter' || event.key === ' ') {
            event.preventDefault();
            this.toggleAgencyCodeSection();
        }
    }
    
    handleUWContactToggleKeydown(event) {
        if (event.key === 'Enter' || event.key === ' ') {
            event.preventDefault();
            this.toggleUWContactSection();
        }
    }
}