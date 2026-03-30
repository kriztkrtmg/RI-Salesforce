import { LightningElement, wire } from 'lwc';
import USER_ID from '@salesforce/user/Id';
import getGoalIndicator from '@salesforce/apex/RI_NbPremiumGoalService.getGoalIndicator';
import {
    formatPremium,
    getMonthLabel,
    calcBarWidthPct,
    calcAchievedPct,
    buildBarStyle,
    buildAmberBarStyle,
    getAchievedLabel,
    getStatusLabel,
    getStatusBadgeClass
} from 'c/goalUtils';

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

    get rowClass() {
        return this.isOnTrack ? 'gi-row gi-row--on-track' : 'gi-row gi-row--behind';
    }

    get iconClass() {
        return this.isOnTrack ? 'gi-icon gi-icon--green' : 'gi-icon gi-icon--amber';
    }

    get labelClass() {
        return this.isOnTrack ? 'gi-label gi-label--green' : 'gi-label gi-label--amber';
    }

    get statusLabel() {
        return getStatusLabel(this.isOnTrack);
    }

    get statusBadgeClass() {
        return getStatusBadgeClass(this.isOnTrack);
    }

    get barWidthPct() {
        return calcBarWidthPct(
            this._data ? this._data.actualBoundPremium : 0,
            this._data ? this._data.targetBoundPremium : 0
        );
    }

    get barStyle() {
        return this.isOnTrack
            ? buildBarStyle(this.barWidthPct, true)
            : buildAmberBarStyle(this.barWidthPct);
    }

    get achievedPct() {
        return calcAchievedPct(
            this._data ? this._data.actualBoundPremium : 0,
            this._data ? this._data.targetBoundPremium : 0
        );
    }

    get achievedPctLabel() {
        return getAchievedLabel(this.achievedPct);
    }

    get actualLabel() {
        return this._data ? formatPremium(this._data.actualBoundPremium) : '$0';
    }

    get targetLabel() {
        return this._data ? formatPremium(this._data.targetBoundPremium) : '$0';
    }

    get monthLabel() {
        return getMonthLabel();
    }
}
