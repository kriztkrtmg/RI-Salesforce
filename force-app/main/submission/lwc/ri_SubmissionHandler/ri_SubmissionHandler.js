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
        const { complete, policyInformation, billingInformation, complianceInformation } = event.detail;
        
        console.log('handleAllFormsComplete called', complete);
        console.log('policyInformation', JSON.stringify(policyInformation));
        console.log('billingInformation', JSON.stringify(billingInformation));
        console.log('complianceInformation', JSON.stringify(complianceInformation));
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
                console.log('Updating policy status to:', this.policyState);
                console.log('Policy ID:', this.recordId);
                await updateRecord({
                    fields: {
                        [STATUS_FIELD.fieldApiName]: this.policyState,
                        Id: this.recordId,
                    },
                });
                this.isSubmitted = true;
                this.showToast(
                    'Success',
                    `Policy status updated to ${this.policyState}`,
                    'success'
                );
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

    handleGoToPipeline() {
        window.location.assign(
            'https://renegadeinsurancellc--orion.sandbox.lightning.force.com/lightning/n/Policy_Pipeline'
        );
    }

    handleGoToPolicy() {
        const url = `https://renegadeinsurancellc--orion.sandbox.lightning.force.com/lightning/r/VRNA__Policy__c/${this.recordId}/view`;
        window.location.assign(url);
    }

    get mainChecklist() {
        return [
            { label: 'Pre-Underwrite & Inspect: Gather all docs. Check for red flags—trees too close, broken windows, hazards.' },
            { label: 'Keep Salesforce Clean: Log every new lead to stay on top of your pipeline.' },
            { label: 'Quote & Upload: Run quotes, attach supporting docs, and organize it all in Salesforce.' },
            { label: 'Get Signatures Fast: Collect applications, waivers, and underwriting docs right after binding.' },
            { label: 'Prep Your Clients: Let them know to expect inspections from the carrier.' },
            { label: 'Educate on Support: Walk them through Renegade\'s service model and how the portal works.' },
            { label: 'Upload Immediately: Don\'t delay—get docs into the system and to the carrier on the spot.' },
            { label: 'Ensure Payment: If the policy isn\'t paid, it isn\'t active. It\'s on you to track that.' },
        ];
    }

    get serviceChecklist() {
        return [
            // { label: 'Policy review and renewal reminders.' },
            // { label: 'Ongoing support: Claims, endorsements, and questions.' },
            // { label: 'Proactive outreach for customer satisfaction.' }
        ];
    }

    get why90Checklist() {
        return [
            // { label: 'First 90 days set the tone for retention.' },
            // { label: 'Most issues arise in this period—be proactive.' },
            // { label: 'Early engagement increases customer satisfaction.' }
        ];
    }

    get accountInitials() {
        if (!this.actionRow || !this.actionRow.VRNA__Account__r || !this.actionRow.VRNA__Account__r.Name) return '';
        const names = this.actionRow.VRNA__Account__r.Name.trim().split(' ');
        if (names.length === 1) return names[0].toUpperCase();
        return (names[0][0] + names[names.length - 1][0]).toUpperCase();
    }
}