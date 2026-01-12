import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import ISSUING_CARRIER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__r.Name';
import ISSUING_CARRIER_ID_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__c';
import BILLING_COMPANY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__r.Name';
import BILLING_COMPANY_ID_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__c';
import PAY_MODE_FIELD from '@salesforce/schema/VRNA__Policy__c.Pay_Mode__c';
import BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';

export default class RiBillingBasicDetails extends LightningElement {
    @api recordId;
    emptyValue = '—';

    issuingCarrier;
    issuingCarrierId;
    billingCompany;
    billingCompanyId;
    payMode;
    billingType;
    
    @wire(getRecord, { recordId: '$recordId', fields: [
        ISSUING_CARRIER_FIELD,
        ISSUING_CARRIER_ID_FIELD,
        BILLING_COMPANY_FIELD,
        BILLING_COMPANY_ID_FIELD,
        PAY_MODE_FIELD,
        BILLING_TYPE_FIELD
    ] })
    wiredPolicy({ error, data }) {
        if (data) {
            this.issuingCarrier = getFieldValue(data, ISSUING_CARRIER_FIELD);
            this.issuingCarrierId = getFieldValue(data, ISSUING_CARRIER_ID_FIELD);
            this.billingCompany = getFieldValue(data, BILLING_COMPANY_FIELD);
            this.billingCompanyId = getFieldValue(data, BILLING_COMPANY_ID_FIELD);
            this.payMode = getFieldValue(data, PAY_MODE_FIELD);
            this.billingType = getFieldValue(data, BILLING_TYPE_FIELD);
        } else if (error) {
            this.issuingCarrier = '';
            this.issuingCarrierId = '';
            this.billingCompany = '';
            this.billingCompanyId = '';
            this.payMode = '';
            this.billingType = '';
        }
    }

    get issuingCarrierUrl() {
        return this.issuingCarrierId ? `/lightning/r/Account/${this.issuingCarrierId}/view` : null;
    }

    get billingCompanyUrl() {
        return this.billingCompanyId ? `/lightning/r/Account/${this.billingCompanyId}/view` : null;
    }

    get getDisplayIssuingCarrier() {
        return this.issuingCarrier || this.emptyValue;
    }

    get getDisplayBillingCompany() {
        return this.billingCompany || this.emptyValue;
    }

    get getDisplayPayMode() {
        return this.payMode || this.emptyValue;
    }

    get getDisplayBillingType() {
        return this.billingType || this.emptyValue;
    }
}

