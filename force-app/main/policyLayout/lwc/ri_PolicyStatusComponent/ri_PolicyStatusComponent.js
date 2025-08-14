import { LightningElement, api, track, wire } from 'lwc';
import getPolicyStatusCounts from '@salesforce/apex/RI_LinkedPolicySummaryController.getPolicyStatusCounts';

export default class Ri_PolicyStatusComponent extends LightningElement {
    @api recordId; 

    @track receivedQuoteCount = 0;
    @track proposalsCount = 0;
    @track documentsSentCount = 0;
    @track documentsCompletedCount = 0;
    @track openTasksCount = 0;

    @wire(getPolicyStatusCounts, { policyId: '$recordId' })
    wiredPolicyStatusCounts({ error, data }) {
        if (data) {
            this.receivedQuoteCount = data.receivedQuoteCounts;
            this.proposalsCount = data.proposalCount;
            // Total Document Requested = count of all records in the Document_Request__c for that particular PolicyId
            this.documentsSentCount = data.documentRequestSentCount + data.documentRequestNewCount + data.documentRequestErrorCount + data.documentRequestCompletedCount;
            // Record count for Document_Request__c.Status__c = Completed
            this.documentsCompletedCount = data.documentRequestCompletedCount;
            this.openTasksCount = data.openTasksCount;
        } else if (error) {
            console.error('Error retrieving policy status counts:', error);
        }
    }
}
