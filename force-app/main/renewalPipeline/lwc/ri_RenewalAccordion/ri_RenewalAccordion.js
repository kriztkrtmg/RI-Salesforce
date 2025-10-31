import { api, LightningElement } from 'lwc';

export default class Ri_RenewalAccordion extends LightningElement {
    @api dueToday;
    @api futureDue;
    @api overDue;

    openDueToday = true;
    openFutureDue = false;
    openOverDue = false;

    get dueTodayLength() {
        return this.dueToday.length;
    }

    get futureDueLength() {
        return this.futureDue.length;
    }

    get overDueLength() {
        return this.overDue.length;
    }
}