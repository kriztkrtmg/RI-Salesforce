import { LightningElement, api, track } from 'lwc';

export default class RiBookOfBusiness extends LightningElement {
    
    @api chartLibraryLoaded;
    @api periodType = 'Monthly';
    @api periodValue = '';

    @track chartInstances = {};
    @track previousData = null;
    @track latestData = null;
    @track tableRows = [];

    @track bookOfBusinessData = {
        LOB: [],
        Carrier: [],
        State: []
    };
    @track topCarrierData = [];
    @track topLobData = [];

    @api
    set distributionSnapshots(value) {
        console.log('distributionSnapshots', value);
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
        this.topLobData = this.processTopDistribution(this.bookOfBusinessData.LOB, 'LOB');
        this.topCarrierData = this.processTopDistribution(this.bookOfBusinessData.Carrier, 'Carrier');
        if (this.chartLibraryLoaded) {
            this.renderCharts();
        }
    }

    processTopDistribution(records, category) {
        if (!records || records.length === 0) {
            console.log(`No ${category} records to process`);
            return [];
        }

        // Sort by Policy_Distribution_Percentage__c descending
        const sorted = [...records].sort((a, b) => {
            const percentA = a.Policy_Distribution_Percentage__c || 0;
            const percentB = b.Policy_Distribution_Percentage__c || 0;
            return percentB - percentA;
        });

        // Get top 5
        const top5 = sorted.slice(0, 5);

        // Calculate sum of top 5 percentages
        const top5Sum = top5.reduce((sum, record) => sum + (record.Policy_Distribution_Percentage__c || 0), 0);

        // Build result array with formatted data
        const result = top5.map(record => ({
            name: record.Dimension_Value__c,
            percentage: record.Policy_Distribution_Percentage__c || 0,
            label: `${record.Dimension_Value__c}: ${(record.Policy_Distribution_Percentage__c || 0).toFixed(2)}%`
        }));

        // Add "Others" if there are more than 5 records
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
            this.previousData = null;
            this.latestData = null;
            return;
        }
        const mappedData = value.map(record => this.mapBranchMetricsData(record));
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

    get branchMetrics() {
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

    get chartColumnClass() {
        return this.hasComparisonData ? 'slds-col slds-size_1-of-2' : 'slds-col slds-size_1-of-1';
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
            renewedPolicies: record.Renew_Policies_Count__c || 0,
            rewrittenPolicies: record.Rewritten_Policies_Count__c || 0,
            cancelledPolicies: record.Cancelled_Policies__c || 0,
        }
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

    processTableData() {
        if (!this.latestData) {
            this.tableRows = [];
            return;
        }

        const latest = this.latestData;
        const previous = this.previousData;
        const hasPrevious = previous !== null;

        this.tableRows = [
            this.createTableRow('Total Policies In Force', latest.totalActivePolicies, previous?.totalActivePolicies, 'number', hasPrevious),
            this.createTableRow('Personal Policies', latest.personalPolicies, previous?.personalPolicies, 'number', hasPrevious),
            this.createTableRow('Commercial Policies', latest.commercialPolicies, previous?.commercialPolicies, 'number', hasPrevious),
            this.createTableRow('Trucking Policies', latest.truckingPolicies, previous?.truckingPolicies, 'number', hasPrevious),
            this.createTableRow('Benefits Policies', latest.benefitsPolicies, previous?.benefitsPolicies, 'number', hasPrevious),
            this.createTableRow('Total Initial Premium', latest.totalInitialPremium, previous?.totalInitialPremium, 'currency', hasPrevious),
            this.createTableRow('Personal Premium', latest.personalPremium, previous?.personalPremium, 'currency', hasPrevious),
            this.createTableRow('Commercial Premium', latest.commercialPremium, previous?.commercialPremium, 'currency', hasPrevious),
            this.createTableRow('Trucking Premium', latest.truckingPremium, previous?.truckingPremium, 'currency', hasPrevious),
            this.createTableRow('Benefits Premium', latest.benefitsPremium, previous?.benefitsPremium, 'currency', hasPrevious),
            this.createTableRow('New Policies', latest.newPolicies, previous?.newPolicies, 'number', hasPrevious),
            this.createTableRow('Renewed Policies', latest.renewedPolicies, previous?.renewedPolicies, 'number', hasPrevious),
            this.createTableRow('Rewritten Policies', latest.rewrittenPolicies, previous?.rewrittenPolicies, 'number', hasPrevious),
            this.createTableRow('Cancelled Policies', latest.cancelledPolicies, previous?.cancelledPolicies, 'number', hasPrevious),
        ];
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
    
    renderedCallback() {
        if (this.chartLibraryLoaded && window.Chart) {
            if(this.topLobData.length > 0 && this.topCarrierData.length > 0) {
                setTimeout(() => {
                    this.renderCharts();
                }, 100);
            }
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
    }
    
    renderCharts() {
        this.renderPieChart('lobPieChart', this.topLobData);
        this.renderPieChart('carrierPieChart', this.topCarrierData);
        this.renderPoliciesChart();
    }
    
    renderPieChart(containerId, dataSet) {
        const chartContainer = this.template.querySelector(`[data-id="${containerId}"]`);
        if (!chartContainer) return;
        
        if (this.chartInstances[containerId]) {
            try {
                this.chartInstances[containerId].destroy();
            } catch (e) {
                console.error(`Error destroying ${containerId} pie chart:`, e);
            }
        }
        
        if (!window.Chart) return;
        
        const data = dataSet || [];
        if (data.length === 0) return;
        
        let canvas = chartContainer.querySelector('canvas');
        if (!canvas) {
            canvas = document.createElement('canvas');
            chartContainer.appendChild(canvas);
        }
        
        const ctx = canvas.getContext('2d');
        const colors = ['#7B68EE', '#FF6F61', '#6EC6C4', '#FFB74D', '#81C784', '#BA68C8'];
        
        this.chartInstances[containerId] = new Chart(ctx, {
            type: 'pie',
            data: {
                labels: data.map(d => d.label),
                datasets: [{
                    data: data.map(d => d.percentage),
                    backgroundColor: colors.slice(0, data.length),
                    borderWidth: 2,
                    borderColor: '#fff'
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: {
                        display: true,
                        position: 'left',
                        align: 'center',
                        labels: {
                            boxWidth: 15,
                            padding: 10,
                            font: {
                                size: 14,
                                family: 'sans-serif'
                            },
                            generateLabels: (chart) => {
                                const data = chart.data;
                                return data.labels.map((label, i) => ({
                                    text: label,
                                    fillStyle: data.datasets[0].backgroundColor[i],
                                    hidden: false,
                                    index: i
                                }));
                            }
                        }
                    },
                    tooltip: {
                        callbacks: {
                            label: (context) => {
                                return `${context.label}`;
                            }
                        }
                    }
                }
            }
        });
    }
    
    renderPoliciesChart() {
        if (this.hasComparisonData) {
            this.renderPolicyChartCategory('policyChartPrevious', this.previousData);
        }
        this.renderPolicyChartCategory('policyChartCurrent', this.latestData);
    }

    renderPolicyChartCategory(containerId, dataSource) {
        const chartContainer = this.template.querySelector(`[data-id="${containerId}"]`);
        if (!chartContainer || !dataSource) return;

        // Destroy existing chart instance if exists
        if (this.chartInstances[containerId]) {
            try {
                this.chartInstances[containerId].destroy();
            } catch (e) {
                console.error('Error destroying policy chart:', e);
            }
        }

        if (!window.Chart) return;

        let canvas = chartContainer.querySelector('canvas');
        if (!canvas) {
            canvas = document.createElement('canvas');
            chartContainer.appendChild(canvas);
        }

        const ctx = canvas.getContext('2d');
        const newCount = dataSource.newPolicies || 0;
        const renewedCount = dataSource.renewedPolicies || 0;
        const rewrittenCount = dataSource.rewrittenPolicies || 0;
        const cancelledCount = dataSource.cancelledPolicies || 0;

        const maxValue = Math.max(newCount, renewedCount, rewrittenCount, cancelledCount);
        const dynamicMax = this.calculateDynamicMax(maxValue);

        this.chartInstances[containerId] = new Chart(ctx, {
            type: 'bar',
            data: {
                labels: ['New', 'Renewed', 'Rewritten', 'Cancelled'],
                datasets: [{
                    label: 'Policies',
                    data: [newCount, renewedCount, rewrittenCount, cancelledCount],
                    backgroundColor: ['#FF6B9D', '#7B68EE', '#4A90E2', '#95E1D3']
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                aspectRatio: 2.5,
                layout: {
                    padding: { top: 10, bottom: 10, left: 10, right: 10 }
                },
                scales: {
                    x: {
                        ticks: {
                            font: { size: 12, weight: 'bold' }
                        },
                        grid: { display: false }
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
                },
                plugins: {
                    legend: { display: false },
                    tooltip: { enabled: true }
                }
            },
            plugins: [{
                id: 'datalabels',
                afterDatasetsDraw: (chart) => {
                    const ctx = chart.ctx;
                    ctx.save();
                    chart.data.datasets.forEach((dataset, datasetIndex) => {
                        const meta = chart.getDatasetMeta(datasetIndex);
                        meta.data.forEach((bar, index) => {
                            const value = dataset.data[index];
                            if (value > 0) {
                                ctx.fillStyle = '#000';
                                ctx.font = 'bold 12px Arial';
                                ctx.textAlign = 'center';
                                ctx.textBaseline = 'bottom';
                                ctx.fillText(value.toString(), bar.x, bar.y - 5);
                            }
                        });
                    });
                    ctx.restore();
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
}