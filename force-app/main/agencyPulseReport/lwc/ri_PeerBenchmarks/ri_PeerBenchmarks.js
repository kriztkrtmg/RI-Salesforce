import { LightningElement, api } from 'lwc';

export default class RiPeerBenchmarks extends LightningElement {
    
    peerBenchmarkItems = [];
    snapShotMonth = ''; // Store the month String.

    @api
    set peerBenchmarksData(value) {
        if (value) {
            this.snapShotMonth = this.extractMonthFromDate(value.Snapshot_Date__c);
            // Calculate personal/commercial split percentages properly
            const personalCommercialSplit = this.calculatePersonalCommercialSplit(value);

            const policiesPerCustomer = value.Policies_Per_Customer__c || 0;
            const premiumPerCustomer = value.Premium_Per_Customer__c || 0;
            const customerLongevity = value.Customer_Longevity__c || 0;

            this.peerBenchmarkItems = [
                this.buildPoliciesPerCustomerItem(policiesPerCustomer),
                this.buildPremiumPerCustomerItem(premiumPerCustomer),
                this.buildPersonalCommercialSplitItem(personalCommercialSplit),
                this.buildCustomerLongevityItem(customerLongevity)
            ]
        }
    }

    get peerBenchmarksData() {
        return this.peerBenchmarkItems;
    }

    extractMonthFromDate(dateString) {
        const date = new Date(dateString);
        const monthNames = [
            'January', 'February', 'March', 'April', 'May', 'June',
            'July', 'August', 'September', 'October', 'November', 'December'
        ];
        return monthNames[date.getMonth()];
    }

    get snapShotMonth() {
        return this.snapShotMonth;
    }


    /**
     * Calculate personal/commercial split based on premium percentages
     */
    calculatePersonalCommercialSplit(value) {
        const totalPremium = value.Total_Annualized_Premium__c || 0;
        const personalPremium = value.Personal_Premium__c || 0;
        const commercialPremium = value.Commercial_Premium__c || 0;

        if (totalPremium === 0) {
            return '0/0';
        }

        const personalPremiumPercent = totalPremium > 0 ? (personalPremium / totalPremium) * 100 : 0;
        const commercialPremiumPercent = totalPremium > 0 ? (commercialPremium / totalPremium) * 100 : 0;

        const personalFormatted = personalPremiumPercent % 1 === 0 ? personalPremiumPercent.toFixed(0) : personalPremiumPercent.toFixed(1);
        const commercialFormatted = commercialPremiumPercent.toFixed(2);

        return `${personalFormatted}/${commercialFormatted}`;
    }

    /**
     * Build Policies Per Customer benchmark item
     */
    buildPoliciesPerCustomerItem(value) {
        const benchMark = 1.64;
        const isAbove = value >= benchMark;
        return {
            key: 'policiesPerCustomer',
            title: 'Policies Per Customer',
            currentValue: value.toFixed(2),
            benchmarkValue: benchMark.toFixed(2),
            status: isAbove ? 'ABOVE' : 'BELOW',
            statusClass: isAbove ? 'status-badge status-badge-success' : 'status-badge status-badge-warning',
            arrowClass: isAbove ? 'arrow-above' : 'arrow-below',
            isAbove: isAbove,
            description: 'Average number of policies in force for each customer'
        }
    }

    /**
     * Build Premium Per Customer benchmark item
     */
    buildPremiumPerCustomerItem(value) {
        const benchmark = 2400;
        const isAbove = value >= benchmark;
        return {
            key: 'premiumPerCustomer',
            title: 'Premium Per Customer',
            currentValue: this.formatCurrency(value),
            benchmarkValue: this.formatCurrency(benchmark),
            status: isAbove ? 'ABOVE' : 'BELOW',
            statusClass: isAbove ? 'status-badge status-badge-success' : 'status-badge status-badge-warning',
            arrowClass: isAbove ? 'arrow-above' : 'arrow-below',
            isAbove: isAbove,
            description: 'Average PIF (Policy In Force) premium for each customer'
        }
    }

    /**
     * Build Personal/Commercial Split benchmark item
     */
    buildPersonalCommercialSplitItem(value) {
        const benchMark = '80.9/19.1';
        const personalPercent = parseFloat(value.split('/')[0]) || 0;
        const benchmarkPersonal = parseFloat(benchMark.split('/')[0]) || 0;
        const isAbove = personalPercent >= benchmarkPersonal;
        return {
            key: 'personalCommercialSplit',
            title: 'Personal / Commercial Split',
            currentValue: value,
            benchmarkValue: benchMark,
            status: isAbove ? 'ABOVE' : 'BELOW',
            statusClass: isAbove ? 'status-badge status-badge-success' : 'status-badge status-badge-warning',
            arrowClass: isAbove ? 'arrow-above' : 'arrow-below',
            isAbove: isAbove,
            description: 'The ratio of personal and commercial policies based on premium.'
        }
    }

    /**
     * Build Customer Longevity benchmark item
     */
    buildCustomerLongevityItem(value) {
        const benchMark = 3.10;
        const isAbove = value >= benchMark;
        return {
            key: 'customerLongevity',
            title: 'Customer Longevity',
            currentValue: value.toFixed(2),
            benchmarkValue: benchMark.toFixed(2),
            status: isAbove ? 'ABOVE' : 'BELOW',
            statusClass: isAbove ? 'status-badge status-badge-success' : 'status-badge status-badge-warning',
            arrowClass: isAbove ? 'arrow-above' : 'arrow-below',
            isAbove: isAbove,
            description: 'Average time (years) that a customer has been with your agency'
        }
    }
    
    formatCurrency(value) {
        if (!value) return '$0';
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            minimumFractionDigits: 0
        }).format(value);
    }
}