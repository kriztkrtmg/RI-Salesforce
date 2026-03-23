import { LightningElement, api, wire } from 'lwc';
import USER_ID from '@salesforce/user/Id';
import getRenewalRateIndicator from '@salesforce/apex/RI_RenewalRateGoalService.getRenewalRateIndicator';
import {
    calcBarWidthPct,
    buildAmberBarStyle,
    getAchievedLabel,
    getStatusLabel,
    getStatusBadgeClass
} from 'c/goalUtils';

export default class Ri_RenewalRateGoalIndicator extends LightningElement {
    userId = USER_ID;
    _data = null;

    /** Renewed Policies count passed in from the pipeline counter banner */
    @api renewedCount = 0;
    /** Expiring Policies count (renewed + pending + lost) passed in from the pipeline counter banner */
    @api expiringCount = 0;

    @wire(getRenewalRateIndicator, { userId: '$userId' })
    wiredGoal({ data }) {
        if (data) {
            this._data = data;
        }
    }

    get hasGoal() {
        return this._data && this._data.hasGoal;
    }

    /** Actual renewal rate derived from pipeline counts: renewedCount / expiringCount * 100 */
    get actualRenewalRate() {
        const expiring = Number(this.expiringCount) || 0;
        const renewed = Number(this.renewedCount) || 0;
        if (expiring === 0) return 0;
        return parseFloat(((renewed / expiring) * 100).toFixed(1));
    }

    get isOnTrack() {
        if (!this._data) return false;
        return this.actualRenewalRate >= this._data.targetRenewalRate;
    }

    get statusLabel() {
        return getStatusLabel(this.isOnTrack);
    }

    get statusBadgeClass() {
        return getStatusBadgeClass(this.isOnTrack);
    }

    get barWidthPct() {
        return calcBarWidthPct(
            this.actualRenewalRate,
            this._data ? this._data.targetRenewalRate : 0
        );
    }

    get barStyle() {
        return buildAmberBarStyle(this.barWidthPct);
    }

    get achievedPctLabel() {
        return getAchievedLabel(this.barWidthPct);
    }

    get actualLabel() {
        return `${Math.round(this.actualRenewalRate)}%`;
    }

    get targetLabel() {
        return this._data ? `${Math.round(this._data.targetRenewalRate)}%` : '0%';
    }
}
