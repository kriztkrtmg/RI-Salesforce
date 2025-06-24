import { LightningElement, wire } from 'lwc';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import PARTNER_OBJECT from '@salesforce/schema/Partner__c';
import STAGE_FIELD from '@salesforce/schema/Partner__c.Stage__c';
import PARTNER_TYPE_FIELD from '@salesforce/schema/Partner__c.Partner_Type__c';
import { createRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import PARTNER_NAME_FIELD from '@salesforce/schema/Partner__c.Name';
import PARTNER_EMAIL_FIELD from '@salesforce/schema/Partner__c.Email__c';
import PARTNER_PHONE_FIELD from '@salesforce/schema/Partner__c.Phone__c';
import PARTNER_STAGE_FIELD from '@salesforce/schema/Partner__c.Stage__c';
import PARTNER_NOTES_FIELD from '@salesforce/schema/Partner__c.Partner_Notes__c';
import PARTNER_NEXT_FOLLOWUP_DATE_FIELD from '@salesforce/schema/Partner__c.Next_Followup_Date__c';
import PARTNER_WEBSITE_FIELD from '@salesforce/schema/Partner__c.Company_Website__c';
import PARTNER_PROFILE_LINK_FIELD from '@salesforce/schema/Partner__c.Partner_Profile_Link__c';
import PARTNER_SOURCE_FIELD from '@salesforce/schema/Partner__c.Source__c';
import LEAD_POTENTIAL_FIELD from '@salesforce/schema/Partner__c.Lead_Potential__c';
import OWNER_FIELD from '@salesforce/schema/Partner__c.OwnerId';
import USER_ID from '@salesforce/user/Id';
import { getRecord } from 'lightning/uiRecordApi';
import USER_NAME_FIELD from '@salesforce/schema/User.Name';


export default class Ri_QuickPartner extends LightningElement {
    stageOptions = [];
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
    companyWebsite = '';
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

    @wire(getPicklistValues, { recordTypeId: '$partnerObjectInfo.data.defaultRecordTypeId', fieldApiName: STAGE_FIELD })
    wiredStagePicklistValues({ error, data }) {
        if (data) {
            // Only show "Nurturing" option
            this.stageOptions = data.values.filter(option => option.value === 'Nurturing');
        } else if (error) {
            console.error('Error fetching stage picklist values', error);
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
    
        // Validate required fields
        if (!this.partnerName || !this.email || !this.partnerSource || !this.partnerType) {
            console.log('Validation failed - missing required fields');
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Please fill in all required fields.',
                    variant: 'error',
                }),
            );
            return;
        }
    
        if (this.nextFollowupDate && this.nextFollowupDate < this.minFollowupDate) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Follow-up date cannot be in the past.',
                    variant: 'error',
                }),
            );
            return;
        }

        // Check if country is provided and validate it's US
        if (this.country) {
            const countryLabelToCodeMap = {
                'United States': 'US',
                'Brazil': 'BR',
                'Canada': 'CA',
                'Colombia': 'CO'
            };
            
            this.countryCode = countryLabelToCodeMap[this.country] || null;
            
            if (this.countryCode && this.countryCode !== 'US') {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: 'You cannot create a partner with this address. Only US addresses are allowed.',
                        variant: 'error',
                    }),
                );
                return;
            }
        }
    
        this.isLoading = true;
    
        const fields = {};
        fields[PARTNER_NAME_FIELD.fieldApiName] = this.partnerName;
        fields[PARTNER_EMAIL_FIELD.fieldApiName] = this.email;
        fields[PARTNER_PHONE_FIELD.fieldApiName] = this.phone;
        fields[PARTNER_STAGE_FIELD.fieldApiName] = 'Nurturing';  //Always set to Nurturing while creating record
        fields[PARTNER_NOTES_FIELD.fieldApiName] = this.partnerNotes;
        fields[PARTNER_NEXT_FOLLOWUP_DATE_FIELD.fieldApiName] = this.nextFollowupDate;
        fields[PARTNER_SOURCE_FIELD.fieldApiName] = this.partnerSource;
        fields[PARTNER_TYPE_FIELD.fieldApiName] = this.partnerType;
        fields[PARTNER_WEBSITE_FIELD.fieldApiName] = this.companyWebsite;
        fields[PARTNER_PROFILE_LINK_FIELD.fieldApiName] = this.partnerProfileLink;
        fields[LEAD_POTENTIAL_FIELD.fieldApiName] = this.leadPotential;
        fields[OWNER_FIELD.fieldApiName] = this.currentUserId;
    
        // Handle address fields
        if (this.street) fields['Partner_Full_Address__Street__s'] = this.street;
        if (this.city) fields['Partner_Full_Address__City__s'] = this.city;
        if (this.province) fields['Partner_Full_Address__StateCode__s'] = this.province;
        if (this.postalCode) fields['Partner_Full_Address__PostalCode__s'] = this.postalCode;
        if (this.countryCode) fields['Partner_Full_Address__CountryCode__s'] = this.countryCode;
    
        const recordInput = { apiName: PARTNER_OBJECT.objectApiName, fields };
    
        createRecord(recordInput)
            .then(() => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Partner created successfully',
                        variant: 'success',
                    }),
                );
                this.resetForm();
            })
            .catch(error => {
                console.error('Error creating partner record:', error);
                let errorMessage = 'An error occurred while creating the partner record. Please try again.';

                // Extract a more meaningful error message to display
                if (error && error.body) {
                    // 1. Check for fieldErrors (validation errors on fields)
                    if (
                        error.body.output &&
                        error.body.output.fieldErrors &&
                        Object.keys(error.body.output.fieldErrors).length > 0
                    ) {
                        // Collect all field error messages
                        errorMessage = Object.values(error.body.output.fieldErrors)
                            .flat()
                            .map(e => e.message)
                            .join('\n');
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

                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error Creating Partner',
                        message: errorMessage,
                        variant: 'error',
                    }),
                );
            })
            .finally(() => {
                this.isLoading = false;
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
        this.companyWebsite = '';
        this.partnerProfileLink = '';
        this.leadPotential = 'Unknown';
        // Address fields
        this.street = '';
        this.city = '';
        this.province = '';
        this.postalCode = '';
        this.country = '';
        this.countryCode = '';
    }
}