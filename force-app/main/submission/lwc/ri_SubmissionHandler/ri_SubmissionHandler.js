import { LightningElement, api, track } from 'lwc';

export default class Ri_SubmissionHandler extends LightningElement {
    @api recordId = null;
    @api actionRow = null;
    @track activeTab = 'quotes';

    get isActionRowAvailable() {
        return !!this.actionRow;
    }
    get getAccountName() {
        return this.actionRow.VRNA__Account__r.Name;
    }
    get getLineOfBusiness() {
        return this.actionRow.VRNA__Policy_Type__c || '';
    }

    get isQuotes() {
        return this.activeTab === 'quotes';
    }
    get isSubmission() {
        return this.activeTab === 'submission';
    }
    get quotesTabClass() {
        return `tab-btn${this.isQuotes ? ' active' : ''}`;
    }
    get submissionTabClass() {
        return `tab-btn${this.isSubmission ? ' active' : ''}`;
    }
    selectQuotes() {
        this.activeTab = 'quotes';
    }
    selectSubmission() {
        this.activeTab = 'submission';
    }
}