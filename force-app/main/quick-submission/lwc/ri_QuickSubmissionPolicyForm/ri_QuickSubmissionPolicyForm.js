import { LightningElement, api, track } from 'lwc';

export default class Ri_QuickSubmissionPolicyForm extends LightningElement {
    @api department;
    
    /**
     * Receive jsonPayload from parent component
     */
    @api
    receiveJsonPayload(payload) {
        console.log('Policy Form - Received jsonPayload:', JSON.stringify(payload, null, 2));
        console.log('Policy Form - Payload type:', typeof payload);
        console.log('Policy Form - Payload keys:', Object.keys(payload || {}));
        
        // Prefill policy form fields with the payload data
        this.prefillPolicyFields(payload);
    }

    /**
     * Prefill policy form fields with data from jsonPayload
     */
    prefillPolicyFields(payload) {
        if (!payload) {
            console.log('No payload to prefill policy fields');
            return;
        }

        console.log('Prefilling Policy Form fields...');

        // Map policyCoverageType from policyType
        if (payload.policyType) {
            this.policyData.policyCoverageType = payload.policyType;
            console.log('Mapped policyType:', payload.policyType, 'to policyCoverageType:', this.policyData.policyCoverageType);
        }

        // Map carrier from carrierName
        if (payload.carrierName) {
            this.policyData.carrier = payload.carrierName;
            console.log('Mapped carrierName:', payload.carrierName, 'to carrier:', this.policyData.carrier);
        }

        // Map effectiveDate from policyStartDate (convert to date format)
        if (payload.policyStartDate) {
            const effectiveDate = this.convertToDate(payload.policyStartDate);
            if (effectiveDate) {
                this.policyData.effectiveDate = effectiveDate;
                console.log('Mapped policyStartDate:', payload.policyStartDate, 'to effectiveDate:', this.policyData.effectiveDate);
            }
        }

        // Map expirationDate from policyExpirationDate (convert to date format)
        if (payload.policyExpirationDate) {
            const expirationDate = this.convertToDate(payload.policyExpirationDate);
            if (expirationDate) {
                this.policyData.expirationDate = expirationDate;
                console.log('Mapped policyExpirationDate:', payload.policyExpirationDate, 'to expirationDate:', this.policyData.expirationDate);
            }
        }

        // Map policyNumber
        if (payload.policyNumber) {
            this.policyData.policyNumber = payload.policyNumber;
            console.log('Mapped policyNumber:', payload.policyNumber);
        }

        // Map premium from premiums.Total Premium
        if (payload.premiums && payload.premiums["Total Premium"]) {
            this.policyData.premium = payload.premiums["Total Premium"];
            console.log('Mapped premium from premiums.Total Premium:', payload.premiums["Total Premium"]);
        } else if (payload.premiums && payload.premiums["Policy Total"]) {
            // Fallback to Policy Total if Total Premium is not available
            this.policyData.premium = payload.premiums["Policy Total"];
            console.log('Mapped premium from premiums.Policy Total:', payload.premiums["Policy Total"]);
        }

        console.log('Final policyData after prefill:', this.policyData);
    }

    /**
     * Convert date string to YYYY-MM-DD format for lightning-input type="date"
     */
    convertToDate(dateString) {
        if (!dateString || dateString === 'None' || dateString === 'N/A') {
            return null;
        }

        try {
            // Handle format like "08/29/2024 09:41 PM"
            const date = new Date(dateString);
            if (isNaN(date.getTime())) {
                console.log('Invalid date string:', dateString);
                return null;
            }
            
            // Convert to YYYY-MM-DD format
            const year = date.getFullYear();
            const month = String(date.getMonth() + 1).padStart(2, '0');
            const day = String(date.getDate()).padStart(2, '0');
            
            return `${year}-${month}-${day}`;
        } catch (error) {
            console.error('Error converting date:', dateString, error);
            return null;
        }
    }

    @track policyData = {
        policyCoverageType: '',
        policyNumber: '',
        carrier: '',
        effectiveDate: '',
        expirationDate: '',
        policyBoundDate: '',
        premium: ''
    };

    @track isLoading = false;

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

    @api getFormData() {
        if (!this.validateFields()) {
            console.error('Policy form validation failed, returning null');
            return null;
        }

        const formData = { ...this.policyData };
              
        return formData;
    }

    get now() {
        return new Date().toISOString().split('T')[0];
    }

    setFormData(data) {
        this.policyData = { ...data };
    }

    // todo : use the api instead of hardcoding the values
    get policyCoverageTypeOptions() {
        if (this.department === 'Personal') {
            return [
                { label: "Accident", value: "Accident" },
                { label: "Animal Liability", value: "Animal Liability" },
                { label: "Condominium", value: "Condominium" },
                { label: "Dwelling Fire", value: "Dwelling Fire" },
                { label: "Earthquake", value: "Earthquake" },
                { label: "Excess Flood", value: "Excess Flood" },
                { label: "Excess Liability", value: "Excess Liability" },
                { label: "Fine Arts", value: "Fine Arts" },
                { label: "Flood", value: "Flood" },
                { label: "Glass", value: "Glass" },
                { label: "Golf Cart", value: "Golf Cart" },
                { label: "Homeowners", value: "Homeowners" },
                { label: "Home Protection", value: "Home Protection" },
                { label: "Identity Theft", value: "Identity Theft" },
                { label: "Installation / Builders Risk", value: "Installation / Builders Risk" },
                { label: "Life", value: "Life" },
                { label: "Mobile Homeowners", value: "Mobile Homeowners" },
                { label: "Motorcycle", value: "Motorcycle" },
                { label: "Personal & Premises Liability", value: "Personal & Premises Liability" },
                { label: "Personal Auto", value: "Personal Auto" },
                { label: "Personal Inland Marine", value: "Personal Inland Marine" },
                { label: "Personal Liability", value: "Personal Liability" },
                { label: "Personal Package", value: "Personal Package" },
                { label: "Personal Umbrella", value: "Personal Umbrella" },
                { label: "Pet Insurance", value: "Pet Insurance" },
                { label: "Recreational Vehicles", value: "Recreational Vehicles" },
                { label: "Renters", value: "Renters" },
                { label: "Roadside Assistance", value: "Roadside Assistance" },
                { label: "Scheduled Property", value: "Scheduled Property" },
                { label: "Small Farm/Ranch", value: "Small Farm/Ranch" },
                { label: "Travel", value: "Travel" },
                { label: "Valuable Papers", value: "Valuable Papers" },
                { label: "Watercraft", value: "Watercraft" },
                { label: "Wind Policies", value: "Wind Policies" },
                { label: "Yacht", value: "Yacht" }
            ]
        }
        else if (this.department === 'Commercial') {
            return [
                { label: "Accident", value: "Accident" },
                { label: "Accountants Professional", value: "Accountants Professional" },
                { label: "Agricultural Output Program", value: "Agricultural Output Program" },
                { label: "Agriculture Liability", value: "Agriculture Liability" },
                { label: "Agriculture Package", value: "Agriculture Package" },
                { label: "Agriculture Property", value: "Agriculture Property" },
                { label: "Agriculture Scheduled & Unscheduled Personal Property", value: "Agriculture Scheduled & Unscheduled Personal Property" },
                { label: "Architects Professional", value: "Architects Professional" },
                { label: "Artisans", value: "Artisans" },
                { label: "Aviation", value: "Aviation" },
                { label: "Boiler And Machinery", value: "Boiler And Machinery" },
                { label: "BOP Liability", value: "BOP Liability" },
                { label: "BOP Property", value: "BOP Property" },
                { label: "Business Automobile", value: "Business Automobile" },
                { label: "Business Owners", value: "Business Owners" },
                { label: "Commercial Articles", value: "Commercial Articles" },
                { label: "Commercial Cyber And Privacy Liability", value: "Commercial Cyber And Privacy Liability" },
                { label: "Commercial Fire", value: "Commercial Fire" },
                { label: "Commercial Inland Marine", value: "Commercial Inland Marine" },
                { label: "Commercial Output Program", value: "Commercial Output Program" },
                { label: "Commercial Package", value: "Commercial Package" },
                { label: "Commercial Property", value: "Commercial Property" },
                { label: "Commercial Umbrella", value: "Commercial Umbrella" },
                { label: "Computers", value: "Computers" },
                { label: "Consulting Agreement", value: "Consulting Agreement" },
                { label: "Contractor's Equipment Floater", value: "Contractor's Equipment Floater" },
                { label: "Contractors Special Liability", value: "Contractors Special Liability" },
                { label: "Crime", value: "Crime" },
                { label: "Crop", value: "Crop" },
                { label: "Directors And Officers", value: "Directors And Officers" },
                { label: "Earthquake", value: "Earthquake" },
                { label: "Electronic Data Processing", value: "Electronic Data Processing" },
                { label: "Employers Liability", value: "Employers Liability" },
                { label: "Employment Practices Liability", value: "Employment Practices Liability" },
                { label: "Equine Liability", value: "Equine Liability" },
                { label: "Errors And Omissions", value: "Errors And Omissions" },
                { label: "Excess Flood", value: "Excess Flood" },
                { label: "Excess Liability", value: "Excess Liability" },
                { label: "Fiduciary", value: "Fiduciary" },
                { label: "Flood", value: "Flood" },
                { label: "Garage And Dealers", value: "Garage And Dealers" },
                { label: "Garage Keepers Legal Liability", value: "Garage Keepers Legal Liability" },
                { label: "General Liability", value: "General Liability" },
                { label: "Glass", value: "Glass" },
                { label: "Hospital Indemnity", value: "Hospital Indemnity" },
                { label: "HR Consulting", value: "HR Consulting" },
                { label: "Inland Marine", value: "Inland Marine" },
                { label: "Installation / Builders Risk", value: "Installation / Builders Risk" },
                { label: "Insurance Agents", value: "Insurance Agents" },
                { label: "Internet Liability", value: "Internet Liability" },
                { label: "Joint Apprentice Training Committee", value: "Joint Apprentice Training Committee" },
                { label: "Kidnap and Ransom", value: "Kidnap and Ransom" },
                { label: "Lawyers Professional", value: "Lawyers Professional" },
                { label: "Liquor Liability", value: "Liquor Liability" },
                { label: "Livestock Mortality", value: "Livestock Mortality" },
                { label: "Media Professional", value: "Media Professional" },
                { label: "Medical Professional Liability", value: "Medical Professional Liability" },
                { label: "Miscellaneous Professional Liability", value: "Miscellaneous Professional Liability" },
                { label: "Municipal Fiduciary Liability", value: "Municipal Fiduciary Liability" },
                { label: "Non Profit Directors & Officers", value: "Non Profit Directors & Officers" },
                { label: "Occupational Accident", value: "Occupational Accident" },
                { label: "Ocean Marine", value: "Ocean Marine" },
                { label: "Open Cargo", value: "Open Cargo" },
                { label: "Owners & Contractors", value: "Owners & Contractors" },
                { label: "Physicians And Surgeons", value: "Physicians And Surgeons" },
                { label: "Pollution Liability", value: "Pollution Liability" },
                { label: "Railroad Protective Liability", value: "Railroad Protective Liability" },
                { label: "Roadside Assistance", value: "Roadside Assistance" },
                { label: "Signs", value: "Signs" },
                { label: "Social Media", value: "Social Media" },
                { label: "Special Event", value: "Special Event" },
                { label: "Special Multi-Peril", value: "Special Multi-Peril" },
                { label: "Stop-Loss", value: "Stop-Loss" },
                { label: "Surety", value: "Surety" },
                { label: "Truckers", value: "Truckers" },
                { label: "Trustee Fiduciary Liability", value: "Trustee Fiduciary Liability" },
                { label: "Union Liability", value: "Union Liability" },
                { label: "Valuable Papers", value: "Valuable Papers" },
                { label: "Wind Policies", value: "Wind Policies" },
                { label: "Worker's Compensation", value: "Worker's Compensation" },
                { label: "Workplace Violence", value: "Workplace Violence" }
            ];
        }
        return [];
    }

    handleCarrierSelectChange(event) {
        // lightning-record-picker returns recordId in event.detail.recordId
        const carrierId = event.detail.recordId || event.detail.value || event.detail;
        this.policyData.carrier = carrierId;
    }

    handleFieldChange(event) {
        const { name, value } = event.target;
        this.policyData[name] = value;
    }

    validateFields() {
        let isValid = true;
        let missingFields = [];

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
        if (!this.policyData.policyBoundDate) {
            isValid = false;
            missingFields.push("Policy Bound Date");
            this.showErrorMessage("policyBoundDate", "Policy Bound Date is required");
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
        if (!isValid) {
            console.error('Policy form validation failed. Missing fields:', missingFields);
        }

        return isValid;
    }

    @api
    validate() {
        const result = this.validateFields();
        return result;
    }

    showErrorMessage(field, message) {
        const inputField = this.template.querySelector(`[data-id="${field}"]`);
        if (inputField) {
            inputField.setCustomValidity(message);
            inputField.reportValidity();
        }
    }

    scrollToError(elementName) {
        const inputField = this.template.querySelector(`[data-id="${elementName}"]`);
        if (inputField) {
            inputField.scrollIntoView({
                behavior: 'smooth',
                block: 'center',
                inline: 'nearest'
            });
        }
    }
}
