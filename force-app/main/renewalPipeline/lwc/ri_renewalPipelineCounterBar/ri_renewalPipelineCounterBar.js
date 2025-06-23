import { LightningElement } from 'lwc';

export default class Ri_RenewalPipelineCounterBar extends LightningElement {
    counterBarItems = [
        { label: 'Saved Percentage', value: '85%' },
        { label: 'Total Expiring Policies', value: this.getTotalExpiringPolicies(101, '1000200') },
        { label: 'Needs Attention', value: 100 },
        { label: 'Late', value: 100 },
        { label: 'Renewed', value: 13400 },
        { label: 'Lost', value: 100 },
    ];

    getTotalExpiringPolicies(totalPolicies, totalAmount ){
        return `${totalPolicies}\u00A0\u00A0\u00A0\u00A0\u00A0\ ${this.currencyFormat(Number(totalAmount))}`;
    }

    currencyFormat(value) {
        return '$' + `${value ? value.toLocaleString('en-US') : 0}`;
    }


}