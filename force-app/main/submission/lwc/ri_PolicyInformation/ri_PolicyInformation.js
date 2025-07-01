import { LightningElement, api, track } from 'lwc';
import { updateRecord } from 'lightning/uiRecordApi';
import VRNA__ISSUING_CARRIER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__c';
import VRNA__EFFECTIVE_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Effective_Date__c';
import VRNA__EXPIRATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';
import DATE_BOUND_FIELD from '@salesforce/schema/VRNA__Policy__c.Date_Bound__c';
import VRNA__POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Number__c';
import VRNA__INITIAL_PREMIUM_AMOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Premium_Amount__c';

export default class Ri_PolicyInformation extends LightningElement {
    @api recordId;
    @api formData = {};
    @api department;
    
    @track localFormData = {
        issuingCarrier: {
            id: '',
            name: ''
        },
        policyEffectiveDate: '',
        policyExpirationDate: '',
        policyBoundDate: '',
        policyNumber: '',
        premium: '',
        address: '',
    };
    @track isLoading = false;
    @track _formDataVersion = 0; // Track when formData changes
    @track naicsCode = '';
    @track isNaicsValid = false;

    connectedCallback() {
        this.initializeFormData();
    }

    // Setter to detect when formData changes
    set formData(value) {
        this._formData = value;
        this._formDataVersion++;
        this.initializeFormData();
    }

    get formData() {
        return this._formData || {};
    }

    get isCommercial() {
        return this.department === 'Commercial';
    }

    get hasExistingNaicsCode() {
        return !!this.naicsCode && this.naicsCode.trim() !== '';
    }

    initializeFormData() {
        // Initialize with form data from parent, but also set defaults for missing fields
        this.localFormData = {
            issuingCarrier: {
                id: this.formData?.issuingCarrier?.id || '',
                name: this.formData?.issuingCarrier?.name || ''
            },
            policyEffectiveDate: this.formData?.policyEffectiveDate || '',
            policyExpirationDate: this.formData?.policyExpirationDate || '',
            policyBoundDate: this.formData?.policyBoundDate || '',
            policyNumber: this.formData?.policyNumber || '',
            premium: this.formData?.premium || '',
            address: this.formData?.address || ''
        };
        
        // Initialize NAICS code from form data
        this.naicsCode = this.formData?.naicsCode || '';
        this.isNaicsValid = !!this.naicsCode;
    }

    handleFieldChange(event) {
        const fieldName = event.target.name;
        const fieldValue = event.target.value;
        this.localFormData[fieldName] = fieldValue;
        
        // Clear validation error when user starts typing
        this.clearFieldError(fieldName);
    }

    handleIssuingCarrierChange(event) {
        const { recordId, record } = event.detail;
        this.localFormData.issuingCarrier.id = recordId;
        this.localFormData.issuingCarrier.name = record ? record.Name : '';
        this.clearFieldError('issuingCarrier');
    }

    clearFieldError(fieldName) {
        const field = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (field) {
            field.setCustomValidity('');
            field.reportValidity();
        }
    }

    handleNaicsSuccess(event) {
        const { code } = event.detail;
        this.naicsCode = code;
        this.isNaicsValid = true;
    }

    handleNaicsError(event) {
        console.log('handleNaicsError');
        this.naicsCode = '';
        this.isNaicsValid = false;
    }

    async handleSaveAndContinue() {
        try {
            this.isLoading = true;
            
            // Validate required fields
            if (!this.validateFields()) {
                return;
            }
            
            // Clean the premium value to remove any currency symbols
            const cleanPremium = this.localFormData.premium ? 
                this.localFormData.premium.toString().replace(/[$,]/g, '') : '';
            
            // Prepare fields for update
            const fields = {
                Id: this.recordId,
                [VRNA__ISSUING_CARRIER_FIELD.fieldApiName]: this.localFormData.issuingCarrier.id,
                [VRNA__EFFECTIVE_DATE_FIELD.fieldApiName]: this.localFormData.policyEffectiveDate,
                [VRNA__EXPIRATION_DATE_FIELD.fieldApiName]: this.localFormData.policyExpirationDate,
                [DATE_BOUND_FIELD.fieldApiName]: this.localFormData.policyBoundDate,
                [VRNA__POLICY_NUMBER_FIELD.fieldApiName]: this.localFormData.policyNumber,
                //not needed as won quote has this field
                // [VRNA__INITIAL_PREMIUM_AMOUNT_FIELD.fieldApiName]: cleanPremium
            };

            // Add NAICS code for commercial policies
            if (this.isCommercial && this.naicsCode) {
                fields['VRNA__NAICS_Code__c'] = this.naicsCode;
            }
            console.log('fields', JSON.stringify(fields));
            // Update the record
            await updateRecord({ fields });
            // Dispatch event to parent to refresh state and close modal
            this.dispatchEvent(new CustomEvent('formupdate', { 
                detail: {
                    modalKey: 'policyInformation',
                    formData: this.localFormData,
                    success: true,
                    refreshData: true
                }
            }));
        } catch (error) {
            console.error('Error updating policy information:', error);
            this.dispatchEvent(new CustomEvent('formupdate', { 
                detail: {
                    modalKey: 'policyInformation',
                    formData: this.localFormData,
                    success: false,
                    refreshData: false
                }
            }));
        } finally {
            this.isLoading = false;
        }
    }

    validateFields() {
        let isValid = true;
        this.resetFieldErrors();
        
        // Validate issuing carrier
        if (!this.localFormData.issuingCarrier.id || this.localFormData.issuingCarrier.id.toString().trim() === '') {
            this.showFieldError('issuingCarrier', 'Issuing Carrier is required');
            isValid = false;
        }

        // Validate other required fields
        const requiredFields = [
            'policyEffectiveDate',
            'policyExpirationDate',
            'policyBoundDate',
            'policyNumber',
            // 'premium'
        ];

        requiredFields.forEach(fieldName => {
            if (!this.localFormData[fieldName] || this.localFormData[fieldName].toString().trim() === '') {
                this.showFieldError(fieldName, `${this.getFieldLabel(fieldName)} is required`);
                isValid = false;
            }
        });

        // Validate NAICS code for commercial policies
        if (this.isCommercial && !this.isNaicsValid) {
            isValid = false;
        }

        return isValid;
    }

    showFieldError(fieldName, message) {
        const field = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (field) {
            field.setCustomValidity(message);
            field.reportValidity();
        }
    }

    resetFieldErrors() {
        const fields = this.template.querySelectorAll('lightning-input, lightning-combobox, lightning-record-picker');
        fields.forEach(field => {
            field.setCustomValidity('');
            field.reportValidity();
        });
    }

    getFieldLabel(fieldName) {
        const fieldLabels = {
            'policyEffectiveDate': 'Policy Effective Date',
            'policyExpirationDate': 'Policy Expiration Date',
            'policyBoundDate': 'Policy Bound Date',
            'policyNumber': 'Policy Number',
            'premium': 'Premium'
        };
        return fieldLabels[fieldName] || fieldName;
    }

}