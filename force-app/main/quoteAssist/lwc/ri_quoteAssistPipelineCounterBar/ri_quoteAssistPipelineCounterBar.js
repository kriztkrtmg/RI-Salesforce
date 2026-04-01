/**
 * @description Counter Banner for Quote Assist Pipeline
 * @author      Renegade
 * @group       Quote Assist Pipeline
 */
import { LightningElement, api } from 'lwc';

export default class QuoteAssistPipelineCounterBar extends LightningElement {
    @api counterData = {};
    @api approximate = false;

    get suffix() {
        return this.approximate ? '+' : '';
    }

    get totalQuoteRequestsValue() {
        return this.formatCount(this.counterData.totalQuoteRequests);
    }

    get pastDueDateValue() {
        return this.formatCount(this.counterData.pastDueDateCount);
    }

    get unclaimedCountValue() {
        return this.formatCount(this.counterData.unclaimedCount);
    }

    get boundPremiumValue() {
        const premium = this.counterData.boundPremium || 0;
        const formatted =
            typeof premium === 'number'
                ? premium.toLocaleString('en-US')
                : String(premium);
        return premium ? `$${formatted}${this.suffix}` : '$0';
    }

    formatCount(value) {
        const num = value || 0;
        return (
            (typeof num === 'number'
                ? num.toLocaleString('en-US')
                : String(num)) + this.suffix
        );
    }
}
