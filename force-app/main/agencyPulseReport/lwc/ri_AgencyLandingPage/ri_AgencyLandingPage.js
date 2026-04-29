/**
 * @description Main Landing Page Component for Agency Pulse Report.
 * Admin users see two side-by-side dropdowns: Agency and Branch.
 * Selecting an agency populates the branch dropdown with "All Branches" + that agency's branches.
 * Selecting "All Branches" shows aggregated agency-level data.
 * Selecting a specific branch shows branch-level data.
 * Non-admin users see only the branch dropdown filtered by their Agency_Member__c access.
 * @author System
 * @date 2025
 */
import { LightningElement, track, wire } from 'lwc';
import { loadScript } from 'lightning/platformResourceLoader';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import CHARTJS from '@salesforce/resourceUrl/chartjs';
import getAvailableBranches from '@salesforce/apex/RI_AgencyPulseReportController.getAvailableBranches';
import getBranchForUser from '@salesforce/apex/RI_AgencyPulseReportController.getBranchForUser';
import isUserPlatformOnly from '@salesforce/apex/RI_AgencyPulseReportController.isUserPlatformOnly';
import getAgencyBranchMap from '@salesforce/apex/RI_AgencyPulseReportController.getAgencyBranchMap';
import getBranchMetricRecords from '@salesforce/apex/RI_AgencyPulseReportController.getBranchMetricRecords';
import getComparisonMetrics from '@salesforce/apex/RI_AgencyPulseReportController.getComparisonMetrics';
import getLivePolicyMetrics from '@salesforce/apex/RI_AgencyPulseReportController.getLivePolicyMetrics';
import getTrendData from '@salesforce/apex/RI_AgencyPulseReportController.getTrendData';
import getLatestBranchMetric from '@salesforce/apex/RI_AgencyPulseReportController.getLatestBranchMetric';
import getOrgWideBenchmarksPrimary from '@salesforce/apex/RI_AgencyPulseReportController.getOrgWideBenchmarksPrimary';
import getOrgWideBenchmarksSecondary from '@salesforce/apex/RI_AgencyPulseReportController.getOrgWideBenchmarksSecondary';
import getRetentionRateComparison from '@salesforce/apex/RI_AgencyPulseReportController.getRetentionRateComparison';

import { getRecord } from 'lightning/uiRecordApi';
import USER_ID from '@salesforce/user/Id';
import hasAgencyHorizonFullAccess from '@salesforce/customPermission/RNG_Agency_Horizon_Full_Access';

const USER_FIELDS = [
    'User.Profile.Name',
]

const ALL_BRANCHES_VALUE = '__ALL_BRANCHES__';

const TABS = [
    { id: 'highlights',     label: 'Agency Highlights',       kind: 'child',   childSelector: 'c-ri-_-agency-health',      section: 'highlights' },
    { id: 'distributions',  label: 'Distributions',           kind: 'child',   childSelector: 'c-ri-_-agency-health',      section: 'distributions' },
    { id: 'peerBenchmarks', label: 'Peer Benchmarks',         kind: 'child',   childSelector: 'c-ri-_-agency-health',      section: 'peerBenchmarks' },
    { id: 'demographics',   label: 'Customer Demographics',   kind: 'wrapper', wrapper: 'demographics' },
    { id: 'bobGrowth',      label: 'Book of Business Growth', kind: 'child',   childSelector: 'c-ri-_-book-of-business',   section: 'growth' },
    { id: 'bobWaterfall',   label: 'Book of Business Waterfall', kind: 'child', childSelector: 'c-ri-_-book-of-business',  section: 'waterfall' },
    { id: 'trends',         label: 'Trends',                  kind: 'wrapper', wrapper: 'trends' }
];

export default class RiAgencyLandingPage extends LightningElement {
    @track selectedBranch = '';
    @track selectedAgency = '';
    @track loading = false;
    @track chartLibraryLoaded = false;
    @track selectedPeriodType = 'Monthly';
    @track selectedPeriodValue = '';

    // Dropdown options
    @track agencyOptions = [];
    @track branchOptions = [];
    _agencyBranchMap = {};
    _allBranchOptions = [];

    // Raw data
    @track trendData = [];

    // Live policy data for Agency Highlights
    @track liveAgencyData = null;
    @track branchTrendData = [];

    // Processed data for child components
    @track agencyHealthData = {};
    @track peerBenchmarksData = {};
    @track orgBenchmarks = {};
    @track comparisonData = [];
    @track retentionRateData = null;

    // Platform user flag — hides dashboard content for Platform/Hive users
    @track isPlatformUser = false;

    // Per-section loading flags
    @track loadingHighlights = false;
    @track loadingComparison = false;
    @track loadingTrends = false;

    userId = USER_ID;
    userProfile = '';
    profileToGrantFullAccess = ['System Administrator', 'RNG Service User'];
    @track adminMode = false;

    // Tab navigation state
    @track activeTab = TABS[0].id;
    _scrollHandlerAttached = false;
    _scrollHandler = null;
    _suppressScrollSync = false;
    _suppressScrollSyncTimer = null;

    @wire(getRecord, { recordId: '$userId', fields: USER_FIELDS })
    wiredUser({ error, data }) {
        if (data) {
            this.userProfile = data.fields.Profile.value.fields.Name.value;
            this.adminMode = hasAgencyHorizonFullAccess
                || this.profileToGrantFullAccess.includes(this.userProfile);
            this.getAllBranches();
        }
    }

    // ─── Computed getters ───────────────────────────────────────────────────

    get selectedAgencyValue() {
        return this.selectedAgency || '';
    }

    get selectedBranchValue() {
        if (this.adminMode && !this.selectedBranch) {
            return ALL_BRANCHES_VALUE;
        }
        return this.selectedBranch || '';
    }

    get isAgencyMode() {
        return !!this.selectedAgency && (!this.selectedBranch || this.selectedBranch === ALL_BRANCHES_VALUE);
    }

    get currentBranchName() {
        if (this.isAgencyMode) return null;
        return (this.selectedBranch && this.selectedBranch.trim()) || null;
    }

    get currentAgencyName() {
        return this.isAgencyMode ? this.selectedAgency : null;
    }

    get tabs() {
        return TABS.map(t => ({
            id: t.id,
            label: t.label,
            isActive: t.id === this.activeTab,
            cssClass: t.id === this.activeTab ? 'tab-pill is-active' : 'tab-pill'
        }));
    }

    // ─── Branch loading ─────────────────────────────────────────────────────

    getAllBranches() {
        getAvailableBranches().then(result => {
            this._allBranchOptions = result.map(branch => ({
                label: branch,
                value: branch
            }));

            if (this.adminMode) {
                this.buildAdminDropdowns();
            } else {
                this.branchOptions = this._allBranchOptions;
                this.getAllBranchesForFiltering();
            }
        }).catch(error => {
            this.showError('Error loading branches', error.body?.message || error.message);
        });
    }

    buildAdminDropdowns() {
        getAgencyBranchMap().then(agencyMap => {
            this._agencyBranchMap = agencyMap;

            this.agencyOptions = Object.keys(agencyMap).sort().map(agency => ({
                label: agency,
                value: agency
            }));

            if (this.agencyOptions.length > 0 && !this.selectedAgency) {
                this.selectedAgency = this.agencyOptions[0].value;
                this.updateBranchOptionsForAgency();
                setTimeout(() => this.loadData(), 100);
            }
        }).catch(() => {
            // Fallback: no agency mapping, show all branches
            this.branchOptions = this._allBranchOptions;
            if (this.branchOptions.length > 0 && !this.selectedBranch) {
                this.selectedBranch = this.branchOptions[0].value;
                setTimeout(() => this.loadData(), 100);
            }
        });
    }

    updateBranchOptionsForAgency() {
        const agencyBranches = this._agencyBranchMap[this.selectedAgency] || [];
        this.branchOptions = [
            { label: 'All Branches', value: ALL_BRANCHES_VALUE },
            ...agencyBranches.map(b => ({ label: b, value: b }))
        ];
        this.selectedBranch = '';
    }

    getAllBranchesForFiltering() {
        isUserPlatformOnly({ userId: this.userId }).then(platformOnly => {
            if (platformOnly) {
                // Hide dashboard — user's Employee Account Branch is "Platform"
                this.isPlatformUser = true;
                return;
            }
            return getBranchForUser({ userId: this.userId }).then(result => {
                const userBranchNames = result;
                this.branchOptions = this._allBranchOptions.filter(branch => userBranchNames.includes(branch.value));

                if (this.branchOptions.length > 0 && !this.selectedBranch) {
                    this.selectedBranch = this.branchOptions[0].value;
                    setTimeout(() => this.loadData(), 100);
                }
            });
        }).catch(error => {
            this.showError('Error loading corresponding branch', error.body?.message || error.message);
        });
    }

    // ─── Event handlers ─────────────────────────────────────────────────────

    handleAgencyChange(event) {
        this.selectedAgency = event.detail.value;
        this.updateBranchOptionsForAgency();
        this.loadData();
    }

    handleBranchChange(event) {
        const val = event.detail.value;
        this.selectedBranch = (val === ALL_BRANCHES_VALUE) ? '' : val;
        this.loadData();
    }

    handleTabClick(event) {
        const tabId = event.currentTarget.dataset.tabId;
        const tab = TABS.find(t => t.id === tabId);
        if (!tab) return;
        this.activeTab = tabId;
        this.scrollToTab(tab);
    }

    scrollToTab(tab) {
        // Suppress scroll-sync briefly so smooth scroll doesn't flicker active tab
        this._suppressScrollSync = true;
        if (this._suppressScrollSyncTimer) clearTimeout(this._suppressScrollSyncTimer);
        this._suppressScrollSyncTimer = setTimeout(() => {
            this._suppressScrollSync = false;
        }, 700);

        const scrollRoot = this.template.querySelector('.card-scroll');
        const el = this._getTabElement(tab);
        if (!scrollRoot || !el) return;

        const stickyTab = this.template.querySelector('.tab-strip-container');
        const offset = (stickyTab ? stickyTab.offsetHeight : 0) + 8;
        const elTop = el.getBoundingClientRect().top;
        const rootTop = scrollRoot.getBoundingClientRect().top;
        const target = Math.max(0, scrollRoot.scrollTop + (elTop - rootTop) - offset);
        scrollRoot.scrollTo({ top: target, behavior: 'smooth' });
    }

    _getTabElement(tab) {
        if (tab.kind === 'wrapper') {
            return this.template.querySelector(`[data-tab-wrapper="${tab.wrapper}"]`);
        }
        const child = this.template.querySelector(tab.childSelector);
        return (child && typeof child.getSectionElement === 'function')
            ? child.getSectionElement(tab.section)
            : null;
    }

    _updateActiveTabFromScroll() {
        if (this._suppressScrollSync) return;
        const scrollRoot = this.template.querySelector('.card-scroll');
        if (!scrollRoot) return;

        const rootTop = scrollRoot.getBoundingClientRect().top;
        const threshold = rootTop + 80;

        let active = this.activeTab;
        for (const tab of TABS) {
            const el = this._getTabElement(tab);
            if (!el) continue;
            const top = el.getBoundingClientRect().top;
            if (top <= threshold) {
                active = tab.id;
            }
        }
        if (active !== this.activeTab) {
            this.activeTab = active;
        }
    }

    // ─── Lifecycle ──────────────────────────────────────────────────────────

    connectedCallback() {
        this.loadChartLibrary();
        this.initializeDefaultPeriod();
    }

    renderedCallback() {
        if (this._scrollHandlerAttached) return;
        const scrollRoot = this.template.querySelector('.card-scroll');
        if (!scrollRoot) return;
        let lastCall = 0;
        let pending = null;
        this._scrollHandler = () => {
            const now = Date.now();
            const wait = 120;
            const remaining = wait - (now - lastCall);
            if (remaining <= 0) {
                if (pending) { clearTimeout(pending); pending = null; }
                lastCall = now;
                this._updateActiveTabFromScroll();
            } else if (!pending) {
                pending = setTimeout(() => {
                    lastCall = Date.now();
                    pending = null;
                    this._updateActiveTabFromScroll();
                }, remaining);
            }
        };
        scrollRoot.addEventListener('scroll', this._scrollHandler, { passive: true });
        this._scrollHandlerAttached = true;
    }

    disconnectedCallback() {
        const scrollRoot = this.template.querySelector('.card-scroll');
        if (scrollRoot && this._scrollHandler) {
            scrollRoot.removeEventListener('scroll', this._scrollHandler);
        }
        if (this._suppressScrollSyncTimer) clearTimeout(this._suppressScrollSyncTimer);
    }

    initializeDefaultPeriod() {
        const currentDate = new Date();
        const monthNames = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
        this.selectedPeriodType = 'Monthly';
        this.selectedPeriodValue = monthNames[currentDate.getMonth()];
    }

    async loadChartLibrary() {
        if (this.chartLibraryLoaded) return;
        try {
            await loadScript(this, CHARTJS);
            this.chartLibraryLoaded = true;
        } catch (error) {
            console.error('Error loading Chart.js:', error);
            this.showError('Error loading chart library', 'Please refresh the page');
        }
    }

    // ─── Data loading ───────────────────────────────────────────────────────

    async loadData() {
        if ((!this.selectedBranch && !this.selectedAgency) || !this.selectedPeriodType || !this.selectedPeriodValue) return;

        // Reset data and set per-section loading flags
        this.liveAgencyData = null;
        this.comparisonData = [];
        this.branchTrendData = [];
        this.loadingHighlights = true;
        this.loadingComparison = true;
        this.loadingTrends = true;

        try {
            await Promise.all([
                this.loadBranchMetrics(),
                this.loadCompareMetrics(),
                this.loadLivePolicyMetrics(),
                this.loadBranchTrend(),
                this.loadPeerBenchmarks(),
                this.loadOrgBenchmarks(),
                this.loadRetentionRateComparison()
            ]);
        } catch (error) {
            this.showError('Error loading data', error.body?.message || error.message);
        }
    }

    async loadRetentionRateComparison() {
        try {
            const branchName = this.currentBranchName;
            const agencyName = this.currentAgencyName;
            const periodType = this.selectedPeriodType;
            const periodValue = this.selectedPeriodValue;
            this.retentionRateData = await getRetentionRateComparison({ branchName, agencyName, periodType, periodValue });
        } catch (error) {
            this.showError('Error loading retention rates', error.body?.message || error.message);
        }
    }

    async loadLivePolicyMetrics() {
        try {
            const branchName = this.currentBranchName;
            const agencyName = this.currentAgencyName;
            const periodType = this.selectedPeriodType;
            const periodValue = this.selectedPeriodValue;
            const result = await getLivePolicyMetrics({ branchName, agencyName, periodType, periodValue });
            this.liveAgencyData = Object.assign({}, result, { totalActiveBranches: this.branchOptions.length - (this.adminMode ? 1 : 0) });
        } catch (error) {
            this.showError('Error loading live policy metrics', error.body?.message || error.message);
        } finally {
            this.loadingHighlights = false;
        }
    }

    async loadBranchTrend() {
        try {
            const branchName = this.currentBranchName;
            const agencyName = this.currentAgencyName;
            this.branchTrendData = await getTrendData({ branchName, agencyName, monthsBack: 12 });
        } catch (error) {
            this.showError('Error loading branch trend', error.body?.message || error.message);
        } finally {
            this.loadingTrends = false;
        }
    }

    async loadPeerBenchmarks() {
        try {
            const branchName = this.currentBranchName;
            const agencyName = this.currentAgencyName;
            const record = await getLatestBranchMetric({ branchName, agencyName });
            if (record) {
                this.peerBenchmarksData = record;
            }
        } catch (error) {
            this.showError('Error loading peer benchmarks', error.body?.message || error.message);
        }
    }

    async loadOrgBenchmarks() {
        try {
            const [primary, secondary] = await Promise.all([
                getOrgWideBenchmarksPrimary(),
                getOrgWideBenchmarksSecondary()
            ]);
            const totalPolicies = (primary.personalPolicies || 0) + (secondary.otherPolicies || 0);
            const totalPremium = (primary.personalPremium || 0) + (secondary.otherPremium || 0);
            const totalCustomers = primary.totalDistinctCustomers || 0;
            this.orgBenchmarks = {
                policiesPerCustomer: totalCustomers > 0 ? totalPolicies / totalCustomers : 0,
                premiumPerCustomer: totalCustomers > 0 ? totalPremium / totalCustomers : 0,
                personalPct: totalPremium > 0 ? (primary.personalPremium / totalPremium) * 100 : 0,
                commercialPct: totalPremium > 0 ? (secondary.commercialPremium / totalPremium) * 100 : 0
            };
        } catch (error) {
            console.error('[OrgBenchmarks] error:', error);
            this.showError('Error loading org benchmarks', error.body?.message || error.message);
        }
    }

    async loadBranchMetrics() {
        try {
            const branchName = this.currentBranchName;
            const agencyName = this.currentAgencyName;
            const periodType = this.selectedPeriodType;
            const periodValue = this.selectedPeriodValue;
            const branchMetricRecords = await getBranchMetricRecords({ branchName, agencyName, periodType, periodValue });

            if (branchMetricRecords && branchMetricRecords.length > 0) {
                const sortedRecords = [...branchMetricRecords].sort((a, b) => {
                    const dateA = new Date(a.Snapshot_Date__c);
                    const dateB = new Date(b.Snapshot_Date__c);
                    return dateB - dateA;
                });
                this.agencyHealthData = sortedRecords[0];
                this.peerBenchmarksData = sortedRecords[0];
                this.trendData = sortedRecords;
            }
        } catch (error) {
            this.showError('Error loading data', error.body?.message || error.message);
        }
    }

    async loadCompareMetrics() {
        try {
            const branchName = this.currentBranchName;
            const agencyName = this.currentAgencyName;
            const periodType = this.selectedPeriodType;
            const periodValue = this.selectedPeriodValue;
            const comparisonMetrics = await getComparisonMetrics({ branchName, agencyName, periodType, periodValue });
            this.comparisonData = comparisonMetrics;
        } catch (error) {
            this.showError('Error loading demo graphics', error.body?.message || error.message);
        } finally {
            this.loadingComparison = false;
        }
    }

    showError(title, message) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: 'error'
            })
        );
    }
}
