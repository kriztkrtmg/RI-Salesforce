import { LightningElement, api, track } from 'lwc';
import submitCAODetails from '@salesforce/apex/RI_QuickSubmissionService.submitCAODetails';

export default class RiQuickSubmissionCAOForm extends LightningElement {
    @track selectedLOB = 'Personal';
    @track isLoading = false;
    @track hasDuplicate = false;
    
    // Duplicate account tracking properties
    @track duplicateAccount = null;
    @track duplicatePolicies = [];
    @track selectedPolicyId = null;
    @track selectedPolicy = null;
    
    // Track selected duplicate account and policy for updates
    @track selectedDuplicateAccountId = null;
    @track selectedDuplicatePolicyId = null;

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
        return this.selectedLOB;
    }

    handleLOBSelected(event) {
        this.selectedLOB = event.detail;
        this.clearDuplicateInfo();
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
        
        // Clear selection in duplicate check component
        const duplicateCheckComponent = this.template.querySelector('c-ri-_-duplicate-account-check');
        if (duplicateCheckComponent && typeof duplicateCheckComponent.clearSelection === 'function') {
            duplicateCheckComponent.clearSelection();
        }
    }

    handleFormDuplicateCheck(event) {
        this.hasDuplicate = event.detail.hasDuplicate;
        this.duplicateAccount = event.detail.duplicateAccount || null;
        this.duplicatePolicies = event.detail.duplicatePolicies || [];
        this.selectedPolicyId = null;
        this.selectedPolicy = null;
        
        // Log for debugging
        console.log('Duplicate check received:', {
            hasDuplicate: this.hasDuplicate,
            duplicateAccount: this.duplicateAccount,
            duplicatePolicies: this.duplicatePolicies
        });
    }

    handleAccountSelected(event) {
        const selectedAccount = event.detail.selectedAccount;
        console.log('Account selected in CAO form:', selectedAccount);
        
        // Store the selected duplicate account ID for updates
        this.selectedDuplicateAccountId = selectedAccount.Id;
        
        // Prefill contact information fields
        this.prefillContactFields(selectedAccount);
    }

    handleAccountDeselected() {
        console.log('Account deselected in CAO form');
        
        // Clear duplicate account and policy IDs
        this.selectedDuplicateAccountId = null;
        this.selectedDuplicatePolicyId = null;
        
        // Clear all contact and policy fields
        this.clearAllFields();
    }

    handlePolicySelected(event) {
        this.selectedPolicy = event.detail.selectedPolicy;
        console.log('Policy selected in CAO form:', this.selectedPolicy);
        
        // Store the selected duplicate policy ID for updates
        this.selectedDuplicatePolicyId = this.selectedPolicy.Id;
        
        // Prefill policy detail fields
        this.prefillPolicyFields(this.selectedPolicy);
    }

    prefillContactFields(account) {
        if (!account) return;
        
        // Get the current form component (Personal or Commercial)
        let currentForm = null;
        if (this.isPersonal) {
            currentForm = this.template.querySelector('c-ri-_-quick-submission-personal-form');
        } else if (this.isCommercial) {
            currentForm = this.template.querySelector('c-ri-_-quick-submission-commercial-form');
        }
        
        if (currentForm && typeof currentForm.prefillContactFields === 'function') {
            currentForm.prefillContactFields(account);
        }
    }

    prefillPolicyFields(policy) {
        if (!policy) return;
        
        // Get the current form component (Personal or Commercial) and prefill policy fields through it
        let currentForm = null;
        if (this.isPersonal) {
            currentForm = this.template.querySelector('c-ri-_-quick-submission-personal-form');
        } else if (this.isCommercial) {
            currentForm = this.template.querySelector('c-ri-_-quick-submission-commercial-form');
        }
        
        if (currentForm && typeof currentForm.prefillPolicyFields === 'function') {
            currentForm.prefillPolicyFields(policy);
        }
    }

    handlePolicyDeselected() {
        this.selectedPolicy = null;
        console.log('Policy deselected in CAO form');
        
        // Clear policy fields but keep account fields
        this.clearPolicyFieldsOnly();
    }

    clearPolicyFieldsOnly() {
        // Get the current form component (Personal or Commercial) and clear policy fields through it
        let currentForm = null;
        if (this.isPersonal) {
            currentForm = this.template.querySelector('c-ri-_-quick-submission-personal-form');
        } else if (this.isCommercial) {
            currentForm = this.template.querySelector('c-ri-_-quick-submission-commercial-form');
        }
        
        if (currentForm && typeof currentForm.clearPolicyFields === 'function') {
            currentForm.clearPolicyFields();
        }
    }

    clearAllFields() {
        // Clear contact fields
        let currentForm = null;
        if (this.isPersonal) {
            currentForm = this.template.querySelector('c-ri-_-quick-submission-personal-form');
        } else if (this.isCommercial) {
            currentForm = this.template.querySelector('c-ri-_-quick-submission-commercial-form');
        }
        
        if (currentForm && typeof currentForm.clearContactFields === 'function') {
            currentForm.clearContactFields();
        }
        
        // Clear policy fields
        this.clearPolicyFieldsOnly();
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
                        accountId: formData.accountDetails.accountId || null,
                        companyName: formData.accountDetails.companyName || null,
                        dateBusinessStarted: formData.accountDetails.dateBusinessStarted || null,
                        businessPhone: formData.accountDetails.businessPhone || null,
                        naics: formData.accountDetails.naics || null,
                        // Add duplicate account ID for updates if selected
                        duplicateAccountId: this.selectedDuplicateAccountId || null
                    },
                    policyDetails: {
                        policyId: formData.policyDetails.policyId || null,
                        policyCoverageType: formData.policyDetails.policyCoverageType,
                        policyNumber: formData.policyDetails.policyNumber,
                        carrier: formData.policyDetails.carrier,
                        effectiveDate: formData.policyDetails.effectiveDate,
                        expirationDate: formData.policyDetails.expirationDate,
                        policyBoundDate: formData.policyDetails.policyBoundDate,
                        premium: formData.policyDetails.premium,
                        // Add duplicate policy ID for updates if selected
                        duplicatePolicyId: this.selectedDuplicatePolicyId || null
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
                let errorMessage = 'Failed to submit CAO details';
                
                if (error.body && error.body.message) {
                    errorMessage += ': ' + error.body.message;
                } else if (error.message) {
                    errorMessage += ': ' + error.message;
                }
                
                this.showToast('Error', errorMessage, 'error');
            } finally {
                this.isLoading = false;
            }
        }
    }

    validateForm() {
        if (!this.hasLOBSelection) {
            this.showToast('Error', 'Please select a Line of Business', 'error');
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
                this.showToast('Error', 'Personal form component not found', 'error');
                return false;
            }
        } else if (this.isCommercial) {
            const commercialForm = this.template.querySelector('c-ri-_-quick-submission-commercial-form');
            if (commercialForm) {
                if (!commercialForm.validate()) {
                    return false;
                }
            } else {
                this.showToast('Error', 'Commercial form component not found', 'error');
                return false;
            }
        }
        return true;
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