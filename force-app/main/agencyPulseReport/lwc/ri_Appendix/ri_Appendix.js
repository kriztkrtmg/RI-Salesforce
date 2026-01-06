import { LightningElement, api } from 'lwc';

export default class RiAppendix extends LightningElement {
    _branchMetric;
    appendixData;

    @api
    set branchMetric(value) {
        if (value) {
            this._branchMetric = value;
            this.processAppendixData(value);
        }
    }

    get branchMetric() {
        return this._branchMetric;
    }

    processAppendixData(m) {
        if (!m) {
            this.appendixData = null;
            return;
        }

        this.appendixData = {
            summary: [
                { label: 'Total Customers', value: this.formatNumber(m.Total_Customers__c || 0) },
                { label: 'Total Policies In Force', value: this.formatNumber(m.Total_Active_Policies__c || 0) },
                { label: 'Total Annualized Premium', value: this.formatCurrency(m.Total_Annualized_Premium__c || 0) },
                { label: 'Personal/Commercial Premium Split', value: `${(m.Personal_Split_Percentage__c || 0).toFixed(1)}/${(m.Commercial_Split_Percentage__c || 0).toFixed(1)}` }
            ],
            customers: [
                { label: 'Total Customers', value: this.formatNumber(m.Total_Customers__c || 0) },
                { label: 'Customers With Personal Policies', value: this.formatNumber(m.Personal_Customer__c || 0) },
                { label: 'Customers With Commercial Policies', value: this.formatNumber(m.Commercial_Customer__c || 0) },
                { label: 'Retained', value: this.formatNumber(m.Retained_Customers_Count__c || 0) },
                { label: 'Added', value: this.formatNumber(m.New_Customers_Count__c || 0) },
                { label: 'Lost', value: this.formatNumber(m.Lost_Customers_Count__c || 0) },
                { label: 'Longevity (years)', value: (m.Customer_Longevity__c || 0).toFixed(1) },
                { label: 'Customers With Email Addresses', value: this.formatNumber(m.Customers_With_Email__c || 0) }
            ],
            policies: [
                { label: 'Total Annualized Premium', value: this.formatCurrency(m.Total_Annualized_Premium__c || 0) },
                { label: 'Personal Annualized Premium', value: this.formatCurrency(m.Personal_Premium__c || 0) },
                { label: 'Commercial Annualized Premium', value: this.formatCurrency(m.Commercial_Premium__c || 0) },
                { label: 'Total Policies In Force', value: this.formatNumber(m.Total_Active_Policies__c || 0) },
                { label: 'Personal Policies', value: this.formatNumber(m.Personal_Policies_Count__c || 0) },
                { label: 'Commercial Policies', value: this.formatNumber(m.Commercial_Policies_Count__c || 0) },
                { label: 'Average Policies Per Customer', value: (m.Policies_Per_Customer__c || 0).toFixed(2) },
                { label: 'Average Premium Per Customer', value: this.formatCurrency(m.Premium_Per_Customer__c || 0) },
                { label: 'Average Premium Per Policy', value: this.formatCurrency(m.Premium_Per_Policy__c || 0) },
                { label: 'Renewals', value: this.formatNumber(m.Renew_Policies_Count__c || 0) },
                { label: 'New Business', value: this.formatNumber(m.New_Policies_Count__c || 0) },
                { label: 'Cancellations', value: this.formatNumber(m.Cancelled_Policies__c || 0) },
                { label: 'Rewrites', value: this.formatNumber(m.Rewritten_Policies_Count__c || 0) }
            ]
        };
    }

    formatNumber(value) {
        if (value == null) return '0';
        return new Intl.NumberFormat('en-US').format(value);
    }

    formatCurrency(value) {
        if (value == null) return '$0.00';
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            minimumFractionDigits: 2,
            maximumFractionDigits: 2
        }).format(value);
    }

    get hasAppendixData() {
        return this.appendixData && 
               this.appendixData.summary && 
               this.appendixData.customers && 
               this.appendixData.policies;
    }
}