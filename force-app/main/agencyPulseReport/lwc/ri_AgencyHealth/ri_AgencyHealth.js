import { LightningElement, api } from 'lwc';

export default class RiAgencyHealth extends LightningElement {
    @api agencyHealthData;
    
    get showBenefitsSplit() {
        return this.agencyHealthData && 
               this.agencyHealthData.benefitsSplit != null && 
               this.agencyHealthData.benefitsSplit !== undefined &&
               this.agencyHealthData.benefitsSplit > 0 &&
               this.agencyHealthData.benefitsSplitFormatted;
    }
    
    get showTruckingSplit() {
        return this.agencyHealthData && 
               this.agencyHealthData.truckingSplit != null && 
               this.agencyHealthData.truckingSplit !== undefined &&
               this.agencyHealthData.truckingSplit > 0 &&
               this.agencyHealthData.truckingSplitFormatted;
    }
    
    get showBenefitsPremium() {
        return this.agencyHealthData && 
               this.agencyHealthData.benefitsPremium && 
               this.agencyHealthData.benefitsPremium > 0;
    }
    
    get showTruckingPremium() {
        return this.agencyHealthData && 
               this.agencyHealthData.truckingPremium && 
               this.agencyHealthData.truckingPremium > 0;
    }
    
    get lobDistributionCount() {
        let count = 0;
        if (this.agencyHealthData && this.agencyHealthData.personalSplitFormatted) count++;
        if (this.agencyHealthData && this.agencyHealthData.commercialSplitFormatted) count++;
        if (this.showBenefitsSplit) count++;
        if (this.showTruckingSplit) count++;
        return count;
    }
    
    get lobColumnClass() {
        const count = this.lobDistributionCount;
        if (count === 2 || count === 4) {
            return 'slds-size_1-of-2';
        } else if (count === 3) {
            return 'slds-size_1-of-3';
        }
        return 'slds-size_1-of-2';
    }
    
    get premiumCount() {
        let count = 0;
        if (this.agencyHealthData && this.agencyHealthData.totalPremiumFormatted) count++;
        if (this.agencyHealthData && this.agencyHealthData.personalPremium && this.agencyHealthData.personalPremium > 0) count++;
        if (this.agencyHealthData && this.agencyHealthData.commercialPremium && this.agencyHealthData.commercialPremium > 0) count++;
        if (this.showBenefitsPremium) count++;
        if (this.showTruckingPremium) count++;
        return count;
    }
    
    get premiumColumnClass() {
        const count = this.premiumCount;
        if (count === 1) {
            return 'slds-size_1-of-1';
        } else if (count === 2 || count === 4 || count === 5) {
            return 'slds-size_1-of-2';
        } else if (count === 3) {
            return 'slds-size_1-of-3';
        }
        return 'slds-size_1-of-2';
    }
}