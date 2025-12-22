import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class RiQuickSubmissionCAOController extends LightningElement {
    @track accountRecord;
    @track policyRecord;
    
    // Account selection properties
    @track selectedAccountId = null;
    @track selectedAccount = null;

    // Preselected account properties from parent
    @api 
    get preselectedAccountId() {
        return this._preselectedAccountId;
    }
    set preselectedAccountId(value) {
        this._preselectedAccountId = value;
        if (value) {
            this.selectedAccountId = value;
            this.selectedAccount = this.preselectedAccount;
        }
    }
    
    @api preselectedAccount;
    @api preselectedPolicyId;
    @api preservedPolicyFormData;
    @api hasUsedExistingAccount = false;
    @api isReadOnlyMode = false;
    @api isInModal = false;
    
    // Prefill data property
    @api prefillData = null;
    
    // Private property for preselected account ID
    _preselectedAccountId;

    get hasSelectedAccount() {
        const hasSelected = this.selectedAccountId !== null && this.selectedAccountId !== undefined;
        return hasSelected;
    }

    /**
     * Handle prefill data from parent
     */
    @api
    handlePrefillData(prefillData) {        
        if (!prefillData) {
            console.error('No prefill data provided');
            return;
        }
        
        // Store the prefill data
        this.prefillData = prefillData;
        
        // Pass the prefill data to the CAO form
        const caoForm = this.template.querySelector('c-ri-_-quick-submission-cao-form');
        if (caoForm && typeof caoForm.handlePrefillData === 'function') {
            caoForm.handlePrefillData(prefillData);
        } else {
            console.error('CAO form not found or handlePrefillData method not available');
        }
    }

    handleAccountSelected(event) {
        this.selectedAccountId = event.detail.selectedAccountId;
        this.selectedAccount = event.detail.account;
        
        // Mark that an existing account has been selected
        this.hasUsedExistingAccount = true;
        
        // Clear previous records when account changes
        this.accountRecord = null;
        this.policyRecord = null;
        
        // Dispatch account selected event to parent
        this.dispatchEvent(new CustomEvent('accountselected', {
            detail: {
                selectedAccountId: this.selectedAccountId,
                selectedAccount: this.selectedAccount
            }
        }));
        
        // Clear duplicate information when account is selected
        this.dispatchEvent(new CustomEvent('duplicatedata', {
            detail: {
                hasDuplicate: false,
                duplicateAccount: null,
                duplicatePolicies: []
            }
        }));
    }

    handleAccountDeselected(event) {
        this.selectedAccountId = null;
        this.selectedAccount = null;
        
        // Reset the flag when account is deselected
        this.hasUsedExistingAccount = false;
        
        // Clear previous records when account is deselected
        this.accountRecord = null;
        this.policyRecord = null;
        
        // Clear preselected account data and notify parent
        this._preselectedAccountId = null;
        this.preselectedAccount = null;
        
        // Reset LOB selection in CAO form
        this.resetCAOFormLOB();
        
        // Dispatch event to parent to clear preselected account data
        this.dispatchEvent(new CustomEvent('accountdeselected', {
            detail: event.detail
        }));
    }

    handleAccountSelectionComplete(event) {
        this.accountRecord = event.detail.account;
        this.policyRecord = event.detail.policy;
        this.confirmCAOComplete();
    }

    handleCaoFormComplete(event) {
        this.accountRecord = event.detail.account;
        this.policyRecord = event.detail.policy;
        this.confirmCAOComplete();
    }

    handleClearDuplicateInfo() {
        // Dispatch event to parent to clear duplicate info
        this.dispatchEvent(new CustomEvent('duplicatedata', {
            detail: {
                hasDuplicate: false,
                duplicateAccount: null,
                duplicatePolicies: []
            }
        }));
    }

    confirmCAOComplete() {
        this.dispatchEvent(new CustomEvent('caocomplete', {
            detail: {
                account: this.accountRecord,
                policy: this.policyRecord
            }
        }));
    }

    handleShowToast(event) {
        const { title, message, variant } = event.detail;
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }

    handleShowError(event) {
        // Forward error event to parent
        this.dispatchEvent(new CustomEvent('showerror', {
            bubbles: true,
            composed: true,
            detail: event.detail
        }));
    }

    handleDuplicateData(event) {
        // Pass through the duplicate data event to parent
        this.dispatchEvent(new CustomEvent('duplicatedata', {
            detail: event.detail
        }));
    }

    handleSwitchToAccountSelection(event) {        
        // Set the selected account data from the duplicate check
        this.selectedAccountId = event.detail.preselectedAccountId;
        this.selectedAccount = event.detail.preselectedAccount;
        
        // Clear form data
        this.accountRecord = null;
        this.policyRecord = null;
    }

    handleLOBSelected(event) {
        // Pass through LOB selection to parent component
        this.dispatchEvent(new CustomEvent('lobselected', {
            detail: event.detail
        }));
    }

    resetCAOFormLOB() {
        try {
            // Reset LOB selection in the CAO form
            const caoForm = this.template.querySelector('c-ri-_-quick-submission-cao-form');
            if (caoForm && typeof caoForm.resetLOBSelection === 'function') {
                caoForm.resetLOBSelection();
            }
        } catch (error) {
            console.error('Error resetting CAO form LOB:', error);
        }
    }

    handleBackClick() {
        // Clear all data when going back
        this.selectedAccountId = null;
        this.selectedAccount = null;
        this.accountRecord = null;
        this.policyRecord = null;
        this._preselectedAccountId = null;
        this.preselectedAccount = null;
        this.hasUsedExistingAccount = false;
        
        // Dispatch back click event to parent
        this.dispatchEvent(new CustomEvent('backclick', {
            detail: {}
        }));
    }

    /**
     * Clear all form data when reupload is clicked
     */
    @api
    clearAllFormData() {
        try {
            // Get the current form component (Personal or Commercial)
            const personalForm = this.template.querySelector('c-ri-_-quick-submission-personal-form');
            const commercialForm = this.template.querySelector('c-ri-_-quick-submission-commercial-form');
            const formComponent = personalForm || commercialForm;
            
            if (formComponent) {
                // Clear contact fields
                if (typeof formComponent.clearContactFields === 'function') {
                    formComponent.clearContactFields();
                }
                
                // Clear policy fields
                if (typeof formComponent.clearPolicyFields === 'function') {
                    formComponent.clearPolicyFields();
                }
            }
            
            console.log('All form data cleared');
        } catch (error) {
            console.error('Error clearing form data:', error);
        }
    }

    @api
    validateAccountForm() {
        try {
            // Get the current form component (Personal or Commercial)
            const personalForm = this.template.querySelector('c-ri-_-quick-submission-personal-form');
            const commercialForm = this.template.querySelector('c-ri-_-quick-submission-commercial-form');
            const formComponent = personalForm || commercialForm;
            
            if (formComponent && typeof formComponent.validate === 'function') {
                return formComponent.validate();
            }
            
            console.log('No account form found or validate method not available');
            return true; // Default to valid if no form found
        } catch (error) {
            console.error('Error validating account form:', error);
            return false;
        }
    }
} 
