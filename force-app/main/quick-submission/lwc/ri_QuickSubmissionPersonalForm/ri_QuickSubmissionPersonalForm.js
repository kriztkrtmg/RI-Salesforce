import { LightningElement, track, wire, api } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getPicklistValues, getObjectInfo } from "lightning/uiObjectInfoApi";
import LEAD_SOURCE_FIELD from "@salesforce/schema/Account.VRNA__Referral_Source__c";
import ACCOUNT_OBJECT from "@salesforce/schema/Account";
import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import POLICY_TERM_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Term__c';

export default class Ri_QuickSubmissionPersonalForm extends LightningElement {
    department = 'Personal';
    @api defaultValue;
    @track recordTypeId;
    @track accountData = {
        firstName: '',
        lastName: '',
        email: '',
        homePhone: '',
        mobilePhone: '',
        leadSource: '',
        address: {  
            street: '',
            city: '',
            state: '',
            postalCode: '',
            country: 'United States'
        }
    };
    
    @track policyData = {
        policyCoverageType: '',
        carrier: '',
        effectiveDate: '',
        expirationDate: '',
        premium: '',
        wonQuoteOtherDetails: '',
        policyTerm: ''
    };
    
    @track isLoading = false;
    
    // Picklist options
    @track leadSourceOptions = [];
    @track policyTermOptions = [];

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
            }
        ]
    };

    // File upload
    @track uploadedFiles = [];
    @track fileData = null;

    // Accepted file formats
    get acceptedFormats() {
        return ['.pdf', '.docx', '.png', '.jpg', '.jpeg'];
    }

    get today() {
        return new Date().toISOString().split('T')[0];
    }

    get policyCoverageTypeOptions() {
        return [
            {label: "Accident", value: "Accident"},
            {label: "Animal Liability", value: "Animal Liability"},
            {label: "Condominium", value: "Condominium"},
            {label: "Dwelling Fire", value: "Dwelling Fire"},
            {label: "Earthquake", value: "Earthquake"},
            {label: "Excess Flood", value: "Excess Flood"},
            {label: "Excess Liability", value: "Excess Liability"},
            {label: "Fine Arts", value: "Fine Arts"},
            {label: "Flood", value: "Flood"},
            {label: "Glass", value: "Glass"},
            {label: "Golf Cart", value: "Golf Cart"},
            {label: "Homeowners", value: "Homeowners"},
            {label: "Home Protection", value: "Home Protection"},
            {label: "Identity Theft", value: "Identity Theft"},
            {label: "Installation / Builders Risk", value: "Installation / Builders Risk"},
            {label: "Life", value: "Life"},
            {label: "Mobile Homeowners", value: "Mobile Homeowners"},
            {label: "Motorcycle", value: "Motorcycle"},
            {label: "Personal & Premises Liability", value: "Personal & Premises Liability"},
            {label: "Personal Auto", value: "Personal Auto"},
            {label: "Personal Inland Marine", value: "Personal Inland Marine"},
            {label: "Personal Liability", value: "Personal Liability"},
            {label: "Personal Package", value: "Personal Package"},
            {label: "Personal Umbrella", value: "Personal Umbrella"},
            {label: "Pet Insurance", value: "Pet Insurance"},
            {label: "Recreational Vehicles", value: "Recreational Vehicles"},
            {label: "Renters", value: "Renters"},
            {label: "Roadside Assistance", value: "Roadside Assistance"},
            {label: "Scheduled Property", value: "Scheduled Property"},
            {label: "Small Farm/Ranch", value: "Small Farm/Ranch"},
            {label: "Travel", value: "Travel"},
            {label: "Valuable Papers", value: "Valuable Papers"},
            {label: "Watercraft", value: "Watercraft"},
            {label: "Wind Policies", value: "Wind Policies"},
            {label: "Yacht", value: "Yacht"}
        ]
       
    }

    @wire(getObjectInfo, { objectApiName: ACCOUNT_OBJECT })
    objectInfo({ data, error }) {
        if (data) {
            // Get specific record type ID by name
            const recordTypeName = 'Individual Account - Suspect / Prospect';
            this.recordTypeId = this.getRecordTypeId(data.recordTypeInfos, recordTypeName);
        }
        if (error) {
            console.error('Error getting object info:', error);
        }
    }

    @wire(getObjectInfo, { objectApiName: POLICY_OBJECT })
    objectInfo;

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: POLICY_TERM_FIELD })
    picklistValues({ data, error }) {
        if (data) {
            this.policyTermOptions = data.values.map(opt => ({ label: opt.label, value: opt.value }));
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
        }
    }

    connectedCallback() {
        // Populate form data with default values if provided
        if (this.defaultValue) {
            this.accountData = { ...this.accountData, ...this.defaultValue.accountData };
            this.policyData = { ...this.policyData, ...this.defaultValue.policyData };
        }
    }

    handleAccountFieldChange(event) {
        const { name, value } = event.target;
        this.accountData[name] = value;
        this.dispatchFormDataChange();
    }

    
    handlePolicyFieldChange(event) {
        const { name, value } = event.target;
        this.policyData[name] = value;
        this.dispatchFormDataChange();
    }
    
    handleAddressChange(event) {
        const { street, city, state, country, postalCode } = event.detail;
        this.accountData.address = {
            street: street || '',
            city: city || '',
            state: state || '',
            postalCode: postalCode || '',
            country: country || 'United States'
        };
        this.dispatchFormDataChange();
    }

    handleCarrierSelectChange(event) {
        this.policyData.carrier = event.detail.value || event.detail.recordId;
        this.dispatchFormDataChange();
    }

    handleFileUpload(event) {
        const files = event.detail.files;
        this.uploadedFiles = files;
    }

    validateFields() {
        let isValid = true;
        let missingFields = [];
        this.resetFieldErrors();

        // Account Information validation
        if (!this.accountData.firstName) {
            isValid = false;
            missingFields.push("First Name");
            this.showErrorMessage("firstName", "First Name is required");
        }
        if (!this.accountData.lastName) {
            isValid = false;
            missingFields.push("Last Name");
            this.showErrorMessage("lastName", "Last Name is required");
        }
        if (!this.accountData.homePhone && !this.accountData.mobilePhone) {
            isValid = false;
            missingFields.push("Phone Number");
            this.showErrorMessage("homePhone", "At least one phone number is required");
        }
        if (!this.accountData.email) {
            isValid = false;
            missingFields.push("Email");
            this.showErrorMessage("email", "Email is required");
        } else if (!this.isValidEmail(this.accountData.email)) {
            isValid = false;
            missingFields.push("Valid Email");
            this.showErrorMessage("email", "Please enter a valid email address");
        }
        if (!this.accountData.leadSource) {
            isValid = false;
            missingFields.push("Lead Source");
            this.showErrorMessage("leadSource", "Lead Source is required");
        }
        if (!this.accountData.address.street) {
            isValid = false;
            missingFields.push("Street Address");
            this.showErrorMessage("street", "Street Address is required");
        }
        if (!this.accountData.address.city) {
            isValid = false;
            missingFields.push("City");
            this.showErrorMessage("city", "City is required");
        }
        if (!this.accountData.address.state) {
            isValid = false;
            missingFields.push("State");
            this.showErrorMessage("state", "State is required");
        }
        if (!this.accountData.address.postalCode) {
            isValid = false;
            missingFields.push("ZIP Code");
            this.showErrorMessage("postalCode", "ZIP Code is required");
        }

        // Policy Details validation
        if (!this.policyData.policyCoverageType) {
            isValid = false;
            missingFields.push("Policy/Coverage Type");
            this.showErrorMessage("policyCoverageType", "Policy/Coverage Type is required");
        }
        if (!this.policyData.effectiveDate) {
            isValid = false;
            missingFields.push("Effective Date");
            this.showErrorMessage("effectiveDate", "Effective Date is required");
        }
        if (!this.policyData.expirationDate) {
            isValid = false;
            missingFields.push("Expiration Date");
            this.showErrorMessage("expirationDate", "Expiration Date is required");
        }
        if (!this.policyData.premium) {
            isValid = false;
            missingFields.push("Premium");
            this.showErrorMessage("premium", "Premium is required");
        }
        if (!this.policyData.carrier) {
            isValid = false;
            missingFields.push("Carrier");
            this.showErrorMessage("carrier", "Carrier is required");
        }
        if (!this.policyData.policyTerm) {
            isValid = false;
            missingFields.push("Policy Term");
            this.showErrorMessage("policyTerm", "Policy Term is required");
        }

        if (!isValid) {
            this.showToast("Error", `Please fill in the following fields: ${missingFields.join(", ")}`, "error");
            this.scrollToFirstError();
        }
        return isValid;
    }

    isValidEmail(email) {
        const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        return emailRegex.test(email);
    }

    @api
    getData() {
        return { 
            accountDetails: { ...this.accountData },
            policyDetails: { ...this.policyData }
        };
    }
    
    @api
    validate() {
        let invalidFormElementName = null;
        // if (!this.accountData.firstName || !this.accountData.lastName || !this.accountData.email || 
        //     !this.accountData.leadSource || !this.accountData.address.street || !this.accountData.address.city || 
        //     !this.accountData.address.state || !this.accountData.address.postalCode || !this.policyData.policyCoverageType || 
        //     !this.policyData.carrier || !this.policyData.effectiveDate || !this.policyData.expirationDate || 
        //     !this.policyData.premium) {
        //     // this.showToast('Error', 'Please fill in all required fields', 'error');
            
            
        // }

        // Check that at least one phone number is provided
        if (!this.accountData.homePhone && !this.accountData.mobilePhone) {
            // this.showToast('Error', 'At least one phone number (Home or Mobile) is required', 'error');
            invalidFormElementName = 'homePhone';
            
        }

        // Validate email format
        const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        if (!emailRegex.test(this.accountData.email)) {
            // this.showToast('Error', 'Please enter a valid email address', 'error');
            invalidFormElementName = 'email';
           
        }

        // Validate phone format (basic validation)
        if (this.accountData.homePhone && !this.isValidPhone(this.accountData.homePhone)) {
            // this.showToast('Error', 'Please enter a valid home phone number', 'error');
            invalidFormElementName = 'homePhone';
            
          
        }

        if (this.accountData.mobilePhone && !this.isValidPhone(this.accountData.mobilePhone)) {
            // this.showToast('Error', 'Please enter a valid mobile phone number', 'error');
            invalidFormElementName = 'mobilePhone';
        }

        if (invalidFormElementName) {
            const inputField = this.template.querySelector(`[data-id="${invalidFormElementName}"]`);
            if (inputField) {
                inputField.scrollIntoView({
                    behavior: 'smooth',
                    block: 'center',
                    inline: 'nearest'
                });
            }
        }

        return Boolean(invalidFormElementName);
    }

    isValidPhone(phone) {
        // Basic phone validation - remove all non-digits and check length
        const digitsOnly = phone.replace(/\D/g, '');
        return digitsOnly.length >= 10;
    }
    
    @api
    getFormData() {
        return {
            accountData: { ...this.accountData },
            policyData: { ...this.policyData },
            department: this.department
        };
    }

    dispatchFormDataChange() {
        // this.dispatchEvent(new CustomEvent('formdatachange', {
        //     detail: {
        //         accountData: { ...this.accountData },
        //         policyData: { ...this.policyData }
        //     }
        // }));
    }

    showErrorMessage(fieldName, message) {
        const inputField = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (inputField) {
            inputField.setCustomValidity(message);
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

    scrollToElement(element) {
        setTimeout(() => {
            element.scrollIntoView({
                behavior: 'smooth',
                block: 'center',
                inline: 'nearest'
            });
        }, 100);
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
} 