import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import hasBillingRecord from '@salesforce/apex/RI_QuickSubmissionService.hasBillingRecord';

import BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import BILLING_FREQUENCY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Frequency__c';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';

const WARNING_TITLE = 'Warning';
const WARNING_MESSAGE = 'This policy has Agency billing and an Annual billing frequency. Please use the Insert Billing option to complete.';

export default class Ri_PolicyAgencyBilledToast extends LightningElement {
    @api recordId;

    policy;
    hasBilling = null; // null = not loaded yet, true/false = loaded
    toastShown = false;

    @wire(getRecord, { recordId: '$recordId', fields: [BILLING_TYPE_FIELD, BILLING_FREQUENCY_FIELD, STATUS_FIELD] })
    wiredPolicy(result) {
        if (result.data) {
            this.policy = result.data;
            this.tryShowWarning();
        } else if (result.error) {
            console.error('Error loading policy:', result.error);
        }
    }

    @wire(hasBillingRecord, { policyId: '$recordId' })
    wiredBillingCheck(result) {
        // Only update when we have actual data (not undefined from initial wire call)
        if (result.data !== undefined) {
            this.hasBilling = result.data;
            this.tryShowWarning();
        } else if (result.error) {
            console.error('Error checking billing:', result.error);
            this.hasBilling = false;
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
        // hasBilling must be explicitly false (loaded and no billing), not null (not loaded yet)
        return this.policy && 
               this.hasBilling === false && 
               this.isAgencyAnnual && 
               this.isPending;
    }

    /**
     * Shows toast warning for Agency/Annual policies without billing.
     * If billing exists, user will see the consent modal instead when submitting.
     */
    tryShowWarning() {
        if (this.shouldShowWarning && !this.toastShown) {
            this.toastShown = true;
            this.dispatchEvent(new ShowToastEvent({
                title: WARNING_TITLE,
                message: WARNING_MESSAGE,
                variant: 'warning',
                mode: 'sticky'
            }));
        }
    }
}