import { LightningElement, wire } from 'lwc';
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
        return getStatusLabel(this.isOnTrack);
    }

    get statusBadgeClass() {
        return getStatusBadgeClass(this.isOnTrack);
    }

    get barWidthPct() {
        return calcBarWidthPct(
            this._data ? this._data.actualRenewalRate : 0,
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
        return this._data ? `${Math.round(this._data.actualRenewalRate)}%` : '0%';
    }

    get targetLabel() {
        return this._data ? `${Math.round(this._data.targetRenewalRate)}%` : '0%';
    }
}
