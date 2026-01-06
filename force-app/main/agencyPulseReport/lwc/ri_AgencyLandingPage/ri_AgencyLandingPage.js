/**
 * @description Main Landing Page Component for Agency Pulse Report
 * @author System
 * @date 2025
 */
import { LightningElement, track, wire, api } from 'lwc';
import { loadScript } from 'lightning/platformResourceLoader';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import CHARTJS from '@salesforce/resourceUrl/chartjs';
import getAvailableBranches from '@salesforce/apex/RI_AgencyPulseReportController.getAvailableBranches';
import getBranchForUser from '@salesforce/apex/RI_AgencyPulseReportController.getBranchForUser';
import getBranchMetricRecords from '@salesforce/apex/RI_AgencyPulseReportController.getBranchMetricRecords';
import getComparisonMetrics from '@salesforce/apex/RI_AgencyPulseReportController.getComparisonMetrics';
import getDistributionSnapshots from '@salesforce/apex/RI_AgencyPulseReportController.getDistributionSnapshots';

import { getRecord } from 'lightning/uiRecordApi';
import USER_ID from '@salesforce/user/Id';

const USER_FIELDS = [
    'User.Profile.Name',
]

export default class RiAgencyLandingPage extends LightningElement {
    @track selectedBranch = '';
    @track branches = [];
    @track loading = false;
    @track chartLibraryLoaded = false;
    @track selectedPeriodType = 'Monthly';
    @track selectedPeriodValue = '';
    
    // Raw data
    @track distributionSnapshots = {};
    @track trendData = [];
    
    // Processed data for child components
    @track agencyHealthData = {};
    @track peerBenchmarksData = {};
    @track comparisonData = [];
    @track appendixData = {};

    userId = USER_ID;
    userProfile = '';
    profileToGrantFullAccess = ['System Administrator', 'RNG Service User'];
    @track adminMode = false;
    @track modals = {
        timePeriod: false
    };

    @wire(getRecord, { recordId: '$userId', fields: USER_FIELDS })
    wiredUser({ error, data }) {
        if (data) {
            this.userProfile = data.fields.Profile.value.fields.Name.value;
            this.adminMode = this.profileToGrantFullAccess.includes(this.userProfile);
            this.getAllBranches();
        }
    }

    getAllBranches() {
        getAvailableBranches().then(result => {
            const allBranches = result.map(branch => ({
                label: branch,
                value: branch
            }));

            if (this.adminMode) {
                this.branches = allBranches;
                if (this.branches.length > 0 && !this.selectedBranch) {
                    this.selectedBranch = this.branches[0].value;
                    setTimeout(() => {
                        if (this.selectedBranch) {
                            this.loadData();
                        }
                    }, 100);
                }
            } else {
                this.getAllBranchesForFiltering(allBranches);
            }
        }).catch(error => {
            this.showError('Error loading branches', error.body?.message || error.message);
        });
    }

    getAllBranchesForFiltering(allBranches) {
        getBranchForUser({ userId: this.userId }).then(result => {
            const userBranchNames = result;
            this.branches = allBranches.filter(branch => userBranchNames.includes(branch.value));
            if (this.branches.length > 0 && !this.selectedBranch) {
                this.selectedBranch = this.branches[0].value;
                setTimeout(() => {
                    if (this.selectedBranch) {
                        this.loadData();
                    }
                }, 100);
            }
        }).catch(error => {
            this.showError('Error loading corresponding branch', error.body?.message || error.message);
        });
    }

    connectedCallback() {
        this.loadChartLibrary();
        this.initializeDefaultPeriod();
    }

    get selectedTimePeriod() {
        return this.selectedPeriodType + ' Metrics for : ' + this.selectedPeriodValue;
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

    handleBranchChange(event) {
        this.selectedBranch = event.detail.value;
        this.loadData();
    }

    handleOpenTimePeriodModal() {
        this.modals.timePeriod = true;
    }

    handleCloseTimePeriodModal() {
        this.modals.timePeriod = false;
    }

    handleSelectTimePeriod(event) {
        const { periodType, periodValue } = event.detail;
        this.selectedPeriodType = periodType;
        this.selectedPeriodValue = periodValue;
        this.modals.timePeriod = false;
        this.loadData();
    }

    async loadData() {
        if (!this.selectedBranch || !this.selectedPeriodType || !this.selectedPeriodValue) return;
        this.loading = true;

        try {
            await Promise.all([
                this.loadBranchMetrics(),
                this.loadCompareMetrics(),
                this.loadDistributionSnapshots()
            ]);
        } catch (error) {
            this.showError('Error loading data', error.body?.message || error.message);
        } finally {
            this.loading = false;
        }
    }

    async loadBranchMetrics() {
        try {
            const branchName = (this.selectedBranch && this.selectedBranch.trim()) || null;
            const periodType = this.selectedPeriodType;
            const periodValue = this.selectedPeriodValue;
            const branchMetricRecords = await getBranchMetricRecords({ branchName, periodType, periodValue });
            
            if (branchMetricRecords && branchMetricRecords.length > 0) {
                const sortedRecords = [...branchMetricRecords].sort((a, b) => {
                    const dateA = new Date(a.Snapshot_Date__c);
                    const dateB = new Date(b.Snapshot_Date__c);
                    return dateB - dateA; // descending order (latest first)
                });
                this.agencyHealthData = sortedRecords[0];
                this.peerBenchmarksData = sortedRecords[0];
                this.appendixData = sortedRecords[0];
                this.trendData = sortedRecords;
            }
        } catch (error) {
            this.showError('Error loading data', error.body?.message || error.message);
        } finally {
            this.loading = false;
        }
    }

    async loadCompareMetrics() {
        try {
            const branchName = (this.selectedBranch && this.selectedBranch.trim()) || null;
            const periodType = this.selectedPeriodType;
            const periodValue = this.selectedPeriodValue;
            const comparisonMetrics = await getComparisonMetrics({ branchName, periodType, periodValue });
            this.comparisonData = comparisonMetrics;
        } catch (error) {
            this.showError('Error loading demo graphics', error.body?.message || error.message);
        }
    }

    async loadDistributionSnapshots() {
        try {
            const branchName = (this.selectedBranch && this.selectedBranch.trim()) || null;
            const periodType = this.selectedPeriodType;
            const periodValue = this.selectedPeriodValue;
            const dataSet = await getDistributionSnapshots({ branchName, periodType, periodValue });
            this.distributionSnapshots = dataSet;
        } catch (error) {
            this.showError('Error loading distribution snapshots', error.body?.message || error.message);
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