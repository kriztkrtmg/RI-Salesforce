import { LightningElement, api, track } from 'lwc';
import { updateRecord } from 'lightning/uiRecordApi';
import VRNA__ISSUING_CARRIER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__c';
import VRNA__EFFECTIVE_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Effective_Date__c';
import VRNA__EXPIRATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';
import DATE_BOUND_FIELD from '@salesforce/schema/VRNA__Policy__c.Date_Bound__c';
import VRNA__POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Number__c';
import VRNA__SUB_PRODUCER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Sub_Producer__c';
import VRNA__HOUSE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__House__c';
import VRNA__INITIAL_PREMIUM_AMOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Premium_Amount__c';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

// Import field references for Proposed_Carrier__c
import PROPOSED_CARRIER_CARRIER_NAME from '@salesforce/schema/Proposed_Carrier__c.Carrier_Name__c';
import PROPOSED_CARRIER_PREMIUM from '@salesforce/schema/Proposed_Carrier__c.Premium__c';

export default class Ri_PolicyInformation extends LightningElement {
    @api recordId;
    @api department;
    @api wonQuotes = []; // Array of won quotes passed from parent
    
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
        primaryProducerId: '',
        subProducerId: '',
        house: false,
    };
    @track isLoading = false;
    @track _formDataVersion = 0; // Track when formData changes
    @track naicsCode = '';
    @track isNaicsValid = false;

    // Carrier filter for record picker
    get carrierFilter() {
        return {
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
            ],
            filterLogic: '1 AND 2'
        };
    }

        get subProducerFilters() {
        return {
            criteria: [
                {
                    fieldPath: 'VRNA__Vendor_Type__c',
                    operator: 'eq',
                    value: 'Sub-Producer'
                }
            ],
            filterLogic: "1"
        };
    }

    connectedCallback() {
        this.initializeFormData();
    }

    // Setter to detect when formData changes
    @api
    set formData(value) {
        this._formData = value;
        this._formDataVersion++;
        this.initializeFormData();
    }

    get formData() {
        return this._formData || {};
    }

    get isCommercialOrTrucking() {
        return this.department === 'Commercial' || this.department === 'Trucking';
    }

    get hasPrimaryProducer() {
        return !!this.localFormData.primaryProducerId && this.localFormData.primaryProducerId.toString().trim() !== '';
    }

    get hasHouse() {
        return this.localFormData.house === true;
    }

    get shouldShowHouse() {
        // Show house field only if there's no primary producer
        return !this.hasPrimaryProducer;
    }

    get shouldShowPrimaryProducer() {
        // Show primary producer field only if there's no house
        return !this.hasHouse;
    }

    get hasExistingNaicsCode() {
        return !!this.naicsCode && this.naicsCode.trim() !== '';
    }

    get firstWonQuote() {
        return this.wonQuotes && this.wonQuotes.length > 0 ? this.wonQuotes[0] : null;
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
            primaryProducerId: this.formData?.primaryProducerId || '',
            subProducerId: this.formData?.subProducerId || '',
            house: this.formData?.house || false,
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



        // Validate dates when relevant fields change
        if (['policyEffectiveDate', 'policyExpirationDate'].includes(fieldName)) {
            this.validateDates();
        }
    }

    handleIssuingCarrierChange(event) {
        const { recordId, record } = event.detail;
        this.localFormData.issuingCarrier.id = recordId;
        this.localFormData.issuingCarrier.name = record?.Name || '';
        this.clearFieldError('issuingCarrier');
    }

    handleSubProducerChange(event) {
        const { recordId } = event.detail;
        this.localFormData.subProducerId = recordId;
        this.clearFieldError('subProducerId');
    }

    handlePrimaryProducerChange(event) {
        const { recordId } = event.detail;
        this.localFormData.primaryProducerId = recordId;
        this.clearFieldError('primaryProducerId');
    }

    clearFieldError(fieldName) {
        const field = this.template.querySelector(`[data-id="${fieldName}"]`);
        if (field) {
            field.setCustomValidity('');
            field.reportValidity();
        }
    }

    validateDates() {
        const effectiveDate = this.localFormData.policyEffectiveDate;
        const expirationDate = this.localFormData.policyExpirationDate;

        // Reset any existing errors
        const effectiveField = this.template.querySelector('[data-id="policyEffectiveDate"]');
        const expirationField = this.template.querySelector('[data-id="policyExpirationDate"]');
        
        if (effectiveField) effectiveField.setCustomValidity('');
        if (expirationField) expirationField.setCustomValidity('');

        // Only validate if both dates are provided
        if (effectiveDate && expirationDate) {
            const effective = new Date(effectiveDate);
            const expiration = new Date(expirationDate);

            if (expiration <= effective) {
                const errorMessage = 'Expiration Date must be after Effective Date.';
                if (expirationField) {
                    expirationField.setCustomValidity(errorMessage);
                    expirationField.reportValidity();
                }
                return false;
            }
        }

        // Report validity to clear any previous errors
        if (effectiveField) effectiveField.reportValidity();
        if (expirationField) expirationField.reportValidity();
        return true;
    }

    handleNaicsSuccess(event) {
        const { code } = event.detail;
        this.naicsCode = code;
        this.isNaicsValid = true;
    }

    handleNaicsError() {
        this.naicsCode = '';
        this.isNaicsValid = false;
    }

    async handleSaveAndContinue() {
        try {
            this.isLoading = true;
            
            // Validate dates before saving
            if (!this.validateDates()) {
                throw new Error('Expiration Date cannot be before Effective Date.');
            }
            

            // Prepare fields for update
            const fields = {
                Id: this.recordId,
                [VRNA__ISSUING_CARRIER_FIELD.fieldApiName]: this.localFormData.issuingCarrier.id,
                [VRNA__EFFECTIVE_DATE_FIELD.fieldApiName]: this.localFormData.policyEffectiveDate,
                [VRNA__EXPIRATION_DATE_FIELD.fieldApiName]: this.localFormData.policyExpirationDate,
                [DATE_BOUND_FIELD.fieldApiName]: this.localFormData.policyBoundDate,
                [VRNA__POLICY_NUMBER_FIELD.fieldApiName]: this.localFormData.policyNumber,
                [VRNA__SUB_PRODUCER_FIELD.fieldApiName]: this.localFormData.subProducerId,
                [VRNA__HOUSE_FIELD.fieldApiName]: this.localFormData.house,
                [VRNA__INITIAL_PREMIUM_AMOUNT_FIELD.fieldApiName]: this.localFormData.premium,
            };

            // Add NAICS code for commercial policies
            if (this.isCommercialOrTrucking) {
                fields['VRNA__NAICS_Code__c'] = this.naicsCode;
            }
            
            // Update the policy record
            await updateRecord({ fields });
            
            // Update the won quote to reflect the changes
            if ((this.localFormData.issuingCarrier.id || this.localFormData.premium) && this.firstWonQuote) {
                await this.updateWonQuote();
            }
            
            this.showToast('Success', 'Policy information updated successfully', 'success');
            // Dispatch event to parent to refresh state and close modal
            this.dispatchEvent(new CustomEvent('formupdate', { 
                detail: {
                    modalKey: 'policyInformation',
                    formData: this.localFormData,
                    success: true,
                    refreshData: true,
                    continueToNext: true
                }
            }));
        } catch (error) {
            console.error('Error updating policy information:', JSON.stringify(error));
            this.showToast('Error', 'Failed to update policy information: ' + (error.body?.message || error.message), 'error');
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

    /**
     * @description Updates the won quote using updateRecord instead of Apex
     */
    async updateWonQuote() {
        try {
            if (!this.firstWonQuote) {
                console.warn('No won quote found to update');
                return;
            }

            const currentCarrierId = this.firstWonQuote.Carrier_Name__c;
            const currentPremium = this.firstWonQuote.Premium__c;
            
            let hasChanges = false;
            const fields = { Id: this.firstWonQuote.Id };

            // Update carrier if different
            if (this.localFormData.issuingCarrier.id && currentCarrierId !== this.localFormData.issuingCarrier.id) {
                fields[PROPOSED_CARRIER_CARRIER_NAME.fieldApiName] = this.localFormData.issuingCarrier.id;
                hasChanges = true;
            }

            // Update premium if different
            const newPremiumAmount = this.localFormData.premium ? parseFloat(this.localFormData.premium) : null;
            if (newPremiumAmount && currentPremium !== newPremiumAmount) {
                fields[PROPOSED_CARRIER_PREMIUM.fieldApiName] = newPremiumAmount;
                hasChanges = true;
            }

            // Only update if there are actual changes
            if (hasChanges) {
                await updateRecord({ fields });
                console.log('Won quote updated successfully');
            } else {
                console.log('No changes detected in won quote');
            }
        } catch (error) {
            console.error('Error updating won quote:', error);
            // Don't throw the error to avoid breaking the main flow
            // Just log it for debugging
        }
    }
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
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