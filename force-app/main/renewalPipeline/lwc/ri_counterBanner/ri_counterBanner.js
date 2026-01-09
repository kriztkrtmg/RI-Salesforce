/**
 * @description       : Counter Banner for Renewal Pipeline
 * @author            : Renegade
 * @group             : Renewal Pipeline
 * @last modified on  : 01-09-2026
 * @last modified by  : Renegade
 **/
import { LightningElement, api } from 'lwc';

export default class Ri_counterBanner extends LightningElement {
    @api counterData = {};

    get counterCards() {
        return [
            { 
                label: 'Expiring Policies', 
                value: this.counterData.expiringLobs || 0,
                icon: 'utility:real_time',
                type: 'expiring'
            },
            { 
                label: 'Renewed Policies', 
                value: this.counterData.renewed || 0,
                icon: 'utility:shield',
                type: 'renewed'
            },
            { 
                label: 'Pending Renewals', 
                value: this.counterData.needsAttention || 0,
                icon: 'utility:replace',
                type: 'pending'
            },
            { 
                label: 'Lost Policies', 
                value: this.counterData.lost || 0,
                icon: 'utility:delete',
                type: 'lost'
            },
        ];
    }
}
