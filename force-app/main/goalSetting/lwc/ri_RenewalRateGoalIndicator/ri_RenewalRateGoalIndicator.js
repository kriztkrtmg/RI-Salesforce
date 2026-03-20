import { LightningElement, wire } from 'lwc';
import USER_ID from '@salesforce/user/Id';
import getRenewalRateIndicator from '@salesforce/apex/RI_RenewalRateGoalService.getRenewalRateIndicator';

export default class Ri_RenewalRateGoalIndicator extends LightningElement {
    userId = USER_ID;
    _data = null;

    @wire(getRenewalRateIndicator, { userId: '$userId' })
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
        return this._data.actualRenewalRate >= this._data.targetRenewalRate;
    }

    get statusLabel() {
        return this.isOnTrack ? 'On Track' : 'Behind';
    }

    get statusBadgeClass() {
        return this.isOnTrack ? 'gi-badge gi-badge--on-track' : 'gi-badge gi-badge--behind';
    }

    // Bar width = actual / target * 100, capped at 100
    get barWidthPct() {
        const target = this._data ? this._data.targetRenewalRate : 0;
        if (target === 0) return 0;
        return Math.min(100, (this._data.actualRenewalRate / target) * 100);
    }

    get barColor() {
        return this.isOnTrack
            ? 'linear-gradient(90deg, #91db8b, #45c65a)'
            : 'linear-gradient(90deg, #f87171, #ef4444)';
    }

    get barStyle() {
        return `width: ${this.barWidthPct.toFixed(1)}%; background: ${this.barColor};`;
    }

    // Marker sits at the target position on the bar (target / 100 since bar is % based)
    get markerPct() {
        return Math.min(100, this._data ? this._data.targetRenewalRate : 0);
    }

    get markerStyle() {
        return `left: ${this.markerPct.toFixed(1)}%;`;
    }

    // "6% below target" or "2% above target"
    get diffLabel() {
        if (!this._data || this._data.targetRenewalRate === 0) return '—';
        const diff = this._data.actualRenewalRate - this._data.targetRenewalRate;
        return `${Math.abs(diff).toFixed(0)}% ${diff >= 0 ? 'above' : 'below'} target`;
    }

    get actualLabel() {
        return this._data ? `${Math.round(this._data.actualRenewalRate)}%` : '0%';
    }

    get targetLabel() {
        return this._data ? `${Math.round(this._data.targetRenewalRate)}%` : '0%';
    }

    get actualPctLabel() {
        return this._data ? `${Math.round(this._data.actualRenewalRate)}% actual` : '0% actual';
    }

    get targetPctLabel() {
        return this._data ? `${Math.round(this._data.targetRenewalRate)}% target` : '0% target';
    }
}
