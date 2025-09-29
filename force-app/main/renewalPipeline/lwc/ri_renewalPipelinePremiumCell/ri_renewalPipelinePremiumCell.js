import { LightningElement, api } from 'lwc';

export default class Ri_RenewalPipelinePremiumCell extends LightningElement {
    @api premiumAmount;
    @api premiumChange;
    @api changeClass;
    @api premiumAmountClass;

    get changeStyle() {
        if (this.changeClass === 'positive') {
            return 'color: #ba0517;';
        }
        if (this.changeClass === 'negative') {
            return 'color: #2e844a;';
        }
        return 'color: #706e6b;';
    }

    get changeClassString() {
        const base = 'premium-change';
        const variant = this.changeClass ? this.changeClass : 'neutral';
        return `${base} ${variant}`;
    }

    get premiumAmountClassString() {
        const base = 'premium-amount';
        return this.premiumAmountClass ? `${base} ${this.premiumAmountClass}` : base;
    }
}
