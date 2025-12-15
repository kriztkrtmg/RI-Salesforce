import { LightningElement, api, track, wire } from 'lwc';
import getPolicyStatusCounts from '@salesforce/apex/RI_LinkedPolicySummaryController.getPolicyStatusCounts';
import { refreshApex } from '@salesforce/apex';

export default class Ri_PolicyStatusComponent extends LightningElement {
    @api recordId; 

    @track receivedQuoteCount = 0;
    @track proposalsCount = 0;
    @track documentsSentCount = 0;
    @track documentsCompletedCount = 0;
    @track openTasksCount = 0;
    wiredCountsResult;

    @wire(getPolicyStatusCounts, { policyId: '$recordId' })
    wiredPolicyStatusCounts(result) {
        this.wiredCountsResult = result;
        const { error, data } = result;
        if (data) {
            this.receivedQuoteCount = data.receivedQuoteCounts;
            this.proposalsCount = data.proposalCount;
            // Total Document Requested = count of all records in the Document_Request__c for that particular PolicyId
            this.documentsSentCount =
                data.documentRequestSentCount +
                data.documentRequestNewCount +
                data.documentRequestErrorCount +
                data.documentRequestCompletedCount;
            // Record count for Document_Request__c.Status__c = Completed
            this.documentsCompletedCount = data.documentRequestCompletedCount;
            this.openTasksCount = data.openTasksCount;
        } else if (error) {
            console.error('Error retrieving policy status counts:', error);
        }
    }

    connectedCallback() {
        this.messageHandler = this.handleMessage.bind(this);
        window.addEventListener('message', this.messageHandler);
    }

    disconnectedCallback() {
        if (this.messageHandler) {
            window.removeEventListener('message', this.messageHandler);
        }
    }

    handleMessage(event) {
        const data = event.data;
        if (
            data &&
            data.action === 'refreshActivities' &&
            data.recordId === this.recordId
        ) {
            if (this.wiredCountsResult) {
                refreshApex(this.wiredCountsResult);
            }
        }
    }
}
