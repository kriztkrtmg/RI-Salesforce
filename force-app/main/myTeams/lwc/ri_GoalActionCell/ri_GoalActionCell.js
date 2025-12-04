import { LightningElement, api } from 'lwc';

export default class Ri_GoalActionCell extends LightningElement {
    @api agencyMemberId;
    @api hasGoal;

    handleSetGoals() {
        this.dispatchEvent(new CustomEvent('setgoals', {
            detail: {
                agencyMemberId: this.agencyMemberId
            },
            bubbles: true,
            composed: true
        }));
    }
}