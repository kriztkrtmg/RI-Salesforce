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
        console.log('Processed Trend Data:', this.trendDataSet);
    }

    get trendData() {
        return this._rawTrendData;
    }

    processTrendData() {
        if (!this._rawTrendData || this._rawTrendData.length === 0) {
            this.trendDataSet = null;
            return;
        }

        // Sort by ascending date
        const sortedData = [...this._rawTrendData].sort((a, b) => {
            const dateA = new Date(a.Snapshot_Date__c);
            const dateB = new Date(b.Snapshot_Date__c);
            return dateA - dateB;
        });

        // Remove duplicates based on Snapshot_Date__c (failsafe)
        const uniqueData = [];
        const seenDates = new Set();

        sortedData.forEach(record => {
            if (!seenDates.has(record.Snapshot_Date__c)) {
                seenDates.add(record.Snapshot_Date__c);
                uniqueData.push(record);
            }
        });

        // Process records: generate labels + normalize fields
        const labels = [];
        const totalCustomers = [];
        const lostCustomers = [];
        const totalPolicies = [];
        const totalPremium = [];

        uniqueData.forEach(record => {
            const snapshotDate = new Date(record.Snapshot_Date__c);

            // Generate dynamic label based on periodType
            let label = '';
            if (this._periodType === 'Monthly') {
                // Day number: 1, 2, 3, ..., 31
                label = snapshotDate.getDate().toString();
            } else {
                // Quarter or Yearly
                // Month name: January, February, March, etc.
                label = snapshotDate.toLocaleString('en-US', { month: 'long' });
            }

            labels.push(label);
            totalCustomers.push(record.Total_Customers__c ?? 0);
            lostCustomers.push(record.Lost_Customers_Count__c ?? 0);
            totalPolicies.push(record.Total_Active_Policies__c ?? 0);
            totalPremium.push(record.Total_Premium__c ?? 0);
        });

        // Store processed object
        this.trendDataSet = {
            labels,
            totalCustomers,
            lostCustomers,
            totalPolicies,
            totalPremium
        };

        console.log('Processed Trend Data:', this.trendDataSet);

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
        const filteredLostCustomers = validIndices.map(i => this.trendDataSet.lostCustomers?.[i] ?? 0);
        const filteredTotalPolicies = validIndices.map(i => this.trendDataSet.totalPolicies?.[i] ?? 0);
        const filteredTotalPremium = validIndices.map(i => this.trendDataSet.totalPremium?.[i] ?? 0);
        
        // Create a temporary trendsData object with filtered data
        const filteredTrendsData = {
            labels: validLabels,
            totalCustomers: filteredTotalCustomers,
            lostCustomers: filteredLostCustomers,
            totalPolicies: filteredTotalPolicies,
            totalPremium: filteredTotalPremium
        };
        
        try {
            // Temporarily replace trendDataSet for rendering
            const originalData = this.trendDataSet;
            this.trendDataSet = filteredTrendsData;
            
            this.renderTrendChart('totalCustomersChart', 'Total Customers', filteredTrendsData.totalCustomers, false);
            this.renderTrendChart('lostCustomersChart', 'Lost Customers', filteredTrendsData.lostCustomers, false);
            this.renderTrendChart('totalPoliciesChart', 'Total Policies In Force', filteredTrendsData.totalPolicies, false);
            this.renderTrendChart('totalPremiumChart', 'Total Initial Premium', filteredTrendsData.totalPremium, true);
            
            // Restore original data
            this.trendDataSet = originalData;
        } catch (error) {
            console.error('ri_Trends: Error rendering charts:', error);
        }
    }
    
    renderTrendChart(chartId, title, data, isCurrency) {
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
        
        this.chartInstances[chartId] = new Chart(ctx, {
            type: 'line',
            data: {
                labels: this.trendDataSet.labels || [],
                datasets: [{
                    label: title,
                    data: data || [],
                    borderColor: '#7B68EE',
                    backgroundColor: 'rgba(123, 104, 238, 0.1)',
                    tension: 0.4,
                    fill: true,
                    pointRadius: 4,
                    pointHoverRadius: 6,
                    pointBackgroundColor: '#7B68EE',
                    pointBorderColor: '#fff',
                    pointBorderWidth: 2
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    title: {
                        display: true,
                        text: title,
                        font: {
                            size: 16,
                            weight: 'bold'
                        }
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
                    y: {
                        beginAtZero: true,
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
                    const data = chart.data.datasets[0].data;
                    
                    meta.data.forEach((point, index) => {
                        const value = data[index];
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
                        ctx.textAlign = 'center';
                        ctx.textBaseline = 'bottom';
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
            return sign + '$' + (absValue / 1000000).toFixed(1) + 'M';
        } else if (absValue >= 1000) {
            return sign + '$' + (absValue / 1000).toFixed(1) + 'k';
        }
        return sign + '$' + absValue.toFixed(0);
    }
    
    formatNumberAbbreviated(value) {
        if (!value || value === 0) return '0';
        
        const absValue = Math.abs(value);
        const sign = value < 0 ? '-' : '';
        
        if (absValue >= 1000000) {
            return sign + (absValue / 1000000).toFixed(1) + 'M';
        } else if (absValue >= 1000) {
            return sign + (absValue / 1000).toFixed(1) + 'k';
        }
        return sign + absValue.toFixed(0);
    }
}