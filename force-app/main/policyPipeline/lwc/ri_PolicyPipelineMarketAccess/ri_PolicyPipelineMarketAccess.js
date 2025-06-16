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

    get isQuoteViaSalesforceAvailable() {
        return Boolean(this._yesCount);
    }

    get showNoCarriersMessage() {
        return !Boolean(this._totalCount);
    }

    //this is for the table to be shown by default
    get showTableByDefault() {
        return true;
    }
    
    handleRaterCountFound(event) {
        event.stopPropagation();
        this._yesCount = event.detail.yesCount;
        this._totalCount = event.detail.totalCount;
    }
}