import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import CARRIER_UPDATES_FIELD from '@salesforce/schema/Account.Carrier_Updates__c';

export default class RI_CarrierUpdates extends LightningElement {
    @api recordId;
    richTextContent;

    @wire(getRecord, { recordId: '$recordId', fields: [CARRIER_UPDATES_FIELD] })
    wiredAccount({ error, data }) {
        if (data) {
            this.richTextContent = getFieldValue(data, CARRIER_UPDATES_FIELD);
        } else if (error) {
            console.error('Error loading Account.Carrier_Updates__c for: '+recordId, error);
        }
    }
}