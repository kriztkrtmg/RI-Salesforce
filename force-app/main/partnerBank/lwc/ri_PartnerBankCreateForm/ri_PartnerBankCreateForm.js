/**
 * @description       : Component for creating new Partner records
 * @author            : Sushant Babu Luitel
 * @group             : Partner Bank
 * @last modified on  : 01-07-2025
 * @last modified by  : Sushant Babu Luitel
 */
import { LightningElement, track, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createPartner from '@salesforce/apex/RI_PartnerBankCreatorService.createPartner';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import PARTNER_OBJECT from '@salesforce/schema/Partner__c';
import PARTNER_TYPE_FIELD from '@salesforce/schema/Partner__c.Partner_Type__c';
import PARTNER_SOURCE_FIELD from '@salesforce/schema/Partner__c.Source__c';
import LEAD_POTENTIAL_FIELD from '@salesforce/schema/Partner__c.Lead_Potential__c';

export default class Ri_PartnerBankCreateForm extends LightningElement {
    @track formData = {
        Name: '',
        Email__c: '',
        Phone__c: '',
        Partner_Type__c: '',
        Stage__c: 'Nurturing',
        Source__c: '',
        companyName: '',
        Partner_Profile_Link__c: '',
        leadPotential: 'Unknown',
        Partner_Notes__c: '',
        Next_Followup_Date__c: '',
        street: '',
        city: '',
        state: '',
        country: '',
        postalCode: ''
    };

    @track partnerTypeOptions = [];
    @track stageOptions = [];
    @track leadPotentialOptions = [];
    @track partnerSourceOptions = [];

    @track isLoading = false;
    @track error = null;

    /**
     * @description Get today's date in YYYY-MM-DD format for minimum date restriction
     */
    get minFollowupDate() {
        return new Date().toISOString().split('T')[0];
    }

    get isSaveDisabled() {
        return this.isLoading;
    }

    async connectedCallback() {
        await this.loadPicklistValues();
        this.loadStaticOptions();
    }

    /**
     * @description Handle input field changes
     */
    handleInputChange(event) {
        const fieldName = event.target.dataset.field;
        const value = event.target.value;
        
        // Validate Next Followup Date to ensure it's not in the past
        if (fieldName === 'Next_Followup_Date__c' && value) {
            const selectedDate = new Date(value);
            const today = new Date();
            today.setHours(0, 0, 0, 0); // Reset time to start of day for comparison
            
            if (selectedDate < today) {
                // Show error and reset the field
                event.target.setCustomValidity('Next Followup Date cannot be in the past. Please select today or a future date.');
                event.target.reportValidity();
                return; // Don't update formData with invalid date
            } else {
                // Clear any previous custom validity
                event.target.setCustomValidity('');
            }
        }
        
        this.formData = {
            ...this.formData,
            [fieldName]: value
        };
    }

    /**
     * @description Handle address field changes
     */
    handleAddressChange(event) {
        const address = event.target;
        this.formData = {
            ...this.formData,
            street: address.street || '',
            city: address.city || '',
            state: address.province || '',
            country: 'US',
            postalCode: address.postalCode || ''
        };
    }

    /**
     * @description Handle cancel button click
     */
    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    /**
     * @description Handle save button click
     */
    async handleSave() {

        // Check form validity using Lightning component validation
        const isFormValid = this.checkFormValidity();
        if (!isFormValid) {
            return;
        }

        this.isLoading = true;
        this.error = null;

        try {
            const partnerId = await createPartner({ partnerData: this.formData });
            
            this.showToast('Success', 'Partner created successfully!', 'success');
            
            // Dispatch success event with the new partner ID
            this.dispatchEvent(new CustomEvent('success', {
                detail: { partnerId: partnerId }
            }));

        } catch (error) {
            this.error = error.body?.message || error.message;
            this.showToast('Error', 'Failed to create partner: ' + (error.body?.message || error.message), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    /**
     * @description Check form validity using Lightning component validation
     */
    checkFormValidity() {
        // Get all form inputs that have validation
        const inputs = [
            ...this.template.querySelectorAll('lightning-input'),
            ...this.template.querySelectorAll('lightning-combobox'),
            ...this.template.querySelectorAll('lightning-textarea'),
            ...this.template.querySelectorAll('lightning-input-address')
        ];

        let isValid = true;

        // Check validity of each input and show validation messages
        inputs.forEach(input => {
            if (!input.checkValidity()) {
                input.reportValidity();
                isValid = false;
            }
        });

        return isValid;
    }

    /**
     * @description Validate email format
     */
    isValidEmail(email) {
        const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        return emailRegex.test(email);
    }

    /**
     * @description Show toast message
     */
    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }

    /**
     * @description Reset form to initial state
     */
    @api
    resetForm() {
        this.formData = {
            Name: '',
            Email__c: '',
            Phone__c: '',
            Partner_Type__c: '',
            Stage__c: 'Nurturing',
            Source__c: '',
            companyName: '',
            Partner_Profile_Link__c: '',
            leadPotential: 'Unknown',
            Partner_Notes__c: '',
            Next_Followup_Date__c: '',
            street: '',
            city: '',
            state: '',
            country: '',
            postalCode: ''
        };
        this.error = null;
    }

    addressInputChange(event) {
		this.formData = {
            ...this.formData,
            street: event.target.street || '',
            city: event.target.city || '',
            state: event.target.province || '',
            country: 'US',
            postalCode: event.target.postalCode || ''
        };
	}

    buildFieldsObject() {
        const fields = {};
        fields[PARTNER_SOURCE_FIELD.fieldApiName] = this.partnerSource;
        fields[PARTNER_TYPE_FIELD.fieldApiName] = this.partnerType;
        fields[LEAD_POTENTIAL_FIELD.fieldApiName] = this.leadPotential;
    }

    @wire(getObjectInfo, { objectApiName: PARTNER_OBJECT })
    partnerObjectInfo;

    @wire(getPicklistValues, { recordTypeId: '$partnerObjectInfo.data.defaultRecordTypeId', fieldApiName: PARTNER_SOURCE_FIELD })
    wiredPartnerSourcePicklistValues({ error, data }) {
        if (data) {
            this.partnerSourceOptions = data.values;
        } else if (error) {
            console.error('Error fetching partner source picklist values', error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: '$partnerObjectInfo.data.defaultRecordTypeId', fieldApiName: PARTNER_TYPE_FIELD })
    wiredPartnerTypePicklistValues({ error, data }) {
        if (data) {
            this.partnerTypeOptions = data.values;
        } else if (error) {
            console.error('Error fetching partner type picklist values', error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: '$partnerObjectInfo.data.defaultRecordTypeId', fieldApiName: LEAD_POTENTIAL_FIELD })
    wiredLeadPotentialPicklistValues({ error, data }) {
        if (data) {
            this.leadPotentialOptions = data.values;
        } else if (error) {
            console.error('Error fetching lead potential picklist values', error);
        }
    }
} 