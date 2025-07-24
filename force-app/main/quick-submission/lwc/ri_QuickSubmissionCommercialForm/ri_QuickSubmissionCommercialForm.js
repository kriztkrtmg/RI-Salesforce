import { LightningElement, track, wire, api } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getPicklistValues, getObjectInfo } from "lightning/uiObjectInfoApi";
import LEAD_SOURCE_FIELD from "@salesforce/schema/Account.VRNA__Referral_Source__c";    
import ACCOUNT_OBJECT from "@salesforce/schema/Account";
import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import POLICY_TERM_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Term__c';

export default class Ri_QuickSubmissionCommercialForm extends LightningElement {
    department = 'Commercial';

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
            {label: "Accountants Professional", value: "Accountants Professional"},
            {label: "Agricultural Output Program", value: "Agricultural Output Program"},
            {label: "Agriculture Liability", value: "Agriculture Liability"},
            {label: "Agriculture Package", value: "Agriculture Package"},
            {label: "Agriculture Property", value: "Agriculture Property"},
            {label: "Agriculture Scheduled & Unscheduled Personal Property", value: "Agriculture Scheduled & Unscheduled Personal Property"},
            {label: "Architects Professional", value: "Architects Professional"},
            {label: "Artisans", value: "Artisans"},
            {label: "Aviation", value: "Aviation"},
            {label: "Boiler And Machinery", value: "Boiler And Machinery"},
            {label: "BOP Liability", value: "BOP Liability"},
            {label: "BOP Property", value: "BOP Property"},
            {label: "Business Automobile", value: "Business Automobile"},
            {label: "Business Owners", value: "Business Owners"},
            {label: "Commercial Articles", value: "Commercial Articles"},
            {label: "Commercial Cyber And Privacy Liability", value: "Commercial Cyber And Privacy Liability"},
            {label: "Commercial Fire", value: "Commercial Fire"},
            {label: "Commercial Inland Marine", value: "Commercial Inland Marine"},
            {label: "Commercial Output Program", value: "Commercial Output Program"},
            {label: "Commercial Package", value: "Commercial Package"},
            {label: "Commercial Property", value: "Commercial Property"},
            {label: "Commercial Umbrella", value: "Commercial Umbrella"},
            {label: "Computers", value: "Computers"},
            {label: "Consulting Agreement", value: "Consulting Agreement"},
            {label: "Contractor's Equipment Floater", value: "Contractor's Equipment Floater"},
            {label: "Contractors Special Liability", value: "Contractors Special Liability"},
            {label: "Crime", value: "Crime"},
            {label: "Crop", value: "Crop"},
            {label: "Directors And Officers", value: "Directors And Officers"},
            {label: "Earthquake", value: "Earthquake"},
            {label: "Electronic Data Processing", value: "Electronic Data Processing"},
            {label: "Employers Liability", value: "Employers Liability"},
            {label: "Employment Practices Liability", value: "Employment Practices Liability"},
            {label: "Equine Liability", value: "Equine Liability"},
            {label: "Errors And Omissions", value: "Errors And Omissions"},
            {label: "Excess Flood", value: "Excess Flood"},
            {label: "Excess Liability", value: "Excess Liability"},
            {label: "Fiduciary", value: "Fiduciary"},
            {label: "Flood", value: "Flood"},
            {label: "Garage And Dealers", value: "Garage And Dealers"},
            {label: "Garage Keepers Legal Liability", value: "Garage Keepers Legal Liability"},
            {label: "General Liability", value: "General Liability"},
            {label: "Glass", value: "Glass"},
            {label: "Hospital Indemnity", value: "Hospital Indemnity"},
            {label: "HR Consulting", value: "HR Consulting"},
            {label: "Inland Marine", value: "Inland Marine"},
            {label: "Installation / Builders Risk", value: "Installation / Builders Risk"},
            {label: "Insurance Agents", value: "Insurance Agents"},
            {label: "Internet Liability", value: "Internet Liability"},
            {label: "Joint Apprentice Training Committee", value: "Joint Apprentice Training Committee"},
            {label: "Kidnap and Ransom", value: "Kidnap and Ransom"},
            {label: "Lawyers Professional", value: "Lawyers Professional"},
            {label: "Liquor Liability", value: "Liquor Liability"},
            {label: "Livestock Mortality", value: "Livestock Mortality"},
            {label: "Media Professional", value: "Media Professional"},
            {label: "Medical Professional Liability", value: "Medical Professional Liability"},
            {label: "Miscellaneous Professional Liability", value: "Miscellaneous Professional Liability"},
            {label: "Municipal Fiduciary Liability", value: "Municipal Fiduciary Liability"},
            {label: "Non Profit Directors & Officers", value: "Non Profit Directors & Officers"},
            {label: "Occupational Accident", value: "Occupational Accident"},
            {label: "Ocean Marine", value: "Ocean Marine"},
            {label: "Open Cargo", value: "Open Cargo"},
            {label: "Owners & Contractors", value: "Owners & Contractors"},
            {label: "Physicians And Surgeons", value: "Physicians And Surgeons"},
            {label: "Pollution Liability", value: "Pollution Liability"},
            {label: "Railroad Protective Liability", value: "Railroad Protective Liability"},
            {label: "Roadside Assistance", value: "Roadside Assistance"},
            {label: "Signs", value: "Signs"},
            {label: "Social Media", value: "Social Media"},
            {label: "Special Event", value: "Special Event"},
            {label: "Special Multi-Peril", value: "Special Multi-Peril"},
            {label: "Stop-Loss", value: "Stop-Loss"},
            {label: "Surety", value: "Surety"},
            {label: "Truckers", value: "Truckers"},
            {label: "Trustee Fiduciary Liability", value: "Trustee Fiduciary Liability"},
            {label: "Union Liability", value: "Union Liability"},
            {label: "Valuable Papers", value: "Valuable Papers"},
            {label: "Wind Policies", value: "Wind Policies"},
            {label: "Worker's Compensation", value: "Worker's Compensation"},
            {label: "Workplace Violence", value: "Workplace Violence"}
        ];
    }

    @wire(getObjectInfo, { objectApiName: ACCOUNT_OBJECT })
    objectInfo({ data, error }) {
        if (data) {
            // Get specific record type ID by name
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

    handleNaicsSelected(event) {
        const {  detail } = event;
        this.accountData.naics = detail;
        this.dispatchFormDataChange();
    }

    handleClearNaics() {
        this.accountData.naics = null;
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

    handleNAICSLookup(event) {
        this.accountData.naicsCode = event.detail.code || '';
        this.accountData.naicsDescription = event.detail.description || '';
    }

    validateFields() {
        let isValid = true;
        let missingFields = [];
        this.resetFieldErrors();

        // Account Information validation
        if (!this.accountData.companyName) {
            isValid = false;
            missingFields.push("Company Name");
            this.showErrorMessage("companyName", "Company Name is required");
        }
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
        if (!this.accountData.businessPhone && !this.accountData.mobilePhone) {
            isValid = false;
            missingFields.push("Phone Number");
            this.showErrorMessage("businessPhone", "At least one phone number is required");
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
        }
        return isValid;
    }

    isValidEmail(email) {
        const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        return emailRegex.test(email);
    }

    @api
    validate() {
        // Check required fields
        // if (!this.accountData.companyName || !this.accountData.firstName || !this.accountData.lastName || 
        //     !this.accountData.email || !this.accountData.leadSource || !this.accountData.address.street || 
        //     !this.accountData.address.city || !this.accountData.address.state || !this.accountData.address.postalCode || 
        //     !this.policyData.policyCoverageType || !this.policyData.carrier || 
        //     !this.policyData.effectiveDate || !this.policyData.expirationDate || !this.policyData.premium) {
        //     this.showToast('Error', 'Please fill in all required fields', 'error');
        //     return false;
        // }

        let invalidFormElementName = null;
        // Check that at least one phone number is provided
        if (!this.accountData.businessPhone && !this.accountData.mobilePhone) {
            // this.showToast('Error', 'At least one phone number (Business or Mobile) is required', 'error');
            invalidFormElementName = 'businessPhone';
        }

        // Validate email format
        const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        if (!emailRegex.test(this.accountData.email)) {
            // this.showToast('Error', 'Please enter a valid email address', 'error');
            invalidFormElementName = 'email';
        }

        // Validate phone format (basic validation)
        if (this.accountData.businessPhone && !this.isValidPhone(this.accountData.businessPhone)) {
            // this.showToast('Error', 'Please enter a valid business phone number', 'error');
            invalidFormElementName = 'businessPhone';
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
    getData() {
        return { 
            accountDetails: { ...this.accountData },
            policyDetails: { ...this.policyData }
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

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
} 