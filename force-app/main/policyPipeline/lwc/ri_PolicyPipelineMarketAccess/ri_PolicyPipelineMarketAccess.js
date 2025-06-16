import { LightningElement, api } from 'lwc';
import quoteRushVisibility from "@salesforce/customPermission/RNG_Quoterush_Visibility";

export default class Ri_PolicyPipelineMarketAccess extends LightningElement {
    @api recordId;
    @api actionRow;
    _yesCount = 0;
    _totalCount = 0;

    get isRaterAvailable() {
        return true;
    }

    get isQuoteViaQuoteRushAvailable() {
        return this.actionRow.VRNA__State_txt__c === 'FL' && this.actionRow.VRNA__Department__c === 'Personal' && quoteRushVisibility;
    }

    get isQuoteOnSalesforceAvailable() {
        return Boolean(this._yesCount);
    }

    get showNoCarriersMessage() {
        return !Boolean(this._totalCount);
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
    }

    handleQuoteViaQuoteRush() {
        const createQuoteRushLead = this.template.querySelector('c-create-quote-rush-lead');
        if (createQuoteRushLead) {
            createQuoteRushLead.invoke();
        }
    }

    handleRaterCountFound(event) {
        event.stopPropagation();
        this._yesCount = event.detail.yesCount;
        this._totalCount = event.detail.totalCount;
    }
}