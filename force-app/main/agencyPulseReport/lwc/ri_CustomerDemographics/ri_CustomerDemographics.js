import { LightningElement, api, track } from 'lwc';

export default class RiCustomerDemographics extends LightningElement {
    @api customerDemographicsData;
    @api chartLibraryLoaded;
    
    @track chartInstances = {};
    
    renderedCallback() {
        if (this.chartLibraryLoaded && this.customerDemographicsData && window.Chart) {
            setTimeout(() => {
                this.renderCustomerRetentionChart();
            }, 100);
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
    
    renderCustomerRetentionChart() {
        const chartContainer = this.template.querySelector('[data-id="customerRetentionChart"]');
        if (!chartContainer) return;
        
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
        const addedValue = this.customerDemographicsData.added || 0;
        const lostValue = this.customerDemographicsData.lost || 0;
        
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
                                size: 12,
                                weight: 'bold'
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
                            ctx.font = 'bold 12px Arial';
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
}