import { LightningElement, api, track } from 'lwc';
import submitCAODetails from '@salesforce/apex/RI_QuickSubmissionService.submitCAODetails';
import lookupCarrierAccount from '@salesforce/apex/RI_CarrierLookupController.lookupCarrierAccount';
import { mapAccountData, mapPolicyData } from './prefillUtils.js';

export default class RiQuickSubmissionCAOForm extends LightningElement {
    @track selectedLOB = '';
    @track isLoading = false;
    @track hasDuplicate = false;
    
    // Property to track if "Use This Account" has been used
    @api hasUsedExistingAccount = false;
    @api isInModal = false;
    
    get bottomNavigationClass() {
        return this.isInModal ? 'bottom-navigation in-modal' : 'bottom-navigation';
    }
    
    // Duplicate account tracking properties
    @track duplicateAccount = null;
    @track duplicatePolicies = [];
    
    // Account selection flow properties
    @track preselectedAccountId = null;
    @track preselectedAccount = null;

    get lobOptions() {
            return [
                { label: 'Personal', value: 'Personal' },
                { label: 'Commercial', value: 'Commercial' }
            ];
    }

    get isPersonal() {
        return this.selectedLOB === 'Personal';
    }

    get isCommercial() {
        return this.selectedLOB === 'Commercial';
    }

    get hasLOBSelection() {
        return this.selectedLOB && this.selectedLOB !== '';
    }

    get isSaveButtonDisabled() {
        // Disable button if there's a duplicate account found
        return this.hasDuplicate;
    }

    get shouldShowDuplicateAlert() {
        // Show duplicate alert when there's a duplicate but "Use This Account" hasn't been used
        return this.hasDuplicate && !this.hasUsedExistingAccount;
    }

    /**
     * Handle prefill data from CAO Controller
     */
    @api
    async handlePrefillData(prefillData) {
        
        if (!prefillData) {
            console.error('No prefill data provided to CAO form');
            return;
        }
        
        // Get the current form component (Personal or Commercial)
        const personalForm = this.template.querySelector('c-ri-_-quick-submission-personal-form');
        const commercialForm = this.template.querySelector('c-ri-_-quick-submission-commercial-form');
        const formComponent = personalForm || commercialForm;
        
        if (!formComponent) {
            console.error('Personal or Commercial form component not found in CAO form');
            return;
        }
        
        
        // Prefill account data
        if (prefillData.account) {
            
            // Map the extracted account data to the expected format
            const mappedAccountData = mapAccountData(prefillData.account);
            
            if (typeof formComponent.prefillContactFields === 'function') {
                formComponent.prefillContactFields(mappedAccountData);
            } else {
                console.warn('prefillContactFields method not available on form component');
            }
        }
        
        // Prefill policy data
        if (prefillData.policy) {
            
            // Map the extracted policy data to the expected format (async)
            const mappedPolicyData = await mapPolicyData(prefillData.policy, lookupCarrierAccount);
            
            if (typeof formComponent.prefillPolicyFields === 'function') {
                formComponent.prefillPolicyFields(mappedPolicyData);
            } else {
                console.warn('prefillPolicyFields method not available on form component');
            }
        } else {
            console.log('🔍 DEBUG: No policy data in prefillData:', prefillData);
        }
        
    }


    handleLOBSelected(event) {
        try {
            this.selectedLOB = event.detail;            
            // Dispatch event to parent component
            this.dispatchEvent(new CustomEvent('lobselected', {
                detail: this.selectedLOB
            }));
            
            // Scroll to the form when LOB is selected
            setTimeout(() => {
                const formSection = this.template.querySelector('[data-section="cao-form-content"]');
                if (formSection) {
                    formSection.scrollIntoView({ behavior: 'smooth', block: 'start' });
                }
            }, 100);
        } catch (error) {
            console.error('Error in handleLOBSelected:', error);
        }
    }

    @api
    resetLOBSelection() {
        try {
            this.selectedLOB = '';
            console.log('CAO Form - LOB Reset');
        } catch (error) {
            console.error('Error resetting LOB selection:', error);
        }
    }

    clearDuplicateInfo() {
        this.hasDuplicate = false;
        this.duplicateAccount = null;
        this.duplicatePolicies = [];
        this.selectedPolicyId = null;
        this.selectedPolicy = null;
        this.selectedDuplicateAccountId = null;
        this.selectedDuplicatePolicyId = null;
        
        // Clear policy fields when clearing duplicate info
        this.clearPolicyFieldsOnly();
        
        // Pass cleared duplicate data to parent component
        this.dispatchEvent(new CustomEvent('duplicatedata', {
            detail: {
                hasDuplicate: false,
                duplicateAccount: null,
                duplicatePolicies: []
            }
        }));
    }

    handleFormDuplicateCheck(event) {
        // Don't process duplicate checks if an existing account has been selected
        if (this.hasUsedExistingAccount) {
            return;
        }

        this.hasDuplicate = event.detail.hasDuplicate;
        this.duplicateAccount = event.detail.duplicateAccount || null;
        this.duplicatePolicies = event.detail.duplicatePolicies || [];
        this.selectedPolicyId = null;
        this.selectedPolicy = null;

        // Pass duplicate data to parent component
        this.dispatchEvent(new CustomEvent('duplicatedata', {
            detail: {
                hasDuplicate: this.hasDuplicate,
                duplicateAccount: this.duplicateAccount,
                duplicatePolicies: this.duplicatePolicies
            }
        }));
    }


    handleOpenAccountSelection(event) {
        
        // Set the preselected account data
        this.preselectedAccountId = event.detail.preselectedAccountId;
        this.preselectedAccount = event.detail.preselectedAccount;
        
        // Redirect to account selection tab
        this.redirectToAccountSelection();
    }

    redirectToAccountSelection() {
        // Dispatch event to parent component to switch to account selection tab
        // with the preselected account data
        this.dispatchEvent(new CustomEvent('switchtoaccountselection', {
            detail: {
                preselectedAccountId: this.preselectedAccountId,
                preselectedAccount: this.preselectedAccount
            }
        }));
    }

    async handleSubmit(event) {
        event.preventDefault();

        if (this.validateForm()) {
            this.isLoading = true;
            try {
                let formData = null;

                if (this.isPersonal) {
                    const personalForm = this.template.querySelector('c-ri-_-quick-submission-personal-form');
                    if (personalForm) {
                        formData = personalForm.getFormData();
                    }
                } else if (this.isCommercial) {
                    const commercialForm = this.template.querySelector('c-ri-_-quick-submission-commercial-form');
                    if (commercialForm) {
                        formData = commercialForm.getFormData();
                    }
                }

                if (formData == null) {
                    return;
                }

                const payload = {
                    accountDetails: {
                        ...formData.accountDetails,
                        // Add account ID for updates if duplicate is selected
                        accountId: formData.accountDetails.accountId || this.selectedDuplicateAccountId || null,
                        companyName: formData.accountDetails.companyName || null,
                        dateBusinessStarted: formData.accountDetails.dateBusinessStarted || null,
                        businessPhone: formData.accountDetails.businessPhone || null,
                        naics: formData.accountDetails.naics || null,
                    },
                    policyDetails: {
                        // Add policy ID for updates if duplicate is selected
                        policyId: formData.policyDetails.policyId || this.selectedDuplicatePolicyId || null,
                        policyCoverageType: formData.policyDetails.policyCoverageType,
                        policyNumber: formData.policyDetails.policyNumber,
                        carrier: formData.policyDetails.carrier,
                        effectiveDate: formData.policyDetails.effectiveDate,
                        expirationDate: formData.policyDetails.expirationDate,
                        policyBoundDate: formData.policyDetails.policyBoundDate,
                        premium: formData.policyDetails.premium,
                        house: formData.policyDetails.house,
                        agencyCode: formData.policyDetails.agencyCode,
                    },
                    lob: this.selectedLOB,
                    department: this.selectedLOB
                };

                const result = await submitCAODetails({ payload: payload });
                this.dispatchEvent(new CustomEvent('caoformcomplete', {
                    detail: {
                        account: result.account,
                        policy: result.policy
                    }
                }));

            } catch (error) {
                console.error('Error submitting CAO details:', error);
                const errorMessage = this.extractErrorMessage(error);
                
                this.dispatchEvent(new CustomEvent('showerror', {
                    bubbles: true,
                    composed: true,
                    detail: { title: 'Error', message: errorMessage }
                }));
            } finally {
                this.isLoading = false;
            }
        }
    }

    validateForm() {
        if (!this.hasLOBSelection) {
            this.dispatchEvent(new CustomEvent('showerror', {
                bubbles: true,
                composed: true,
                detail: { title: 'Validation Error', message: 'Please select a Line of Business' }
            }));
            return false;
        }

        if (this.isPersonal) {
            const personalForm = this.template.querySelector('c-ri-_-quick-submission-personal-form');
            if (personalForm) {
                var a = personalForm.validate()
                if (!a) {
                    return false;
                }
            } else {
                this.dispatchEvent(new CustomEvent('showerror', {
                    bubbles: true,
                    composed: true,
                    detail: { title: 'Error', message: 'Personal form component not found' }
                }));
                return false;
            }
        } else if (this.isCommercial) {
            const commercialForm = this.template.querySelector('c-ri-_-quick-submission-commercial-form');
            if (commercialForm) {
                if (!commercialForm.validate()) {
                    return false;
                }
            } else {
                this.dispatchEvent(new CustomEvent('showerror', {
                    bubbles: true,
                    composed: true,
                    detail: { title: 'Error', message: 'Commercial form component not found' }
                }));
                return false;
            }
        }
        return true;
    }

    /**
     * Extracts error message from various Apex error formats
     * @param {Object} error - The error object from Apex
     * @returns {string} The extracted error message
     */
    extractErrorMessage(error) {
        if (!error) {
            return 'An unknown error occurred';
        }

        // If error is a string, return it
        if (typeof error === 'string') {
            return error;
        }

        // Check for page-level errors (validation rules)
        if (error.body?.pageErrors?.length > 0) {
            return error.body.pageErrors.map(e => e.message).join(' ');
        }

        // Check for output errors (DML errors)
        if (error.body?.output?.errors?.length > 0) {
            return error.body.output.errors.map(e => e.message).join(' ');
        }

        // Check for field-level errors
        if (error.body?.output?.fieldErrors) {
            const fieldErrorMessages = [];
            Object.values(error.body.output.fieldErrors).forEach(fieldErrors => {
                fieldErrors.forEach(err => fieldErrorMessages.push(err.message));
            });
            if (fieldErrorMessages.length > 0) {
                return fieldErrorMessages.join(' ');
            }
        }

        // Standard error message from Apex
        if (error.body?.message) {
            return error.body.message;
        }

        // JavaScript error message
        if (error.message) {
            return error.message;
        }

        // Last fallback
        return 'Failed to submit CAO details. Please try again.';
    }

    showToast(title, message, variant) {
        const event = new CustomEvent('showtoast', {
            detail: {
                title: title,
                message: message,
                variant: variant
            }
        });
        this.dispatchEvent(event);
    }

    @api
    getFormData() {
        return {
            selectedLOB: this.selectedLOB
        };
    }
} 