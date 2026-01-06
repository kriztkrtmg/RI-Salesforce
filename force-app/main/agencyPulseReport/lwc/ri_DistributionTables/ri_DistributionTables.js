import { LightningElement, api } from 'lwc';

export default class RiDistributionTables extends LightningElement {

    distributionDataSet;

    @api
    set distributionSnapshots(value) {
        if (value) {
            this.processDistributionData(value);
        }
    }

    get distributionSnapshots() {
        return this.distributionDataSet;
    }

    processDistributionData(snapshots) {
        if (!snapshots) {
            this.distributionDataSet = null;
            return;
        }

        this.distributionDataSet = {
            byState: this.formatRecords(snapshots.State || []),
            byCarrier: this.formatRecords(snapshots.Carrier || []),
            byLOB: this.formatRecords(snapshots.LOB || [])
        };
    }

    formatRecords(records) {
        if (!records || !Array.isArray(records)) {
            return [];
        }

        const sortedRecords = [...records].sort((a, b) => {
            const percentA = a.Policy_Distribution_Percentage__c || 0;
            const percentB = b.Policy_Distribution_Percentage__c || 0;
            return percentB - percentA; // Descending order
        });

        return sortedRecords.map(record => ({
            ...record,
            Policy_Distribution_Percentage__c_Formatted: this.formatPercentage(record.Policy_Distribution_Percentage__c),
            Policy_Count__c_Formatted: this.formatNumber(record.Policy_Count__c),
            Annualized_Premium__c_Formatted: this.formatCurrency(record.Annualized_Premium__c)
        }));
    }

    formatPercentage(value) {
        if (value == null) return '0.00%';
        return value.toFixed(2) + '%';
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

}