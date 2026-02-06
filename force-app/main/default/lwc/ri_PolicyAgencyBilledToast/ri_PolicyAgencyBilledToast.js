import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue, updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import BILLING_FREQUENCY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Frequency__c';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import SHOW_WARNING_FIELD from '@salesforce/schema/VRNA__Policy__c.Show_Insert_Billing_Warning__c';
import ID_FIELD from '@salesforce/schema/VRNA__Policy__c.Id';

const WARNING_TITLE = 'Warning';
const WARNING_MESSAGE = 'This policy has Agency billing and an Annual billing frequency. Please use the Insert Billing option to complete.';

export default class Ri_PolicyAgencyBilledToast extends LightningElement {
    @api recordId;

    policy;
    toastShown = false;

    @wire(getRecord, { 
        recordId: '$recordId', 
        fields: [BILLING_TYPE_FIELD, BILLING_FREQUENCY_FIELD, STATUS_FIELD, SHOW_WARNING_FIELD]
    })
    wiredPolicy(result) {
        if (result.data) {
            this.policy = result.data;
            this.tryShowWarning();
        }
    }

    get isAgencyAnnual() {
        return getFieldValue(this.policy, BILLING_TYPE_FIELD) === 'Agency' &&
               getFieldValue(this.policy, BILLING_FREQUENCY_FIELD) === 'Annual';
    }

    get isPending() {
        return getFieldValue(this.policy, STATUS_FIELD) === 'Pending';
    }

    get shouldShowWarning() {
        // Only show if the flag was set by the trigger ( after failed Written Sold Attempt)
        return getFieldValue(this.policy, SHOW_WARNING_FIELD) === true;
    }

    /**
     * Shows toast warning for Agency/Annual policies that failed Written Sold Attempt.
     */
    tryShowWarning() {
        if (this.shouldShowWarning && this.isAgencyAnnual && this.isPending && !this.toastShown) {
            this.toastShown = true;
            
            // Show the toast
            this.dispatchEvent(new ShowToastEvent({
                title: WARNING_TITLE,
                message: WARNING_MESSAGE,
                variant: 'warning',
                mode: 'dismissable'
            }));

            // Clear the flag so it doesn't show again
            this.clearWarningFlag();
        }
    }

    async clearWarningFlag() {
        try {
            await updateRecord({
                fields: {
                    [ID_FIELD.fieldApiName]: this.recordId,
                    [SHOW_WARNING_FIELD.fieldApiName]: false
                }
            });
        } catch (error) {
            // flag will be cleared on next billing insert anyway
        }
    }
}