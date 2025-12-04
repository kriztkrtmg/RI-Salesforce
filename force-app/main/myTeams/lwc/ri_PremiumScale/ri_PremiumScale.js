import { LightningElement, api } from 'lwc';

export default class Ri_PremiumScale extends LightningElement {
    @api acquiredPremium;
    @api targetPremium;
    @api hasGoal;

    get shouldShowPremiumScale() {
        // Only show if hasGoal is true
        return this.hasGoal === true || this.hasGoal === 'true';
    }

    get acquiredPremiumFormatted() {
        return Number(this.acquiredPremium || 0).toLocaleString();
        // return this.formatToK(this.acquiredPremium);
    }
    
    get targetPremiumFormatted() {
        return Number(this.targetPremium || 0).toLocaleString();
        // return this.formatToK(this.targetPremium);
    }
    
    get progressBarStyle() {
        const percentage = this.progressPercentageCapped;
        // Hard color stop at percentage point - no fade
        return `background: linear-gradient(90deg, #2e93e3 0%, #2e93e3 ${percentage}%, #93c5fd ${percentage}%, #93c5fd 100%)`;
        // return `width: ${this.progressPercentageCapped}%`;
    }

    get progressPercentage() {
        const acquired = Number(this.acquiredPremium) || 0;
        const target = Number(this.targetPremium);

        const percentage = (acquired / target) * 100;
        // const percentage = (target / acquired) * 100;
        return Math.round(percentage * 100) / 100;
    }

    get progressPercentageFormatted() {
        return `${this.progressPercentage}%`;
    }

    get progressPercentageCapped() {
        return Math.min(this.progressPercentage, 100);
    }

    // formatToK(value) {
    //     const num = Number(value) || 0;
        
    //     if (num >= 1000) {
    //         const kValue = num / 1000;
    //         // Round to 1 decimal place
    //         const rounded = Math.round(kValue * 10) / 10;
    //         // Remove .0 if whole number (32.0 → 32, but keep 12.5)
    //         const formatted = rounded % 1 === 0 ? rounded.toFixed(0) : rounded.toFixed(1);
    //         return `$${formatted}K`;
    //     }
        
    //     return `$${num.toLocaleString()}`;
    // }


}