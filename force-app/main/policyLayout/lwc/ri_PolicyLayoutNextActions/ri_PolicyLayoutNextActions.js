import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import quoteRushVisibility from "@salesforce/customPermission/RNG_Quoterush_Visibility";
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import RISK_STATE_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Risk_State__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import { logInteraction } from 'c/ri_PolicyPipelineUtils';

const FIELDS = [STATUS_FIELD, RISK_STATE_FIELD, DEPARTMENT_FIELD];

export default class RiPolicyLayoutNextActions extends LightningElement {
    @api recordId;
    status;
    riskState;
    department;

    @track modals = {
        renewalPrep: false,
        addQuote: false,
        renew: false,
        markAsLost: false,
        exploreMarkets: false,
        submitPolicy: false
    };

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredPolicy({ error, data }) {
        if (data) {
            this.status = getFieldValue(data, STATUS_FIELD);
            this.riskState = getFieldValue(data, RISK_STATE_FIELD);
            this.department = getFieldValue(data, DEPARTMENT_FIELD);
        } else if (error) {
            this.status = undefined;
            this.riskState = undefined;
            this.department = undefined;
        }
    }

    get actions() {
        // All possible actions
        const allActions = [
            { label: 'Start Quoting', eventName: 'exploremarkets' },
            { label: 'Submit Policy', eventName: 'submitpolicy' },
            { label: 'Add a Proposal', eventName: 'addquote' },
            { label: 'Review Renewal', eventName: 'renewalpreparation' },
            { label: 'Add a Quote', eventName: 'addquote' },
            { label: 'Mark as Renewed', eventName: 'renew' },
            { label: 'Mark as Lost', eventName: 'markaslost' }
        ];

        // Map statuses to allowed actions
        const allowedActionsByStatus = {
            'Pre-Qualification': ['exploremarkets', 'submitpolicy', 'addquote', 'markaslost'],
            'Renewal Prep': ['renewalpreparation', 'addquote', 'renew', 'markaslost'],
            'Policy Review': ['addquote', 'renew', 'markaslost'],
            'Quoting': ['addquote', 'renew', 'markaslost'],
            'Proposal': ['renew', 'markaslost'],
            'Pending': ['renew', 'markaslost'],
            'Renewal': ['markaslost'],
            'Not Written (Not Sold)': ['exploremarkets']
        };

        const allowed = allowedActionsByStatus[this.status] || [];

        // Set variant for each action, but do NOT set disabled
        return allActions.map(action => {
            const isActive = allowed.includes(action.eventName);
            return {
                ...action,
                variant: isActive ? 'brand' : 'brand-outline' // or 'neutral'
            };
        });
    }

    handleActionClick(event) {
        const eventName = event.target.dataset.eventName;
        switch (eventName) {
            case 'renewalpreparation':
                this.modals.renewalPrep = true;
                break;
            case 'addquote':
                this.modals.addQuote = true;
                break;
            case 'renew':
                this.modals.renew = true;
                break;
            case 'markaslost':
                this.modals.markAsLost = true;
                break;
            case 'exploremarkets':
                this.modals.exploreMarkets = true;
                break;
            case 'submitpolicy':
                this.modals.submitPolicy = true;
                break;
        }
    }

    handleCloseRenewalPrepModal() {
        this.modals.renewalPrep = false;
    }
    handleCloseAddQuoteModal() {
        this.modals.addQuote = false;
    }
    handleCloseRenewModal() {
        this.modals.renew = false;
    }
    handleCloseMarkAsLostModal() {
        this.modals.markAsLost = false;
    }
    handlePolicyRenewed() {
        this.handleCloseRenewModal();
    }
    handleRenewalPrepCompleted() {
        this.handleCloseRenewalPrepModal();
    }
    handleExploreMarkets() {
        this.modals.exploreMarkets = false;
    }
    handleCloseExploreMarketsModal() {
        this.modals.exploreMarkets = false;
    }
    handleSubmitPolicy() {
        this.modals.submitPolicy = false;
    }
    handleCloseSubmitPolicyModal() {
        this.modals.submitPolicy = false;
    }

    handleQuoteOnSalesforce() {
        const quotingTool = this.template.querySelector('c-ri_quoting-tool-side-pane');
        if (quotingTool) {
            quotingTool.launchQuotingTool();
        }
        logInteraction({ actionName: 'Quote On Salesforce', description: 'Quote On Salesforce button clicked.', policyId: this.recordId });
    }

    handleQuoteViaQuoteRush() {
        const createQuoteRushLead = this.template.querySelector('c-create-quote-rush-lead');
        if (createQuoteRushLead) {
            createQuoteRushLead.invoke();
        }
        logInteraction({ actionName: 'Quote Via Quote Rush', description: 'Quote Via Quote Rush button clicked.', policyId: this.recordId });
    }

    get selectedPolicies() {
        return [this.recordId];
    }

    get isRiskStateAvailable() {
        return !!this.riskState;
    }

    get isQuoteViaQuoteRushAvailable() {
        return this.riskState === 'FL' && this.department === 'Personal' && quoteRushVisibility;
    }

    get isQuoteOnSalesforceAvailable() {
        return true;
    }
}
