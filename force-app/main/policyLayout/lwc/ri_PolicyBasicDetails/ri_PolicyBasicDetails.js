import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import CURRENT_ANNUAL_PREMIUM_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Current_Annual_Premium__c';
import EFFECTIVE_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Effective_Date__c';
import EXPIRY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';
import POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Number__c';
import PRIOR_POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Prior_Expired_Policy__c';
import SUPERSEDED_POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Superseded_By__c';
import PRIOR_POLICY_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Prior_Expired_Policy__r.Name';
import SUPERSEDED_POLICY_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Superseded_By__r.Name';

export default class RiPolicyBasicDetails extends LightningElement {
    @api recordId;
    emptyValue = '—';

    currentAnnualPremium;
    effectiveDate;
    expiry;
    policyNumber;
    priorPolicyId;
    priorPolicyName;
    supersededPolicyId;
    supersededPolicyName;
    
    @wire(getRecord, { recordId: '$recordId', fields: [
        CURRENT_ANNUAL_PREMIUM_FIELD,
        EFFECTIVE_DATE_FIELD,
        EXPIRY_FIELD,
        POLICY_NUMBER_FIELD,
        PRIOR_POLICY_NUMBER_FIELD,
        PRIOR_POLICY_NAME_FIELD,
        SUPERSEDED_POLICY_NUMBER_FIELD,
        SUPERSEDED_POLICY_NAME_FIELD
    ] })
    wiredPolicy({ error, data }) {
        if (data) {
            this.currentAnnualPremium = getFieldValue(data, CURRENT_ANNUAL_PREMIUM_FIELD);
            this.effectiveDate = getFieldValue(data, EFFECTIVE_DATE_FIELD);
            this.expiry = getFieldValue(data, EXPIRY_FIELD);
            this.policyNumber = getFieldValue(data, POLICY_NUMBER_FIELD);
            this.priorPolicyId = getFieldValue(data, PRIOR_POLICY_NUMBER_FIELD);
            this.priorPolicyName = getFieldValue(data, PRIOR_POLICY_NAME_FIELD);
            this.supersededPolicyId = getFieldValue(data, SUPERSEDED_POLICY_NUMBER_FIELD);
            this.supersededPolicyName = getFieldValue(data, SUPERSEDED_POLICY_NAME_FIELD);
        } else if (error) {
            this.currentAnnualPremium = '';
            this.effectiveDate = '';
            this.expiry = '';
            this.policyNumber = '';
            this.priorPolicyId = '';
            this.priorPolicyName = '';
            this.supersededPolicyId = '';
            this.supersededPolicyName = '';
        }
    }

    get priorPolicyUrl() {
        return this.priorPolicyId ? `/lightning/r/VRNA__Policy__c/${this.priorPolicyId}/view` : null;
    }
    
    get supersededPolicyUrl() {
        return this.supersededPolicyId ? `/lightning/r/VRNA__Policy__c/${this.supersededPolicyId}/view` : null;
    }

    get getDisplayPolicyNumber() {
        if (!this.policyNumber || this.policyNumber === this.emptyValue) {
            return this.emptyValue;
        }
        return String(this.policyNumber);
    }

    get hasCurrentAnnualPremium() {
        return this.currentAnnualPremium !== null && 
               this.currentAnnualPremium !== '' &&
               this.currentAnnualPremium !== 0 &&
               this.currentAnnualPremium !== undefined;
    }

    get getDisplayEffectiveDate() {
        if (!this.effectiveDate) return this.emptyValue;
        const [year, month, day] = this.effectiveDate.split('-');
        const monthName = new Date(Date.UTC(year, month - 1, day)).toLocaleString('en-US', { month: 'short', timeZone: 'UTC' });
        return `${monthName} ${Number(day)}, ${year}`;
    }

    get getDisplayExpiry() {
        if (!this.expiry) return this.emptyValue;
        const [year, month, day] = this.expiry.split('-');
        const monthName = new Date(Date.UTC(year, month - 1, day)).toLocaleString('en-US', { month: 'short', timeZone: 'UTC' });
        return `${monthName} ${Number(day)}, ${year}`;
    }

    get getDisplayPriorPolicyName() {
        return this.priorPolicyName || this.emptyValue;
    }

    get getDisplaySupersededPolicyName() {
        return this.supersededPolicyName || this.emptyValue;
    }

    get hasPolicyNumber() {
        return this.policyNumber !== null && this.policyNumber !== undefined && this.policyNumber !== '';
    }

    copyPolicyNumber() {
        if (this.policyNumber) {
            navigator.clipboard.writeText(this.policyNumber).then(() => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Policy number copied to clipboard',
                        variant: 'success',
                        mode: 'dismissable'
                    })
                );
            }).catch(() => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: 'Failed to copy policy number',
                        variant: 'error',
                        mode: 'dismissable'
                    })
                );
            });
        }
    }
}