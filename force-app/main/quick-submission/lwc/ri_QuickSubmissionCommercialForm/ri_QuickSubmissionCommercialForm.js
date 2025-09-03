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

    handlePartnerSelectChange(event) {
        const partnerId = event.detail.recordId;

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
        this.accountData.naics = detail;
        this.accountData.naicsCode = detail?.code || '';
        this.accountData.naicsDescription = detail?.description || '';
    }

    handleClearNaics() {
        this.accountData.naics = null;
    }

    handleAddressChange(event) {
        const { street, city, province, country, postalCode } = event.detail;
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
        }
        if (!this.accountData.address.postalCode) {
            invalidFormElementName = 'postalCode';
            missingFields.push("ZIP Code");
            this.showErrorMessage("postalCode", "ZIP Code is required");
        }

        if (invalidFormElementName) {
            this.showToast("Error", `Please fill in the following fields: ${missingFields.join(", ")}`, "error");
        }
        return !invalidFormElementName;
    }

    isValidEmail(email) {
        const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        return emailRegex.test(email);
    }

    isValidPhone(phone) {
        const digitsOnly = phone.replace(/\D/g, '');
        return digitsOnly.length === 10;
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
        return {
            accountDetails: { ...this.accountData },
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
}