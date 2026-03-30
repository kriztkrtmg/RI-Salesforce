import { LightningElement, api } from 'lwc';
import USER_ID from '@salesforce/user/Id';
import getRenewalRateIndicator from '@salesforce/apex/RI_RenewalRateGoalService.getRenewalRateIndicator';
import {
    calcBarWidthPct,
    calcAchievedPct,
    buildBarStyle,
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

    connectedCallback() {
        this.loadGoalIndicator();
    }

    loadGoalIndicator() {
        getRenewalRateIndicator({ userId: this.userId })
            .then(data => {
                this._data = data;
            })
            .catch(error => {
                console.error('Failed to load renewal rate goal indicator', error);
            });
    }

    get hasGoal() {
        return this._data && this._data.hasGoal;
    }

    /** Actual renewal rate derived from pipeline counts: renewedCount / expiringCount * 100 */
    get actualRenewalRate() {
        const expiring = Number(this.expiringCount) || 0;
        const renewed = Number(this.renewedCount) || 0;
        if (expiring === 0) return 0;
        return Math.floor((renewed / expiring) * 100);
    }

    get isOnTrack() {
        if (!this._data) return false;
        return this.actualRenewalRate >= this._data.targetRenewalRate;
    }

    get rowClass() {
        return this.isOnTrack ? 'gi-row gi-row--on-track' : 'gi-row gi-row--behind';
    }

    get iconClass() {
        return this.isOnTrack ? 'gi-icon gi-icon--green' : 'gi-icon';
    }

    get labelClass() {
        return this.isOnTrack ? 'gi-label gi-label--green' : 'gi-label';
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
        return this.isOnTrack
            ? buildBarStyle(this.barWidthPct, true)
            : buildAmberBarStyle(this.barWidthPct);
    }

    get achievedPct() {
        return calcAchievedPct(
            this.actualRenewalRate,
            this._data ? this._data.targetRenewalRate : 0
        );
    }

    get achievedPctLabel() {
        return getAchievedLabel(this.achievedPct);
    }

    get actualLabel() {
        return `${Math.floor(this.actualRenewalRate)}%`;
    }

    get targetLabel() {
        return this._data ? `${Math.floor(this._data.targetRenewalRate)}%` : '0%';
    }
}
