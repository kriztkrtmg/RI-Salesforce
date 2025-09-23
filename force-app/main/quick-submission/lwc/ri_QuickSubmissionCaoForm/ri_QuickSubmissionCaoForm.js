import { LightningElement, api, track } from 'lwc';
import submitCAODetails from '@salesforce/apex/RI_QuickSubmissionService.submitCAODetails';
import lookupCarrierAccount from '@salesforce/apex/RI_CarrierLookupController.lookupCarrierAccount';

export default class RiQuickSubmissionCAOForm extends LightningElement {
    @track selectedLOB = 'Personal';
    @track isLoading = false;
    @track hasDuplicate = false;
    
    // Property to track if "Use This Account" has been used
    @api hasUsedExistingAccount = false;
    
    // Duplicate account tracking properties
    @track duplicateAccount = null;
    @track duplicatePolicies = [];
    
    // Account selection flow properties
    @track preselectedAccountId = null;
    @track preselectedAccount = null;

    get lobOptions() {
        try {
            return [
                { label: 'Personal', value: 'Personal' },
                { label: 'Commercial', value: 'Commercial' }
            ];
        } catch (error) {
            console.error('Error in lobOptions getter:', error);
            return [];
        }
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
            const mappedAccountData = this.mapAccountData(prefillData.account);
            
            if (typeof formComponent.prefillContactFields === 'function') {
                formComponent.prefillContactFields(mappedAccountData);
            } else {
                console.warn('prefillContactFields method not available on form component');
            }
        }
        
        // Prefill policy data
        if (prefillData.policy) {
            
            // Map the extracted policy data to the expected format (async)
            const mappedPolicyData = await this.mapPolicyData(prefillData.policy);
            
            if (typeof formComponent.prefillPolicyFields === 'function') {
                formComponent.prefillPolicyFields(mappedPolicyData);
            } else {
                console.warn('prefillPolicyFields method not available on form component');
            }
        }
        
    }

    /**
     * Map extracted account data to Salesforce account format
     */
    mapAccountData(extractedAccount) {
        try {
            
            // Parse the name field to extract first and last name
            const fullName = extractedAccount.name || '';
            const nameParts = fullName.split(' ').filter(part => part.trim() !== '');
            const firstName = nameParts[0] || '';
            const lastName = nameParts.slice(1).join(' ') || '';
            
            // Parse the mailing address into components
            const mailingAddress = extractedAccount.mailingAddress || '';
            const addressComponents = this.parseAddress(mailingAddress);
            
            // Map to Salesforce account format
            const mappedData = {
                VRNA__First_Name__c: firstName,
                VRNA__Last_Name__c: lastName,
                Phone: extractedAccount.phone || '',
                VRNA__Email__c: extractedAccount.email || '',
                ShippingStreet: addressComponents.street,
                ShippingCity: addressComponents.city,
                ShippingStateCode: addressComponents.state,
                ShippingPostalCode: addressComponents.postalCode,
                ShippingCountry: addressComponents.country || 'United States',
                // Add other fields as needed
                Name: fullName
            };
            
            
            return mappedData;
            
        } catch (error) {
            console.error('Error mapping account data:', error);
            return extractedAccount; // Return original data if mapping fails
        }
    }

    /**
     * Parse comma-separated address into components
     */
    parseAddress(addressString) {
        try {
            if (!addressString) {
                return { street: '', city: '', state: '', postalCode: '', country: 'United States' };
            }
            
            // Split by comma and clean up
            const parts = addressString.split(',').map(part => part.trim());
            
            let street = '';
            let city = '';
            let state = '';
            let postalCode = '';
            let country = 'United States';
            
            if (parts.length >= 1) {
                street = parts[0]; // "2817 24th ST W"
            }
            if (parts.length >= 2) {
                city = parts[1]; // "Lehigh Acres"
            }
            if (parts.length >= 3) {
                // "FL 33971-5575" - need to split state and postal code
                const stateZip = parts[2].trim();
                const stateZipMatch = stateZip.match(/^([A-Z]{2})\s+(.+)$/);
                if (stateZipMatch) {
                    state = stateZipMatch[1]; // "FL"
                    postalCode = stateZipMatch[2]; // "33971-5575"
                } else {
                    state = stateZip; // fallback
                }
            }
            
            return { street, city, state, postalCode, country };
            
        } catch (error) {
            console.error('Error parsing address:', error);
            return { street: addressString, city: '', state: '', postalCode: '', country: 'United States' };
        }
    }

    /**
     * Map extracted policy data to Salesforce policy format
     */
    async mapPolicyData(extractedPolicy) {
        try {
            
            // Format dates for Salesforce (remove time portion)
            const formatDate = (dateString) => {
                if (!dateString) return '';
                // Remove time portion if present (e.g., "5/28/2025 12:01am" -> "5/28/2025")
                return dateString.split(' ')[0];
            };
            
            // Clean premium amount (remove $ and commas)
            const cleanPremium = (premiumString) => {
                if (!premiumString) return '';
                return premiumString.replace(/[$,]/g, '');
            };
            
            // Look up carrier Account ID
            let carrierAccountId = '';
            if (extractedPolicy.carrierName) {
                carrierAccountId = await this.lookupCarrierAccount(extractedPolicy.carrierName);
            }
            
            // Extract Agency Code from extracted policy data
            const agencyCode = extractedPolicy.agencyCode || '';
            
            // Map to Salesforce policy format
            const mappedData = {
                VRNA__Policy_Type__c: extractedPolicy.policyType || '',
                VRNA__Policy_Number__c: extractedPolicy.policyNumber || '',
                VRNA__Issuing_Carrier__c: carrierAccountId, // Use Account ID instead of name
                VRNA__Effective_Date__c: formatDate(extractedPolicy.policyStartDate),
                VRNA__Expiration_Date__c: formatDate(extractedPolicy.policyExpirationDate),
                Date_Bound__c: formatDate(extractedPolicy.policyStartDate), // Policy bound date is the same as start date
                VRNA__Initial_Premium_Amount__c: cleanPremium(extractedPolicy.totalPremium),
                VRNA__Agency_Code__c: agencyCode, // Add Agency Code field
                // Add other fields as needed
                Name: extractedPolicy.policyNumber || ''
            };
            
            return mappedData;
            
        } catch (error) {
            console.error('Error mapping policy data:', error);
            return extractedPolicy; // Return original data if mapping fails
        }
    }

    /**
     * Look up carrier Account by name
     */
    async lookupCarrierAccount(carrierName) {
        try {
            
            if (!carrierName) {
                return '';
            }
            
            // Call Apex method to lookup carrier Account
            const accountId = await lookupCarrierAccount({ carrierName: carrierName });
            
            return accountId || '';
            
        } catch (error) {
            console.error('Error in lookupCarrierAccount:', error);
            return '';
        }
    }

    handleLOBSelected(event) {
        try {
            this.selectedLOB = event.detail;
            this.clearDuplicateInfo();
        } catch (error) {
            console.error('Error in handleLOBSelected:', error);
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
        
        // Log for debugging
        console.log('Duplicate check received:', {
            hasDuplicate: this.hasDuplicate,
            duplicateAccount: this.duplicateAccount,
            duplicatePolicies: this.duplicatePolicies
        });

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
        console.log('Redirecting to account selection with preselected account:', event.detail);
        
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
                        accountId: formData.accountDetails.accountId || null,
                        companyName: formData.accountDetails.companyName || null,
                        dateBusinessStarted: formData.accountDetails.dateBusinessStarted || null,
                        businessPhone: formData.accountDetails.businessPhone || null,
                        naics: formData.accountDetails.naics || null,
                        // Add account ID for updates if duplicate is selected
                        accountId: this.selectedDuplicateAccountId || null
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
                        house: formData.policyDetails.house,
                        agencyCode: formData.policyDetails.agencyCode,
                        // Add policy ID for updates if duplicate is selected
                        policyId: this.selectedDuplicatePolicyId || null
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