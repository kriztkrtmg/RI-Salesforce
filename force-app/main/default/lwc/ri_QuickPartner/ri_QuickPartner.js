import { LightningElement, wire } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import { createRecord, getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import PARTNER_OBJECT from '@salesforce/schema/Partner__c';
import PARTNER_NAME_FIELD from '@salesforce/schema/Partner__c.Name';
import PARTNER_EMAIL_FIELD from '@salesforce/schema/Partner__c.Email__c';
import PARTNER_PHONE_FIELD from '@salesforce/schema/Partner__c.Phone__c';
import PARTNER_STAGE_FIELD from '@salesforce/schema/Partner__c.Stage__c';
import PARTNER_NOTES_FIELD from '@salesforce/schema/Partner__c.Partner_Notes__c';
import PARTNER_NEXT_FOLLOWUP_DATE_FIELD from '@salesforce/schema/Partner__c.Next_Followup_Date__c';
import PARTNER_COMPANY_FIELD from '@salesforce/schema/Partner__c.Partner_Company__c';
import PARTNER_PROFILE_LINK_FIELD from '@salesforce/schema/Partner__c.Partner_Profile_Link__c';
import PARTNER_SOURCE_FIELD from '@salesforce/schema/Partner__c.Source__c';
import PARTNER_TYPE_FIELD from '@salesforce/schema/Partner__c.Partner_Type__c';
import LEAD_POTENTIAL_FIELD from '@salesforce/schema/Partner__c.Lead_Potential__c';
import OWNER_FIELD from '@salesforce/schema/Partner__c.OwnerId';
import USER_ID from '@salesforce/user/Id';
import USER_NAME_FIELD from '@salesforce/schema/User.Name';


export default class Ri_QuickPartner extends LightningElement {
    partnerTypeOptions = [];
    leadPotentialOptions = [];
    partnerSourceOptions = [];
    partnerName = '';
    email = '';
    phone = '';
    stage = 'Nurturing';
    partnerNotes = '';
    nextFollowupDate = null;
    partnerSource = '';
    partnerType = '';
    partnerCompany = '';
    partnerProfileLink = '';
    leadPotential = 'Unknown';
    // Address properties for the Partner_Full_Address__c field
    street = '';
    city = '';
    province = '';
    postalCode = '';
    country = '';
    countryCode = '';
    currentUserId = USER_ID;
    currentUserName = '';
    minFollowupDate = new Date().toISOString().split('T')[0]; // Today's date in YYYY-MM-DD format
    isLoading = false;

    @wire(getRecord, { recordId: USER_ID, fields: [USER_NAME_FIELD] })
    wiredUser({ error, data }) {
        if (data) {
            this.currentUserName = data.fields.Name.value;
        } else if (error) {
            console.error('Error fetching user data:', error);
        }
    }

    @wire(getObjectInfo, { objectApiName: PARTNER_OBJECT })
    partnerObjectInfo;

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

    @wire(getPicklistValues, { recordTypeId: '$partnerObjectInfo.data.defaultRecordTypeId', fieldApiName: PARTNER_SOURCE_FIELD })
    wiredPartnerSourcePicklistValues({ error, data }) {
        if (data) {
            this.partnerSourceOptions = data.values;
        } else if (error) {
            console.error('Error fetching partner source picklist values', error);
        }
    }

    handleChange(event) {
        const field = event.target.dataset.id;
        if (field) {
            this[field] = event.target.value;
            // Clear field validation error when user starts typing
            const inputField = this.template.querySelector(`[data-id="${field}"]`);
            if (inputField) {
                inputField.setCustomValidity('');
                inputField.reportValidity();
            }
        }
    }

    addressInputChange(event) {
        const { detail } = event;
        this.street = detail.street || '';
        this.city = detail.city || '';
        this.province = detail.province || '';
        this.postalCode = detail.postalCode || '';
        this.country = detail.country || '';

    }

    handleSave() {
        if (this.isLoading) {
            return;
        }
    
        // Validate required fields using field-level validation
        if (!this.validateFields()) {
            return;
        }
    
        this.isLoading = true;
        const fields = this.buildFieldsObject();
        const recordInput = { apiName: PARTNER_OBJECT.objectApiName, fields };
        createRecord(recordInput)
            .then(() => {
                this.showToastMessage('Success', 'Partner created successfully', 'success');
                this.resetForm();
            })
            .catch(error => {
                let errorMessage = 'An error occurred while creating the partner record. Please try again.';
                // Extract a more meaningful error message to display
                if (error && error.body) {
                    // 1. Check for fieldErrors (validation errors on fields)
                    if (
                        error.body.output &&
                        error.body.output.fieldErrors &&
                        Object.keys(error.body.output.fieldErrors).length > 0
                    ) {
                        // Show field-level errors for specific fields
                        Object.keys(error.body.output.fieldErrors).forEach(fieldName => {
                            const fieldErrors = error.body.output.fieldErrors[fieldName];
                            fieldErrors.forEach(fieldError => {
                                // Map Salesforce field names to our data-id names
                                const fieldMapping = {
                                    'Name': 'partnerName',
                                    'Email__c': 'email',
                                    'Source__c': 'partnerSource',
                                    'Phone__c': 'phone',
                                    'Partner_Type__c': 'partnerType',
                                    'Next_Followup_Date__c': 'nextFollowupDate'
                                };
                                
                                const dataId = fieldMapping[fieldName];
                                if (dataId) {
                                    this.showErrorMessage(dataId, fieldError.message);
                                }
                            });
                        });
                        return; // Don't show toast if we're showing field-level errors
                    }
                    // 2. Check for general message
                    else if (typeof error.body.message === 'string') {
                        errorMessage = error.body.message;
                    }
                    // 3. Check for output.errors (other errors)
                    else if (
                        error.body.output &&
                        error.body.output.errors &&
                        error.body.output.errors.length > 0
                    ) {
                        errorMessage = error.body.output.errors.map(e => e.message).join('\n ');
                    }
                }

                this.showToastMessage('Error Creating Partner', errorMessage, 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    /**
     * Builds the fields object for creating a partner record
     * @returns {Object} - The fields object with all partner data
     */
    buildFieldsObject() {
        const fields = {};
        // Basic partner fields
        fields[PARTNER_NAME_FIELD.fieldApiName] = this.partnerName;
        fields[PARTNER_EMAIL_FIELD.fieldApiName] = this.email;
        fields[PARTNER_PHONE_FIELD.fieldApiName] = this.phone;
        fields[PARTNER_STAGE_FIELD.fieldApiName] = 'Nurturing';  //Always set to Nurturing while creating record
        fields[PARTNER_NOTES_FIELD.fieldApiName] = this.partnerNotes;
        fields[PARTNER_NEXT_FOLLOWUP_DATE_FIELD.fieldApiName] = this.nextFollowupDate;
        fields[PARTNER_SOURCE_FIELD.fieldApiName] = this.partnerSource;
        fields[PARTNER_TYPE_FIELD.fieldApiName] = this.partnerType;
        fields[PARTNER_COMPANY_FIELD.fieldApiName] = this.partnerCompany;
        fields[PARTNER_PROFILE_LINK_FIELD.fieldApiName] = this.partnerProfileLink;
        fields[LEAD_POTENTIAL_FIELD.fieldApiName] = this.leadPotential;
        fields[OWNER_FIELD.fieldApiName] = this.currentUserId;
        // Handle address fields
        if (this.street) fields['Partner_Full_Address__Street__s'] = this.street;
        if (this.city) fields['Partner_Full_Address__City__s'] = this.city;
        if (this.province) fields['Partner_Full_Address__StateCode__s'] = this.province;
        if (this.postalCode) fields['Partner_Full_Address__PostalCode__s'] = this.postalCode;
        if (this.countryCode) fields['Partner_Full_Address__CountryCode__s'] = this.countryCode;
        
        return fields;
    }

    /**
     * Validates all required fields and shows field-level error messages
     * @returns {boolean} - true if all validations pass, false otherwise
     */
    validateFields() {
        let isValid = true;
        this.resetFieldErrors();

        // Validate Partner Name
        if (!this.partnerName || this.partnerName.trim() === '') {
            this.showErrorMessage('partnerName', 'Partner Name is required');
            isValid = false;
        }

        // Validate Email
        if (!this.email || this.email.trim() === '') {
            this.showErrorMessage('email', 'Email is required');
            isValid = false;
        }

        // Validate Partner Source
        if (!this.partnerSource) {
            this.showErrorMessage('partnerSource', 'Partner Source is required');
            isValid = false;
        }

        // Validate Partner Type
        if (!this.partnerType) {
            this.showErrorMessage('partnerType', 'Partner Type is required');
            isValid = false;
        }

        // Validate Next Followup Date
        if (this.nextFollowupDate && this.nextFollowupDate < this.minFollowupDate) {
            this.showErrorMessage('nextFollowupDate', 'Follow-up date cannot be in the past');
            isValid = false;
        }

        // Validate Country (US only)
        if (this.country) {
            const countryLabelToCodeMap = {
                'United States': 'US',
                'Brazil': 'BR',
                'Canada': 'CA',
                'Colombia': 'CO'
            };
            
            this.countryCode = countryLabelToCodeMap[this.country] || null;
            
            if (this.countryCode && this.countryCode !== 'US') {
                this.showToastMessage(
                    'Country Restriction',
                    'You cannot create a partner with this address. Only US addresses are allowed.',
                    'error'
                );
                return false;
            }
        }

        return isValid;
    }

    /**
     * Shows an error message on a specific field
     * @param {string} fieldName - The name of the field to show the error on
     * @param {string} message - The error message to display
     */
    showErrorMessage(fieldName, message) {
        const inputField = this.template.querySelector(
            `[data-id="${fieldName}"]`
        );
        if (inputField) {
            inputField.setCustomValidity(message);
            inputField.reportValidity();
        }
    }

    /**
     * Resets all field validation errors
     */
    resetFieldErrors() {
        // Reset lightning-input fields
        const fields = this.template.querySelectorAll('lightning-input');
        fields.forEach((field) => {
            field.setCustomValidity('');
            field.reportValidity();
        });

        // Reset lightning-combobox fields
        const comboboxes = this.template.querySelectorAll('lightning-combobox');
        comboboxes.forEach((combobox) => {
            combobox.setCustomValidity('');
            combobox.reportValidity();
        });
    }

    resetForm() {
        // Reset all form fields to their default values
        this.partnerName = '';
        this.email = '';
        this.phone = '';
        this.stage = 'Nurturing';
        this.partnerNotes = '';
        this.nextFollowupDate = null;
        this.partnerSource = '';
        this.partnerType = '';
        this.partnerCompany = '';
        this.partnerProfileLink = '';
        this.leadPotential = 'Unknown';
        
        // Clear all field validation errors
        this.resetFieldErrors();
        
        // Reset the lightning-input-address component using setTimeout workaround
            const addressComponent = this.template.querySelector('[data-id="partnerAddress"]');
            if (addressComponent) {
                addressComponent.street = '';
                addressComponent.city = '';
                addressComponent.province = '';
                addressComponent.postalCode = '';
                addressComponent.country = '';
                
            }
        
    }

    /**
     * Gets country code from country name
     * @param {string} countryName - The country name
     * @returns {string|null} - The country code or null if not found
     */
    getCountryCode(countryName) {
        const countryMapping = {
            'United States': 'US',
            'Brazil': 'BR',
            'Canada': 'CA',
            'Colombia': 'CO'
        };
        
        return countryMapping[countryName] || null;
    }
    /**
     * Shows a toast message
     * @param {string} title - The message title
     * @param {string} message - The message content
     * @param {string} variant - The variant (success, error, warning, info)
     */
    showToastMessage(title, message, variant = 'error') {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant,
            }),
        );
    }

}