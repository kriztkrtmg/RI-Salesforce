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
    refreshTimeout;
    REFRESH_INTERVAL = 5000; // 5 seconds

    @wire(getPolicyStatusCounts, { policyId: '$recordId' })
    wiredPolicyStatusCounts(result) {
        this.wiredCountsResult = result;
        const { error, data } = result;
        if (data) {
            this.receivedQuoteCount = data.receivedQuoteCounts;
            this.proposalsCount = data.proposalCount;
            // Total Document Requested = count of all Document_Item__c records (excluding Cancelled/Deleted)
            // documentRequestNewCount now contains the total requested count
            this.documentsSentCount = data.documentRequestNewCount || 0;
            // Documents Received = count of Document_Item__c with status 'Uploaded' or 'E-Sign Completed'
            this.documentsCompletedCount = data.documentRequestCompletedCount || 0;
            this.openTasksCount = data.openTasksCount;
        } else if (error) {
            console.error('Error retrieving policy status counts:', error);
        }
    }

    connectedCallback() {
        // Set up periodic refresh to keep counts updated
        this.setupPeriodicRefresh();
    }

    disconnectedCallback() {
        if (this.refreshTimeout) {
            clearInterval(this.refreshTimeout);
        }
    }

    refreshCounts() {
        if (this.wiredCountsResult) {
            refreshApex(this.wiredCountsResult);
        }
    }

    setupPeriodicRefresh() {
        // Refresh every 5 seconds to keep counts updated
        this.refreshTimeout = setInterval(() => {
            this.refreshCounts();
        }, this.REFRESH_INTERVAL);
    }
}

