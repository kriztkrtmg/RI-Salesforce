import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import { updateRecord, getRecord } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';

import ACCOUNT_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__r.Name';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';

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
    @api parentActionRow = null;
    
    connectedCallback() {
        // Initialize actionRow from the API parameter if provided
        if (this.parentActionRow) {
            this.actionRow = this.parentActionRow;
        }
    }

    @track activeTab = 'quotes';
    @track isPolicyWon = false;
    @track wonQuotes = []; // The quotes that are won. Maybe multiple, but we will only use the first one for now.
    @track allProposals = [];
    @track allFormsCompleted = false;
    @track policyState = null;
    @track isSubmitted = false;
    @track isLoading = false;
    @track actionRow = null;
    @track isDataLoading = false;
    
    get isActionRowAvailable() {
        return !!this.actionRow;
    }
    
    get getAccountName() {
        const accountName = this.actionRow?.VRNA__Account__r?.Name;
        return accountName ? String(accountName) : '';
    }
    
    get getLineOfBusiness() {
        return this.actionRow?.VRNA__Policy_Type__c || '';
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
    
    get shouldShowDataLoader() {
        return this.isDataLoading && !this.isActionRowAvailable;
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
        
        // Refresh the submission tab to get updated won quotes data
        setTimeout(() => {
            const submissionTab = this.template.querySelector('c-ri_-submission-tab');
            if (submissionTab) {
                submissionTab.refreshWonQuotesData();
            }
        }, 500);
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
            
            // Also refresh the submission tab to get updated won quotes data
            const submissionTab = this.template.querySelector('c-ri_-submission-tab');
            if (submissionTab) {
                submissionTab.refreshWonQuotesData();
            }
        }
    }

    // Handle refresh won quotes event from submission tab
    async handleRefreshWonQuotes(event) {
        try {
            // Trigger a refresh of the quote tab to get updated won quote data
            const quoteTab = this.template.querySelector('c-ri_-quote-tab');
            if (quoteTab) {
                await quoteTab.refreshProposals();
                
                // Wait a moment for the refresh to complete, then update our state
                setTimeout(() => {
                    this.updateSubmissionTabState();
                    
                    // Also refresh the submission tab to get updated won quotes data
                    const submissionTab = this.template.querySelector('c-ri_-submission-tab');
                    if (submissionTab) {
                        submissionTab.refreshWonQuotesData();
                    }
                }, 1000); // Increased timeout to ensure data is refreshed
            }
        } catch (error) {
            console.error('Error refreshing won quotes:', error);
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
        
        // Refresh the submission tab to get updated won quotes data
        setTimeout(() => {
            const submissionTab = this.template.querySelector('c-ri_-submission-tab');
            if (submissionTab) {
                submissionTab.refreshWonQuotesData();
            }
        }, 500);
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

    // Handle submission completed event from submission tab
    handleSubmissionCompleted() {
        this.dispatchEvent(new CustomEvent('submissioncompleted'));
    }

    // Handle platform submission completed event from submission tab
    handlePlatformSubmissionCompleted() {
        this.isSubmitted = true;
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
                const hasFieldErrors = this.handleFieldErrors(error);
                               
                if (!hasFieldErrors) {
                    this.showToast(
                        'Error',
                        error.body?.message || 'Failed to update policy status',
                        'error'
                    );
                }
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

    handleFieldErrors(error) {
        const fieldErrors = error?.body?.output?.fieldErrors || {};
        let hasFieldErrors = false;
        
        // Process each field error and show toast messages
        Object.keys(fieldErrors).forEach(fieldApiName => {
            const errors = fieldErrors[fieldApiName];
            if (errors && errors.length > 0) {
                hasFieldErrors = true;
                const errorMessage = errors[0].message || 'Invalid value';
                const fieldLabel = errors[0].fieldLabel || fieldApiName;
                
                // Show toast for the specific field error
                this.showToast(
                    'Validation Error', 
                    `${fieldLabel}: ${errorMessage}`, 
                    'error'
                );
            }
        });
        
        return hasFieldErrors;
    }

    get pipelineUrl() {
        return `${BASE_URL}/lightning/n/Consolidated_Policy_Pipeline`;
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
        const accountName = this.getAccountName;
        if (!accountName || typeof accountName !== 'string') return '';
        const trimmedName = accountName.trim();
        if (!trimmedName) return '';
        const names = trimmedName.split(' ');
        if (names.length === 1) return names[0][0].toUpperCase();
        return (names[0][0] + names[names.length - 1][0]).toUpperCase();
    }

    // Wire service to fetch policy data when actionRow is not available
    @wire(getRecord, {
        recordId: '$recordId',
        fields: [ACCOUNT_NAME_FIELD, POLICY_TYPE_FIELD]
    })
    wiredPolicyRecord(result) {
        const { data, error, loading } = result;
        // Set loading state when wire is executing
        this.isDataLoading = loading;
        
        if (data && !this.isActionRowAvailable) {
            // Map the fetched data to actionRow format for child components
            this.actionRow = {
                VRNA__Account__r: {
                    Name: data.fields.VRNA__Account__r?.value?.fields?.Name?.value || data.fields.VRNA__Account__r?.displayValue
                },
                VRNA__Policy_Type__c: data.fields.VRNA__Policy_Type__c?.value || data.fields.VRNA__Policy_Type__c?.displayValue
            };
        } else if (error) {
            console.error('Error loading policy data:', error);
        }
    }
}