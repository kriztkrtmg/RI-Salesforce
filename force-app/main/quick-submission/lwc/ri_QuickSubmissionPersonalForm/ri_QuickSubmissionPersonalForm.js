import { LightningElement, track, wire, api } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getPicklistValues, getObjectInfo } from "lightning/uiObjectInfoApi";
import LEAD_SOURCE_FIELD from "@salesforce/schema/Account.VRNA__Referral_Source__c";
import ACCOUNT_OBJECT from "@salesforce/schema/Account";

export default class Ri_QuickSubmissionPersonalForm extends LightningElement {
    department = 'Personal';
    policyFormElement;

    @api defaultValue;
    
    /**
     * Receive jsonPayload from parent component
     */
    @api
    receiveJsonPayload(payload) {
        console.log('Personal Form - Received jsonPayload:', JSON.stringify(payload, null, 2));
        console.log('Personal Form - Payload type:', typeof payload);
        console.log('Personal Form - Payload keys:', Object.keys(payload || {}));
        
        // Prefill form fields with the payload data
        this.prefillFormFields(payload);
        
        // Pass jsonPayload to Policy Form component
        this.passPayloadToPolicyForm(payload);
    }

    /**
     * Prefill form fields with data from jsonPayload
     */
    prefillFormFields(payload) {
        if (!payload) {
            console.log('No payload to prefill');
            return;
        }

        console.log('Prefilling Personal Form fields...');

        // Map namedInsured to firstName and lastName
        if (payload.namedInsured && payload.namedInsured !== 'None') {
            const nameParts = payload.namedInsured.trim().split(' ');
            if (nameParts.length >= 2) {
                this.accountData.firstName = nameParts[0];
                this.accountData.lastName = nameParts.slice(1).join(' '); // Handle multiple last names
                console.log('Mapped namedInsured:', payload.namedInsured, 'to firstName:', this.accountData.firstName, 'lastName:', this.accountData.lastName);
            } else if (nameParts.length === 1) {
                this.accountData.firstName = nameParts[0];
                console.log('Mapped namedInsured:', payload.namedInsured, 'to firstName:', this.accountData.firstName);
            }
        }

        // Map mailingAddress to address fields
        if (payload.mailingAddress && payload.mailingAddress !== 'None') {
            this.parseAddress(payload.mailingAddress);
        }
    }

    /**
     * Parse mailing address and populate address fields
     */
    parseAddress(mailingAddress) {
        console.log('Parsing mailing address:', mailingAddress);
        
        // Simple address parsing - you might want to enhance this based on your address format
        const addressParts = mailingAddress.split(',').map(part => part.trim());
        
        if (addressParts.length >= 3) {
            // Assume format: Street, City, State Zip
            this.accountData.address.street = addressParts[0];
            this.accountData.address.city = addressParts[1];
            
            // Parse state and zip from the last part
            const stateZipPart = addressParts[2];
            const stateZipMatch = stateZipPart.match(/^([A-Z]{2})\s+(\d{5}(-\d{4})?)$/);
            
            if (stateZipMatch) {
                this.accountData.address.state = stateZipMatch[1];
                this.accountData.address.postalCode = stateZipMatch[2];
            } else {
                // If regex doesn't match, just use the whole part as state
                this.accountData.address.state = stateZipPart;
            }
            
            console.log('Mapped address fields:', {
                street: this.accountData.address.street,
                city: this.accountData.address.city,
                state: this.accountData.address.state,
                postalCode: this.accountData.address.postalCode
            });
        }
    }

    /**
     * Pass jsonPayload to Policy Form component
     */
    passPayloadToPolicyForm(payload) {
        // Wait for the next tick to ensure the policy form component is rendered
        setTimeout(() => {
            const policyForm = this.template.querySelector('c-ri-_-quick-submission-policy-form');
            if (policyForm) {
                console.log('Passing jsonPayload to Policy Form from Personal Form');
                policyForm.receiveJsonPayload(payload);
            } else {
                console.log('Policy form component not found in Personal Form');
            }
        }, 100);
    }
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
        },
        selectedPartnerId: '',
        selectedCustomerId: ''
    };

    @track isSelectedPartner = false;
    @track isSelectedCustomer = false;

    @track isLoading = false;
    @track leadSourceOptions = [];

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
            const recordTypeName = 'Individual Account - Suspect / Prospect';
            this.recordTypeId = this.getRecordTypeId(data.recordTypeInfos, recordTypeName);
        }
        if (error) {
            console.error('Error getting object info:', error);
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
        } if (error) {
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
            } else if (value === "Customer Referral") {
                this.isSelectedCustomer = true;
                this.isSelectedPartner = false;
            } else {
                this.isSelectedCustomer = false;
                this.isSelectedPartner = false;
            }
        }
    }

    handlePartnerSelectChange(event) {
        const partnerId = event.detail.recordId || event.detail.value || event.detail;
        this.accountData.selectedPartnerId = partnerId;
    }

    handleCustomerSelectChange(event) {
        const customerId = event.detail.recordId || event.detail.value || event.detail;
        this.accountData.selectedCustomerId = customerId;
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

    handleCarrierSelectChange(event) {
        this.policyFormData.carrier = event.detail.value;
    }

    validateFields() {
        let invalidFormElementName = null;
        let missingFields = [];
        this.resetFieldErrors();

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
        if (!this.accountData.homePhone && !this.accountData.mobilePhone) {
            invalidFormElementName = 'homePhone';
            missingFields.push("Phone Number");
            this.showErrorMessage("homePhone", "At least one phone number is required");
        }
        if (this.accountData.homePhone && !this.isValidPhone(this.accountData.homePhone)) {
            invalidFormElementName = 'homePhone';
            missingFields.push("Home Phone Number");
            this.showErrorMessage("homePhone", "Please enter a valid home phone number");
        }
        if (this.accountData.mobilePhone && !this.isValidPhone(this.accountData.mobilePhone)) {
            invalidFormElementName = 'mobilePhone';
            missingFields.push("Mobile Phone Number");
            this.showErrorMessage("mobilePhone", "Please enter a valid mobile phone number");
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
            this.scrollToFirstError();
        }
        return !invalidFormElementName;
    }

    isValidEmail(email) {
        const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        return emailRegex.test(email);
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
        const isPolicyValid = policyFormElement ? policyFormElement.validate() : false;

        return isAccountValid && isPolicyValid;
    }

    isValidPhone(phone) {
        const digitsOnly = phone.replace(/\D/g, '');
        return digitsOnly.length >= 10;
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

    scrollToFirstError() {
        const firstErrorField = this.template.querySelector('.slds-has-error, [data-has-error="true"]');
        if (firstErrorField) {
            this.scrollToElement(firstErrorField);
        }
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