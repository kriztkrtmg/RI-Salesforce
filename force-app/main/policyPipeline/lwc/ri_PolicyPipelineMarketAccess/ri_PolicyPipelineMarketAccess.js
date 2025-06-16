import { LightningElement, api } from 'lwc';
import quoteRushVisibility from "@salesforce/customPermission/RNG_Quoterush_Visibility";

export default class Ri_PolicyPipelineMarketAccess extends LightningElement {
    @api recordId;
    @api actionRow;
    _raterCount = 0;

    get isRaterAvailable() {
        return true;
    }

    get isQuoteViaQuoteRushAvailable() {
        return this.actionRow.VRNA__State_txt__c === 'FL' && this.actionRow.VRNA__Department__c === 'Personal' && quoteRushVisibility;
    }

    get isQuoteViaSalesforceAvailable() {
        return this._raterCount > 0;
    }

    handleRaterAvailableFound(event) {
        event.stopPropagation();
        this._raterCount = event.detail.count;
    }
}