import { LightningElement, api, track } from 'lwc';

export default class RiTrends extends LightningElement {
    @api trendsData;
    @api chartLibraryLoaded;
    
    @track chartInstances = {};
    previousTrendsDataString = null;
    renderAttempted = false;
    
    get hasTrendsData() {
        return this.trendsData && 
               this.trendsData.labels && 
               Array.isArray(this.trendsData.labels) &&
               this.trendsData.labels.length > 0 &&
               this.trendsData.labels.some(label => label && label.trim() !== '');
    }
    
    get trendsDataString() {
        // This getter will trigger reactivity when trendsData changes
        return this.trendsData ? JSON.stringify(this.trendsData) : '';
    }
    
    get labelsLength() {
        // Force reactivity by accessing labels length
        return this.trendsData?.labels?.length || 0;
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
        if (!this.trendsData || !this.trendsData.labels || this.trendsData.labels.length === 0) {
            console.warn('ri_Trends: No valid trends data to render', this.trendsData);
            return;
        }
        
        // Filter out empty labels and ensure data arrays match labels length
        const validIndices = [];
        const validLabels = [];
        
        this.trendsData.labels.forEach((label, index) => {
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
        const filteredTotalCustomers = validIndices.map(i => this.trendsData.totalCustomers?.[i] ?? 0);
        const filteredLostCustomers = validIndices.map(i => this.trendsData.lostCustomers?.[i] ?? 0);
        const filteredTotalPolicies = validIndices.map(i => this.trendsData.totalPolicies?.[i] ?? 0);
        const filteredTotalPremium = validIndices.map(i => this.trendsData.totalPremium?.[i] ?? 0);
        
        // Create a temporary trendsData object with filtered data
        const filteredTrendsData = {
            labels: validLabels,
            totalCustomers: filteredTotalCustomers,
            lostCustomers: filteredLostCustomers,
            totalPolicies: filteredTotalPolicies,
            totalPremium: filteredTotalPremium
        };
        
        try {
            // Temporarily replace trendsData for rendering
            const originalData = this.trendsData;
            this.trendsData = filteredTrendsData;
            
            this.renderTrendChart('totalCustomersChart', 'Total Customers', filteredTrendsData.totalCustomers, false);
            this.renderTrendChart('lostCustomersChart', 'Lost Customers', filteredTrendsData.lostCustomers, false);
            this.renderTrendChart('totalPoliciesChart', 'Total Policies In Force', filteredTrendsData.totalPolicies, false);
            this.renderTrendChart('totalPremiumChart', 'Total Annualized Premium', filteredTrendsData.totalPremium, true);
            
            // Restore original data
            this.trendsData = originalData;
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
                labels: this.trendsData.labels || [],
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
                                    return this.formatCurrency(value);
                                }
                                return this.formatNumber(value);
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
                            labelText = this.formatCurrency(value);
                        } else {
                            labelText = this.formatNumber(value);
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
}