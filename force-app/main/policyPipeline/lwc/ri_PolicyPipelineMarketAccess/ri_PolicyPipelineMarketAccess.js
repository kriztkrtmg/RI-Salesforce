import { LightningElement, api, track } from 'lwc';
import quoteRushVisibility from "@salesforce/customPermission/RNG_Quoterush_Visibility";
import { logInteraction } from 'c/ri_PolicyPipelineUtils';
import getSlugToPolicyTypeMap from '@salesforce/apex/Ri_BrizaController.getSlugToPolicyTypeMap';

export default class Ri_PolicyPipelineMarketAccess extends LightningElement {
    @api recordId;
    @api actionRow;
    @api source = 'policyPipeline';
    @track _yesCount = 0;
    @track _totalCount = 0;
    @track isLoading = true;
    @track showSubmitToUnderwritersModal = false;

    connectedCallback() {
        this.getPolicyMap();
    }

    async getPolicyMap() {
        try {
            this._POLICY_TYPE = await getSlugToPolicyTypeMap();
        } catch (error) {
            console.error('Error fetching slug to policy type map:', error);
            this._POLICY_TYPE = {};
        }
    }

    get shouldShowUnderwriterSubmission() {
        // return this.actionRow?.VRNA__Department__c === 'Trucking' && this.source === 'policyPipeline';
        return false; // currently disabled in production
    }

    get isBrizaAvailable() {
        const row = this.actionRow;
        if (!row) return false;
        return row.VRNA__Department__c === 'Commercial' && this._POLICY_TYPE && Object.values(this._POLICY_TYPE).includes(row.VRNA__Policy_Type__c);
    }

    get isRaterAvailable() {
        return true;
    }

    get isRiskStateAvailable() {
        return !!(this.actionRow && this.actionRow.VRNA__Policy_Issuing_State_picklist__c);
    }

    get isQuoteViaQuoteRushAvailable() {
        const row = this.actionRow;
        if (!row) return false;
        return row.VRNA__Policy_Issuing_State_picklist__c === 'FL' && row.VRNA__Department__c === 'Personal' && quoteRushVisibility;
    }

    get isQuoteOnSalesforceAvailable() {
        return !this.isBrizaAvailable && !!this._yesCount;
    }

    get showNoCarriersMessage() {
        return !this._totalCount;
    }

    //this is to hide the get quote banner in the quoting tool side pane
    get hideGetQuoteBanner() {
        return true;
    }

    //this is for the table to be shown by default
    get showTableByDefault() {
        return true;
    }

    /** Called by policy header when landing with openQuoting state (e.g. from cross-sell Start Quoting). */
    @api
    autoLaunchQuotingTool() {
        this.handleQuoteOnSalesforce();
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

    handleSubmitToUnderwriters() {
        this.showSubmitToUnderwritersModal = true;
        logInteraction({ actionName: 'Submit to Underwriters', description: 'Submit to Underwriters button clicked.', policyId: this.recordId });
    }

    handleUnderwriterSubmissionCompleted() {
        this.dispatchEvent(new CustomEvent('closemodal', {detail: {refresh: true}, bubbles: true, composed: true}));
        this.handleUnderwriterSubmissionModalClose();
    }

    handleUnderwriterSubmissionModalClose() {
        this.showSubmitToUnderwritersModal = false;
    }

    handleRaterCountFound(event) {
        event.stopPropagation();
        this._yesCount = event.detail.yesCount;
        this._totalCount = event.detail.totalCount;
        this.isLoading = false;
    }
}