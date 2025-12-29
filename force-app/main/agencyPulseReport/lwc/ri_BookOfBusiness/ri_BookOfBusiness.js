import { LightningElement, api, track } from 'lwc';

export default class RiBookOfBusiness extends LightningElement {
    @api bookOfBusinessData;
    @api branchMetrics;
    @api chartLibraryLoaded;
    
    @track chartInstances = {};
    
    get formattedMetrics() {
        return this.bookOfBusinessData?.formattedMetrics || {};
    }
    
    get hasFormattedMetrics() {
        return this.bookOfBusinessData?.formattedMetrics && Object.keys(this.bookOfBusinessData.formattedMetrics).length > 0;
    }
    
    renderedCallback() {
        if (this.chartLibraryLoaded && this.bookOfBusinessData && window.Chart) {
            setTimeout(() => {
                this.renderCharts();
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
    
    renderCharts() {
        this.renderLOBPieChart();
        this.renderCarrierPieChart();
        this.renderPoliciesByMonthChart();
    }
    
    renderLOBPieChart() {
        const chartContainer = this.template.querySelector('[data-id="lobPieChart"]');
        if (!chartContainer) return;
        
        if (this.chartInstances.lobPie) {
            try {
                this.chartInstances.lobPie.destroy();
            } catch (e) {
                console.error('Error destroying LOB pie chart:', e);
            }
        }
        
        if (!window.Chart) return;
        
        const data = this.bookOfBusinessData.top5LOB || [];
        if (data.length === 0) return;
        
        let canvas = chartContainer.querySelector('canvas');
        if (!canvas) {
            canvas = document.createElement('canvas');
            chartContainer.appendChild(canvas);
        }
        
        const ctx = canvas.getContext('2d');
        const colors = ['#7B68EE', '#4ECDC4', '#45B7D1', '#FFA07A', '#98D8C8', '#DDA0DD'];
        
        this.chartInstances.lobPie = new Chart(ctx, {
            type: 'pie',
            data: {
                labels: data.map(d => d.label),
                datasets: [{
                    data: data.map(d => d.value),
                    backgroundColor: colors.slice(0, data.length)
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                layout: {
                    padding: { top: 60, bottom: 60, left: 120, right: 120 }
                },
                plugins: {
                    legend: { display: false },
                    tooltip: { enabled: true }
                }
            },
            plugins: [{
                id: 'datalabels',
                afterDraw: (chart) => {
                    this.drawPieChartLabels(chart, data);
                }
            }]
        });
    }
    
    renderCarrierPieChart() {
        const chartContainer = this.template.querySelector('[data-id="carrierPieChart"]');
        if (!chartContainer) return;
        
        if (this.chartInstances.carrierPie) {
            try {
                this.chartInstances.carrierPie.destroy();
            } catch (e) {
                console.error('Error destroying carrier pie chart:', e);
            }
        }
        
        if (!window.Chart) return;
        
        const data = this.bookOfBusinessData.top5Carriers || [];
        if (data.length === 0) return;
        
        let canvas = chartContainer.querySelector('canvas');
        if (!canvas) {
            canvas = document.createElement('canvas');
            chartContainer.appendChild(canvas);
        }
        
        const ctx = canvas.getContext('2d');
        const colors = ['#7B68EE', '#4ECDC4', '#45B7D1', '#FFA07A', '#98D8C8', '#DDA0DD'];
        
        this.chartInstances.carrierPie = new Chart(ctx, {
            type: 'pie',
            data: {
                labels: data.map(d => d.label),
                datasets: [{
                    data: data.map(d => d.value),
                    backgroundColor: colors.slice(0, data.length)
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                layout: {
                    padding: { top: 60, bottom: 60, left: 150, right: 150 }
                },
                plugins: {
                    legend: { display: false },
                    tooltip: { enabled: true }
                }
            },
            plugins: [{
                id: 'datalabels',
                afterDraw: (chart) => {
                    this.drawPieChartLabels(chart, data);
                }
            }]
        });
    }
    
    drawPieChartLabels(chart, data) {
        const ctx = chart.ctx;
        ctx.save();
        const centerX = chart.chartArea.left + (chart.chartArea.right - chart.chartArea.left) / 2;
        const centerY = chart.chartArea.top + (chart.chartArea.bottom - chart.chartArea.top) / 2;
        const radius = Math.min(chart.chartArea.right - chart.chartArea.left, chart.chartArea.bottom - chart.chartArea.top) / 2 - 20;
        
        ctx.font = '12px Arial';
        const fontSize = 12;
        const lineHeight = fontSize * 1.2;
        const labelPositions = [];
        const minPercentageToShow = 0.5;
        
        chart.data.datasets.forEach((dataset, datasetIndex) => {
            const meta = chart.getDatasetMeta(datasetIndex);
            meta.data.forEach((element, index) => {
                const item = data[index];
                if (!item || item.percentage < minPercentageToShow) return;
                
                const label = item.label || `${item.name || 'Unknown'}: ${item.percentage.toFixed(2)}%`;
                if (!label) return;
                
                const angle = (element.startAngle + element.endAngle) / 2;
                const sliceEdgeX = centerX + Math.cos(angle) * radius;
                const sliceEdgeY = centerY + Math.sin(angle) * radius;
                const textMetrics = ctx.measureText(label);
                const textWidth = textMetrics.width;
                const baseDistance = radius + 60;
                let labelX = centerX + Math.cos(angle) * baseDistance;
                let labelY = centerY + Math.sin(angle) * baseDistance;
                
                labelPositions.push({
                    index: index,
                    item: item,
                    angle: angle,
                    sliceEdgeX: sliceEdgeX,
                    sliceEdgeY: sliceEdgeY,
                    label: label,
                    textWidth: textWidth,
                    labelX: labelX,
                    labelY: labelY,
                    isRightSide: Math.cos(angle) > 0
                });
            });
        });
        
        const leftLabels = labelPositions.filter(lp => !lp.isRightSide);
        const rightLabels = labelPositions.filter(lp => lp.isRightSide);
        leftLabels.sort((a, b) => a.labelY - b.labelY);
        rightLabels.sort((a, b) => a.labelY - b.labelY);
        
        const minLabelSpacing = lineHeight + 8;
        const canvasWidth = chart.width;
        const canvasHeight = chart.height;
        const padding = 15;
        
        const adjustLabelPositions = (labels) => {
            let maxIterations = 10;
            let hasCollisions = true;
            
            while (hasCollisions && maxIterations > 0) {
                hasCollisions = false;
                
                for (let i = 0; i < labels.length; i++) {
                    const current = labels[i];
                    
                    for (let j = 0; j < labels.length; j++) {
                        if (i === j) continue;
                        const other = labels[j];
                        const verticalDistance = Math.abs(current.labelY - other.labelY);
                        
                        if (verticalDistance < minLabelSpacing) {
                            hasCollisions = true;
                            if (current.labelY >= other.labelY) {
                                current.labelY = other.labelY + minLabelSpacing;
                            } else {
                                current.labelY = other.labelY - minLabelSpacing;
                            }
                        }
                    }
                    
                    if (current.labelY - lineHeight / 2 < padding) {
                        current.labelY = padding + lineHeight / 2;
                    } else if (current.labelY + lineHeight / 2 > canvasHeight - padding) {
                        current.labelY = canvasHeight - padding - lineHeight / 2;
                    }
                    
                    if (current.isRightSide) {
                        if (current.labelX + current.textWidth + padding > canvasWidth) {
                            current.labelX = canvasWidth - current.textWidth - padding;
                        }
                    } else {
                        if (current.labelX - current.textWidth - padding < 0) {
                            current.labelX = current.textWidth + padding;
                        }
                    }
                }
                
                maxIterations--;
            }
        };
        
        adjustLabelPositions(leftLabels);
        adjustLabelPositions(rightLabels);
        labelPositions.sort((a, b) => a.index - b.index);
        
        labelPositions.forEach((labelPos) => {
            ctx.fillStyle = '#000';
            ctx.strokeStyle = '#000';
            ctx.lineWidth = 1;
            
            ctx.beginPath();
            ctx.moveTo(labelPos.sliceEdgeX, labelPos.sliceEdgeY);
            ctx.lineTo(labelPos.labelX, labelPos.labelY);
            ctx.stroke();
            
            if (labelPos.isRightSide) {
                ctx.textAlign = 'left';
            } else {
                ctx.textAlign = 'right';
            }
            ctx.textBaseline = 'middle';
            ctx.fillText(labelPos.label, labelPos.labelX, labelPos.labelY);
        });
        
        ctx.restore();
    }
    
    renderPoliciesByMonthChart() {
        const chartContainer = this.template.querySelector('[data-id="policiesByMonthChart"]');
        if (!chartContainer) return;
        
        if (this.chartInstances.policiesByMonth) {
            try {
                this.chartInstances.policiesByMonth.destroy();
            } catch (e) {
                console.error('Error destroying policies by month chart:', e);
            }
        }
        
        if (!window.Chart) return;
        
        let canvas = chartContainer.querySelector('canvas');
        if (!canvas) {
            canvas = document.createElement('canvas');
            chartContainer.appendChild(canvas);
        }
        
        const ctx = canvas.getContext('2d');
        const newCount = this.branchMetrics?.New_Policies_Count__c || 0;
        const renewedCount = this.branchMetrics?.Renew_Policies_Count__c || 0;
        const rewrittenCount = this.branchMetrics?.Rewritten_Policies_Count__c || 0;
        const cancelledCount = this.branchMetrics?.Cancelled_Policies__c || 0;
        
        const maxValue = Math.max(newCount, renewedCount, rewrittenCount, cancelledCount);
        const dynamicMax = this.calculateDynamicMax(maxValue);
        
        this.chartInstances.policiesByMonth = new Chart(ctx, {
            type: 'bar',
            data: {
                labels: ['New', 'Renewed', 'Rewritten', 'Cancelled'],
                datasets: [{
                    label: 'Policies Per Month By Type',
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