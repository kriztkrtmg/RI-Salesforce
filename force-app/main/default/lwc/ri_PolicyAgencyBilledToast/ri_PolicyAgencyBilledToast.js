import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const BILLING_TYPE_FIELD = "VRNA__Policy__c.VRNA__Billing_Type__c";
const BILLING_FREQUENCY_FIELD = "VRNA__Policy__c.VRNA__Billing_Frequency__c";
const STATUS_FIELD = "VRNA__Policy__c.VRNA__Status__c";

const TITLE = "Warning";
const MESSAGE = "This policy has Agency billing and an Annual billing frequency. Please use the Insert Billing option to complete.";

export default class Ri_PolicyAgencyBilledToast extends LightningElement {

    @api recordId;

    @wire(getRecord, { recordId: '$recordId', fields: [BILLING_TYPE_FIELD, BILLING_FREQUENCY_FIELD, STATUS_FIELD] })
    wiredPolicy({ error, data }) {
        if (data) {
            this.billingType = data.fields.VRNA__Billing_Type__c?.value;
            this.billingFrequency = data.fields.VRNA__Billing_Frequency__c?.value;
            this.status = data.fields.VRNA__Status__c?.value;
            if (this.billingType === 'Agency' && this.billingFrequency === 'Annual' && this.status === 'Pending') {
                this.showWarningToast();
            }
        } else if (error) {
            console.error("Error loading VRNA__Policy__c.VRNA__Billing_Type__c, VRNA__Policy__c.VRNA__Billing_Frequency__c, VRNA__Policy__c.VRNA__Status__c: ", error);
        }
    }

    showWarningToast() {
        this.dispatchEvent(
            new ShowToastEvent({
                title: TITLE,
                message: MESSAGE,
                variant: "warning",
                mode: "sticky"
            })
        );
    }
}