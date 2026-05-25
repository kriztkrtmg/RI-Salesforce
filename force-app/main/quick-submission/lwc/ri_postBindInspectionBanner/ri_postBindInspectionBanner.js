import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import POST_BIND_FIELD from '@salesforce/schema/VRNA__Policy__c.Post_Bind_Inspection_Required__c';

export default class RiPostBindInspectionBanner extends LightningElement {
    @api recordId;
    showBanner = false;

    @wire(getRecord, { recordId: '$recordId', fields: [POST_BIND_FIELD] })
    wiredRecord({ data }) {
        if (data) {
            this.showBanner = getFieldValue(data, POST_BIND_FIELD) === 'Yes';
        }
    }

    get bannerClass() {
        return this.showBanner
            ? 'inspection-banner visible'
            : 'inspection-banner';
    }
}
