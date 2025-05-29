import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import COMPARISON_SUMMARY_FIELD from '@salesforce/schema/VRNA__Policy__c.Comparison_Summary__c';

export default class RI_RenewalComparisonSummary extends LightningElement {
    @api recordId;
    richTextContent;

    @wire(getRecord, { recordId: '$recordId', fields: [COMPARISON_SUMMARY_FIELD] })
    wiredPolicy({ error, data }) {
        if (data) {
            this.richTextContent = getFieldValue(data, COMPARISON_SUMMARY_FIELD);
        } else if (error) {
            console.error('Error loading VRNA__Policy__c.Renewal_Summary__c for: '+this.recordId, error);
        }
    }
} 