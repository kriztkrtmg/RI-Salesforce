import { api, LightningElement } from 'lwc';

export default class Ri_RenewalAccordion extends LightningElement {
    @api dueToday;
    @api futureDue;
    @api overDue;
    @api totalDueTodayPages;
    @api totalFutureDuePages;
    @api totalOverDuePages;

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

    // We have toggleDueTodayIconClass in html. This is for changing icon
    get toggleDueTodayIconClass() {
        return this.handleToggleIcon(this.openDueToday);
    }

    get toggleOverDueIconClass() {
        return this.handleToggleIcon(this.openOverDue);
    }
    
    get toggleFutureDueIconClass() {
        return this.handleToggleIcon(this.openFutureDue);
    }

    handleToggleIcon(toggleFlag){
        if (toggleFlag) {
            return 'utility:up';
        } else {
            return 'utility:down';
        }
    }

    handleToggleDueToday() {
        this.openDueToday = !this.openDueToday;
        if (this.openDueToday) {
            this.openFutureDue = false;
            this.openOverDue = false;
        }
    }

    handleToggleFutureDue() {
        this.openFutureDue = !this.openFutureDue;
        if (this.openFutureDue) {
            this.openDueToday = false;
            this.openOverDue = false;
        }
    }
    
    handleToggleOverDue() {
        this.openOverDue = !this.openOverDue;
        if (this.openOverDue) {
            this.openDueToday = false;
            this.openFutureDue = false;
        }
    }
}