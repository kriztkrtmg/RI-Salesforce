import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import COMMISSION_PERCENTAGE_FIELD from '@salesforce/schema/Account.Commission_Percentage__c';

export default class RI_CarrierCommissionStructure extends LightningElement {
    @api recordId;
    richTextContent;

    @wire(getRecord, { recordId: '$recordId', fields: [COMMISSION_PERCENTAGE_FIELD] })
    wiredAccount({ error, data }) {
        if (data) {
            this.richTextContent = getFieldValue(data, COMMISSION_PERCENTAGE_FIELD);
        } else if (error) {
            console.error('Error loading Account.Commission_Percentage__c for: '+recordId, error);
        }
    }
}