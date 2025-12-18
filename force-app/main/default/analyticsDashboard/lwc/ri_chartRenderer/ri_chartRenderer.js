import { LightningElement, api, track } from 'lwc';
import chartjs from '@salesforce/resourceUrl/chartjs';
import { loadScript } from 'lightning/platformResourceLoader';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Ri_chartRenderer extends LightningElement {
    @api title;
    @api chartType = 'bar'; // bar, doughnut, line, groupedBar, stackedBar
    @api chartData;
    @api height = 400;

    @track isLoading = false;
    @track error;
    @track chart;

    chartjsInitialized = false;

    renderedCallback() {
        if (this.chartjsInitialized) {
            return;
        }
        this.chartjsInitialized = true;

        loadScript(this, chartjs)
            .then(() => {
                this.initializeChart();
            })
            .catch(error => {
                this.error = 'Error loading Chart.js: ' + error.message;
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Chart.js Load Error',
                        message: error.message,
                        variant: 'error',
                    })
                );
            });
    }

    @api
    updateChart(newData, newType) {
        if (newType) {
            this.chartType = newType;
        }

        if (newData) {
            this.chartData = newData;
        }

        if (this.chart && this.chartData) {
            this.renderChart();
        }
    }

    initializeChart() {
        const canvas = this.template.querySelector('canvas');
        if (!canvas) return;

        const ctx = canvas.getContext('2d');

        // Destroy existing chart
        if (this.chart) {
            this.chart.destroy();
        }

        // Create new chart instance
        this.chart = new Chart(ctx, {
            type: this.getChartJsType(),
            data: this.getChartJsData(),
            options: this.getChartJsOptions()
        });

        this.renderChart();
    }

    renderChart() {
        if (!this.chart || !this.chartData) return;

        this.isLoading = true;
        this.error = null;

        try {
            // Update chart data
            this.chart.data = this.getChartJsData();
            this.chart.options = this.getChartJsOptions();
            this.chart.type = this.getChartJsType();

            // Update chart
            this.chart.update();

            this.isLoading = false;
        } catch (error) {
            this.error = 'Error rendering chart: ' + error.message;
            this.isLoading = false;
        }
    }

    getChartJsType() {
        switch (this.chartType) {
            case 'doughnut':
                return 'doughnut';
            case 'line':
                return 'line';
            case 'groupedBar':
            case 'stackedBar':
            case 'bar':
            default:
                return 'bar';
        }
    }

    getChartJsData() {
        if (!this.chartData || this.chartData.length === 0) {
            return {
                labels: [],
                datasets: []
            };
        }

        const dataMap = new Map();
        const labels = new Set();
        const categories = new Set();

        // Process data based on chart type
        this.chartData.forEach(item => {
            labels.add(item.branch || item.category || item.department);
            if (item.category && item.category !== item.branch) {
                categories.add(item.category);
            }
            if (item.department) {
                categories.add(item.department);
            }

            const key = item.branch || 'Total';
            if (!dataMap.has(key)) {
                dataMap.set(key, new Map());
            }

            const categoryKey = item.department || item.category || 'Value';
            dataMap.get(key).set(categoryKey, item.value || item.percentage || 0);
        });

        // For doughnut chart, use percentages
        if (this.chartType === 'doughnut') {
            const percentages = this.chartData.map(item => item.percentage || 0);
            const labels = this.chartData.map(item => item.category || item.department || 'Unknown');

            return {
                labels: labels,
                datasets: [{
                    data: percentages,
                    backgroundColor: this.generateColors(labels.length),
                    borderWidth: 1
                }]
            };
        }

        // For other charts
        const labelArray = Array.from(labels);
        const categoryArray = Array.from(categories);

        if (this.chartType === 'groupedBar' || this.chartType === 'stackedBar') {
            // Multiple datasets for grouped/stacked bars
            const datasets = categoryArray.map((category, index) => {
                const data = labelArray.map(branch => {
                    const branchData = dataMap.get(branch);
                    return branchData ? branchData.get(category) || 0 : 0;
                });

                return {
                    label: category,
                    data: data,
                    backgroundColor: this.getColor(index),
                    borderColor: this.getColor(index),
                    borderWidth: 1
                };
            });

            return {
                labels: labelArray,
                datasets: datasets
            };
        } else {
            // Single dataset for regular bar chart
            const data = labelArray.map(branch => {
                const branchData = dataMap.get(branch);
                return branchData ? Array.from(branchData.values()).reduce((sum, val) => sum + val, 0) : 0;
            });

            return {
                labels: labelArray,
                datasets: [{
                    label: this.title || 'Value',
                    data: data,
                    backgroundColor: this.generateColors(labelArray.length),
                    borderColor: this.generateColors(labelArray.length),
                    borderWidth: 1
                }]
            };
        }
    }

    getChartJsOptions() {
        const baseOptions = {
            responsive: true,
            maintainAspectRatio: false,
            plugins: {
                legend: {
                    position: 'top',
                },
                title: {
                    display: false
                }
            },
            scales: {
                y: {
                    beginAtZero: true,
                    ticks: {
                        callback: function(value) {
                            if (this.chartType === 'doughnut') {
                                return value + '%';
                            }
                            return value;
                        }.bind(this)
                    }
                }
            }
        };

        if (this.chartType === 'stackedBar') {
            baseOptions.scales.x = {
                stacked: true
            };
            baseOptions.scales.y.stacked = true;
        }

        return baseOptions;
    }

    generateColors(count) {
        const colors = [
            '#1f77b4', '#ff7f0e', '#2ca02c', '#d62728', '#9467bd',
            '#8c564b', '#e377c2', '#7f7f7f', '#bcbd22', '#17becf'
        ];

        const result = [];
        for (let i = 0; i < count; i++) {
            result.push(colors[i % colors.length]);
        }
        return result;
    }

    getColor(index) {
        const colors = this.generateColors(10);
        return colors[index % colors.length];
    }

    disconnectedCallback() {
        if (this.chart) {
            this.chart.destroy();
        }
    }
}
