import { LightningElement, track, wire, api } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getPicklistValues, getObjectInfo } from "lightning/uiObjectInfoApi";
import LEAD_SOURCE_FIELD from "@salesforce/schema/Account.VRNA__Referral_Source__c";    
import ACCOUNT_OBJECT from "@salesforce/schema/Account";
import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import POLICY_TERM_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Term__c';

export default class Ri_QuickSubmissionCommercialForm extends LightningElement {
    department = 'Commercial';
    policyFormElement;

    @api defaultValue;
    @track recordTypeId;
    @track accountData = {
        companyName: '',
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
        }
    };

    @track isLoading = false;
    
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
        this.policyFormElement = this.template.querySelector('c-_-ri-quick-submission-policy-form');

        if (this.defaultValue) {
            this.accountData = { ...this.accountData, ...this.defaultValue.accountData };
            this.policyFormElement.setFormData(this.defaultValue.policyData);
        }
    }

    handleAccountFieldChange(event) {
        const { name, value } = event.target;
        this.accountData[name] = value;
    }

    handleNaicsSelected(event) {
        const {  detail } = event;
        this.accountData.naics = detail;
    }

    handleClearNaics() {
        this.accountData.naics = null;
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
        if (!this.accountData.businessPhone && !this.accountData.mobilePhone) {
            invalidFormElementName = 'businessPhone';
            missingFields.push("Phone Number");
            this.showErrorMessage("businessPhone", "At least one phone number is required");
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
        }
        if (!this.accountData.address.postalCode) {
            invalidFormElementName = 'postalCode';
            missingFields.push("ZIP Code");
            this.showErrorMessage("postalCode", "ZIP Code is required");
        }

        if (!isValid) {
            this.showToast("Error", `Please fill in the following fields: ${missingFields.join(", ")}`, "error");
        }
        return isValid;
    }

    isValidEmail(email) {
        const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        return emailRegex.test(email);
    }

    isValidPhone(phone) {
        const digitsOnly = phone.replace(/\D/g, '');
        return digitsOnly.length >= 10;
    }

    @api
    getFormData() {
        if (!this.validateFields() || !this.policyFormElement.validate()) {
            return null;
        }
        const policyData = this.policyFormElement.getFormData();
        return { 
            accountDetails: { ...this.accountData },
            policyDetails: { ...policyData },
            department: this.department
        };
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

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
} 