import { LightningElement, api } from 'lwc';
import quoteRushVisibility from "@salesforce/customPermission/RNG_Quoterush_Visibility";
import { logInteraction } from 'c/ri_PolicyPipelineUtils';

export default class Ri_PolicyPipelineMarketAccess extends LightningElement {
    @api recordId;
    @api actionRow;
    _yesCount = 0;
    _totalCount = 0;
    isLoading = true;

    get isRaterAvailable() {
        return true;
    }

    get isRiskStateAvailable() {
        return !!this.actionRow.VRNA__Policy_Issuing_State_picklist__c;
    }

    get isQuoteViaQuoteRushAvailable() {
        return this.actionRow.VRNA__Policy_Issuing_State_picklist__c === 'FL' && this.actionRow.VRNA__Department__c === 'Personal' && quoteRushVisibility;
    }

    get isQuoteOnSalesforceAvailable() {
        return !!this._yesCount;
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

    handleRaterCountFound(event) {
        event.stopPropagation();
        this._yesCount = event.detail.yesCount;
        this._totalCount = event.detail.totalCount;
        this.isLoading = false;
    }
}