import { LightningElement, api } from 'lwc';

export default class Ri_RenewalPipelineCounterBar extends LightningElement {
    @api counterData = {};

    get counterBarItems() {
        return [
            { 
                label: 'Expiring Policies', 
                value: this.counterData.expiringLobs || 0,
                icon: 'utility:clock',
                type: 'expiring'
            },
            { 
                label: 'Renewed Policies', 
                value: this.counterData.renewed || 0,
                icon: 'utility:success',
                type: 'renewed'
            },
            { 
                label: 'Pending Renewals', 
                value: this.counterData.needsAttention || 0,
                icon: 'utility:warning',
                type: 'pending'
            },
            { 
                label: 'Lost Policies', 
                value: this.counterData.lost || 0,
                icon: 'utility:close',
                type: 'lost'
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