import { LightningElement, api, track } from 'lwc';

export default class RiTrends extends LightningElement {
    @api chartLibraryLoaded;

    @track chartInstances = {};
    previousTrendsDataString = null;
    renderAttempted = false;

    trendDataSet = null;

    _rawTrendData = []; // Store raw data
    _periodType = 'Monthly';
    _periodValue = '';

    @api
    get periodType() {
        return this._periodType;
    }
    set periodType(value) {
        this._periodType = value;
        this.processTrendData(); // Reprocess when periodType changes
    }

    @api
    get periodValue() {
        return this._periodValue;
    }
    set periodValue(value) {
        this._periodValue = value;
    }

    @api
    set trendData(value) {
        if (!Array.isArray(value) || value.length === 0) {
            this._rawTrendData = [];
            this.trendDataSet = null;
            return;
        }

        this._rawTrendData = value;
        this.processTrendData();
    }

    get trendData() {
        return this._rawTrendData;
    }

    processTrendData() {
        if (!this._rawTrendData || this._rawTrendData.length === 0) {
            this.trendDataSet = null;
            return;
        }

        // Sort ascending by date
        const sorted = [...this._rawTrendData].sort(
            (a, b) => new Date(a.Snapshot_Date__c) - new Date(b.Snapshot_Date__c)
        );

        // Group by YYYY-MM, keep last record per month (end-of-month snapshot)
        const monthMap = new Map();
        sorted.forEach(record => {
            const d = new Date(record.Snapshot_Date__c);
            const key = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`;
            monthMap.set(key, record);
        });

        const monthAbbr = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
        const labels = [];
        const totalCustomers = [];
        const lostCustomers = [];
        const totalPolicies = [];
        const totalPremium = [];
        const newBusinessPolicies = [];
        const newBusinessPremium = [];

        // New Business Premium data only reliable from April 2026 onward
        const NEW_BUSINESS_PREMIUM_START = new Date('2026-04-01');
        // Lost Customers data only reliable from March 2026 onward
        const LOST_CUSTOMERS_START = new Date('2026-03-01');

        monthMap.forEach(record => {
            const d = new Date(record.Snapshot_Date__c);
            labels.push(`${monthAbbr[d.getMonth()]} '${String(d.getFullYear()).slice(2)}`);
            totalCustomers.push(record.Total_Customers__c ?? 0);
            lostCustomers.push(d >= LOST_CUSTOMERS_START ? (record.Daily_Lost_Customers__c ?? 0) : null);
            totalPolicies.push(record.Total_Active_Policies__c ?? 0);
            totalPremium.push(record.Total_Annualized_Premium__c ?? 0);
            newBusinessPolicies.push(record.Daily_New_Policies__c ?? 0);
            newBusinessPremium.push(d >= NEW_BUSINESS_PREMIUM_START ? (record.New_Business_Premium__c ?? 0) : null);
        });

        this.trendDataSet = { labels, totalCustomers, lostCustomers, totalPolicies, totalPremium, newBusinessPolicies, newBusinessPremium };
    }
    
    get hasTrendsData() {
        return this.trendDataSet && 
               this.trendDataSet.labels && 
               Array.isArray(this.trendDataSet.labels) &&
               this.trendDataSet.labels.length > 0 &&
               this.trendDataSet.labels.some(label => label && label.trim() !== '');
    }
    
    get trendsDataString() {
        // This getter will trigger reactivity when trendsData changes
        return this.trendDataSet ? JSON.stringify(this.trendDataSet) : '';
    }
    
    get labelsLength() {
        // Force reactivity by accessing labels length
        return this.trendDataSet?.labels?.length || 0;
    }
    
    renderedCallback() {
        
        // Always check if we should render, regardless of previous state
        if (this.chartLibraryLoaded && this.hasTrendsData && window.Chart) {
            // Check if trendsData has changed by comparing the entire object
            const currentDataString = this.trendsDataString;
            
            // Re-render if data has changed or if we haven't attempted to render yet
            if (currentDataString !== this.previousTrendsDataString || !this.renderAttempted) {
                this.previousTrendsDataString = currentDataString;
                this.renderAttempted = true;
                // Use a small delay to ensure DOM is ready
                setTimeout(() => {
                    this.renderTrendsCharts();
                }, 300);
            }
        } else if (!this.hasTrendsData) {
            // Reset renderAttempted if data is not available
            this.renderAttempted = false;
            // Destroy charts if data is no longer available
            this.destroyCharts();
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
    
    renderTrendsCharts() {
        if (!this.trendDataSet || !this.trendDataSet.labels || this.trendDataSet.labels.length === 0) {
            console.warn('ri_Trends: No valid trends data to render', this.trendDataSet);
            return;
        }
        
        // Filter out empty labels and ensure data arrays match labels length
        const validIndices = [];
        const validLabels = [];
        
        this.trendDataSet.labels.forEach((label, index) => {
            if (label && label.trim() !== '') {
                validIndices.push(index);
                validLabels.push(label);
            }
        });
        
        if (validLabels.length === 0) {
            console.warn('ri_Trends: No valid labels after filtering');
            return;
        }
        
        // Filter data arrays to match valid indices
        const filteredTotalCustomers = validIndices.map(i => this.trendDataSet.totalCustomers?.[i] ?? 0);
        const filteredLostCustomers = validIndices.map(i => this.trendDataSet.lostCustomers?.[i] ?? null);
        const filteredTotalPolicies = validIndices.map(i => this.trendDataSet.totalPolicies?.[i] ?? 0);
        const filteredTotalPremium = validIndices.map(i => this.trendDataSet.totalPremium?.[i] ?? 0);
        const filteredNewBusinessPolicies = validIndices.map(i => this.trendDataSet.newBusinessPolicies?.[i] ?? 0);
        const filteredNewBusinessPremium = validIndices.map(i => this.trendDataSet.newBusinessPremium?.[i] ?? null);

        // Create a temporary trendsData object with filtered data
        const filteredTrendsData = {
            labels: validLabels,
            totalCustomers: filteredTotalCustomers,
            lostCustomers: filteredLostCustomers,
            totalPolicies: filteredTotalPolicies,
            totalPremium: filteredTotalPremium,
            newBusinessPolicies: filteredNewBusinessPolicies,
            newBusinessPremium: filteredNewBusinessPremium
        };

        try {
            // Temporarily replace trendDataSet for rendering
            const originalData = this.trendDataSet;
            this.trendDataSet = filteredTrendsData;

            this.renderTrendChart('totalCustomersChart', 'Total Customers', filteredTrendsData.totalCustomers, false);

            // Lost Customers — slice to only months where data is reliable (>= March 2026)
            const lcStartIdx = filteredTrendsData.lostCustomers.findIndex(v => v != null);
            const lcData = lcStartIdx >= 0 ? filteredTrendsData.lostCustomers.slice(lcStartIdx) : [];
            const lcLabels = lcStartIdx >= 0 ? validLabels.slice(lcStartIdx) : [];
            this.renderTrendChart('lostCustomersChart', 'Lost Customers', lcData, false, lcLabels);

            this.renderTrendChart('newBusinessPoliciesChart', 'Total New Business Policies', filteredTrendsData.newBusinessPolicies, false);

            // New Business Premium — slice to only months where data is reliable (>= April 2026)
            const nbpStartIdx = filteredTrendsData.newBusinessPremium.findIndex(v => v != null);
            const nbpData = nbpStartIdx >= 0 ? filteredTrendsData.newBusinessPremium.slice(nbpStartIdx) : [];
            const nbpLabels = nbpStartIdx >= 0 ? validLabels.slice(nbpStartIdx) : [];
            this.renderTrendChart('newBusinessPremiumChart', 'Total New Business Premium', nbpData, true, nbpLabels);

            this.renderTrendChart('totalPoliciesChart', 'Total Policies In Force', filteredTrendsData.totalPolicies, false);
            this.renderTrendChart('totalPremiumChart', 'Total Annualized Premium', filteredTrendsData.totalPremium, true);

            // Restore original data
            this.trendDataSet = originalData;
        } catch (error) {
            console.error('ri_Trends: Error rendering charts:', error);
        }
    }
    
    renderTrendChart(chartId, title, data, isCurrency, customLabels) {
        const chartContainer = this.template.querySelector(`[data-id="${chartId}"]`);
        if (!chartContainer) {
            console.warn(`ri_Trends: Chart container not found for ${chartId}`);
            return;
        }

        if (!data || !Array.isArray(data) || data.length === 0) {
            console.warn(`ri_Trends: No data provided for ${chartId}`);
            return;
        }

        if (this.chartInstances[chartId]) {
            try {
                this.chartInstances[chartId].destroy();
            } catch (e) {
                console.error(`Error destroying ${chartId}:`, e);
            }
        }

        if (!window.Chart) return;

        let canvas = chartContainer.querySelector('canvas');
        if (!canvas) {
            canvas = document.createElement('canvas');
            chartContainer.appendChild(canvas);
        }

        const ctx = canvas.getContext('2d');

        // Per-chart color palette (Renegade theme)
        const chartColors = {
            totalCustomersChart:        { border: '#232A40', fill: '#D7F2FC' },
            lostCustomersChart:         { border: '#F26B43', fill: '#FDD4E4' },
            newBusinessPoliciesChart:   { border: '#232A40', fill: '#B1E7FC' },
            newBusinessPremiumChart:    { border: '#B19164', fill: '#FCF5EB' },
            totalPoliciesChart:         { border: '#232A40', fill: '#D7F2FC' },
            totalPremiumChart:          { border: '#B19164', fill: '#FCF5EB' }
        };
        const colors = chartColors[chartId] || { border: '#232A40', fill: '#D7F2FC' };

        this.chartInstances[chartId] = new Chart(ctx, {
            type: 'line',
            data: {
                labels: customLabels || this.trendDataSet.labels || [],
                datasets: [{
                    label: title,
                    data: data || [],
                    borderColor: colors.border,
                    backgroundColor: colors.fill + 'B3',
                    tension: 0.4,
                    fill: true,
                    pointRadius: 4,
                    pointHoverRadius: 6,
                    pointBackgroundColor: colors.border,
                    pointBorderColor: '#fff',
                    pointBorderWidth: 2
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                layout: {
                    padding: { top: 20, right: 20 }
                },
                plugins: {
                    title: {
                        display: false
                    },
                    legend: {
                        display: false
                    },
                    tooltip: {
                        enabled: true,
                        callbacks: {
                            label: (context) => {
                                const value = context.parsed.y;
                                if (isCurrency) {
                                    return this.formatCurrency(value);
                                }
                                return this.formatNumber(value);
                            }
                        }
                    }
                },
                scales: {
                    x: { grid: { display: false } },
                    y: {
                        beginAtZero: true,
                        grid: { display: false },
                        ticks: {
                            callback: (value) => {
                                if (isCurrency) {
                                    return this.formatCurrencyAbbreviated(value);
                                }
                                return this.formatNumberAbbreviated(value);
                            }
                        }
                    }
                }
            },
            plugins: [{
                id: 'datalabels',
                afterDatasetsDraw: (chart) => {
                    const ctx = chart.ctx;
                    ctx.save();
                    const meta = chart.getDatasetMeta(0);
                    const dataArr = chart.data.datasets[0].data;
                    const totalPoints = dataArr.length;

                    meta.data.forEach((point, index) => {
                        const value = dataArr[index];
                        if (value == null) return;

                        const x = point.x;
                        const y = point.y;

                        let labelText;
                        if (isCurrency) {
                            labelText = this.formatCurrencyAbbreviated(value);
                        } else {
                            labelText = this.formatNumberAbbreviated(value);
                        }

                        ctx.fillStyle = '#000';
                        ctx.font = 'bold 11px Arial';
                        ctx.textBaseline = 'bottom';

                        if (index === 0) {
                            ctx.textAlign = 'left';
                        } else if (index === totalPoints - 1) {
                            ctx.textAlign = 'right';
                        } else {
                            ctx.textAlign = 'center';
                        }

                        ctx.fillText(labelText, x, y - 8);
                    });
                    ctx.restore();
                }
            }]
        });
    }
    
    formatCurrency(value) {
        if (!value) return '$0';
        return new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD', minimumFractionDigits: 0 }).format(value);
    }
    
    formatNumber(value) {
        if (!value) return '0';
        return new Intl.NumberFormat('en-US').format(value);
    }

    formatCurrencyAbbreviated(value) {
        if (!value || value === 0) return '$0';

        const absValue = Math.abs(value);
        const sign = value < 0 ? '-' : '';

        if (absValue >= 1000000) {
            const num = absValue / 1000000;
            return sign + '$' + (num % 1 === 0 ? num.toFixed(0) : num.toFixed(1)) + 'M';
        } else if (absValue >= 1000) {
            const num = absValue / 1000;
            return sign + '$' + (num % 1 === 0 ? num.toFixed(0) : num.toFixed(1)) + 'k';
        }
        return sign + '$' + absValue.toFixed(0);
    }

    formatNumberAbbreviated(value) {
        if (!value || value === 0) return '0';

        const absValue = Math.abs(value);
        const sign = value < 0 ? '-' : '';

        if (absValue >= 1000000) {
            const num = absValue / 1000000;
            return sign + (num % 1 === 0 ? num.toFixed(0) : num.toFixed(1)) + 'M';
        } else if (absValue >= 1000) {
            const num = absValue / 1000;
            return sign + (num % 1 === 0 ? num.toFixed(0) : num.toFixed(1)) + 'k';
        }
        return sign + absValue.toFixed(0);
    }
}