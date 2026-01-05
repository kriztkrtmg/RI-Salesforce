import { LightningElement, api, track } from 'lwc';

export default class RiCustomerDemographics extends LightningElement {
    @api chartLibraryLoaded;
    @api periodType = 'Monthly';
    @api periodValue = '';

    @track chartInstances = {};
    @track previousData = null;
    @track latestData = null;
    @track tableRows = [];

    @api
    set customerDemographicsData(value) {
        if (!Array.isArray(value) || value.length === 0) {
            this.previousData = null;
            this.latestData = null;
            return;
        }
        const mappedData = value.map(record => this.mapDemographicData(record));
        const sortedData = mappedData.sort((a, b) => {
            return new Date(a.snapshotDate) - new Date(b.snapshotDate);
        });

        if (sortedData.length === 1) {
            this.previousData = null;
            this.latestData = sortedData[0];
        } else {
            this.previousData = sortedData[0];
            this.latestData = sortedData[1];
        }

        this.processTableData();

    }

    get customerDemographicsData() {
        if (this.previousData && this.latestData) {
            return [this.previousData, this.latestData];
        } else if (this.latestData) {
            return [this.latestData];
        }
        return [];
    }

    get hasComparisonData() {
        return !!this.previousData && !!this.latestData;
    }

    mapDemographicData(record) {
        return {
            id: record.Id,
            snapshotDate: record.Snapshot_Date__c,
            added: record.New_Customers_Count__c || 0,
            lost: record.Lost_Customers_Count__c || 0,
            retained: record.Retained_Customers_Count__c || 0,
            retainedFormatted: this.formatValue(record.Retained_Customers_Count__c || 0, 'number'),
            policiesPerCustomer: record.Policies_Per_Customer__c || 0,
            premiumPerCustomer: record.Premium_Per_Customer__c || 0,
            premiumPerCustomerFormatted: this.formatValue(record.Premium_Per_Customer__c || 0, 'currency'),
            premiumPerPolicy: record.Premium_Per_Policy__c || 0,
            premiumPerPolicyFormatted: this.formatValue(record.Premium_Per_Policy__c || 0, 'currency'),
            customerLongevity: record.Customer_Longevity__c || 0,
            customersWithEmail: record.Customers_With_Email__c || 0,
            retentionRate: record.Customer_Retention_Rate__c || 0,
            retentionRateFormatted: this.formatValue(record.Customer_Retention_Rate__c || 0, 'percent'),
            personalCustomers: record.Personal_Customer__c || 0,
            personalCustomersFormatted: this.formatValue(record.Personal_Customer__c || 0, 'number'),
            commercialCustomers: record.Commercial_Customer__c || 0,
            commercialCustomersFormatted: this.formatValue(record.Commercial_Customer__c || 0, 'number'),
            truckingCustomers: record.Trucking_Customer__c || 0,
            truckingCustomersFormatted: this.formatValue(record.Trucking_Customer__c || 0, 'number'),
            benefitsCustomers: record.Benefits_Customer__c || 0,
            benefitsCustomersFormatted: this.formatValue(record.Benefits_Customer__c || 0, 'number'),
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

    renderChartWhenReady() {
        setTimeout(() => {
            if (this.chartLibraryLoaded && this.latestData && window.Chart) {
                this.renderCustomerRetentionChart();
            }
        }, 0);
    }
    
    renderedCallback() {
        if (this.chartLibraryLoaded && this.latestData && window.Chart) {
            setTimeout(() => {
                this.renderCustomerRetentionChart();
            }, 0);
        }
    }
    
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
    
    renderCustomerRetentionChart() {
        const chartContainer = this.template.querySelector('[data-id="customerRetentionChart"]');
        if (!chartContainer || !this.latestData) return;
        if (this.chartInstances.customerRetention) {
            try {
                this.chartInstances.customerRetention.destroy();
            } catch (e) {
                console.error('Error destroying customer retention chart:', e);
            }
        }
        
        if (!window.Chart) return;
        
        let canvas = chartContainer.querySelector('canvas');
        if (!canvas) {
            canvas = document.createElement('canvas');
            chartContainer.appendChild(canvas);
        }
        
        const ctx = canvas.getContext('2d');
        const addedValue = this.latestData.added || 0;
        const lostValue = this.latestData.lost || 0;
        
        const maxValue = Math.max(addedValue, lostValue);
        const dynamicMax = this.calculateDynamicMax(maxValue);
        
        this.chartInstances.customerRetention = new Chart(ctx, {
            type: 'bar',
            data: {
                labels: ['Added', 'Lost'],
                datasets: [{
                    label: 'Customer Retention',
                    data: [addedValue, lostValue],
                    backgroundColor: ['#7B68EE', '#FF6B6B']
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: true,
                aspectRatio: 3,
                plugins: {
                    legend: {
                        display: false
                    },
                    tooltip: {
                        enabled: true
                    }
                },
                scales: {
                    x: {
                        ticks: {
                            font: {
                                size: 14,
                                weight: '600'
                            }
                        },
                        grid: {
                            display: false
                        }
                    },
                    y: {
                        beginAtZero: true,
                        max: dynamicMax,
                        suggestedMax: dynamicMax,
                        ticks: {
                            stepSize: this.calculateStepSize(dynamicMax),
                            precision: 0
                        }
                    }
                }
            },
            plugins: [{
                id: 'datalabels',
                afterDraw: (chart) => {
                    const ctx = chart.ctx;
                    chart.data.datasets.forEach((dataset, i) => {
                        const meta = chart.getDatasetMeta(i);
                        meta.data.forEach((bar, index) => {
                            const value = dataset.data[index];
                            ctx.save();
                            ctx.textAlign = 'center';
                            ctx.textBaseline = 'bottom';
                            ctx.font = '400 12px Arial';
                            ctx.fillStyle = '#000';
                            ctx.fillText(value.toString(), bar.x, bar.y - 5);
                            ctx.restore();
                        });
                    });
                }
            }]
        });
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
        
        const paddedMax = baseMax * 1.1;
        return Math.ceil(paddedMax);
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

    get previousPeriodLabel() {
        if (!this.previousData || !this.periodType || !this.periodValue) {
            return 'Previous';
        }
        
        if (this.periodType === 'Monthly') {
            return this.getPreviousMonthLabel();
        } else if (this.periodType === 'Quarterly') {
            return this.getPreviousQuarterLabel();
        } else if (this.periodType === 'Yearly') {
            return this.getPreviousYearLabel();
        }
        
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
            'Jan-Mar': 'Oct-Dec',
            'Apr-Jun': 'Jan-Mar',
            'Jul-Sep': 'Apr-Jun',
            'Oct-Dec': 'Jul-Sep'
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

    processTableData() {
        if (!this.latestData) {
            this.tableRows = [];
            return;
        }

        const latest = this.latestData;
        const previous = this.previousData;
        const hasPrevious = previous !== null;

        this.tableRows = [
            this.createTableRow('Average Policies Per Customer', latest.policiesPerCustomer, previous?.policiesPerCustomer, 'decimal', hasPrevious),
            this.createTableRow('Average Premium Per Customer', latest.premiumPerCustomer, previous?.premiumPerCustomer, 'currency', hasPrevious),
            this.createTableRow('Average Premium Per Policy', latest.premiumPerPolicy, previous?.premiumPerPolicy, 'currency', hasPrevious),
            this.createTableRow('Customer Longevity (years)', latest.customerLongevity, previous?.customerLongevity, 'decimal', hasPrevious),
            this.createTableRow('Customers With Email Addresses', latest.customersWithEmail, previous?.customersWithEmail, 'number', hasPrevious),
            this.createTableRow('Retained', latest.retained, previous?.retained, 'number', hasPrevious),
            this.createTableRow('Retention Rate', latest.retentionRate, previous?.retentionRate, 'percent', hasPrevious),
            this.createTableRow('Customers With Personal Policies', latest.personalCustomers, previous?.personalCustomers, 'number', hasPrevious),
            this.createTableRow('Customers With Commercial Policies', latest.commercialCustomers, previous?.commercialCustomers, 'number', hasPrevious),
            this.createTableRow('Customers With Trucking Policies', latest.truckingCustomers, previous?.truckingCustomers, 'number', hasPrevious),
            this.createTableRow('Customers With Benefits Policies', latest.benefitsCustomers, previous?.benefitsCustomers, 'number', hasPrevious)
        ];
        console.log('tableRows', this.tableRows);
    }

    createTableRow(label, currentValue, previousValue, formatType, hasPrevious) {
        const current = currentValue || 0;
        const previous = previousValue || 0;
        
        // Calculate change (only if we have previous data)
        let change = 0;
        let trendIcon = '';
        let trendClass = '';
        
        if (hasPrevious) {
            change = current - previous;
            
            // Determine trend direction
            if (change > 0) {
                trendIcon = 'utility:up';
                trendClass = 'trend-up';
            } else if (change < 0) {
                trendIcon = 'utility:down';
                trendClass = 'trend-down';
            } else {
                trendIcon = 'utility:dash';
                trendClass = 'trend-neutral';
            }
        }
        
        return {
            label: label,
            previousValue: hasPrevious ? this.formatValue(previous, formatType) : null,
            currentValue: this.formatValue(current, formatType),
            changeValue: hasPrevious ? this.formatValue(Math.abs(change), formatType) : null,
            trendIcon: trendIcon,
            trendClass: trendClass,
            hasPrevious: hasPrevious  // This flag controls column visibility
        };
    }

    formatValue(value, formatType) {
        if (value === null || value === undefined) return '-';
        
        switch (formatType) {
            case 'currency':
                return new Intl.NumberFormat('en-US', {
                    style: 'currency',
                    currency: 'USD',
                    minimumFractionDigits: 2,
                    maximumFractionDigits: 2
                }).format(value);
            case 'percent':
                return value.toFixed(2) + '%';
            case 'decimal':
                return parseFloat(value.toFixed(2)).toString();
            case 'number':
            default:
                return new Intl.NumberFormat('en-US').format(value);
        }
    }
}