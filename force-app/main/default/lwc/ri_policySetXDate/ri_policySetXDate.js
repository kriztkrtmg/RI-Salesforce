import { LightningElement, api, track } from 'lwc';

export default class Ri_policySetXDate extends LightningElement {
    @api isLoading = false;
    @api initialNextXDate = null;
    @api isProspective = false;

    @track policyData = {
        nextXDate: null,
        winback: true
    };

    connectedCallback() {
        this.policyData = {
            ...this.policyData,
            nextXDate: this.initialNextXDate
        };
    }

    handleXDateChange(event) {
        this.policyData = { ...this.policyData, nextXDate: event.target.value };
    }

    handleWinbackChange(event) {
        const winback = event.target.checked;
        this.policyData = {
            ...this.policyData,
            winback,
            nextXDate: winback ? this.policyData.nextXDate : null
        };
        if (winback) {
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            setTimeout(() => {
                const body = this.template.querySelector('.body');
                if (body) {
                    body.scrollTop = body.scrollHeight;
                }
            }, 50);
        }
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancelmodal'));
    }

    handleSave() {
        this.dispatchEvent(new CustomEvent('savexdate', {
            detail: {
                nextXDate: this.policyData.nextXDate,
                winback: this.policyData.winback
            }
        }));
    }

    get minDate() {
        const today = new Date();
        const year = today.getFullYear();
        const month = String(today.getMonth() + 1).padStart(2, '0');
        const day = String(today.getDate()).padStart(2, '0');
        return `${year}-${month}-${day}`;
    }

    get winbackTooltipText() {
        return this.isProspective
            ? 'This will mark the policy as Winback opportunity'
            : 'This will create a new Winback prospective policy';
    }

    get isSaveDisabled() {
        if (this.isLoading) return true;
        if (!this.policyData.winback) return true;
        if (!this.policyData.nextXDate) return true;
        const selectedDate = new Date(this.policyData.nextXDate);
        selectedDate.setHours(0, 0, 0, 0);
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        return selectedDate < today;
    }
}
