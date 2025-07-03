import { LightningElement, api } from 'lwc';

export default class Ri_PolicyPipelineCounterBar extends LightningElement {
    @api totalOpportunities;

    get counterBarItems() {
        const tagCounts = (this.totalOpportunities && this.totalOpportunities.tagCounts) || {};
        return [
            { 
                label: 'Total Opportunities', 
                value: this.totalOpportunities?.totalOpportunities || 0,
                value2: this.currencyFormat(this.totalOpportunities?.totalPremium || 0)
            },
            { 
                label: 'Fresh',
                value: tagCounts['Fresh'] || 0
            },
            { 
                label: 'Cross-sell', 
                value: tagCounts['Cross-sell'] || 0 
            },
            { 
                label: 'Follow-up', 
                value: tagCounts['Follow-up'] || 0 
            },
            { 
                label: 'Win-back', 
                value: tagCounts['Win-back'] || 0 
            },
            { 
                label: 'Late', 
                value: tagCounts['Late'] || 0 
            },
        ];
    }

    currencyFormat(value) {
        return '$' + `${value ? value.toLocaleString('en-US') : 0}`;
    }
} 