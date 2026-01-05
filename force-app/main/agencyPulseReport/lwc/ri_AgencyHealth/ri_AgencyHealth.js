import { LightningElement, api } from 'lwc';

export default class RiAgencyHealth extends LightningElement {

    recordData = {};

    @api
    get agencyHealthData() {
        console.log('Agency Health Data', this.recordData);
        return this.recordData;
    }

    set agencyHealthData(value) {
        console.log('Agency Health Data value', value);
        if (value) {
            this.recordData = {
                newPolicies: value?.New_Policies_Count__c ?? 0,
                newPoliciesFormatted: this.formatNumber(value?.New_Policies_Count__c ?? 0),
                totalPolicies: value?.Total_Active_Policies__c ?? 0,
                totalPoliciesFormatted: this.formatNumber(value?.Total_Active_Policies__c ?? 0),
                cancelledPolicies: value?.Cancelled_Policies__c ?? 0,
                cancelledPoliciesFormatted: this.formatNumber(value?.Cancelled_Policies__c ?? 0),
                totalCustomers: value?.Total_Customers__c ?? 0,
                totalCustomersFormatted: this.formatNumber(value?.Total_Customers__c ?? 0),
                newCustomers: value?.New_Customers_Count__c ?? 0,
                newCustomersFormatted: this.formatNumber(value?.New_Customers_Count__c ?? 0),
                lostCustomers: value?.Lost_Customers_Count__c ?? 0,
                lostCustomersFormatted: this.formatNumber(value?.Lost_Customers_Count__c ?? 0),
                totalPremium: value?.Total_Premium__c ?? 0,
                totalPremiumFormatted: this.formatCurrency(value?.Total_Premium__c ?? 0),
                personalPremium: value?.Personal_Premium__c ?? 0,
                personalPremiumFormatted: this.formatCurrency(value?.Personal_Premium__c ?? 0),
                commercialPremium: value?.Commercial_Premium__c ?? 0,
                commercialPremiumFormatted: this.formatCurrency(value?.Commercial_Premium__c ?? 0),
                benefitsPremium: value?.Benefits_Premium__c ?? 0,
                benefitsPremiumFormatted: this.formatCurrency(value?.Benefits_Premium__c ?? 0),
                truckingPremium: value?.Trucking_Premium__c ?? 0,
                truckingPremiumFormatted: this.formatCurrency(value?.Trucking_Premium__c ?? 0),
                personalSplit: value?.Personal_Split_Percentage__c ?? 0,
                personalSplitFormatted: this.formatPercentage(value?.Personal_Split_Percentage__c ?? 0),
                commercialSplit: value?.Commercial_Split_Percentage__c ?? 0,
                commercialSplitFormatted: this.formatPercentage(value?.Commercial_Split_Percentage__c ?? 0),
                benefitsSplit: value?.Benefits_Split_Percentage__c ?? 0,
                benefitsSplitFormatted: this.formatPercentage(value?.Benefits_Split_Percentage__c ?? 0),
                truckingSplit: value?.Trucking_Split_Percentage__c ?? 0,
                truckingSplitFormatted: this.formatPercentage(value?.Trucking_Split_Percentage__c ?? 0),
            }
            console.log('Agency Health Data recordData', this.recordData);
        }
    }

    formatNumber(value) {
        if (!value) return '0';
        return new Intl.NumberFormat('en-US').format(value);
    }

    formatCurrency(value) {
        if (!value) return '$0';
        return new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD', minimumFractionDigits: 0 }).format(value);
    }

    formatPercentage(value) {
        if (!value) return '0%';
        return `${value.toFixed(2)}%`;
    }
    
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