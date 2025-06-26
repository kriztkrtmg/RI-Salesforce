import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Ri_SubmissionHandler extends LightningElement {
    @api recordId = null;
    @api actionRow = null;
    @track activeTab = 'quotes';
    @track isPolicyWon = false;
    @track wonQuotes = [];
    @track allProposals = [];
    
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
    get isSubmitDisabled() {
        return !this.isPolicyWon;
    }
    selectQuotes() {
        this.activeTab = 'quotes';
    }
    
    selectSubmission() {
        this.activeTab = 'submission';
        if (!this.allProposals || this.allProposals.length === 0) {
            this.isPolicyWon = false;
            this.wonQuotes = [];
            return;
        }

        const hasWonStatus = this.allProposals.some((q) => q.Status__c === 'Won');
        this.isPolicyWon = hasWonStatus;
        
        if (hasWonStatus) {
            this.wonQuotes = this.allProposals.filter((q) => q.Status__c === 'Won');
        } else {
            this.wonQuotes = [];
        }
    }

    // Handle proposals loaded event from quote tab
    handleProposalsLoaded(event) {
        const { proposals, hasWonStatus } = event.detail;
        this.allProposals = proposals || [];
        this.isPolicyWon = hasWonStatus;
        
        if (hasWonStatus) {
            this.wonQuotes = this.allProposals.filter((q) => q.Status__c === 'Won');
        }
        
        console.log('Proposals loaded:', this.allProposals);
        console.log('Has won status:', this.isPolicyWon);
        console.log('Won quotes:', this.wonQuotes);
        
        // If we're currently on the submission tab, update the state immediately
        if (this.isSubmission) {
            this.updateSubmissionTabState();
        }
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(evt);
    }
}