import { LightningElement, api, track } from 'lwc';

export default class RiBookOfBusiness extends LightningElement {

    @api chartLibraryLoaded;
    @api periodType = 'Monthly';
    @api periodValue = '';

    @track twoPeriodsAgoData = null;
    @track previousData = null;
    @track latestData = null;
    @track tableRows = [];
    @track waterfallRows = [];

    @track bookOfBusinessData = {
        LOB: [],
        Carrier: [],
        State: []
    };
    @track topCarrierData = [];
    @track topLobData = [];

    @api
    set distributionSnapshots(value) {
        if (value) {
            this.bookOfBusinessData = {
                State : value.State || [],
                Carrier : value.Carrier || [],
                LOB : value.LOB || []
            };
            this.processBookOfBusinessData();
        }
    }

    get distributionSnapshots() {
        return this.bookOfBusinessData;
    }

    processBookOfBusinessData() {
        this.topLobData = this.processTopDistribution(this.bookOfBusinessData.LOB);
        this.topCarrierData = this.processTopDistribution(this.bookOfBusinessData.Carrier);
    }

    processTopDistribution(records) {
        if (!records || records.length === 0) {
            return [];
        }

        const sorted = [...records].sort((a, b) => {
            const percentA = a.Policy_Distribution_Percentage__c || 0;
            const percentB = b.Policy_Distribution_Percentage__c || 0;
            return percentB - percentA;
        });

        const top5 = sorted.slice(0, 5);
        const top5Sum = top5.reduce((sum, record) => sum + (record.Policy_Distribution_Percentage__c || 0), 0);

        const result = top5.map(record => ({
            name: record.Dimension_Value__c,
            percentage: record.Policy_Distribution_Percentage__c || 0,
            label: `${record.Dimension_Value__c}: ${(record.Policy_Distribution_Percentage__c || 0).toFixed(2)}%`
        }));

        if (sorted.length > 5) {
            const othersPercentage = 100 - top5Sum;
            result.push({
                name: 'Others',
                percentage: othersPercentage,
                label: `Others: ${othersPercentage.toFixed(2)}%`
            });
        }
        return result;
    }

    @api
    set branchMetrics(value) {
        if (!Array.isArray(value) || value.length === 0) {
            this.twoPeriodsAgoData = null;
            this.previousData = null;
            this.latestData = null;
            return;
        }

        const mappedData = value.map(record => this.mapBranchMetricsData(record));
        const sortedData = mappedData.sort((a, b) => new Date(a.snapshotDate) - new Date(b.snapshotDate));

        if (sortedData.length === 1) {
            this.twoPeriodsAgoData = null;
            this.previousData = null;
            this.latestData = sortedData[0];
        } else if (sortedData.length === 2) {
            this.twoPeriodsAgoData = null;
            this.previousData = sortedData[0];
            this.latestData = sortedData[1];
        } else {
            this.twoPeriodsAgoData = sortedData[sortedData.length - 3];
            this.previousData = sortedData[sortedData.length - 2];
            this.latestData = sortedData[sortedData.length - 1];
        }

        this.processTableData();
        this.processWaterfallData();
    }

    get branchMetrics() {
        const result = [];
        if (this.twoPeriodsAgoData) result.push(this.twoPeriodsAgoData);
        if (this.previousData) result.push(this.previousData);
        if (this.latestData) result.push(this.latestData);
        return result;
    }

    get hasComparisonData() {
        return !!this.previousData && !!this.latestData;
    }

    get hasTwoPeriodsAgoData() {
        return !!this.twoPeriodsAgoData;
    }

    get twoPeriodsAgoLabel() {
        if (!this.twoPeriodsAgoData) return '';
        if (this.periodType === 'Monthly') {
            const monthMap = {
                'January': 'November', 'February': 'December', 'March': 'January',
                'April': 'February', 'May': 'March', 'June': 'April',
                'July': 'May', 'August': 'June', 'September': 'July',
                'October': 'August', 'November': 'September', 'December': 'October'
            };
            return monthMap[this.periodValue] || 'Two Months Ago';
        }
        return 'Two Periods Ago';
    }

    get previousPeriodLabel() {
        if (!this.previousData || !this.periodType || !this.periodValue) return 'Previous';
        if (this.periodType === 'Monthly') return this.getPreviousMonthLabel();
        if (this.periodType === 'Quarterly') return this.getPreviousQuarterLabel();
        if (this.periodType === 'Yearly') return this.getPreviousYearLabel();
        return 'Previous';
    }

    getPreviousMonthLabel() {
        const monthMap = {
            'January': 'December', 'February': 'January', 'March': 'February',
            'April': 'March', 'May': 'April', 'June': 'May',
            'July': 'June', 'August': 'July', 'September': 'August',
            'October': 'September', 'November': 'October', 'December': 'November'
        };
        return monthMap[this.periodValue] || 'Previous Month';
    }

    getPreviousQuarterLabel() {
        const quarterMap = {
            'Jan-Mar': 'Oct-Dec', 'Apr-Jun': 'Jan-Mar',
            'Jul-Sep': 'Apr-Jun', 'Oct-Dec': 'Jul-Sep'
        };
        return quarterMap[this.periodValue] || 'Previous Quarter';
    }

    getPreviousYearLabel() {
        const currentYear = parseInt(this.periodValue);
        return isNaN(currentYear) ? 'Previous Year' : String(currentYear - 1);
    }

    get currentPeriodLabel() {
        return this.periodValue || 'Current';
    }

    mapBranchMetricsData(record) {
        return {
            id: record.Id,
            snapshotDate: record.Snapshot_Date__c,
            totalActivePolicies: record.Total_Active_Policies__c || 0,
            personalPolicies: record.Personal_Policies_Count__c || 0,
            commercialPolicies: record.Commercial_Policies_Count__c || 0,
            truckingPolicies: record.Trucking_Policies_Count__c || 0,
            benefitsPolicies: record.Benefits_Policies_Count__c || 0,
            totalInitialPremium: record.Total_Premium__c || 0,
            personalPremium: record.Personal_Premium__c || 0,
            commercialPremium: record.Commercial_Premium__c || 0,
            truckingPremium: record.Trucking_Premium__c || 0,
            benefitsPremium: record.Benefits_Premium__c || 0,
            newPolicies: record.New_Policies_Count__c || 0,
            expiringPolicies: record.Expiring_Policies_Count__c || 0,
            renewedPolicies: record.Renew_Policies_Count__c || 0,
            cancelledPolicies: record.Cancelled_Policies__c || 0,
            cancelledSavedPolicies: record.Cancelled_Saved_Policies_Count__c || 0,
            rewrittenPolicies: record.Rewritten_Policies_Count__c || 0,
        };
    }

    formatCurrencyAbbreviated(value) {
        if (!value || value === 0) return '$0';
        const abs = Math.abs(value);
        const sign = value < 0 ? '-' : '';
        if (abs >= 1000000) return sign + '$' + (abs / 1000000).toFixed(1) + 'M';
        if (abs >= 1000) return sign + '$' + (abs / 1000).toFixed(1) + 'K';
        return sign + '$' + abs.toFixed(0);
    }

    formatValue(value, formatType) {
        if (value === null || value === undefined) return '-';
        switch (formatType) {
            case 'currency':
                return this.formatCurrencyAbbreviated(value);
            case 'percent':
                return value.toFixed(2) + '%';
            case 'decimal':
                return parseFloat(value.toFixed(2)).toString();
            case 'number':
            default:
                return new Intl.NumberFormat('en-US').format(value);
        }
    }

    processTableData() {
        if (!this.latestData) {
            this.tableRows = [];
            return;
        }

        const latest = this.latestData;
        const previous = this.previousData;
        const twoBack = this.twoPeriodsAgoData;
        const hasPrevious = !!previous;
        const hasTwoBack = !!twoBack;

        this.tableRows = [
            this.createTableRow('Total Policies In Force', latest.totalActivePolicies, previous?.totalActivePolicies, twoBack?.totalActivePolicies, 'number', hasPrevious, hasTwoBack, ''),
            this.createTableRow('Personal Policies', latest.personalPolicies, previous?.personalPolicies, twoBack?.personalPolicies, 'number', hasPrevious, hasTwoBack, 'row-indent'),
            this.createTableRow('Commercial Policies', latest.commercialPolicies, previous?.commercialPolicies, twoBack?.commercialPolicies, 'number', hasPrevious, hasTwoBack, 'row-indent'),
            this.createTableRow('Trucking Policies', latest.truckingPolicies, previous?.truckingPolicies, twoBack?.truckingPolicies, 'number', hasPrevious, hasTwoBack, 'row-indent'),
            this.createTableRow('Benefits Policies', latest.benefitsPolicies, previous?.benefitsPolicies, twoBack?.benefitsPolicies, 'number', hasPrevious, hasTwoBack, 'row-indent'),
            this.createTableRow('Total Annualized Premium', latest.totalInitialPremium, previous?.totalInitialPremium, twoBack?.totalInitialPremium, 'currency', hasPrevious, hasTwoBack, ''),
            this.createTableRow('Personal Premium', latest.personalPremium, previous?.personalPremium, twoBack?.personalPremium, 'currency', hasPrevious, hasTwoBack, 'row-indent'),
            this.createTableRow('Commercial Premium', latest.commercialPremium, previous?.commercialPremium, twoBack?.commercialPremium, 'currency', hasPrevious, hasTwoBack, 'row-indent'),
            this.createTableRow('Trucking Premium', latest.truckingPremium, previous?.truckingPremium, twoBack?.truckingPremium, 'currency', hasPrevious, hasTwoBack, 'row-indent'),
            this.createTableRow('Benefits Premium', latest.benefitsPremium, previous?.benefitsPremium, twoBack?.benefitsPremium, 'currency', hasPrevious, hasTwoBack, 'row-indent'),
        ];
    }

    processWaterfallData() {
        if (!this.latestData) {
            this.waterfallRows = [];
            return;
        }

        const latest = this.latestData;
        const previous = this.previousData;
        const twoBack = this.twoPeriodsAgoData;
        const hasPrevious = !!previous;
        const hasTwoBack = !!twoBack;

        this.waterfallRows = [
            this.createTableRow('New Policies', latest.newPolicies, previous?.newPolicies, twoBack?.newPolicies, 'number', hasPrevious, hasTwoBack),
            this.createTableRow('Expiring', latest.expiringPolicies, previous?.expiringPolicies, twoBack?.expiringPolicies, 'number', hasPrevious, hasTwoBack),
            this.createTableRow('Renewed', latest.renewedPolicies, previous?.renewedPolicies, twoBack?.renewedPolicies, 'number', hasPrevious, hasTwoBack),
            this.createTableRow('Cancelled', latest.cancelledPolicies, previous?.cancelledPolicies, twoBack?.cancelledPolicies, 'number', hasPrevious, hasTwoBack),
            this.createTableRow('Cancelled Saved', latest.cancelledSavedPolicies, previous?.cancelledSavedPolicies, twoBack?.cancelledSavedPolicies, 'number', hasPrevious, hasTwoBack),
        ];
    }

    createTableRow(label, currentValue, previousValue, twoBackValue, formatType, hasPrevious, hasTwoBack, labelClass = '') {
        const current = currentValue || 0;
        const previous = previousValue || 0;

        let change = 0;
        let trendIcon = '';
        let trendClass = '';

        if (hasPrevious) {
            change = current - previous;
            if (change > 0) {
                trendIcon = '▲';
                trendClass = 'trend-up';
            } else if (change < 0) {
                trendIcon = '▼';
                trendClass = 'trend-down';
            } else {
                trendIcon = '';
                trendClass = 'trend-neutral';
            }
        }

        return {
            label,
            twoPeriodsAgoValue: hasTwoBack ? this.formatValue(twoBackValue || 0, formatType) : null,
            previousValue: hasPrevious ? this.formatValue(previous, formatType) : null,
            currentValue: this.formatValue(current, formatType),
            changeValue: hasPrevious ? this.formatValue(Math.abs(change), formatType) : null,
            trendIcon,
            trendClass,
            hasTwoBack,
            labelClass
        };
    }
}
