import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import { updateRecord } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';

/**
 * @description This component is used to handle the submission of a policy. This is the main entry point for the submission process.
 * @author Sankalpa
 * @date 2025-06-27
 * @param {string} recordId - The ID of the policy to submit.
 * @param {object} actionRow - The action row of the policy to submit (optional).
 */

const WRITTEN_SOLD = 'Written (Sold)';
const PENDING = 'Pending';
const BASE_URL = window.location.origin;
export default class Ri_SubmissionHandler extends NavigationMixin(LightningElement) {
    @api recordId = null;
    @api actionRow = null;

    @track activeTab = 'quotes';
    @track isPolicyWon = false;
    @track wonQuotes = []; // The quotes that are won. Maybe multiple, but we will only use the first one for now.
    @track allProposals = [];
    @track allFormsCompleted = false;
    @track policyState = null;
    @track isSubmitted = false;
    @track isLoading = false;
    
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
        return !this.isPolicyWon || !this.allFormsCompleted;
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
        // If we're currently on the submission tab, update the state immediately
        if (this.isSubmission) {
            this.updateSubmissionTabState();
        }
    }

    updateSubmissionTabState() {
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

    // Handle all forms complete event from submission tab
    handleAllFormsComplete(event) {
        const { complete, billingInformation } = event.detail;

        if (complete) {
            this.allFormsCompleted = true;
            this.setPolicyState(billingInformation);
        } else {
            this.allFormsCompleted = false;
        }
    }

    // Method to set policy state based on billing information
    // If billing type is Agency and billing frequency is Annual, set state to Pending - Insert Billing Condition
    setPolicyState(billingInformation) {
        if (billingInformation) {
            const { billingType, billingFrequency } = billingInformation;
            if (billingType === 'Agency' && billingFrequency === 'Annual') {
                    this.policyState = PENDING;
            } else {
                this.policyState = WRITTEN_SOLD;
            }
        }
    }

    async handleSubmitPolicies() {
            try {
                this.isLoading = true;
                await updateRecord({
                    fields: {
                        [STATUS_FIELD.fieldApiName]: this.policyState,
                        Id: this.recordId,
                    },
                });
                if (this.actionRow.VRNA__Branch__c === 'Platform') {
                    // Show the thank you page
                    this.isSubmitted = true;
                } else {
                    this.dispatchEvent(new CustomEvent('submissioncompleted'));
                    return; 
                }
            } catch (error) {
                console.error('Error updating policy status:', JSON.stringify(error));
                this.showToast(
                    'Error',
                    error.body?.message || 'Failed to update policy status',
                    'error'
                );
            } finally {
                this.isLoading = false;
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

    get pipelineUrl() {
        return `${BASE_URL}/lightning/n/Policy_Pipeline`;
    }

    get policyUrl() {
        return `${BASE_URL}/lightning/r/VRNA__Policy__c/${this.recordId}/view`;
    }

    get mainChecklist() {
        return [
            { label: 'Trailing Documents', desc: 'Upload any missing documents post-binding — including discount documents — to the carrier portal or Salesforce.' },
            { label: 'Underwriting Memos', desc: 'Review and respond to carrier memos related to documents and violations.' },
            { label: 'Inspections', desc: 'Handle inspection issues, reinstatements, and communication with carriers/clients.' },
            { label: '0–90 Day Cancellations', desc: 'Investigate early-term cancellations, often tied to high-risk policies like dealer-driven auto.' }
        ];
    }

    get serviceChecklist() {
        return [
            {label: 'Coverage Review', desc: 'Licensed reps assist your clients with coverage questions'},
            {label: 'Market Access', desc: 'Help you access new markets, especially for Commercial Lines'},
            {label: 'LOB Q&A', desc: 'Support with quoting and understanding other lines of business'},
            {label: 'Claims Intake', desc: 'We guide your clients through coverage checks and the claims process'},
            {label: 'Cross-Sell', desc: 'Our team helps cross-sell your book – driving more revenue'},
            {label: 'Policy Servicing', desc: 'Endorsements – add/remove coverage, update details'},
            {label: 'Mortgagee Clause', desc: 'Updates via call/fax/email; we support coordination'}
        ];
    }   

    get why90Checklist() {
        return [
            {label: 'Speed Builds Trust', desc: 'Clients stick around when you act fast.'},
            {label: 'Clear Communication Lowers Stress', desc: 'Set expectations. Avoid surprises.'},
            {label: 'Start Strong = Retain Longer', desc: 'Nail this phase and you win long-term.'}
        ];
    }

    get accountInitials() {
        if (!this.actionRow || !this.actionRow.VRNA__Account__r || !this.actionRow.VRNA__Account__r.Name) return '';
        const names = this.actionRow.VRNA__Account__r.Name.trim().split(' ');
        if (names.length === 1) return names[0][0].toUpperCase();
        return (names[0][0] + names[names.length - 1][0]).toUpperCase();
    }
}