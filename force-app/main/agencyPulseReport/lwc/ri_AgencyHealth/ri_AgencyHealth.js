import { LightningElement, api, track } from 'lwc';

// Renegade palette — ordered for max contrast in the top pie slices:
// Dark Blue, Pink, Gold, Light Blue, Coral, Green Light, Pale Blue, Coral Light, Muted, Cream
const CHART_COLORS = [
    '#232A40', '#FFC2DA', '#B19164', '#B1E7FC', '#F26B43',
    '#C8E6C9', '#D7F2FC', '#FDD4E4', '#E0DDD6', '#FCF5EB'
];

export default class RiAgencyHealth extends LightningElement {
    @api chartLibraryLoaded;

    @track recordData = null;
    @track peerBenchmarkItems = [];
    @track snapshotMonth = '';

    _branchTrendData = [];
    _orgBenchmarks = {};
    _previousDataString = null;
    _renderAttempted = false;
    _chartInstances = {};

    // ─── @api: live policy data (from getLivePolicyMetrics) ───────────────────

    @api
    get agencyHealthData() {
        return this.recordData;
    }

    set agencyHealthData(value) {
        if (value && typeof value === 'object') {
            const totalActivePolicies = value.totalActivePolicies ?? 0;
            const totalCustomers = value.totalCustomers ?? 0;
            const avgPolicyDensity = totalCustomers > 0 ? totalActivePolicies / totalCustomers : 0;

            this.recordData = {
                newPoliciesCount: value.newPoliciesCount ?? 0,
                newPoliciesCountFormatted: this.formatNumber(value.newPoliciesCount ?? 0),
                lostPoliciesCount: value.lostPoliciesCount ?? 0,
                lostPoliciesCountFormatted: this.formatNumber(value.lostPoliciesCount ?? 0),
                totalActivePolicies,
                totalActivePoliciesFormatted: this.formatNumber(totalActivePolicies),
                totalCustomers,
                totalCustomersFormatted: this.formatNumber(totalCustomers),
                totalActivePremium: value.totalActivePremium ?? 0,
                totalActivePremiumFormatted: this.formatAbbreviatedCurrency(value.totalActivePremium ?? 0),
                avgPolicyDensity,
                avgPolicyDensityFormatted: avgPolicyDensity.toFixed(2),
                totalActiveBranches: value.totalActiveBranches ?? 0,
                totalActiveBranchesFormatted: this.formatNumber(value.totalActiveBranches ?? 0),
                lobBreakdown: value.lobBreakdown ?? [],
                carrierBreakdown: value.carrierBreakdown ?? []
            };
        }
    }

    // ─── @api: snapshot data for peer benchmarks (from Branch_Metric__c) ─────

    @api
    get peerBenchmarksData() {
        return this.peerBenchmarkItems;
    }

    set peerBenchmarksData(value) {
        if (value) {
            this._lastPeerSnapshotValue = value;
            this.snapshotMonth = this.extractMonthFromDate(value.Snapshot_Date__c);
            const personalCommercialSplit = this.calculatePersonalCommercialSplit(value);
            const policiesPerCustomer = Number(value.Policies_Per_Customer__c) || 0;
            const premiumPerCustomer = Number(value.Premium_Per_Customer__c) || 0;
            const customerLongevity = Number(value.Customer_Longevity__c) || 0;

            this.peerBenchmarkItems = [
                this.buildPoliciesPerCustomerItem(policiesPerCustomer),
                this.buildPremiumPerCustomerItem(premiumPerCustomer),
                this.buildPersonalCommercialSplitItem(personalCommercialSplit),
                this.buildCustomerLongevityItem(customerLongevity)
            ];
        }
    }

    // ─── @api: Branch_Metric__c trend data for BoB Growth chart ─────────────

    @api
    get branchTrendData() {
        return this._branchTrendData;
    }

    set branchTrendData(value) {
        this._branchTrendData = Array.isArray(value) ? value : [];
        // Force chart re-render when trend data arrives after initial renderedCallback
        if (this._branchTrendData.length > 0 && this.chartLibraryLoaded && window.Chart) {
            this._previousDataString = null;
            setTimeout(() => {
                this._renderAllCharts();
            }, 300);
        }
    }

    // ─── @api: org-wide benchmark values (from getOrgWideBenchmarks) ─────────

    @api
    get orgBenchmarks() {
        return this._orgBenchmarks;
    }

    set orgBenchmarks(value) {
        if (value) {
            this._orgBenchmarks = value;
            // Re-render peer benchmarks if snapshot data already arrived
            if (this.peerBenchmarkItems.length > 0) {
                this._rebuildPeerBenchmarkItems();
            }
        }
    }

    // ─── Computed getters ──────────────────────────────────────────────────────

    get hasLiveData() {
        return this.recordData !== null;
    }

    get hasPeerBenchmarksData() {
        return this.peerBenchmarkItems && this.peerBenchmarkItems.length > 0;
    }

    get _chartsDataString() {
        return JSON.stringify({
            lob: this.recordData?.lobBreakdown,
            carrier: this.recordData?.carrierBreakdown,
            trend: this._branchTrendData
        });
    }

    // ─── Lifecycle ─────────────────────────────────────────────────────────────

    renderedCallback() {
        if (this.chartLibraryLoaded && window.Chart) {
            const currentString = this._chartsDataString;
            if (currentString !== this._previousDataString || !this._renderAttempted) {
                this._previousDataString = currentString;
                this._renderAttempted = true;
                setTimeout(() => {
                    this._renderAllCharts();
                }, 300);
            }
        } else if (!this.hasLiveData) {
            this._renderAttempted = false;
        }
    }

    disconnectedCallback() {
        this._destroyCharts();
    }

    // ─── @api: scroll navigation for parent tab strip ──────────────────────────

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

    // ─── Chart helpers ─────────────────────────────────────────────────────────

    _destroyCharts() {
        Object.keys(this._chartInstances).forEach(key => {
            if (this._chartInstances[key]) {
                try {
                    this._chartInstances[key].destroy();
                } catch (e) {
                    // ignore
                }
            }
        });
        this._chartInstances = {};
    }

    _renderAllCharts() {
        if (this.recordData?.lobBreakdown?.length > 0) {
            this._renderLobPieChart();
        }
        if (this.recordData?.carrierBreakdown?.length > 0) {
            this._renderCarrierBarChart();
        }
        if (this._branchTrendData?.length > 0) {
            this._renderBobGrowthChart();
        }
    }

    _getOrCreateCanvas(containerId) {
        const container = this.template.querySelector(`[data-id="${containerId}"]`);
        if (!container) return null;

        if (this._chartInstances[containerId]) {
            try {
                this._chartInstances[containerId].destroy();
            } catch (e) {
                // ignore
            }
        }

        let canvas = container.querySelector('canvas');
        if (!canvas) {
            canvas = document.createElement('canvas');
            container.appendChild(canvas);
        }
        return canvas;
    }

    _renderLobPieChart() {
        const canvas = this._getOrCreateCanvas('lobChart');
        if (!canvas) return;

        const labels = this.recordData.lobBreakdown.map(d => d.lob || 'Unknown');
        const data = this.recordData.lobBreakdown.map(d => d.premium || 0);

        const pieLabelPlugin = {
            id: 'piePctLabels',
            afterDatasetsDraw(chart) {
                const { ctx } = chart;
                ctx.save();
                chart.data.datasets.forEach((dataset, di) => {
                    const meta = chart.getDatasetMeta(di);
                    if (meta.hidden) return;
                    const total = dataset.data.reduce((a, b) => a + b, 0);
                    meta.data.forEach((el, i) => {
                        const val = dataset.data[i];
                        const pct = total > 0 ? ((val / total) * 100) : 0;
                        if (pct < 4) return;
                        const pos = el.tooltipPosition();
                        ctx.fillStyle = '#FFFFFF';
                        ctx.font = 'bold 11px sans-serif';
                        ctx.textAlign = 'center';
                        ctx.textBaseline = 'middle';
                        ctx.fillText(pct.toFixed(1) + '%', pos.x, pos.y);
                    });
                });
                ctx.restore();
            }
        };

        this._chartInstances['lobChart'] = new window.Chart(canvas.getContext('2d'), {
            type: 'pie',
            data: {
                labels,
                datasets: [{
                    data,
                    backgroundColor: CHART_COLORS.slice(0, labels.length),
                    borderWidth: 2,
                    borderColor: '#ffffff'
                }]
            },
            plugins: [pieLabelPlugin],
            options: {
                responsive: true,
                maintainAspectRatio: false,
                layout: {
                    padding: { left: 10, right: 10, top: 5, bottom: 5 }
                },
                plugins: {
                    legend: {
                        position: 'right',
                        align: 'center',
                        labels: {
                            boxWidth: 10,
                            usePointStyle: true,
                            pointStyle: 'circle',
                            padding: 8,
                            font: { size: 11 },
                            color: '#232A40'
                        }
                    },
                    tooltip: {
                        callbacks: {
                            label: (context) => {
                                const total = context.dataset.data.reduce((a, b) => a + b, 0);
                                const pct = total > 0 ? ((context.parsed / total) * 100).toFixed(1) : 0;
                                return `${context.label}: ${this.formatNumber(context.parsed)} (${pct}%)`;
                            }
                        }
                    },
                }
            }
        });
    }

    _renderCarrierBarChart() {
        const canvas = this._getOrCreateCanvas('carrierChart');
        if (!canvas) return;

        const sorted = [...this.recordData.carrierBreakdown].sort(
            (a, b) => (b.premium || 0) - (a.premium || 0)
        );
        const labels = sorted.map(d => d.carrier || 'Unknown');
        const data = sorted.map(d => d.premium || 0);

        // Set dynamic height based on number of carriers (40px per bar)
        const container = canvas.parentElement;
        const dynamicHeight = Math.max(350, labels.length * 40);
        container.style.minHeight = dynamicHeight + 'px';

        const carrierBarLabelPlugin = {
            id: 'carrierBarLabels',
            afterDatasetsDraw(chart) {
                const { ctx } = chart;
                chart.data.datasets.forEach((dataset, di) => {
                    const meta = chart.getDatasetMeta(di);
                    if (meta.hidden) return;
                    meta.data.forEach((bar, i) => {
                        const v = dataset.data[i];
                        if (!v) return;
                        let label;
                        if (v >= 1000000) label = '$' + (v / 1000000).toFixed(2) + 'M';
                        else if (v >= 1000) label = '$' + (v / 1000).toFixed(1) + 'K';
                        else label = '$' + v.toFixed(0);
                        ctx.save();
                        ctx.font = 'bold 11px sans-serif';
                        ctx.textBaseline = 'middle';
                        // Always place label just outside the end of the bar, dark text on light background
                        ctx.fillStyle = '#232A40';
                        ctx.textAlign = 'left';
                        ctx.fillText(label, bar.x + 6, bar.y);
                        ctx.restore();
                    });
                });
            }
        };

        this._chartInstances['carrierChart'] = new window.Chart(canvas.getContext('2d'), {
            type: 'bar',
            data: {
                labels,
                datasets: [{
                    label: 'Annualized Premium',
                    data,
                    backgroundColor: '#B1E7FC',
                    borderColor: '#232A40',
                    borderWidth: 1
                }]
            },
            plugins: [carrierBarLabelPlugin],
            options: {
                indexAxis: 'y',
                responsive: true,
                maintainAspectRatio: false,
                layout: {
                    padding: { right: 60 }
                },
                plugins: {
                    legend: { display: false },
                    tooltip: {
                        callbacks: {
                            label: (context) => {
                                const v = context.parsed.x;
                                if (v >= 1000000) return `Premium: $${(v / 1000000).toFixed(2)}M`;
                                if (v >= 1000) return `Premium: $${(v / 1000).toFixed(1)}K`;
                                return `Premium: $${v.toFixed(0)}`;
                            }
                        }
                    }
                },
                scales: {
                    y: {
                        ticks: {
                            font: { size: 11 },
                            color: '#000000',
                            crossAlign: 'far'
                        },
                        grid: { display: false }
                    },
                    x: {
                        beginAtZero: true,
                        grid: { display: false },
                        ticks: {
                            callback: (v) => {
                                if (v >= 1000000) {
                                    const n = v / 1000000;
                                    return '$' + (n % 1 === 0 ? n.toFixed(0) : n.toFixed(1)) + 'M';
                                }
                                if (v >= 1000) {
                                    const n = v / 1000;
                                    return '$' + (n % 1 === 0 ? n.toFixed(0) : n.toFixed(1)) + 'K';
                                }
                                return '$' + v;
                            }
                        }
                    }
                }
            }
        });
    }

    _renderBobGrowthChart() {
        const canvas = this._getOrCreateCanvas('bobChart');
        if (!canvas) return;

        // Department annualized premium fields from Branch_Metric__c
        const DEPARTMENTS = [
            { key: 'Personal_Premium__c',   label: 'Personal',   color: '#B1E7FC' },
            { key: 'Commercial_Premium__c',  label: 'Commercial', color: '#232A40' },
            { key: 'Trucking_Premium__c',    label: 'Trucking',   color: '#FFC2DA' },
            { key: 'Benefits_Premium__c',    label: 'Benefits',   color: '#C8E6C9' }
        ];

        // Sort records by date ascending, keep the latest record per month
        const monthMap = {};
        [...this._branchTrendData]
            .sort((a, b) => new Date(a.Snapshot_Date__c) - new Date(b.Snapshot_Date__c))
            .forEach(record => {
                const parts = (record.Snapshot_Date__c || '').split('-');
                if (parts.length < 3) return;
                const monthKey = new Date(parts[0], parseInt(parts[1], 10) - 1, 1)
                    .toLocaleString('en-US', { month: 'short', year: 'numeric' });
                monthMap[monthKey] = record;
            });

        const sortedMonths = Object.keys(monthMap);

        const datasets = DEPARTMENTS.map(dept => ({
            type: 'bar',
            label: dept.label,
            data: sortedMonths.map(m => monthMap[m][dept.key] || 0),
            backgroundColor: dept.color,
            borderWidth: 1,
            order: 2
        }));

        // Inforce Policies count line on secondary Y axis
        const totals = sortedMonths.map(m => monthMap[m].Total_Active_Policies__c || 0);
        datasets.push({
            type: 'line',
            label: 'Inforce Policies',
            data: totals,
            borderColor: '#F26B43',
            backgroundColor: 'rgba(242,107,67,0.1)',
            tension: 0.4,
            pointRadius: 5,
            pointHoverRadius: 7,
            pointBackgroundColor: '#F26B43',
            fill: false,
            order: 1,
            yAxisID: 'yLine'
        });

        const formatCurrency = (v) => {
            if (v >= 1000000) {
                const n = v / 1000000;
                return '$' + (n % 1 === 0 ? n.toFixed(0) : n.toFixed(1)) + 'M';
            }
            if (v >= 1000) {
                const n = v / 1000;
                return '$' + (n % 1 === 0 ? n.toFixed(0) : n.toFixed(1)) + 'K';
            }
            return '$' + v.toFixed(0);
        };

        const fmtPremium = (v) => {
            if (v >= 1000000) return '$' + (v / 1000000).toFixed(1) + 'M';
            if (v >= 1000) return '$' + (v / 1000).toFixed(1) + 'K';
            return '$' + v.toFixed(0);
        };

        const drawLabelWithBackground = (ctx, text, x, y, textBaseline) => {
            ctx.font = 'bold 10px sans-serif';
            ctx.textAlign = 'center';
            ctx.textBaseline = textBaseline;
            const pad = 2;
            const w = ctx.measureText(text).width + pad * 2;
            const h = 13;
            const bgY = textBaseline === 'bottom' ? y - h : y;
            ctx.fillStyle = 'rgba(255,255,255,0.85)';
            ctx.fillRect(x - w / 2, bgY, w, h);
        };

        const bobLabelPlugin = {
            id: 'bobLineLabels',
            afterDatasetsDraw(chart) {
                const { ctx } = chart;

                // 1. Stacked bar total premium — drawn INSIDE top of bar
                const barDatasets = chart.data.datasets.filter(d => d.type === 'bar' || !d.yAxisID);
                const numPoints = chart.data.labels.length;
                for (let i = 0; i < numPoints; i++) {
                    let stackTotal = 0;
                    let topY = null;
                    barDatasets.forEach((dataset) => {
                        const meta = chart.getDatasetMeta(chart.data.datasets.indexOf(dataset));
                        if (meta.hidden) return;
                        stackTotal += dataset.data[i] || 0;
                        const bar = meta.data[i];
                        if (bar && (topY === null || bar.y < topY)) topY = bar.y;
                    });
                    if (stackTotal > 0 && topY !== null) {
                        ctx.save();
                        const label = fmtPremium(stackTotal);
                        // Draw inside bar just below its top edge
                        const labelY = topY + 14;
                        drawLabelWithBackground(ctx, label, chart.getDatasetMeta(0).data[i].x, labelY, 'bottom');
                        ctx.font = 'bold 10px sans-serif';
                        ctx.textAlign = 'center';
                        ctx.textBaseline = 'bottom';
                        ctx.fillStyle = '#333';
                        ctx.fillText(label, chart.getDatasetMeta(0).data[i].x, labelY);
                        ctx.restore();
                    }
                }

                // 2. Line point labels (Inforce Policies count) — above the line point
                // Collect bar top positions to avoid overlap
                const barTopPositions = [];
                for (let i = 0; i < numPoints; i++) {
                    let topY2 = null;
                    barDatasets.forEach((dataset) => {
                        const meta2 = chart.getDatasetMeta(chart.data.datasets.indexOf(dataset));
                        if (meta2.hidden) { return; }
                        const bar = meta2.data[i];
                        if (bar && (topY2 === null || bar.y < topY2)) { topY2 = bar.y; }
                    });
                    barTopPositions.push(topY2);
                }

                chart.data.datasets.forEach((dataset, di) => {
                    if (dataset.yAxisID !== 'yLine') { return; }
                    const meta = chart.getDatasetMeta(di);
                    if (meta.hidden) { return; }
                    ctx.save();
                    meta.data.forEach((point, i) => {
                        const val = dataset.data[i];
                        if (val == null) { return; }
                        const label = val >= 1000 ? (val / 1000).toFixed(1) + 'k' : String(val);
                        // Push label higher if it would overlap with bar label
                        let labelY = point.y - 12;
                        const barTop = barTopPositions[i];
                        if (barTop !== null && Math.abs(labelY - (barTop + 14)) < 20) {
                            labelY = Math.min(point.y, barTop) - 20;
                        }
                        drawLabelWithBackground(ctx, label, point.x, labelY, 'bottom');
                        ctx.font = 'bold 10px sans-serif';
                        ctx.textAlign = 'center';
                        ctx.textBaseline = 'bottom';
                        ctx.fillStyle = '#F26B43';
                        ctx.fillText(label, point.x, labelY);
                    });
                    ctx.restore();
                });
            }
        };

        this._chartInstances['bobChart'] = new window.Chart(canvas.getContext('2d'), {
            type: 'bar',
            data: { labels: sortedMonths, datasets },
            plugins: [bobLabelPlugin],
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: {
                        position: 'top',
                        align: 'center',
                        labels: {
                            usePointStyle: true,
                            pointStyle: 'circle',
                            boxWidth: 10,
                            padding: 14,
                            font: { size: 11 },
                            color: '#232A40'
                        }
                    },
                    tooltip: {
                        callbacks: {
                            label: (context) =>
                                context.dataset.yAxisID === 'yLine'
                                    ? `${context.dataset.label}: ${this.formatNumber(context.parsed.y)}`
                                    : `${context.dataset.label}: ${formatCurrency(context.parsed.y)}`
                        }
                    }
                },
                scales: {
                    x: { stacked: true, grid: { display: false }, border: { display: true, color: '#d0d0d0' } },
                    y: {
                        stacked: true,
                        beginAtZero: true,
                        grid: { display: false },
                        border: { display: true, color: '#d0d0d0' },
                        ticks: {
                            callback: (v) => formatCurrency(v),
                            tickLength: 0
                        }
                    },
                    yLine: {
                        type: 'linear',
                        position: 'right',
                        beginAtZero: true,
                        min: 0,
                        grid: { drawOnChartArea: false, display: false },
                        border: { display: true, color: '#d0d0d0' },
                        ticks: {
                            callback: (v) => this.formatNumberAbbreviated(v),
                            tickLength: 0
                        }
                    }
                }
            }
        });
    }

    // ─── Peer Benchmark rebuild helper ────────────────────────────────────────

    _rebuildPeerBenchmarkItems() {
        const snap = this._lastPeerSnapshotValue;
        if (!snap) return;
        const personalCommercialSplit = this.calculatePersonalCommercialSplit(snap);
        this.peerBenchmarkItems = [
            this.buildPoliciesPerCustomerItem(Number(snap.Policies_Per_Customer__c) || 0),
            this.buildPremiumPerCustomerItem(Number(snap.Premium_Per_Customer__c) || 0),
            this.buildPersonalCommercialSplitItem(personalCommercialSplit),
            this.buildCustomerLongevityItem(Number(snap.Customer_Longevity__c) || 0)
        ];
    }

    // ─── Peer Benchmark builders ───────────────────────────────────────────────

    extractMonthFromDate(dateString) {
        if (!dateString) return '';
        const parts = dateString.split('-');
        const monthNames = [
            'January', 'February', 'March', 'April', 'May', 'June',
            'July', 'August', 'September', 'October', 'November', 'December'
        ];
        return monthNames[parseInt(parts[1], 10) - 1] || '';
    }

    calculatePersonalCommercialSplit(value) {
        const totalPremium = value.Total_Annualized_Premium__c || 0;
        const personalPremium = value.Personal_Premium__c || 0;
        const commercialPremium = value.Commercial_Premium__c || 0;
        if (totalPremium === 0) return '0/0';
        const personalPct = (personalPremium / totalPremium) * 100;
        const commercialPct = (commercialPremium / totalPremium) * 100;
        return `${Math.round(personalPct)}/${Math.round(commercialPct)}`;
    }

    buildPoliciesPerCustomerItem(value) {
        const benchmark = 2.98;
        const isAbove = value >= benchmark;
        return {
            key: 'policiesPerCustomer',
            title: 'Policies Per Customer',
            currentValue: value.toFixed(2),
            benchmarkValue: Number(benchmark).toFixed(2),
            status: isAbove ? 'ABOVE' : 'BELOW',
            statusClass: isAbove ? 'status-badge status-badge-success' : 'status-badge status-badge-warning',
            arrowClass: isAbove ? 'arrow-above' : 'arrow-below',
            isAbove,
            description: 'On average, how many policies each customer has with you',
            tooltip: 'On average, how many policies each customer has with you'
        };
    }

    buildPremiumPerCustomerItem(value) {
        const benchmark = this._orgBenchmarks?.premiumPerCustomer ?? 0;
        const isAbove = value >= benchmark;
        return {
            key: 'premiumPerCustomer',
            title: 'Premium Per Customer',
            currentValue: this.formatCurrency(Math.round(value)),
            benchmarkValue: this.formatCurrency(Math.round(benchmark)),
            status: isAbove ? 'ABOVE' : 'BELOW',
            statusClass: isAbove ? 'status-badge status-badge-success' : 'status-badge status-badge-warning',
            arrowClass: isAbove ? 'arrow-above' : 'arrow-below',
            isAbove,
            description: 'On average, how much premium each customer pays you per year',
            tooltip: 'On average, how much premium each customer pays you per year'
        };
    }

    buildPersonalCommercialSplitItem(value) {
        const orgPersonalPct   = this._orgBenchmarks?.personalPct   ?? 0;
        const orgCommercialPct = this._orgBenchmarks?.commercialPct ?? 0;
        const benchmark = `${Math.round(orgPersonalPct)}/${Math.round(orgCommercialPct)}`;
        const personalPercent = parseFloat(value.split('/')[0]) || 0;
        const isAbove = personalPercent >= orgPersonalPct;
        return {
            key: 'personalCommercialSplit',
            title: 'Personal / Commercial Split',
            currentValue: value,
            benchmarkValue: benchmark,
            status: isAbove ? 'ABOVE' : 'BELOW',
            statusClass: isAbove ? 'status-badge status-badge-success' : 'status-badge status-badge-warning',
            arrowClass: isAbove ? 'arrow-above' : 'arrow-below',
            isAbove,
            description: 'How your book splits between personal and commercial lines',
            tooltip: 'How your book splits between personal and commercial lines'
        };
    }

    buildCustomerLongevityItem(value) {
        const benchmark = 2.5;
        const isAbove = value >= benchmark;
        return {
            key: 'customerLongevity',
            title: 'Customer Longevity',
            currentValue: value.toFixed(2),
            benchmarkValue: benchmark.toFixed(2),
            status: isAbove ? 'ABOVE' : 'BELOW',
            statusClass: isAbove ? 'status-badge status-badge-success' : 'status-badge status-badge-warning',
            arrowClass: isAbove ? 'arrow-above' : 'arrow-below',
            isAbove,
            description: 'How long your customers have been with your agency on average',
            tooltip: 'How long your customers have been with your agency on average'
        };
    }

    // ─── Formatting utilities ──────────────────────────────────────────────────

    formatNumber(value) {
        if (!value) return '0';
        return new Intl.NumberFormat('en-US').format(value);
    }

    formatCurrency(value) {
        if (!value) return '$0';
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            minimumFractionDigits: 0
        }).format(value);
    }

    formatAbbreviatedCurrency(value) {
        if (!value) return '$0';
        if (value >= 1000000) return '$' + (value / 1000000).toFixed(2) + 'M';
        if (value >= 1000) return '$' + (value / 1000).toFixed(1) + 'K';
        return '$' + value.toFixed(0);
    }

    formatNumberAbbreviated(value) {
        if (!value || value === 0) return '0';
        const absValue = Math.abs(value);
        const sign = value < 0 ? '-' : '';
        if (absValue >= 1000000) {
            const n = absValue / 1000000;
            return `${sign}${n % 1 === 0 ? n.toFixed(0) : n.toFixed(1)}M`;
        }
        if (absValue >= 1000) {
            const n = absValue / 1000;
            return `${sign}${n % 1 === 0 ? n.toFixed(0) : n.toFixed(1)}k`;
        }
        return `${sign}${absValue.toFixed(0)}`;
    }
}
