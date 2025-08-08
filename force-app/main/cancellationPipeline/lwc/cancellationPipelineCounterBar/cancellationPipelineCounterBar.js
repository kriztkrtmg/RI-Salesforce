/**
 * @description       : 
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 08-04-2025
 * @last modified by  : Sumee
**/
import { LightningElement, api } from 'lwc';

export default class CancellationPipelineCounterBar extends LightningElement {
    @api counterData = {};

    get counterBarItems() {
        return [
            { 
                label: 'Saved Percentage', 
                value: this.formatPercentage(this.counterData.savedPercentage || 0) 
            },
            { 
                label: 'Saved Policy Count',
                value: this.counterData.savedPolicyCount || 0
            },
            { 
                label: 'Saved Premium Total',
                value: this.currencyFormat(Number(this.counterData.savedPremiumTotal))
            },
            { 
                label: 'Pending Cancellation', 
                value: this.counterData.pendingCancellationPolicyCount || 0 
            },
            { 
                label: 'Lost Policy Count', 
                value: this.counterData.lostPolicyCount || 0 
            },
            { 
                label: 'Lost Premium Total', 
                value: this.currencyFormat(Number(this.counterData.lostPremiumTotal))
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