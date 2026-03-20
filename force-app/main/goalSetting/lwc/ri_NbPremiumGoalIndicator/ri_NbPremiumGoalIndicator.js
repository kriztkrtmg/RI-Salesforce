import { LightningElement, wire } from 'lwc';
import USER_ID from '@salesforce/user/Id';
import getGoalIndicator from '@salesforce/apex/RI_NbPremiumGoalService.getGoalIndicator';

export default class Ri_NbPremiumGoalIndicator extends LightningElement {
    userId = USER_ID;
    _data = null;

    @wire(getGoalIndicator, { userId: '$userId' })
    wiredGoal({ data }) {
        if (data) {
            this._data = data;
        }
    }

    get hasGoal() {
        return this._data && this._data.hasGoal;
    }

    get isOnTrack() {
        if (!this._data) return false;
        return this._data.actualBoundPremium >= this._data.targetBoundPremium;
    }

    get statusLabel() {
        return this.isOnTrack ? 'On Track' : 'Behind';
    }

    get statusBadgeClass() {
        return this.isOnTrack ? 'gi-badge gi-badge--on-track' : 'gi-badge gi-badge--behind';
    }

    get barWidthPct() {
        const target = this._data ? this._data.targetBoundPremium : 0;
        if (target === 0) {
            return 0;
        }
        return Math.min(100, (this._data.actualBoundPremium / target) * 100);
    }

    get barColor() {
        return this.isOnTrack
            ? 'linear-gradient(90deg, #91db8b, #45c65a)'
            : 'linear-gradient(90deg, #f87171, #ef4444)';
    }

    get barStyle() {
        return `width: ${this.barWidthPct.toFixed(1)}%; background: ${this.barColor};`;
    }

    get pctToTarget() {
        const target = this._data ? this._data.targetBoundPremium : 0;
        if (target === 0) {
            return '—';
        }
        const pct = Math.round((this._data.actualBoundPremium / target) * 100);
        return `${pct}% of target`;
    }

    _fmt(val) {
        if (val >= 1000000) return `$${(val / 1000000).toFixed(1)}M`;
        if (val >= 1000) return `$${(val / 1000).toFixed(1)}K`;
        return `$${Math.round(val)}`;
    }

    get actualLabel() {
        return this._data ? this._fmt(this._data.actualBoundPremium) : '$0';
    }

    get targetLabel() {
        return this._data ? this._fmt(this._data.targetBoundPremium) : '$0';
    }

    get monthLabel() {
        const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
        return months[new Date().getMonth()];
    }

    get actualPctLabel() {
        return `${Math.round(this.barWidthPct)}% actual`;
    }

    get targetPctLabel() {
        return '100% target';
    }
}
