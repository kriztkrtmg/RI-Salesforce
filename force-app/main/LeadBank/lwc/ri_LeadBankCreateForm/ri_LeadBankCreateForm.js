/**
 * @description       : Component for creating new Lead records
 * @author            : Auto-generated
 * @group             : Lead Bank
 */
import { LightningElement, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import ACCOUNT_OBJECT from '@salesforce/schema/Account';
import LEAD_SOURCE_FIELD from '@salesforce/schema/Account.VRNA__Referral_Source__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import createAccountOrPolicy from '@salesforce/apex/RI_QuickProposal.createAccountOrPolicy';
import checkDuplicateAccount from '@salesforce/apex/RI_QuickSubmissionService.checkDuplicateAccount';
import getPolicyRecordTypeId from '@salesforce/apex/RI_QuickProposal.getPolicyRecordTypeId';
import updateAccountNaics from '@salesforce/apex/RI_NaicsLookupController.updateAccountNaics';

export default class Ri_LeadBankCreateForm extends LightningElement {
    @track selectedLOB = 'Personal'; // Default to Personal
    @track formData = {
        // Common fields
        firstName: '',
        lastName: '',
        email: '',
        leadSource: '',
        selectedPartnerId: '',
        selectedCustomerId: '',
        address: {
            street: '',
            city: '',
            state: '',
            postalCode: '',
            country: 'United States'
        },
        // Personal fields
        homePhone: '',
        mobilePhone: '',
        // Commercial fields
        companyName: '',
        dateBusinessStarted: '',
        businessPhone: '',
        fein: '',
        naics: null,
        // Policy fields
        policyCoverageType: '',
        effectiveDate: '',
        targetPremium: ''
    };
    
    @track leadSourceOptions = [];
    @track policyCoverageTypeOptions = [];
    @track isLoading = false;
    @track error = null;
    @track isSelectedPartner = false;
    @track isSelectedCustomer = false;
    @track recordTypeId;
    _accountObjectInfo;
    
    // Policy record type for filtering policy types
    @track policyRecordTypeId;
    
    // Validation and duplicate tracking
    @track fieldErrors = {};
    @track hasDuplicate = false;
    @track duplicateAccount = null;
    @track duplicatePolicies = [];
    @track isCheckingDuplicate = false;
    errorTimeout = null;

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

    get today() {
        return new Date().toISOString().split('T')[0];
    }

    get isSaveDisabled() {
        return this.isLoading;
    }

    get partnerFilterCriteria() {
        return {
            criteria: [
                {
                    fieldPath: "Claim_Status__c",
                    operator: "eq",
                    value: "Claimed"
                }
            ],
            filterLogic: "1"
        };
    }

    get customerFilterCriteria() {
        return {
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
    }


    @wire(getObjectInfo, { objectApiName: ACCOUNT_OBJECT })
    accountObjectInfo({ data, error }) {
        if (data) {
            // Store object info for later use
            this._accountObjectInfo = data;
            // Set record type based on LOB
            this.updateRecordType();
        }
        if (error) {
            console.error('Error getting object info:', error);
        }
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

    @wire(getPolicyRecordTypeId, { lob: '$selectedLOB', selectedAccountId: null })
    wiredPolicyRecordTypeId({ data, error }) {
        if (data) {
            this.policyRecordTypeId = data;
        } else if (error) {
            console.error('Error getting policy record type ID:', error);
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$policyRecordTypeId',
        fieldApiName: POLICY_TYPE_FIELD
    })
    wiredPolicyCoverageTypeOptions({ data, error }) {
        if (data) {
            this.policyCoverageTypeOptions = data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        } else if (error) {
            console.error('Error getting policy coverage type options:', error);
        }
    }

    getRecordTypeId(recordTypeInfos, recordTypeName) {
        const recordTypeInfo = Object.values(recordTypeInfos).find(
            recordType => recordType.name === recordTypeName
        );
        return recordTypeInfo ? recordTypeInfo.recordTypeId : null;
    }

    handleLOBChange(event) {
        this.selectedLOB = event.detail.value;
        // Reset form data when switching LOB
        this.resetFormData();
        // Update record type based on new LOB
        this.updateRecordType();
        // Clear policy type options - they will reload based on new LOB
        this.policyCoverageTypeOptions = [];
        this.formData.policyCoverageType = '';
    }

    updateRecordType() {
        if (this._accountObjectInfo && this.selectedLOB) {
            const recordTypeName = this.selectedLOB === 'Personal' 
                ? 'Individual Account - Suspect / Prospect'
                : 'Business Account - Suspect / Prospect';
            this.recordTypeId = this.getRecordTypeId(this._accountObjectInfo.recordTypeInfos, recordTypeName);
        }
    }

    resetFormData() {
        this.formData = {
            firstName: '',
            lastName: '',
            email: '',
            leadSource: '',
            selectedPartnerId: '',
            selectedCustomerId: '',
            address: {
                street: '',
                city: '',
                state: '',
                postalCode: '',
                country: 'United States'
            },
            homePhone: '',
            mobilePhone: '',
            companyName: '',
            dateBusinessStarted: '',
            businessPhone: '',
            fein: '',
            naics: null,
            policyCoverageType: '',
            effectiveDate: '',
            targetPremium: '',
        };
        this.isSelectedPartner = false;
        this.isSelectedCustomer = false;
    }

    handleInputChange(event) {
        const fieldName = event.target.name || event.target.dataset.field;
        const value = event.target.value;
        
        if (fieldName === 'leadSource') {
            if (value === "Referral Partner") {
                this.isSelectedPartner = true;
                this.isSelectedCustomer = false;
                this.formData.selectedCustomerId = '';
            } else if (value === "Customer Referral") {
                this.isSelectedCustomer = true;
                this.isSelectedPartner = false;
                this.formData.selectedPartnerId = '';
            } else {
                this.isSelectedCustomer = false;
                this.isSelectedPartner = false;
                this.formData.selectedPartnerId = '';
                this.formData.selectedCustomerId = '';
            }
        }
        
        this.formData = {
            ...this.formData,
            [fieldName]: value
        };
        
        // Clear field error when user types
        if (this.fieldErrors[fieldName]) {
            this.fieldErrors = { ...this.fieldErrors, [fieldName]: '' };
        }
        
        // Real-time validation
        this.validateField(fieldName, value);
        
        // Check for duplicates on key fields
        if (['email', 'firstName', 'lastName', 'companyName', 'homePhone', 'businessPhone'].includes(fieldName)) {
            this.debounceDuplicateCheck();
        }
    }
    
    validateField(fieldName, value) {
        const errors = { ...this.fieldErrors };
        
        switch(fieldName) {
            case 'email':
                if (value && !this.isValidEmail(value)) {
                    errors.email = 'Please enter a valid email address';
                } else {
                    errors.email = '';
                }
                break;
            case 'homePhone':
            case 'businessPhone':
            case 'mobilePhone':
                if (value && !this.isValidPhone(value)) {
                    errors[fieldName] = 'Please enter a valid ten-digit phone number';
                } else {
                    errors[fieldName] = '';
                }
                break;
            case 'targetPremium':
                if (value && (isNaN(value) || parseFloat(value) < 0)) {
                    errors.targetPremium = 'Please enter a valid positive number';
                } else {
                    errors.targetPremium = '';
                }
                break;
            case 'effectiveDate':
                if (value) {
                    const selectedDate = new Date(value);
                    const today = new Date();
                    today.setHours(0, 0, 0, 0);
                    if (selectedDate < today) {
                        errors.effectiveDate = 'Effective date must be today or in the future';
                    } else {
                        errors.effectiveDate = '';
                    }
                } else {
                    errors.effectiveDate = '';
                }
                break;
        }
        
        this.fieldErrors = errors;
    }
    
    debounceTimeout;
    debounceDuplicateCheck() {
        clearTimeout(this.debounceTimeout);
        this.debounceTimeout = setTimeout(() => {
            this.checkForDuplicateAccount();
        }, 1000); // Wait 1 second after user stops typing
    }
    
    async checkForDuplicateAccount() {
        if (this.isCheckingDuplicate) return;
        
        // Only check if we have minimum required fields
        const hasMinFields = this.isPersonal 
            ? (this.formData.firstName && this.formData.lastName && (this.formData.email || this.formData.homePhone))
            : (this.formData.companyName && (this.formData.email || this.formData.businessPhone));
            
        if (!hasMinFields) {
            this.hasDuplicate = false;
            this.duplicateAccount = null;
            return;
        }
        
        this.isCheckingDuplicate = true;
        try {
            const phone = this.isPersonal 
                ? (this.formData.homePhone || this.formData.mobilePhone)
                : (this.formData.businessPhone || this.formData.mobilePhone);
                
            const department = this.selectedLOB === 'Personal' ? 'Personal' : 'Commercial';
            const result = await checkDuplicateAccount({
                firstName: this.isPersonal ? this.formData.firstName : '',
                lastName: this.isPersonal ? this.formData.lastName : '',
                companyName: this.isCommercial ? this.formData.companyName : '',
                email: this.formData.email || '',
                phone: phone || '',
                department: department
            });
            
            this.hasDuplicate = result.hasDuplicate;
            this.duplicateAccount = result.duplicateAccount;
            this.duplicatePolicies = result.policies || [];
            
        } catch (error) {
            console.error('Error checking for duplicate account:', error);
            this.hasDuplicate = false;
        } finally {
            this.isCheckingDuplicate = false;
        }
    }

    handlePartnerSelectChange(event) {
        const partnerId = event.detail.recordId;
        if (partnerId) {
            this.formData.selectedPartnerId = partnerId;
        } else {
            this.formData.selectedPartnerId = '';
        }
    }

    handleCustomerSelectChange(event) {
        const customerId = event.detail.recordId;
        if (customerId) {
            this.formData.selectedCustomerId = customerId;
        } else {
            this.formData.selectedCustomerId = '';
        }
    }

    handleAddressChange(event) {
        const { street, city, province, country, postalCode } = event.detail;
        this.formData.address = {
            street: street || '',
            city: city || '',
            state: province || '',
            postalCode: postalCode || '',
            country: country || 'United States'
        };
        
        // Clear address errors when user provides values
        const errors = { ...this.fieldErrors };
        if (street) errors.addressStreet = '';
        if (city) errors.addressCity = '';
        if (province) errors.addressState = '';
        if (postalCode) errors.addressPostalCode = '';
        this.fieldErrors = errors;
    }

    handleNaicsSelected(event) {
        const { detail } = event;
        this.formData.naics = detail;
        // Clear NAICS error when user selects a code
        if (this.fieldErrors.naics) {
            this.fieldErrors = { ...this.fieldErrors, naics: '' };
        }
    }

    handleClearNaics() {
        this.formData.naics = null;
    }


    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    async handleSave() {
        // Check for duplicates one more time before saving
        await this.checkForDuplicateAccount();
        
        if (this.hasDuplicate) {
            return;
        }
        
        const isFormValid = this.checkFormValidity();
        if (!isFormValid) {
            return;
        }

        this.isLoading = true;
        this.clearError();

        try {
            // Prepare account data in the format expected by RI_QuickProposal.createAccountOrPolicy
            const accountData = {};
            
            // Set Name based on LOB
            if (this.isPersonal) {
                accountData.Name = (this.formData.firstName + ' ' + this.formData.lastName).trim();
                accountData.VRNA__First_Name__c = this.formData.firstName || '';
                accountData.VRNA__Last_Name__c = this.formData.lastName || '';
            } else {
                accountData.Name = this.formData.companyName || '';
                // For commercial accounts, also set First Name and Last Name for Contact creation
                accountData.VRNA__First_Name__c = this.formData.firstName || '';
                accountData.VRNA__Last_Name__c = this.formData.lastName || '';
            }
            
            // Common fields
            accountData.VRNA__Email__c = this.formData.email || '';
            accountData.VRNA__Cell_Phone__c = this.formData.mobilePhone || '';
            
            // Phone based on LOB
            if (this.isPersonal) {
                accountData.Phone = this.formData.homePhone || '';
            } else {
                accountData.Phone = this.formData.businessPhone || '';
            }
            
            // Commercial specific fields
            if (this.isCommercial) {
                accountData.VRNA__Federal_TaxID__c = this.formData.fein || '';
                accountData.VRNA__Date_Business_Started__c = this.formData.dateBusinessStarted || '';
            }
            
            // Address fields
            accountData.ShippingStreet = this.formData.address?.street || '';
            accountData.ShippingCity = this.formData.address?.city || '';
            accountData.ShippingStateCode = this.formData.address?.state || '';
            accountData.ShippingPostalCode = this.formData.address?.postalCode || '';
            
            // Source information
            accountData.VRNA__Referral_Source__c = this.formData.leadSource || '';
            accountData.Partner__c = this.formData.selectedPartnerId || '';
            accountData.Customer_Name__c = this.formData.selectedCustomerId || '';
            
            
            // Policy fields
            accountData.Lob = this.selectedLOB;
            accountData.VRNA__Effective_Date__c = this.formData.effectiveDate || '';
            accountData.VRNA__Policy_Type__c = this.formData.policyCoverageType || '';
            if (this.formData.targetPremium) {
                accountData.VRNA__Target_Premium__c = this.formData.targetPremium;
            }
            
            accountData.Creation_Source__c = 'Lead Bank';
            
            const policyId = await createAccountOrPolicy({ accountData: accountData });
            
            // Update account with NAICS if provided (commercial only)
            if (this.isCommercial && this.formData.naics) {
                try {
                    // updateAccountNaics accepts either Account or Policy ID
                    const naicsRequest = {
                        recordId: policyId,
                        naicsCode: this.formData.naics.naicsCode,
                        naicsDescription: this.formData.naics.description,
                        sicCode: this.formData.naics.sicCode || null,
                        nationalIndustryTitle: this.formData.naics.nationalIndustryTitle || null
                    };
                    await updateAccountNaics({ request: naicsRequest });
                    // Clear NAICS error and show success message
                    this.fieldErrors = { ...this.fieldErrors, naics: '' };
                    this.showToast('Success', `NAICS code ${this.formData.naics.naicsCode} updated successfully`, 'success');
                } catch (naicsError) {
                    console.error('Error updating NAICS:', naicsError);
                    // Don't fail the whole operation if NAICS update fails
                    this.showToast('Warning', 'Lead created but NAICS update failed: ' + (naicsError.body?.message || naicsError.message), 'warning');
                }
            }
            
            this.showToast('Success', 'Lead created successfully!', 'success');
            
            this.dispatchEvent(new CustomEvent('success', {
                detail: { 
                    policyId: policyId
                }
            }));

        } catch (error) {
            const errorMessage = error.body?.message || error.message || 'Failed to create lead';
            this.setError(errorMessage);
        } finally {
            this.isLoading = false;
        }
    }

    checkFormValidity() {
        const inputs = [
            ...this.template.querySelectorAll('lightning-input'),
            ...this.template.querySelectorAll('lightning-combobox'),
            ...this.template.querySelectorAll('lightning-input-address'),
            ...this.template.querySelectorAll('lightning-record-picker')
        ];

        let isValid = true;
        const errors = { ...this.fieldErrors };
        
        inputs.forEach(input => {
            if (!input.checkValidity()) {
                input.reportValidity();
                isValid = false;
            }
        });

        // Additional validation with inline error messages
        if (this.isPersonal) {
            if (!this.formData.firstName) {
                errors.firstName = 'First Name is required';
                isValid = false;
            }
            if (!this.formData.lastName) {
                errors.lastName = 'Last Name is required';
                isValid = false;
            }
            if (!this.formData.email) {
                errors.email = 'Email is required';
                isValid = false;
            }
            if (!this.formData.homePhone) {
                errors.homePhone = 'Phone is required';
                isValid = false;
            } else if (!this.isValidPhone(this.formData.homePhone)) {
                errors.homePhone = 'Please enter a valid ten-digit phone number';
                isValid = false;
            }
            // Validate mobile phone if provided
            if (this.formData.mobilePhone && !this.isValidPhone(this.formData.mobilePhone)) {
                errors.mobilePhone = 'Please enter a valid ten-digit phone number';
                isValid = false;
            }
        } else {
            if (!this.formData.companyName) {
                errors.companyName = 'Company Name is required';
                isValid = false;
            }
            if (!this.formData.firstName) {
                errors.firstName = 'First Name is required';
                isValid = false;
            }
            if (!this.formData.lastName) {
                errors.lastName = 'Last Name is required';
                isValid = false;
            }
            if (!this.formData.email) {
                errors.email = 'Email is required';
                isValid = false;
            }
            if (!this.formData.businessPhone) {
                errors.businessPhone = 'Business Phone is required';
                isValid = false;
            } else if (!this.isValidPhone(this.formData.businessPhone)) {
                errors.businessPhone = 'Please enter a valid ten-digit phone number';
                isValid = false;
            }
            // Validate mobile phone if provided
            if (this.formData.mobilePhone && !this.isValidPhone(this.formData.mobilePhone)) {
                errors.mobilePhone = 'Please enter a valid ten-digit phone number';
                isValid = false;
            }
            // Validate NAICS for commercial
            if (!this.formData.naics || !this.formData.naics.naicsCode) {
                errors.naics = 'NAICS code is required for Commercial policies';
                isValid = false;
            }
        }

        if (!this.formData.leadSource) {
            errors.leadSource = 'Lead Source is required';
            isValid = false;
        }

        if (this.formData.leadSource === "Referral Partner" && !this.formData.selectedPartnerId) {
            errors.leadSource = 'Please select a Referral Partner';
            isValid = false;
        }

        if (this.formData.leadSource === "Customer Referral" && !this.formData.selectedCustomerId) {
            errors.leadSource = 'Please select a Customer';
            isValid = false;
        }

        // Validate policy fields
        if (!this.formData.policyCoverageType) {
            errors.policyCoverageType = 'Policy/Coverage Type is required';
            isValid = false;
        }

        if (!this.formData.effectiveDate) {
            errors.effectiveDate = 'Effective Date is required';
            isValid = false;
        }
        
        // Validate address fields
        if (!this.formData.address?.street) {
            errors.addressStreet = 'Street Address is required';
            isValid = false;
        }
        if (!this.formData.address?.city) {
            errors.addressCity = 'City is required';
            isValid = false;
        }
        if (!this.formData.address?.state) {
            errors.addressState = 'State is required';
            isValid = false;
        }
        if (!this.formData.address?.postalCode) {
            errors.addressPostalCode = 'ZIP Code is required';
            isValid = false;
        }

        this.fieldErrors = errors;
        return isValid;
    }

    isValidEmail(email) {
        const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        return emailRegex.test(email);
    }

    isValidPhone(phone) {
        if (!phone || phone.trim() === '') {
            return true; // Empty phone is valid (not required unless specified)
        }
        
        // Remove formatting characters: (, ), -, and spaces
        const cleaned = phone.replace(/[()-\s]/g, '');
        
        // Check if it's exactly 10 digits and contains only numbers
        const phoneRegex = /^[0-9]{10}$/;
        return phoneRegex.test(cleaned);
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }

    setError(message) {
        this.error = message;
        // Auto-clear error after 7 seconds
        if (this.errorTimeout) {
            clearTimeout(this.errorTimeout);
        }
        this.errorTimeout = setTimeout(() => {
            this.clearError();
        }, 7000);
        
        // Scroll to top to show error
        this.scrollToTop();
    }

    clearError() {
        this.error = null;
        if (this.errorTimeout) {
            clearTimeout(this.errorTimeout);
            this.errorTimeout = null;
        }
    }

    scrollToTop() {
        const formContent = this.template.querySelector('.form-content');
        if (formContent) {
            formContent.scrollTop = 0;
        }
    }
}