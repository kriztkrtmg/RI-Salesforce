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

    @api
    scrollToSection(name) {
        const el = this.template.querySelector(`[data-section="${name}"]`);
        if (el) {
            el.scrollIntoView({ behavior: 'smooth', block: 'start' });
        }
    }

    @api
    getSectionElement(name) {
        return this.template.querySelector(`[data-section="${name}"]`);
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
        const snapshotDate = record.Snapshot_Date__c || '';
        const isWaterfallReliable = snapshotDate >= '2026-04-01';
        return {
            id: record.Id,
            snapshotDate: snapshotDate,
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
            newPolicies: record.Daily_New_Policies__c || 0,
            lostPolicies: isWaterfallReliable ? (record.Cancelled_Policies__c || 0) : null,
            expiringPolicies: isWaterfallReliable ? (record.Daily_Cancelled_Policies__c || 0) : null,
            renewedPolicies: isWaterfallReliable ? (record.Daily_Renewed_Policies__c || 0) : null,
            cancelledPolicies: isWaterfallReliable ? (record.Cancelled_Policies_This_Month__c || 0) : null,
            cancelledSavedPolicies: isWaterfallReliable ? (record.Daily_Rewritten_Policies__c || 0) : null,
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
        value = Number(value);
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
            this.createTableRow('Total Policies In Force', latest.totalActivePolicies, previous?.totalActivePolicies, twoBack?.totalActivePolicies, 'number', hasPrevious, hasTwoBack, '', 'Total policies on the books right now'),
            this.createTableRow('Personal Policies', latest.personalPolicies, previous?.personalPolicies, twoBack?.personalPolicies, 'number', hasPrevious, hasTwoBack, 'row-indent', 'Active personal lines policies'),
            this.createTableRow('Commercial Policies', latest.commercialPolicies, previous?.commercialPolicies, twoBack?.commercialPolicies, 'number', hasPrevious, hasTwoBack, 'row-indent', 'Active commercial lines policies'),
            this.createTableRow('Trucking Policies', latest.truckingPolicies, previous?.truckingPolicies, twoBack?.truckingPolicies, 'number', hasPrevious, hasTwoBack, 'row-indent', 'Active trucking policies'),
            this.createTableRow('Benefits Policies', latest.benefitsPolicies, previous?.benefitsPolicies, twoBack?.benefitsPolicies, 'number', hasPrevious, hasTwoBack, 'row-indent', 'Active benefits policies — only shown if you have them'),
            this.createTableRow('Total Annualized Premium', latest.totalInitialPremium, previous?.totalInitialPremium, twoBack?.totalInitialPremium, 'currency', hasPrevious, hasTwoBack, '', 'Your total book value in annualized premium'),
            this.createTableRow('Personal Premium', latest.personalPremium, previous?.personalPremium, twoBack?.personalPremium, 'currency', hasPrevious, hasTwoBack, 'row-indent', 'Annual premium from personal lines'),
            this.createTableRow('Commercial Premium', latest.commercialPremium, previous?.commercialPremium, twoBack?.commercialPremium, 'currency', hasPrevious, hasTwoBack, 'row-indent', 'Annual premium from commercial lines'),
            this.createTableRow('Trucking Premium', latest.truckingPremium, previous?.truckingPremium, twoBack?.truckingPremium, 'currency', hasPrevious, hasTwoBack, 'row-indent', 'Annual premium from trucking'),
            this.createTableRow('Benefits Premium', latest.benefitsPremium, previous?.benefitsPremium, twoBack?.benefitsPremium, 'currency', hasPrevious, hasTwoBack, 'row-indent', 'Annual premium from benefits'),
        ].filter(row => !row.allZero);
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
            this.createTableRow('New Policies', latest.newPolicies, previous?.newPolicies, twoBack?.newPolicies, 'number', hasPrevious, hasTwoBack, '', 'New policies written during the month'),
            this.createTableRow('Lost Policies', latest.lostPolicies, previous?.lostPolicies, twoBack?.lostPolicies, 'number', hasPrevious, hasTwoBack, '', 'Policies lost during the month', true),
            this.createTableRow('Expiring', latest.expiringPolicies, previous?.expiringPolicies, twoBack?.expiringPolicies, 'number', hasPrevious, hasTwoBack, '', 'Policies that came up for renewal this month'),
            this.createTableRow('Renewed', latest.renewedPolicies, previous?.renewedPolicies, twoBack?.renewedPolicies, 'number', hasPrevious, hasTwoBack, '', 'Policies your customers renewed this month'),
            this.createTableRow('Cancelled', latest.cancelledPolicies, previous?.cancelledPolicies, twoBack?.cancelledPolicies, 'number', hasPrevious, hasTwoBack, '', 'Policies cancelled before they were up for renewal', true),
            this.createTableRow('Rewritten Cancellations', latest.cancelledSavedPolicies, previous?.cancelledSavedPolicies, twoBack?.cancelledSavedPolicies, 'number', hasPrevious, hasTwoBack, '', 'Cancelled policies you saved by rewriting to a new carrier or plan'),
        ].filter(row => !row.allZero);
    }

    createTableRow(label, currentValue, previousValue, twoBackValue, formatType, hasPrevious, hasTwoBack, labelClass = '', tooltip = '', invertTrend = false) {
        const current = currentValue != null ? currentValue : 0;
        const previous = previousValue != null ? previousValue : 0;
        const twoBack = twoBackValue != null ? twoBackValue : 0;
        const allZero = current === 0 && previous === 0 && twoBack === 0;
        const currentIsNull = currentValue === null || currentValue === undefined;
        const previousIsNull = previousValue === null || previousValue === undefined;
        const twoBackIsNull = twoBackValue === null || twoBackValue === undefined;

        let change = 0;
        let trendIcon = '';
        let trendClass = '';
        let changeValue = null;

        if (hasPrevious && !currentIsNull && !previousIsNull) {
            change = current - previous;
            const formattedChange = this.formatValue(Math.abs(change), formatType);
            if (formattedChange === '0' || formattedChange === '$0' || formattedChange === '$0.00') {
                trendIcon = '';
                trendClass = 'trend-neutral';
            } else if (change > 0) {
                trendIcon = '▲';
                trendClass = invertTrend ? 'trend-down' : 'trend-up';
            } else if (change < 0) {
                trendIcon = '▼';
                trendClass = invertTrend ? 'trend-up' : 'trend-down';
            } else {
                trendIcon = '';
                trendClass = 'trend-neutral';
            }
            changeValue = formattedChange;
        } else if (hasPrevious) {
            changeValue = '-';
        }

        return {
            label,
            tooltip: tooltip || '',
            twoPeriodsAgoValue: hasTwoBack ? (twoBackIsNull ? '-' : this.formatValue(twoBack, formatType)) : null,
            previousValue: hasPrevious ? (previousIsNull ? '-' : this.formatValue(previous, formatType)) : null,
            currentValue: currentIsNull ? '-' : this.formatValue(current, formatType),
            changeValue,
            trendIcon,
            trendClass,
            hasTwoBack,
            labelClass,
            allZero
        };
    }
}
