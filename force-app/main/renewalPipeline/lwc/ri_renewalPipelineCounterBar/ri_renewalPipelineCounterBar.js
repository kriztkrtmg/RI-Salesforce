import { LightningElement, api } from 'lwc';
import getRenewalPipelineCounterData from '@salesforce/apex/RI_RenewalPipelineExtractor.getRenewalPipelineCounterData';

export default class Ri_RenewalPipelineCounterBar extends LightningElement {
    _filters;
    counterData = {};
    loading = true;
    error;

    @api
    get filters() {
        return this._filters;
    }
    set filters(value) {
        this._filters = value;
        if (value) {
            this.loadCounterData();
        }
    }

    async loadCounterData() {
        this.loading = true;
        try {
            const data = await getRenewalPipelineCounterData({ params: this._filters });
            this.counterData = data;
            this.error = null;
        } catch (error) {
            this.error = error;
            this.counterData = this.getDefaultCounterData();
        } finally {
            this.loading = false;
        }
    }

    get counterBarItems() {
        return [
            { 
                label: 'Saved Percentage', 
                value: this.formatPercentage(this.counterData.savedPercentage || 0) 
            },
            { 
                label: 'Total Expiring Policies', 
                value: this.getTotalExpiringPolicies(
                    this.counterData.expiringLobs || 0, 
                    this.counterData.expiringPremium || 0
                ) 
            },
            { 
                label: 'Needs Attention', 
                value: this.counterData.needsAttention || 0 
            },
            { 
                label: 'Late', 
                value: this.counterData.late || 0 
            },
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

    getTotalExpiringPolicies(totalPolicies, totalAmount) {
        return `${totalPolicies}\u00A0\u00A0\u00A0\u00A0\u00A0${this.currencyFormat(Number(totalAmount))}`;
    }

    currencyFormat(value) {
        return '$' + `${value ? value.toLocaleString('en-US') : 0}`;
    }

    formatPercentage(value) {
        return `${value}%`;
    }

    getDefaultCounterData() {
        return {
            savedPercentage: 0,
            expiringLobs: 0,
            expiringPremium: 0,
            needsAttention: 0,
            late: 0,
            renewed: 0,
            lost: 0
        };
    }

    connectedCallback() {
        if (this._filters) {
            this.loadCounterData();
        }
    }
}