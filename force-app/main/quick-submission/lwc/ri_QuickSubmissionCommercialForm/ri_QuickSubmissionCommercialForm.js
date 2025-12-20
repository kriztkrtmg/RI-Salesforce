import { LightningElement, track, wire, api } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getPicklistValues, getObjectInfo } from "lightning/uiObjectInfoApi";
import LEAD_SOURCE_FIELD from "@salesforce/schema/Account.VRNA__Referral_Source__c";
import ACCOUNT_OBJECT from "@salesforce/schema/Account";
import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import POLICY_TERM_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Term__c';
import checkDuplicateAccount from "@salesforce/apex/RI_QuickSubmissionService.checkDuplicateAccount";

export default class Ri_QuickSubmissionCommercialForm extends LightningElement {
    department = 'Commercial';
    policyFormElement;

    @api defaultValue;
    @track recordTypeId;
    @track accountData = {
        companyName: '',
        dbaName: '',
        dateBusinessStarted: '',
        firstName: '',
        lastName: '',
        email: '',
        businessPhone: '',
        mobilePhone: '',
        leadSource: '',
        naics: null,
        address: {
            street: '',
            city: '',
            state: '',
            postalCode: '',
            country: 'United States'
        },
        selectedPartnerId: '',
        selectedCustomerId: ''
    };

    @track isSelectedPartner = false;
    @track isSelectedCustomer = false;
    @track isLoading = false;
    @track leadSourceOptions = [];
    @track policyTermOptions = [];
    @track duplicateAccount = null;
    @track duplicatePolicies = [];
    @track hasDuplicate = false;
    @track isCheckingDuplicate = false;
    duplicateAccountId = null;
    
    // Track which fields are prefilled for highlighting
    @track prefilledFields = new Set();
    
    // Policy selection tracking
    @track selectedPolicyId = null;
    @track selectedPolicy = null;

    @track carrierFilter = {
        criteria: [
            {
                fieldPath: 'RecordType.DeveloperName',
                operator: 'eq',
                value: 'Carrier_Broker_Billing_Company'
            },
            {
                fieldPath: 'VRNA__Issuing_Carrier__c',
                operator: 'eq',
                value: true
            },
            {
                fieldPath: 'Is_test_Carrier__c',
                operator: 'eq',
                value: false
            }
        ],
        filterLogic: '1 AND 2 AND 3'
    };

    partnerFilterCriteria = {
        criteria: [
            {
                fieldPath: "Claim_Status__c",
                operator: "eq",
                value: "Claimed"
            }
        ],
        filterLogic: "1"
    };

    customerFilterCriteria = {
        criteria: [
            {
                fieldPath: "Type",
                operator: "eq",
                value: "Customer"
            },
            {
                fieldPath: "Type",
                operator: "eq",
                value: "Former Customer"
            }
        ],
        filterLogic: "1 OR 2"
    };


    @wire(getObjectInfo, { objectApiName: ACCOUNT_OBJECT })
    objectInfo({ data, error }) {
        if (data) {
            const recordTypeName = 'Business Account - Suspect / Prospect';
            this.recordTypeId = this.getRecordTypeId(data.recordTypeInfos, recordTypeName);
        }
        if (error) {
            console.error('Error getting object info:', error);
        }
    }

    @wire(getObjectInfo, { objectApiName: POLICY_OBJECT })
    policyObjectInfo;

    @wire(getPicklistValues, { recordTypeId: '$policyObjectInfo.data.defaultRecordTypeId', fieldApiName: POLICY_TERM_FIELD })
    picklistValues({ data, error }) {
        if (data) {
            this.policyTermOptions = data.values.map(opt => ({ label: opt.label, value: opt.value }));
        } if (error) {
            console.error('Error getting picklist values:', error);
        }
    }

    getRecordTypeId(recordTypeInfos, recordTypeName) {
        const recordTypeInfo = Object.values(recordTypeInfos).find(
            recordType => recordType.name === recordTypeName
        );
        return recordTypeInfo ? recordTypeInfo.recordTypeId : null;
    }

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: LEAD_SOURCE_FIELD
    })
    wiredLeadSourceOptions({ data, error }) {
        if (data) {
            this.leadSourceOptions = data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        } else if (error) {
            console.error('Error getting lead source options:', error);
        }
    }

    connectedCallback() {

        if (this.defaultValue) {
            this.accountData = { ...this.accountData, ...this.defaultValue.accountData };
        }
    }

    getPolicyFormElement() {
        let policyFormElement = this.template.querySelector('c-ri-_-quick-submission-policy-form');

        if (!policyFormElement) {
            policyFormElement = this.template.querySelector('[data-id="policyForm"]');

        }

        return policyFormElement;
    }

    handleAccountFieldChange(event) {
        const { name, value } = event.target;
        this.accountData[name] = value;
        
        // Remove field from prefilled tracking when user manually changes it
        this.prefilledFields.delete(name);
        
        // Check for duplicate accounts when relevant fields change
        if (['firstName', 'lastName', 'email', 'businessPhone', 'mobilePhone', 'companyName'].includes(name)) {
            if (this.shouldCheckDuplicate()) {
                this.checkForDuplicateAccount();
            } else {
                this.clearDuplicateInfo();
            }
        }

        if (name === 'leadSource') {
            if (value === "Referral Partner") {
                this.isSelectedPartner = true;
                this.isSelectedCustomer = false;
                // Clear customer data when switching to referral partner
                this.accountData.selectedCustomerId = '';
            } else if (value === "Customer Referral") {
                this.isSelectedCustomer = true;
                this.isSelectedPartner = false;
                // Clear partner data when switching to customer referral
                this.accountData.selectedPartnerId = '';
            } else {
                this.isSelectedCustomer = false;
                this.isSelectedPartner = false;
                // Clear both partner and customer data when selecting other sources
                this.accountData.selectedPartnerId = '';
                this.accountData.selectedCustomerId = '';
            }
        }
    }

    shouldCheckDuplicate() {
        return this.accountData.companyName && 
               (this.accountData.email || this.accountData.businessPhone || this.accountData.mobilePhone);
    }

    async checkForDuplicateAccount() {
        if (this.isCheckingDuplicate) return;
        
        this.isCheckingDuplicate = true;
        try {
            const phone = this.accountData.businessPhone || this.accountData.mobilePhone;
            const result = await checkDuplicateAccount({
                firstName: '', // Not used for Commercial accounts
                lastName: '', // Not used for Commercial accounts
                companyName: this.accountData.companyName,
                email: this.accountData.email,
                phone: phone,
                department: 'Commercial'
            });
            
            this.hasDuplicate = result.hasDuplicate;
            this.duplicateAccount = result.duplicateAccount;
            this.duplicatePolicies = result.policies || [];
            
            // Dispatch event to parent component
            this.dispatchEvent(new CustomEvent('duplicatecheck', {
                detail: { 
                    hasDuplicate: this.hasDuplicate,
                    duplicateAccount: this.duplicateAccount,
                    duplicatePolicies: this.duplicatePolicies
                }
            }));
        } catch (error) {
            console.error('Error checking for duplicate account:', error);
            this.hasDuplicate = false;
            this.duplicateAccount = null;
            this.duplicatePolicies = [];
            
            // Dispatch event to parent component
            this.dispatchEvent(new CustomEvent('duplicatecheck', {
                detail: { hasDuplicate: false }
            }));
        } finally {
            this.isCheckingDuplicate = false;
        }
    }

    clearDuplicateInfo() {
        this.hasDuplicate = false;
        this.duplicateAccount = null;
        this.duplicatePolicies = [];
        
        // Clear selected policy when clearing duplicate info
        this.selectedPolicyId = null;
        this.selectedPolicy = null;
        
        // Dispatch event to parent component
        this.dispatchEvent(new CustomEvent('duplicatecheck', {
            detail: { hasDuplicate: false }
        }));
    }

    get duplicateAccountDisplay() {
        if (!this.duplicateAccount) return null;
        
        const account = this.duplicateAccount;
        return {
            name: account.Name,
            recordType: account.RecordType?.Name || 'N/A',
            email: account.VRNA__Email__c || 'N/A',
            phone: account.Phone || account.VRNA__Cell_Phone__c || 'N/A',
            address: this.formatAddress(account),
            accountManager: account.VRNA__Account_Manager__c || 'N/A',
            customerServiceRep: account.Customer_Service_Rep__c || 'N/A'
        };
    }

    formatAddress(account) {
        const parts = [
            account.ShippingStreet,
            account.ShippingCity,
            account.ShippingStateCode,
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
            if (policy.VRNA__Policy_Type__c) {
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
            isSelected: policies.some(policy => policy.Id === this.selectedPolicyId)
        }));
    }

    get canProceed() {
        return !this.hasDuplicate;
    }

    handlePartnerSelectChange(event) {
        const partnerId = event.detail.recordId;

        // Remove field from prefilled tracking when user manually changes it
        this.prefilledFields.delete('selectedPartnerId');

        if (partnerId && partnerId !== null && partnerId !== '') {
            this.accountData.selectedPartnerId = partnerId;
            this.clearFieldError('selectedPartnerId');
        } else {
            // If partner is cleared (recordId is null), ensure the field is properly reset
            this.accountData.selectedPartnerId = '';
            this.clearFieldError('selectedPartnerId');

            // Force the record picker to reset its internal state
            setTimeout(() => {
                const recordPicker = this.template.querySelector("lightning-record-picker[data-id='selectedPartnerId']");
                if (recordPicker) {
                    recordPicker.clearSelection();
                }
            }, 0);
        }

        // Force a re-render
        this.accountData = { ...this.accountData };
    }

    handleCustomerSelectChange(event) {
        const customerId = event.detail.recordId;

        // Remove field from prefilled tracking when user manually changes it
        this.prefilledFields.delete('selectedCustomerId');

        if (customerId && customerId !== null && customerId !== '') {
            this.accountData.selectedCustomerId = customerId;
            this.clearFieldError('selectedCustomerId');
        } else {
            // If customer is cleared (recordId is null), ensure the field is properly reset
            this.accountData.selectedCustomerId = '';
            this.clearFieldError('selectedCustomerId');

            // Force the record picker to reset its internal state
            setTimeout(() => {
                const recordPicker = this.template.querySelector("lightning-record-picker[data-id='selectedCustomerId']");
                if (recordPicker) {
                    recordPicker.clearSelection();
                }
            }, 0);
        }

        // Force a re-render
        this.accountData = { ...this.accountData };
    }

    handleNaicsSelected(event) {
        const { detail } = event;
        
        // Remove NAICS fields from prefilled tracking when user manually changes them
        this.prefilledFields.delete('naics');
        this.prefilledFields.delete('naicsCode');
        this.prefilledFields.delete('naicsDescription');
        
        this.accountData.naics = detail;
        this.accountData.naicsCode = detail?.code || '';
        this.accountData.naicsDescription = detail?.description || '';
    }

    handleClearNaics() {
        this.accountData.naics = null;
    }

    handleAddressChange(event) {
        const { street, city, province, country, postalCode } = event.detail;
        
        // Remove address fields from prefilled tracking when user manually changes them
        this.prefilledFields.delete('street');
        this.prefilledFields.delete('city');
        this.prefilledFields.delete('state');
        this.prefilledFields.delete('postalCode');
        this.prefilledFields.delete('country');
        
        this.accountData.address = {
            street: street || '',
            city: city || '',
            state: province || '',
            postalCode: postalCode || '',
            country: country || 'United States'
        };
    }

    handleNAICSLookup(event) {
        this.accountData.naicsCode = event.detail.code || '';
        this.accountData.naicsDescription = event.detail.description || '';
    }

    validateFields() {
        let invalidFormElementName = null;
        let missingFields = [];
        this.resetFieldErrors();

        if (!this.accountData.companyName) {
            invalidFormElementName = 'companyName';
            missingFields.push("Company Name");
            this.showErrorMessage("companyName", "Company Name is required");
        }
        if (!this.accountData.firstName) {
            invalidFormElementName = 'firstName';
            missingFields.push("First Name");
            this.showErrorMessage("firstName", "First Name is required");
        }
        if (!this.accountData.lastName) {
            invalidFormElementName = 'lastName';
            missingFields.push("Last Name");
            this.showErrorMessage("lastName", "Last Name is required");
        }
        if (!this.accountData.businessPhone) {
            invalidFormElementName = 'businessPhone';
            missingFields.push("Business Phone");
            this.showErrorMessage("businessPhone", "Business Phone is required");
        }
        if (this.accountData.businessPhone && !this.isValidPhone(this.accountData.businessPhone)) {
            invalidFormElementName = 'businessPhone';
            this.showErrorMessage("businessPhone", "Please enter a valid 10-digit phone number");
        }
        if (this.accountData.mobilePhone && !this.isValidPhone(this.accountData.mobilePhone)) {
            invalidFormElementName = 'mobilePhone';
            this.showErrorMessage("mobilePhone", "Please enter a valid 10-digit phone number");
        }
        if (!this.accountData.email) {
            invalidFormElementName = 'email';
            missingFields.push("Email");
            this.showErrorMessage("email", "Email is required");
        } else if (!this.isValidEmail(this.accountData.email)) {
            invalidFormElementName = 'email';
            missingFields.push("Valid Email");
            this.showErrorMessage("email", "Please enter a valid email address");
        }
        if (!this.accountData.leadSource) {
            invalidFormElementName = 'leadSource';
            missingFields.push("Lead Source");
            this.showErrorMessage("leadSource", "Lead Source is required");
        } else {
            // Validate conditional partner/customer selection based on leadSource
            if (this.accountData.leadSource === "Referral Partner" && !this.accountData.selectedPartnerId) {
                invalidFormElementName = 'selectedPartnerId';
                missingFields.push("Referral Partner");
                this.showErrorMessage("leadSource", "Please select a Referral Partner");
            }
            if (this.accountData.leadSource === "Customer Referral" && !this.accountData.selectedCustomerId) {
                invalidFormElementName = 'selectedCustomerId';
                missingFields.push("Customer Name");
                this.showErrorMessage("leadSource", "Please select a Customer");
            }
        }
        if (!this.accountData.address.street) {
            invalidFormElementName = 'street';
            missingFields.push("Street Address");
            this.showErrorMessage("street", "Street Address is required");
        }
        if (!this.accountData.address.city) {
            invalidFormElementName = 'city';
            missingFields.push("City");
            this.showErrorMessage("city", "City is required");
        }
        if (!this.accountData.address.state) {
            invalidFormElementName = 'state';
            missingFields.push("State");
            this.showErrorMessage("state", "State is required");
        } else if (!this.isValidState(this.accountData.address.state)) {
            invalidFormElementName = 'state';
            missingFields.push("State");
            this.showErrorMessage("state", "State must be exactly 2 letters code");
            this.dispatchEvent(new CustomEvent('showerror', {
                bubbles: true,
                composed: true,
                detail: { title: 'Validation Error', message: 'State must be exactly 2 letters code' }
            }));
        }
        if (!this.accountData.address.postalCode) {
            invalidFormElementName = 'postalCode';
            missingFields.push("ZIP Code");
            this.showErrorMessage("postalCode", "ZIP Code is required");
        }

        if (invalidFormElementName) {
            this.dispatchEvent(new CustomEvent('showerror', {
                bubbles: true,
                composed: true,
                detail: { title: 'Validation Error', message: `Please fix the following fields: ${missingFields.join(", ")}` }
            }));
            this.scrollToFirstError();
        }
        return !invalidFormElementName;
    }

    scrollToFirstError() {
        setTimeout(() => {
            const firstErrorField = this.template.querySelector('.slds-has-error, [data-has-error="true"]');
            if (firstErrorField) {
                firstErrorField.scrollIntoView({ behavior: 'smooth', block: 'center' });
            }
        }, 100);
    }

    isValidEmail(email) {
        const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        return emailRegex.test(email);
    }

    isValidPhone(phone) {
        const digitsOnly = phone.replace(/\D/g, '');
        return digitsOnly.length === 10;
    }

    isValidState(state) {
        // State must be exactly 2 letters
        const stateRegex = /^[A-Za-z]{2}$/;
        return stateRegex.test(state);
    }

    @api
    getFormData() {
        if (!this.validateFields()) {
            return null;
        }

        const policyFormElement = this.getPolicyFormElement();
        if (!policyFormElement || !policyFormElement.validate()) {
            return null;
        }

        const policyData = policyFormElement.getFormData();
        
        // If a policy is selected from duplicate account, use its data
        if (this.selectedPolicy) {
            // Merge selected policy data with form data
            const mergedPolicyData = {
                ...policyData,
                policyId: this.selectedPolicy.Id,
                // Add any other fields from the selected policy that should be preserved
                selectedPolicyName: this.selectedPolicy.Name,
                selectedPolicyType: this.selectedPolicy.VRNA__Policy_Type__c
            };
            
            return {
                accountDetails: { 
                    ...this.accountData,
                    accountId: this.duplicateAccountId || null
                },
                policyDetails: mergedPolicyData,
                department: this.department,
                selectedPolicyId: this.selectedPolicy.Id
            };
        }
        
        return {
            accountDetails: { 
                ...this.accountData,
                accountId: this.duplicateAccountId || null
            },
            policyDetails: { ...policyData },
            department: this.department
        };
    }

    @api
    validate() {
        const isAccountValid = this.validateFields();
        const policyFormElement = this.getPolicyFormElement();
        const isPolicyValid = policyFormElement ? policyFormElement.validate() : true;

        return isAccountValid && isPolicyValid;
    }

    showErrorMessage(fieldName, message) {
        const inputField = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (inputField) {
            inputField.setCustomValidity(message);
            inputField.reportValidity();
        }
    }

    clearFieldError(fieldName) {
        const inputField = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
    }

    resetFieldErrors() {
        const fields = this.template.querySelectorAll("lightning-input, lightning-combobox");
        fields.forEach((field) => {
            field.setCustomValidity("");
            field.reportValidity();
        });
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }

    // Method to check if a field is prefilled
    isFieldPrefilled(fieldName) {
        return this.prefilledFields.has(fieldName);
    }


    // Getter methods for CSS classes
    get companyNameClass() {
        return this.isFieldPrefilled('companyName') ? 'prefilled-field' : '';
    }

    get dbaNameClass() {
        return this.isFieldPrefilled('dbaName') ? 'prefilled-field' : '';
    }

    get dateBusinessStartedClass() {
        return this.isFieldPrefilled('dateBusinessStarted') ? 'prefilled-field' : '';
    }

    get businessPhoneClass() {
        return this.isFieldPrefilled('businessPhone') ? 'prefilled-field' : '';
    }

    get naicsClass() {
        return this.isFieldPrefilled('naics') ? 'prefilled-field' : '';
    }

    get firstNameClass() {
        return this.isFieldPrefilled('firstName') ? 'prefilled-field' : '';
    }

    get lastNameClass() {
        return this.isFieldPrefilled('lastName') ? 'prefilled-field' : '';
    }

    get emailClass() {
        return this.isFieldPrefilled('email') ? 'prefilled-field' : '';
    }

    get mobilePhoneClass() {
        return this.isFieldPrefilled('mobilePhone') ? 'prefilled-field' : '';
    }

    get leadSourceClass() {
        return this.isFieldPrefilled('leadSource') ? 'prefilled-field' : '';
    }

    get addressClass() {
        return this.isFieldPrefilled('street') || this.isFieldPrefilled('city') || 
               this.isFieldPrefilled('state') || this.isFieldPrefilled('postalCode') ? 'prefilled-field' : '';
    }

    // Method to prefill contact fields from selected policy's account
    @api
    prefillContactFields(account) {
        if (!account) return;
        
        // Clear previous prefilled fields
        this.prefilledFields.clear();
                
        // Store the duplicate account ID for updates
        this.duplicateAccountId = account.Id;
        
        // Prefill company name (most important for commercial accounts)
        if (account.Name) {
            this.accountData.companyName = account.Name;
            this.prefilledFields.add('companyName');
        }
        
        // Prefill contact information fields
        if (account.VRNA__First_Name__c) {
            this.accountData.firstName = account.VRNA__First_Name__c;
            this.prefilledFields.add('firstName');
        }
        if (account.VRNA__Last_Name__c) {
            this.accountData.lastName = account.VRNA__Last_Name__c;
            this.prefilledFields.add('lastName');
        }
        if (account.VRNA__Email__c) {
            this.accountData.email = account.VRNA__Email__c;
            this.prefilledFields.add('email');
        }
        if (account.Phone) {
            this.accountData.businessPhone = account.Phone;
            this.prefilledFields.add('businessPhone');
        }
        if (account.VRNA__Cell_Phone__c) {
            this.accountData.mobilePhone = account.VRNA__Cell_Phone__c;
            this.prefilledFields.add('mobilePhone');
        }
        
        // Prefill lead source if available
        if (account.VRNA__Referral_Source__c) {
            this.accountData.leadSource = account.VRNA__Referral_Source__c;
            this.prefilledFields.add('leadSource');
            
            // Handle referral partner and customer referral logic
            if (account.VRNA__Referral_Source__c === 'Referral Partner' && account.Partner__c) {
                this.accountData.selectedPartnerId = account.Partner__c;
                this.prefilledFields.add('selectedPartnerId');
                this.isSelectedPartner = true;
                this.isSelectedCustomer = false;
            } else if (account.VRNA__Referral_Source__c === 'Customer Referral' && account.Customer_Name__c) {
                this.accountData.selectedCustomerId = account.Customer_Name__c;
                this.prefilledFields.add('selectedCustomerId');
                this.isSelectedCustomer = true;
                this.isSelectedPartner = false;
            } else {
                // Reset partner and customer selections for other lead sources
                this.accountData.selectedPartnerId = '';
                this.accountData.selectedCustomerId = '';
                this.isSelectedPartner = false;
                this.isSelectedCustomer = false;
            }
        }
        
        // Prefill address fields
        if (account.ShippingStreet) {
            this.accountData.address.street = account.ShippingStreet;
            this.prefilledFields.add('street');
        }
        if (account.ShippingCity) {
            this.accountData.address.city = account.ShippingCity;
            this.prefilledFields.add('city');
        }
        if (account.ShippingStateCode) {
            this.accountData.address.state = account.ShippingStateCode;
            this.prefilledFields.add('state');
        }
        if (account.ShippingPostalCode) {
            this.accountData.address.postalCode = account.ShippingPostalCode;
            this.prefilledFields.add('postalCode');
        }
        if (account.ShippingCountry) {
            this.accountData.address.country = account.ShippingCountry;
            this.prefilledFields.add('country');
        }
        
        // Prefill commercial-specific fields
        if (account.VRNA__D_B_A__c) {
            this.accountData.dbaName = account.VRNA__D_B_A__c;
            this.prefilledFields.add('dbaName');
        }
        if (account.VRNA__Date_Business_Started__c) {
            // Format the date for the input field (YYYY-MM-DD format)
            const date = new Date(account.VRNA__Date_Business_Started__c);
            this.accountData.dateBusinessStarted = date.toISOString().split('T')[0];
            this.prefilledFields.add('dateBusinessStarted');
        }
        if (account.Business_NAICS_Code__r && (account.Business_NAICS_Code__r.NAICS_Code__c || account.Business_NAICS_Code__r.NAICS_Description__c)) {
            // Set NAICS data for the NAICS input component
            this.accountData.naics = {
                naicsCode: account.Business_NAICS_Code__r.NAICS_Code__c || '',
                description: account.Business_NAICS_Code__r.NAICS_Description__c || ''
            };
            this.accountData.naicsCode = account.Business_NAICS_Code__r.NAICS_Code__c || '';
            this.accountData.naicsDescription = account.Business_NAICS_Code__r.NAICS_Description__c || '';
            this.accountData.naicsIndustryTitle = account.Business_NAICS_Code__r.Industry_Title__c || '';
            this.prefilledFields.add('naics');
            
            // Prefill the NAICS component after a short delay to ensure it's loaded
            setTimeout(() => {
                const naicsComponent = this.template.querySelector('c-ri-_-naics-input');
                if (naicsComponent && typeof naicsComponent.setPrefilledResult === 'function') {
                    naicsComponent.setPrefilledResult(this.accountData.naics);
                }
            }, 100);
        }
        
        // Force re-render
        this.accountData = { ...this.accountData };
        this.accountData.address = { ...this.accountData.address };
        
        // Prefilled fields will be highlighted via CSS classes
        
        // Trigger duplicate check after prefill is complete
        // Use setTimeout to ensure the re-render is complete
        setTimeout(() => {
            if (this.shouldCheckDuplicate()) {
                this.checkForDuplicateAccount();
            }
        }, 50);
        
    }

    // Method to clear policy fields when policy is deselected
    @api
    clearPolicyFields() {
        
        // Get the policy form component and clear policy fields
        this.policyData = {
            ...this.policyData, // Keep existing values for fields not being cleared
            policyCoverageType: '',
            policyNumber: '',
            carrier: '',
            effectiveDate: '',
            expirationDate: '',
            policyBoundDate: '',
            premium: ''
        };
        
        // Force re-render
        this.policyData = { ...this.policyData };
        
    }

    // Method to prefill policy fields from selected policy
    @api
    prefillPolicyFields(policy) {
        if (!policy) return;
        
        
        // Get the policy form component and prefill policy fields
        const policyForm = this.template.querySelector('c-ri-_-quick-submission-policy-form');
        if (policyForm && typeof policyForm.prefillPolicyFields === 'function') {
            // Clear policy fields first, then prefill
            policyForm.clearPolicyFields();
            policyForm.prefillPolicyFields(policy);
        }
    }

    // Method to clear contact fields
    @api
    clearContactFields() {
        
        // Clear duplicate account ID
        this.duplicateAccountId = null;
        
        // Clear prefilled fields tracking to remove highlighting
        this.prefilledFields.clear();
        
        // Reset account data to empty values
        this.accountData = {
            firstName: '',
            lastName: '',
            email: '',
            businessPhone: '',
            mobilePhone: '',
            companyName: '',
            dbaName: '',
            dateBusinessStarted: '',
            naics: null,
            naicsCode: '',
            naicsDescription: '',
            leadSource: '',
            address: {
                street: '',
                city: '',
                state: '',
                postalCode: '',
                country: ''
            },
            selectedPartnerId: '',
            selectedCustomerId: ''
        };
        
        // Reset referral partner and customer selection states
        this.isSelectedPartner = false;
        this.isSelectedCustomer = false;
        
        // Clear the NAICS component
        setTimeout(() => {
            const naicsComponent = this.template.querySelector('c-ri-_-naics-input');
            if (naicsComponent && typeof naicsComponent.clearSearch === 'function') {
                naicsComponent.clearSearch();
            }
        }, 100);
        
        // Force re-render to clear NAICS initial value
        this.accountData = { ...this.accountData };
        this.accountData.address = { ...this.accountData.address };
        
    }
}