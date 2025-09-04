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
    }

    handlePolicyPillClick(event) {
        const policyId = event.currentTarget.dataset.policyId;
        if (policyId) {
            // If clicking the same policy, deselect it
            if (this.selectedPolicyId === policyId) {
                this.deselectPolicy();
            } else {
                this.selectedPolicyId = policyId;
                this.selectPolicy();
            }
        }
    }

    selectPolicy() {
        try {
            // Find the selected policy from the duplicatePolicies array
            const selectedPolicy = this.duplicatePolicies.find(policy => policy && policy.Id === this.selectedPolicyId);

            if (!selectedPolicy) {
                console.error('Selected policy not found');
                return;
            }

            this.selectedPolicy = selectedPolicy;
            console.log('Selected policy:', this.selectedPolicy);
        } catch (error) {
            console.error('Error selecting policy:', error);
        }
    }

    deselectPolicy() {
        this.selectedPolicyId = null;
        this.selectedPolicy = null;
        console.log('Policy deselected');
    }

    get duplicateAccountDisplay() {
        if (!this.duplicateAccount) return null;
        
        const account = this.duplicateAccount;
        return {
            name: account?.Name || 'N/A',
            recordType: account?.RecordType?.Name || 'N/A',
            email: account?.VRNA__Email__c || 'N/A',
            phone: account?.Phone || account?.VRNA__Cell_Phone__c || 'N/A',
            address: this.formatAddress(account),
            accountManager: account?.VRNA__Account_Manager__c || 'N/A',
            customerServiceRep: account?.Customer_Service_Rep__c || 'N/A'
        };
    }

    formatAddress(account) {
        if (!account) return 'N/A';
        
        const parts = [
            account.ShippingStreet,
            account.ShippingCity,
            account.ShippingState,
            account.ShippingPostalCode,
            account.ShippingCountry
        ].filter(part => part);
        
        return parts.length > 0 ? parts.join(', ') : 'N/A';
    }

    get policyTypePills() {
        if (!this.duplicatePolicies || this.duplicatePolicies.length === 0) return [];
        
        // Group policies by type and include policy ID for selection
        const policyTypeMap = new Map();
        this.duplicatePolicies.forEach(policy => {
            if (policy && policy.VRNA__Policy_Type__c) {
                if (!policyTypeMap.has(policy.VRNA__Policy_Type__c)) {
                    policyTypeMap.set(policy.VRNA__Policy_Type__c, []);
                }
                policyTypeMap.get(policy.VRNA__Policy_Type__c).push(policy);
            }
        });
        
        return Array.from(policyTypeMap.entries()).map(([type, policies]) => ({
            label: type,
            value: type,
            policies: policies,
            // Check if any policy of this type is selected
            isSelected: policies.some(policy => policy && policy.Id === this.selectedPolicyId),
            // Pre-computed CSS class to avoid complex HTML expressions
            cssClass: policies.some(policy => policy && policy.Id === this.selectedPolicyId) ? 'policy-pill selected' : 'policy-pill',
            // Pre-computed policy ID to avoid computed property access in template
            policyId: policies[0]?.Id || ''
        }));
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

    async handleSubmit(event) {
        event.preventDefault();

        // Prevent submission if duplicate account exists
        if (this.hasDuplicate) {
            this.showToast('Warning', 'An account with these details already exists. Please review the duplicate information above.', 'warning');
            return;
        }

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
                        naics: formData.accountDetails.naics || null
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