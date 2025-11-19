import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getRecordNotifyChange } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import createUWContact from '@salesforce/apex/RI_UWContactLookupController.createUWContact';
import updateUWContact from '@salesforce/apex/RI_UWContactLookupController.updateUWContact';
import saveBillingCompanyAndUWContact from '@salesforce/apex/RI_UWContactLookupController.saveBillingCompanyAndUWContact';
import getPolicyDetails from '@salesforce/apex/RI_UWContactLookupController.getPolicyDetails';
import getUWContacts from '@salesforce/apex/RI_UWContactLookupController.getUWContacts';
import getAvailableBillingCompanies from '@salesforce/apex/RI_UWContactLookupController.getAvailableBillingCompanies';
import BILLING_COMPANY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__c';
import UW_CONTACT_FIELD from '@salesforce/schema/VRNA__Policy__c.UW_Contact__c';

/**
 * @description Lightning Web Component for UW Contact lookup and creation
 *              Similar to ri_AgencyCodeInput, provides lookup-style interface
 *              to search/select existing contacts or create new ones
 * @author Ranjan Koirala
 * @last modified on  : 11-12-2025
 */
export default class Ri_UWContactLookup extends LightningElement {
    @api recordId;
    
    // Search and selection
    @track searchKey = '';
    @track contacts = [];
    @track filteredContacts = [];
    @track selectedContact = null;
    @track showDropdown = false;
    @track showSelectedValue = false;
    
    // Billing company selector
    @track showBillingCompanySelector = true;
    @track selectedBillingCompanyId = null;
    @track selectedBillingCompany = null;
    @track billingCompanyOptions = [];
    @track filteredBillingCompanyOptions = [];
    @track billingCompanySearchKey = '';
    @track showBillingCompanyDropdown = false;
    @track currentBillingCompanyName = '';
    initialBillingCompanyId = null;
    initialBillingCompanyName = '';
    
    // Create new contact form
    @track showCreateForm = false;
    @track firstName = '';
    @track lastName = '';
    @track email = '';
    @track phone = '';
    
    @track loading = false;
    billingCompanyId = null;
    billingCompanyName = null;
    uwContactId = null;
    uwContactName = null;
    wiredPolicyResult;
    blurTimeout;
    
    // Wire to get policy field values
    @wire(getRecord, { 
        recordId: '$recordId', 
        fields: [BILLING_COMPANY_FIELD, UW_CONTACT_FIELD] 
    })
    wiredPolicy(result) {
        this.wiredPolicyResult = result;
        if (result.data) {
            const billingCompanyField = result.data.fields.VRNA__Billing_Company__c;
            this.billingCompanyId = billingCompanyField?.value;
            this.uwContactId = result.data.fields.UW_Contact__c?.value;
            const billingCompanyDisplay = billingCompanyField?.displayValue || '';
            
            // Store current billing company info
            this.currentBillingCompanyName = billingCompanyDisplay;
            this.initialBillingCompanyId = this.billingCompanyId;
            this.initialBillingCompanyName = billingCompanyDisplay;
            
            // Always show billing company selector
            this.showBillingCompanySelector = true;
            this.syncSelectedBillingCompanyWithInitial();
            
            // Load billing company options if needed
            if (this.billingCompanyOptions.length === 0) {
                this.loadBillingCompanies();
            } else if (this.initialBillingCompanyId) {
                this.loadContactsForBillingCompany(this.initialBillingCompanyId);
            }
            
            // Load contacts if billing company exists
            if (this.billingCompanyId) {
                this.loadPolicyDetails();
                this.loadContacts();
            }
        } else if (result.error) {
            this.showToast('Error', 'Error loading policy details: ' + this.getErrorMessage(result.error), 'error');
        }
    }
    
    /**
     * @description Loads policy details including billing company name
     */
    loadPolicyDetails() {
        if (!this.recordId) return;
        
        getPolicyDetails({ policyId: this.recordId })
            .then(data => {
                this.billingCompanyName = data.billingCompanyName;
                this.uwContactId = data.uwContactId;
                this.uwContactName = data.uwContactName;
            })
            .catch(error => {
                this.showToast('Error', 'Error loading policy details: ' + this.getErrorMessage(error), 'error');
            });
    }
    
    /**
     * @description Loads billing company options
     */
    loadBillingCompanies() {
        if (!this.recordId) return;
        
        this.loading = true;
        getAvailableBillingCompanies({ policyId: this.recordId })
            .then(data => {
                this.billingCompanyOptions = (data || []).map(company => ({
                    id: company.id,
                    name: company.name,
                    label: company.label
                }));
                this.filteredBillingCompanyOptions = this.billingCompanyOptions.slice(0, 3);
            })
            .catch(error => {
                this.showToast('Error', 'Error loading billing companies: ' + this.getErrorMessage(error), 'error');
                this.billingCompanyOptions = [];
                this.filteredBillingCompanyOptions = [];
            })
            .finally(() => {
                this.loading = false;
            });
    }
    
    /**
     * @description Handles billing company search
     */
    handleBillingCompanySearchChange(event) {
        this.billingCompanySearchKey = event.target.value;
        
        if (this.billingCompanySearchKey && this.selectedBillingCompany) {
            this.selectedBillingCompany = null;
            this.selectedBillingCompanyId = null;
        }
        
        const searchLower = this.billingCompanySearchKey.toLowerCase();
        const filtered = this.billingCompanySearchKey
            ? this.billingCompanyOptions.filter(company => company.name.toLowerCase().includes(searchLower))
            : this.billingCompanyOptions;
        
        this.filteredBillingCompanyOptions = filtered.slice(0, 3);
    }
    
    handleBillingCompanyFocus() {
        this.showBillingCompanyDropdown = true;
    }
    
    handleBillingCompanyBlur() {
        setTimeout(() => {
            this.showBillingCompanyDropdown = false;
        }, 200);
    }
    
    handleBillingCompanyOptionClick(event) {
        const company = this.billingCompanyOptions.find(c => c.id === event.currentTarget.dataset.id);
        if (company) {
            this.selectedBillingCompanyId = company.id;
            this.selectedBillingCompany = company;
            this.currentBillingCompanyName = company.name;
            this.billingCompanySearchKey = '';
            this.showBillingCompanyDropdown = false;
            // Load contacts for selected billing company
            this.loadContactsForBillingCompany(company.id);
        }
    }
    
    clearBillingCompanySearch() {
        this.billingCompanySearchKey = '';
        this.selectedBillingCompanyId = null;
        this.selectedBillingCompany = null;
        this.currentBillingCompanyName = '';
        this.filteredBillingCompanyOptions = this.billingCompanyOptions.slice(0, 3);
        this.contacts = [];
        this.filteredContacts = [];
    }
    
    /**
     * @description Loads contacts for the billing company
     */
    loadContacts() {
        if (!this.billingCompanyId) return;
        this.loadContactsForBillingCompany(this.billingCompanyId);
    }
    
    loadContactsForBillingCompany(accountId) {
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
    
    /**
     * @description Handles contact search
     */
    handleSearchKeyChange(event) {
        this.searchKey = event.target.value;
        const searchLower = this.searchKey.toLowerCase();
        
        this.filteredContacts = this.searchKey
            ? this.contacts.filter(contact => 
                contact.name.toLowerCase().includes(searchLower) ||
                (contact.email && contact.email.toLowerCase().includes(searchLower))
              )
            : this.contacts;
        
        this.showDropdown = this.filteredContacts.length > 0;
    }
    
    handleKeyDown(event) {
        if (event.key === 'Enter' && this.filteredContacts.length > 0) {
            event.preventDefault();
            this.selectContact(this.filteredContacts[0]);
        }
    }
    
    handleFocus() {
        if (this.filteredContacts.length === 0 && this.contacts.length > 0) {
            this.filteredContacts = this.contacts;
        }
        if (this.filteredContacts.length > 0) {
            this.showDropdown = true;
        }
    }
    
    handleBlur() {
        this.blurTimeout = setTimeout(() => {
            this.showDropdown = false;
        }, 300);
    }
    
    handleContactClick(event) {
        const contact = this.contacts.find(c => c.id === event.currentTarget.dataset.id);
        if (contact) {
            this.selectContact(contact);
        }
    }
    
    selectContact(contact) {
        clearTimeout(this.blurTimeout);
        this.selectedContact = contact;
        this.searchKey = '';
        this.showDropdown = false;
        this.showSelectedValue = true;
        this.showCreateForm = false;
    }
    
    clearSearch() {
        this.searchKey = '';
        this.filteredContacts = this.contacts;
        this.showDropdown = false;
    }
    
    clearSelection() {
        this.searchKey = '';
        this.selectedContact = null;
        this.showSelectedValue = false;
        this.showDropdown = false;
    }
    
    /**
     * @description Updates policy with selected contact
     */
    handleUpdate() {
        // If billing company selector is visible, delegate to handleSaveBoth
        if (this.showBillingCompanySelector && this.selectedContact) {
            this.handleSaveBoth();
            return;
        }
        
        if (!this.selectedContact) return;
        
        // Check if already set
        if (this.selectedContact.id === this.uwContactId) {
            this.showToast('Info', 'No changes to save', 'info');
            this.clearSelection();
            return;
        }
        
        this.loading = true;
        
        updateUWContact({
            policyId: this.recordId,
            contactId: this.selectedContact.id
        })
        .then(() => {
            this.showToast('Success', 'UW Contact updated successfully', 'success');
            getRecordNotifyChange([{ recordId: this.recordId }]);
            return refreshApex(this.wiredPolicyResult);
        })
        .then(() => {
            this.loadPolicyDetails();
            this.clearSelection();
        })
        .catch(error => {
            this.showToast('Error', 'Error updating contact: ' + this.getErrorMessage(error), 'error');
        })
        .finally(() => {
            this.loading = false;
        });
    }
    
    /**
     * @description Save both Billing Company and UW Contact together
     */
    handleSaveBoth() {
        if (!this.selectedBillingCompanyId) {
            this.showToast('Error', 'Please select a Billing Company', 'error');
            return;
        }
        
        if (!this.selectedContact) {
            this.showToast('Error', 'Please select a UW Contact', 'error');
            return;
        }
        
        this.loading = true;
        
        saveBillingCompanyAndUWContact({
            policyId: this.recordId,
            billingCompanyId: this.selectedBillingCompanyId,
            contactId: this.selectedContact.id
        })
        .then(() => {
            this.showToast('Success', 'Billing Company and UW Contact updated successfully', 'success');
            getRecordNotifyChange([{ recordId: this.recordId }]);
            return refreshApex(this.wiredPolicyResult);
        })
        .then(() => {
            this.clearSelection();
            this.billingCompanySearchKey = '';
            this.syncSelectedBillingCompanyWithInitial();
            if (this.selectedBillingCompanyId) {
                this.loadContactsForBillingCompany(this.selectedBillingCompanyId);
            }
        })
        .catch(error => {
            this.showToast('Error', 'Error updating policy: ' + this.getErrorMessage(error), 'error');
        })
        .finally(() => {
            this.loading = false;
        });
    }
    
    /**
     * @description Handles form field changes for new contact
     */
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
    
    /**
     * @description Handles creating new contact
     */
    handleCreateContact() {
        if (!this.firstName || !this.lastName) {
            this.showToast('Error', 'First Name and Last Name are required', 'error');
            return;
        }
        
        // Determine billing company to use
        const billingCompanyId = this.selectedBillingCompanyId || this.billingCompanyId;
        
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
            return refreshApex(this.wiredPolicyResult);
        })
        .then(() => {
            this.loadPolicyDetails();
            this.loadContacts();
        })
        .catch(error => {
            this.showToast('Error', 'Error creating contact: ' + this.getErrorMessage(error), 'error');
        })
        .finally(() => {
            this.loading = false;
        });
    }
    
    /**
     * @description Resets the form
     */
    resetForm() {
        this.firstName = '';
        this.lastName = '';
        this.email = '';
        this.phone = '';
        this.showCreateForm = false;
    }
    
    /**
     * @description Toggles the create form
     */
    handleToggleCreateForm() {
        this.showCreateForm = !this.showCreateForm;
        if (this.showCreateForm) {
            this.clearSelection();
        }
    }
    
    /**
     * @description Gets error message from error object
     */
    getErrorMessage(error) {
        if (error.body) {
            if (error.body.message) {
                return error.body.message;
            }
            if (error.body.pageErrors && error.body.pageErrors.length > 0) {
                return error.body.pageErrors[0].message;
            }
        }
        return error.message || 'Unknown error';
    }
    
    /**
     * @description Shows toast message
     */
    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(evt);
    }
    
    /**
     * @description Computed properties
     */
    get hasContacts() {
        return this.contacts.length > 0;
    }
    
    get isDisabled() {
        return this.loading || !this.hasContacts;
    }
    
    get canCreateContact() {
        return this.firstName && this.lastName && !this.loading;
    }
    
    get isUpdateDisabled() {
        return !this.selectedContact || this.loading;
    }
    
    get billingCompanyInputValue() {
        return this.selectedBillingCompany ? this.selectedBillingCompany.name : this.billingCompanySearchKey;
    }
    
    get showBillingCompanyClearButton() {
        return this.selectedBillingCompany || this.billingCompanySearchKey;
    }
    
    get displayBillingCompanyName() {
        return this.billingCompanyName || this.selectedBillingCompany?.name || 'the selected Billing Company';
    }
    
    get isCreateDisabled() {
        return !this.canCreateContact;
    }
    
    /**
     * @description Sync selected billing company with initial value from policy
     */
    syncSelectedBillingCompanyWithInitial() {
        if (!this.initialBillingCompanyId) {
            this.selectedBillingCompanyId = null;
            this.selectedBillingCompany = null;
            this.currentBillingCompanyName = '';
            return;
        }

        const matchedCompany = this.billingCompanyOptions.find(company => company.id === this.initialBillingCompanyId);
        if (matchedCompany) {
            this.selectedBillingCompanyId = matchedCompany.id;
            this.selectedBillingCompany = matchedCompany;
            this.currentBillingCompanyName = matchedCompany.name;
        } else {
            this.selectedBillingCompanyId = this.initialBillingCompanyId;
            this.selectedBillingCompany = this.initialBillingCompanyName
                ? { id: this.initialBillingCompanyId, name: this.initialBillingCompanyName, label: this.initialBillingCompanyName }
                : null;
            this.currentBillingCompanyName = this.initialBillingCompanyName || '';
        }
    }
    
    /**
     * @description Handle change billing company action
     */
    handleChangeBillingCompany() {
        this.showBillingCompanySelector = true;
        this.selectedBillingCompanyId = this.initialBillingCompanyId;
        this.selectedBillingCompany = this.initialBillingCompanyName ? { id: this.initialBillingCompanyId, name: this.initialBillingCompanyName, label: this.initialBillingCompanyName } : null;
        this.billingCompanySearchKey = '';
        this.contacts = [];
        this.filteredContacts = [];
        if (this.billingCompanyOptions.length === 0) {
            this.loadBillingCompanies();
        } else if (this.selectedBillingCompanyId) {
            this.loadContactsForBillingCompany(this.selectedBillingCompanyId);
        }
    }
    
    get billingCompanyIconName() {
        return this.selectedBillingCompany ? 'standard:account' : 'utility:search';
    }
}
