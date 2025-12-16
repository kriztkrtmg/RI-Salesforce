import { LightningElement, api } from 'lwc';

export default class Ri_RenewalPipelineCounterBar extends LightningElement {
    @api counterData = {};

    get counterBarItems() {
        return [
            { 
                label: 'Saved Percentage', 
                value: this.formatPercentage(this.counterData.savedPercentage || 0) 
            },
            { 
                label: 'Total Expiring Policies',
                value: this.counterData.expiringLobs || 0,
                value2: this.currencyFormat(Number(this.counterData.expiringPremium))
            },
            // { 
            //     label: 'Needs Attention', 
            //     value: this.counterData.needsAttention || 0 
            // },
            // { 
            //     label: 'Late', 
            //     value: this.counterData.late || 0 
            // },
            { 
                label: 'Renewed', 
                value: this.counterData.renewed || 0 
            },
            { 
                label: 'Lost', 
                value: this.counterData.lost || 0 
            },
        ];
    }

    currencyFormat(value) {
        return '$' + `${value ? value.toLocaleString('en-US') : 0}`;
    }

    formatPercentage(value) {
        return `${value}%`;
    }
}