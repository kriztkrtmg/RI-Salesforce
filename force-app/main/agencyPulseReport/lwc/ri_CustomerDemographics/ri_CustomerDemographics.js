import { LightningElement, api, track } from 'lwc';

export default class RiCustomerDemographics extends LightningElement {
    @api chartLibraryLoaded;
    @api periodType = 'Monthly';
    @api periodValue = '';

    @track chartInstances = {};
    @track twoPeriodsAgoData = null;
    @track previousData = null;
    @track latestData = null;
    @track tableRows = [];
    @track _retentionRateData = null;

    @api
    get retentionRateData() {
        return this._retentionRateData;
    }
    set retentionRateData(value) {
        this._retentionRateData = value;
        this.processTableData();
    }

    @api
    set customerDemographicsData(value) {
        if (!Array.isArray(value) || value.length === 0) {
            this.twoPeriodsAgoData = null;
            this.previousData = null;
            this.latestData = null;
            return;
        }

        const mappedData = value.map(record => this.mapDemographicData(record));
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
            this.twoPeriodsAgoData = sortedData[0];
            this.previousData = sortedData[1];
            this.latestData = sortedData[2];
        }

        this.processTableData();
    }

    get customerDemographicsData() {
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

    mapDemographicData(record) {
        const snapshotDate = record.Snapshot_Date__c || '';
        const isRetentionReliable = snapshotDate >= '2026-04-01';
        const isLostCustomersReliable = snapshotDate >= '2026-03-01';
        return {
            id: record.Id,
            snapshotDate: snapshotDate,
            totalCustomers: record.Total_Customers__c || 0,
            added: record.Daily_New_Customers__c || 0,
            lost: isLostCustomersReliable ? (record.Daily_Lost_Customers__c || 0) : null,
            retained: record.Retained_Customers_Count__c || 0,
            policiesPerCustomer: record.Policies_Per_Customer__c || 0,
            premiumPerCustomer: record.Premium_Per_Customer__c || 0,
            premiumPerPolicy: record.Premium_Per_Policy__c || 0,
            customerLongevity: record.Customer_Longevity__c || 0,
            customersWithEmail: record.Customers_With_Email__c || 0,
            retentionRate: isRetentionReliable ? (record.Customer_Retention_Rate__c || 0) : null,
            currentMonthRetentionRate: record.Current_Month_Retention_Rate__c,
            personalCustomers: record.Personal_Customer__c || 0,
            commercialCustomers: record.Commercial_Customer__c || 0,
            truckingCustomers: record.Trucking_Customer__c || 0,
            benefitsCustomers: record.Benefits_Customer__c || 0
        };
    }

    renderedCallback() {}

    disconnectedCallback() {
        this.destroyCharts();
    }

    destroyCharts() {
        Object.keys(this.chartInstances).forEach(key => {
            if (this.chartInstances[key]) {
                try {
                    this.chartInstances[key].destroy();
                } catch (e) {
                    console.error('Error destroying chart:', e);
                }
            }
        });
        this.chartInstances = {};
    }


    calculateDynamicMax(maxValue) {
        if (!maxValue || maxValue === 0) return 10;
        if (maxValue < 5) return 10;
        if (maxValue < 10) return 20;
        const magnitude = Math.pow(10, Math.floor(Math.log10(maxValue)));
        const normalized = maxValue / magnitude;
        let niceNumber;
        if (normalized <= 1) niceNumber = 1;
        else if (normalized <= 2) niceNumber = 2;
        else if (normalized <= 5) niceNumber = 5;
        else niceNumber = 10;
        let baseMax = niceNumber * magnitude;
        if (maxValue > baseMax * 0.8) {
            if (niceNumber === 1) niceNumber = 2;
            else if (niceNumber === 2) niceNumber = 5;
            else if (niceNumber === 5) niceNumber = 10;
            else niceNumber = 20;
            baseMax = niceNumber * magnitude;
        }
        return Math.ceil(baseMax * 1.1);
    }

    calculateStepSize(maxValue) {
        if (maxValue <= 10) return 2;
        if (maxValue <= 50) return 5;
        if (maxValue <= 100) return 10;
        if (maxValue <= 500) return 50;
        if (maxValue <= 1000) return 100;
        if (maxValue <= 5000) return 500;
        return Math.ceil(maxValue / 10);
    }

    // ─── Period labels ──────────────────────────────────────────────────────────

    get twoPeriodsAgoLabel() {
        if (!this.twoPeriodsAgoData || !this.periodType || !this.periodValue) return '2 Periods Ago';
        if (this.periodType === 'Monthly') return this.getTwoMonthsAgoLabel();
        if (this.periodType === 'Quarterly') return this.getTwoQuartersAgoLabel();
        if (this.periodType === 'Yearly') return this.getTwoYearsAgoLabel();
        return '2 Periods Ago';
    }

    get previousPeriodLabel() {
        if (!this.previousData || !this.periodType || !this.periodValue) return 'Previous';
        if (this.periodType === 'Monthly') return this.getPreviousMonthLabel();
        if (this.periodType === 'Quarterly') return this.getPreviousQuarterLabel();
        if (this.periodType === 'Yearly') return this.getPreviousYearLabel();
        return 'Previous';
    }

    get currentPeriodLabel() {
        return this.periodValue || 'Current';
    }

    getTwoMonthsAgoLabel() {
        const months = ['January', 'February', 'March', 'April', 'May', 'June',
            'July', 'August', 'September', 'October', 'November', 'December'];
        const idx = months.indexOf(this.periodValue);
        if (idx === -1) return '2 Months Ago';
        return months[(idx - 2 + 12) % 12];
    }

    getTwoQuartersAgoLabel() {
        const quarterMap = {
            'Jan-Mar': 'Jul-Sep',
            'Apr-Jun': 'Oct-Dec',
            'Jul-Sep': 'Jan-Mar',
            'Oct-Dec': 'Apr-Jun'
        };
        return quarterMap[this.periodValue] || '2 Quarters Ago';
    }

    getTwoYearsAgoLabel() {
        const year = parseInt(this.periodValue);
        return isNaN(year) ? '2 Years Ago' : String(year - 2);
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
            'Jan-Mar': 'Oct-Dec',
            'Apr-Jun': 'Jan-Mar',
            'Jul-Sep': 'Apr-Jun',
            'Oct-Dec': 'Jul-Sep'
        };
        return quarterMap[this.periodValue] || 'Previous Quarter';
    }

    getPreviousYearLabel() {
        const year = parseInt(this.periodValue);
        return isNaN(year) ? 'Previous Year' : String(year - 1);
    }

    // ─── Table data ────────────────────────────────────────────────────────────

    processTableData() {
        if (!this.latestData) {
            this.tableRows = [];
            return;
        }

        const latest = this.latestData;
        const previous = this.previousData;
        const twoBack = this.twoPeriodsAgoData;
        const hasPrevious = previous !== null;
        const hasTwoBack = twoBack !== null;

        this.tableRows = [
            this.createTableRow('Average Policies Per Customer',     latest.policiesPerCustomer,  previous?.policiesPerCustomer,  twoBack?.policiesPerCustomer,  'decimal',  hasPrevious, hasTwoBack, 'Average number of policies per customer'),
            this.createTableRow('Average Premium Per Customer',      latest.premiumPerCustomer,   previous?.premiumPerCustomer,   twoBack?.premiumPerCustomer,   'currency', hasPrevious, hasTwoBack, 'Average premium you earn per customer each year'),
            this.createTableRow('Average Premium Per Policy',        latest.premiumPerPolicy,     previous?.premiumPerPolicy,     twoBack?.premiumPerPolicy,     'currency', hasPrevious, hasTwoBack, 'Average premium per policy across your book'),
            this.createTableRow('Customer Longevity (years)',        latest.customerLongevity,    previous?.customerLongevity,    twoBack?.customerLongevity,    'decimal',  hasPrevious, hasTwoBack, 'How many years your average customer has stayed with you'),
            this.createTableRow('Customers With Email Addresses',    latest.customersWithEmail,   previous?.customersWithEmail,   twoBack?.customersWithEmail,   'number',   hasPrevious, hasTwoBack, 'How many customers have an email on file for communications'),
            this.createTableRow('Total Customers',                   latest.totalCustomers,       previous?.totalCustomers,       twoBack?.totalCustomers,       'number',   hasPrevious, hasTwoBack, 'Your total customer count right now'),
            this.createTableRow('New Customers',                     latest.added,                previous?.added,                twoBack?.added,                'number',   hasPrevious, hasTwoBack, 'Brand new customers added this month'),
            this.createTableRow('Lost Customers',                    latest.lost,                 previous?.lost,                 twoBack?.lost,                 'number',   hasPrevious, hasTwoBack, 'Customers who left with no policies remaining', true),
            this.createTableRow('Policy Retention Rate',             this._retentionRateData?.current,   this._retentionRateData?.previous, this._retentionRateData?.twoBack, 'percent',  hasPrevious, hasTwoBack, 'What percentage of policies renewed instead of lapsing'),
            this.createTableRow('Customers With Personal Policies',  latest.personalCustomers,    previous?.personalCustomers,    twoBack?.personalCustomers,    'number',   hasPrevious, hasTwoBack, 'How many customers have at least one personal lines policy'),
            this.createTableRow('Customers With Commercial Policies',latest.commercialCustomers,  previous?.commercialCustomers,  twoBack?.commercialCustomers,  'number',   hasPrevious, hasTwoBack, 'How many customers have at least one commercial policy'),
            this.createTableRow('Customers With Trucking Policies',  latest.truckingCustomers,    previous?.truckingCustomers,    twoBack?.truckingCustomers,    'number',   hasPrevious, hasTwoBack, 'How many customers have at least one trucking policy'),
            this.createTableRow('Customers With Benefits Policies',  latest.benefitsCustomers,    previous?.benefitsCustomers,    twoBack?.benefitsCustomers,    'number',   hasPrevious, hasTwoBack, 'How many customers have at least one benefits policy')
        ].filter(row => !row.allZero);
    }

    createTableRow(label, currentValue, previousValue, twoPeriodsAgoValue, formatType, hasPrevious, hasTwoBack, tooltip, invertTrend) {
        const current = currentValue != null ? currentValue : 0;
        const previous = previousValue != null ? previousValue : 0;
        const twoBack = twoPeriodsAgoValue != null ? twoPeriodsAgoValue : 0;
        const currentIsNull = currentValue === null || currentValue === undefined;
        const previousIsNull = previousValue === null || previousValue === undefined;
        const twoBackIsNull = twoPeriodsAgoValue === null || twoPeriodsAgoValue === undefined;
        // Only filter out when every slot is an actual zero; all-null rows keep their "-" placeholders visible
        const allZero = !currentIsNull && !previousIsNull && !twoBackIsNull && current === 0 && previous === 0 && twoBack === 0;

        let change = 0;
        let trendIcon = '';
        let trendClass = '';
        let changeValue = null;

        if (hasPrevious && !currentIsNull && !previousIsNull) {
            change = current - previous;
            const formattedChange = change === 0 ? '0' : this.formatValue(Math.abs(change), formatType);
            // If formatted change shows as 0, treat as neutral regardless of raw difference
            if (formattedChange === '0' || formattedChange === '$0' || formattedChange === '0.00%') {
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
            hasPrevious,
            hasTwoBack,
            allZero
        };
    }

    formatValue(value, formatType) {
        if (value === null || value === undefined) return '-';
        value = Number(value);
        switch (formatType) {
            case 'currency':
                if (Math.abs(value) >= 1000000) return '$' + (value / 1000000).toFixed(2) + 'M';
                if (Math.abs(value) >= 1000) return '$' + (value / 1000).toFixed(1) + 'K';
                return '$' + value.toFixed(2);
            case 'percent':
                return (value % 1 === 0 ? value.toFixed(0) : value.toFixed(2)) + '%';
            case 'decimal':
                return parseFloat(value.toFixed(2)).toString();
            case 'number':
            default:
                return new Intl.NumberFormat('en-US').format(value);
        }
    }
}
