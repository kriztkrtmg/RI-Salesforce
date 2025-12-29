import { LightningElement, api } from 'lwc';

export default class RiPeerBenchmarks extends LightningElement {
    @api peerBenchmarksData;
    
    get peerBenchmarkItems() {
        if (!this.peerBenchmarksData) return [];
        
        const data = this.peerBenchmarksData;
        const items = [];
        
        // Policies Per Customer
        const policiesPerCust = data.policiesPerCustomer || 0;
        const policiesBenchmark = data.benchmarkPoliciesPerCustomer || 0;
        const isPoliciesAbove = policiesPerCust >= policiesBenchmark;
        items.push({
            key: 'policiesPerCustomer',
            title: 'Policies Per Customer',
            currentValue: policiesPerCust.toFixed(2),
            benchmarkValue: policiesBenchmark.toFixed(2),
            status: isPoliciesAbove ? 'ABOVE' : 'BELOW',
            statusClass: isPoliciesAbove ? 'slds-badge slds-badge_success' : 'slds-badge slds-badge_warning',
            isAbove: isPoliciesAbove,
            description: 'Average number of policies in force for each customer'
        });
        
        // Premium Per Customer
        const premiumPerCust = data.premiumPerCustomer || 0;
        const premiumBenchmark = data.benchmarkPremiumPerCustomer || 0;
        const isPremiumAbove = premiumPerCust >= premiumBenchmark;
        items.push({
            key: 'premiumPerCustomer',
            title: 'Premium Per Customer',
            currentValue: this.formatCurrency(premiumPerCust),
            benchmarkValue: this.formatCurrency(premiumBenchmark),
            status: isPremiumAbove ? 'ABOVE' : 'BELOW',
            statusClass: isPremiumAbove ? 'slds-badge slds-badge_success' : 'slds-badge slds-badge_warning',
            isAbove: isPremiumAbove,
            description: 'Average PIF premium for each customer'
        });
        
        // Personal/Commercial Split
        const split = data.personalCommercialSplit || '0/0';
        const splitBenchmark = data.benchmarkPersonalCommercialSplit || '80.9/19.1';
        const personalPercent = parseFloat(split.split('/')[0]) || 0;
        const benchmarkPersonal = parseFloat(splitBenchmark.split('/')[0]) || 0;
        const isSplitAbove = personalPercent >= benchmarkPersonal;
        items.push({
            key: 'personalCommercialSplit',
            title: 'Personal / Commercial Split',
            currentValue: split,
            benchmarkValue: splitBenchmark,
            status: isSplitAbove ? 'ABOVE' : 'BELOW',
            statusClass: isSplitAbove ? 'slds-badge slds-badge_success' : 'slds-badge slds-badge_warning',
            isAbove: isSplitAbove,
            description: 'The ratio of personal and commercial policies based on premium. A ratio of 50/50 indicates a balanced book'
        });
        
        // Customer Longevity
        const longevity = data.customerLongevity || 0;
        const longevityBenchmark = data.benchmarkLongevity || 0;
        const isLongevityAbove = longevity >= longevityBenchmark;
        items.push({
            key: 'customerLongevity',
            title: 'Customer Longevity',
            currentValue: longevity.toFixed(2),
            benchmarkValue: longevityBenchmark.toFixed(2),
            status: isLongevityAbove ? 'ABOVE' : 'BELOW',
            statusClass: isLongevityAbove ? 'slds-badge slds-badge_success' : 'slds-badge slds-badge_warning',
            isAbove: isLongevityAbove,
            description: 'Average time (years) that a customer has been with your agency'
        });
        
        return items;
    }
    
    formatCurrency(value) {
        if (!value) return '$0';
        return new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD', minimumFractionDigits: 0 }).format(value);
    }
}