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
import getLatestSnapshotDate from '@salesforce/apex/RI_AgencyPulseReportController.getLatestSnapshotDate';
import getBranchMetrics from '@salesforce/apex/RI_AgencyPulseReportController.getBranchMetrics';
import getDistributionSnapshots from '@salesforce/apex/RI_AgencyPulseReportController.getDistributionSnapshots';
import getTrendData from '@salesforce/apex/RI_AgencyPulseReportController.getTrendData';
import getDistributionByCarrierLOBState from '@salesforce/apex/RI_AgencyPulseReportController.getDistributionByCarrierLOBState';
import getBranchMetricRecords from '@salesforce/apex/RI_AgencyPulseReportController.getBranchMetricRecords';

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
    @track branchMetrics = null;
    @track distributionSnapshots = {
        lob: [],
        carrier: [],
        state: [],
        all: []
    };
    @track trendData = [];
    
    // Processed data for child components
    @track agencyHealthData = {};
    @track peerBenchmarksData = {};
    @track customerDemographicsData = {};
    @track bookOfBusinessData = {};
    @track trendsData = {};
    @track distributionTablesData = {};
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
            }

            let snapshotDate = null;
            snapshotDate = await getLatestSnapshotDate({ 
                branchName: branchName
            });
           
            // Load all data in parallel
            const [metrics, lobSnapshots, carrierSnapshots, stateSnapshots, allSnapshots, trends] = await Promise.all([
                getBranchMetrics({ branchName, snapshotDate }),
                getDistributionSnapshots({ branchName, dimensionType: 'LOB', snapshotDate }),
                getDistributionSnapshots({ branchName, dimensionType: 'Carrier', snapshotDate }),
                getDistributionSnapshots({ branchName, dimensionType: 'State', snapshotDate }),
                getDistributionByCarrierLOBState({ branchName, snapshotDate }),
                getTrendData({ branchName, monthsBack: 12 })
            ]);
            
            this.branchMetrics = metrics;
            this.distributionSnapshots = {
                lob: lobSnapshots || [],
                carrier: carrierSnapshots || [],
                state: stateSnapshots || [],
                all: allSnapshots || []
            };
            this.trendData = trends || [];
            
            // Process data for each section
            this.processAllSections();
            
        } catch (error) {
            this.showError('Error loading data', error.body?.message || error.message);
        } finally {
            this.loading = false;
        }
    }

    processAllSections() {
        // this.processAgencyHealthData();
        this.processPeerBenchmarksData();
        this.processCustomerDemographicsData();
        this.processBookOfBusinessData();
        this.processTrendsData();
        this.processDistributionTablesData();
        this.processAppendixData();
    }

    processAgencyHealthData() {
        const m = this.branchMetrics || {};
        this.agencyHealthData = {
            newPolicies: m.New_Policies_Count__c || 0,
            newPoliciesFormatted: this.formatNumber(m.New_Policies_Count__c || 0),
            totalPolicies: m.Total_Active_Policies__c || 0,
            totalPoliciesFormatted: this.formatNumber(m.Total_Active_Policies__c || 0),
            cancelledPolicies: m.Cancelled_Policies__c || 0,
            cancelledPoliciesFormatted: this.formatNumber(m.Cancelled_Policies__c || 0),
            totalCustomers: m.Total_Customers__c || 0,
            totalCustomersFormatted: this.formatNumber(m.Total_Customers__c || 0),
            newCustomers: m.New_Customers_Count__c || 0,
            newCustomersFormatted: this.formatNumber(m.New_Customers_Count__c || 0),
            lostCustomers: m.Lost_Customers_Count__c || 0,
            lostCustomersFormatted: this.formatNumber(m.Lost_Customers_Count__c || 0),
            totalPremium: m.Total_Premium__c || 0,
            totalPremiumFormatted: this.formatCurrency(m.Total_Premium__c || 0),
            personalPremium: m.Personal_Premium__c || 0,
            personalPremiumFormatted: this.formatCurrency(m.Personal_Premium__c || 0),
            commercialPremium: m.Commercial_Premium__c || 0,
            commercialPremiumFormatted: this.formatCurrency(m.Commercial_Premium__c || 0),
            benefitsPremium: m.Benefits_Premium__c || 0,
            benefitsPremiumFormatted: this.formatCurrency(m.Benefits_Premium__c || 0),
            truckingPremium: m.Trucking_Premium__c || 0,
            truckingPremiumFormatted: this.formatCurrency(m.Trucking_Premium__c || 0),
            personalSplit: m.Personal_Split_Percentage__c || 0,
            personalSplitFormatted: this.formatPercentage(m.Personal_Split_Percentage__c || 0),
            commercialSplit: m.Commercial_Split_Percentage__c || 0,
            commercialSplitFormatted: this.formatPercentage(m.Commercial_Split_Percentage__c || 0),
            benefitsSplit: m.Benefits_Split_Percentage__c || 0,
            benefitsSplitFormatted: this.formatPercentage(m.Benefits_Split_Percentage__c || 0),
            truckingSplit: m.Trucking_Split_Percentage__c || 0,
            truckingSplitFormatted: this.formatPercentage(m.Trucking_Split_Percentage__c || 0)
        };
    }

    processPeerBenchmarksData() {
        const m = this.branchMetrics || {};
        
        const totalPremium = m.Total_Premium__c || 0;
        const personalPremium = m.Personal_Premium__c || 0;
        const commercialPremium = m.Commercial_Premium__c || 0;
        
        const personalPremiumPercent = totalPremium > 0 ? (personalPremium / totalPremium) * 100 : 0;
        const commercialPremiumPercent = totalPremium > 0 ? (commercialPremium / totalPremium) * 100 : 0;
        
        const personalFormatted = personalPremiumPercent % 1 === 0 
            ? personalPremiumPercent.toFixed(0) 
            : personalPremiumPercent.toFixed(1);
        const commercialFormatted = commercialPremiumPercent.toFixed(2);
        
        this.peerBenchmarksData = {
            policiesPerCustomer: m.Policies_Per_Customer__c || 0,
            benchmarkPoliciesPerCustomer: 1.64,
            premiumPerCustomer: m.Premium_Per_Customer__c || 0,
            benchmarkPremiumPerCustomer: 2401,
            personalCommercialSplit: `${personalFormatted}/${commercialFormatted}`,
            benchmarkPersonalCommercialSplit: '80.9/19.1',
            customerLongevity: m.Customer_Longevity__c || 0,
            benchmarkLongevity: 3.10
        };
    }

    processCustomerDemographicsData() {
        const m = this.branchMetrics || {};
        this.customerDemographicsData = {
            added: m.New_Customers_Count__c || 0,
            lost: m.Lost_Customers_Count__c || 0,
            retained: m.Retained_Customers_Count__c || 0,
            retainedFormatted: this.formatNumber(m.Retained_Customers_Count__c || 0),
            policiesPerCustomer: m.Policies_Per_Customer__c || 0,
            premiumPerCustomer: m.Premium_Per_Customer__c || 0,
            premiumPerCustomerFormatted: this.formatCurrency(m.Premium_Per_Customer__c || 0),
            premiumPerPolicy: m.Premium_Per_Policy__c || 0,
            premiumPerPolicyFormatted: this.formatCurrency(m.Premium_Per_Policy__c || 0),
            customerLongevity: m.Customer_Longevity__c || 0,
            customersWithEmail: m.Customers_With_Email__c || 0,
            customersWithEmailFormatted: this.formatNumber(m.Customers_With_Email__c || 0),
            retentionRate: m.Customer_Retention_Rate__c || 0,
            retentionRateFormatted: this.formatPercentage(m.Customer_Retention_Rate__c || 0),
            personalCustomers: m.Personal_Customer__c || 0,
            personalCustomersFormatted: this.formatNumber(m.Personal_Customer__c || 0),
            commercialCustomers: m.Commercial_Customer__c || 0,
            commercialCustomersFormatted: this.formatNumber(m.Commercial_Customer__c || 0)
        };
    }

    processBookOfBusinessData() {
        const processDistributionData = (items) => {
            if (!items || items.length === 0) return [];
            
            const sorted = [...items].sort((a, b) => {
                const premiumA = a.Annualized_Premium__c || 0;
                const premiumB = b.Annualized_Premium__c || 0;
                return premiumB - premiumA;
            });
            
            const totalPremium = sorted.reduce((sum, item) => sum + (item.Annualized_Premium__c || 0), 0);
            if (totalPremium === 0) return [];
            
            const top5 = sorted.slice(0, 5).map(item => {
                const premium = item.Annualized_Premium__c || 0;
                const percentage = (premium / totalPremium) * 100;
                return {
                    name: item.Dimension_Value__c || 'Unknown',
                    value: premium,
                    percentage: percentage,
                    label: `${item.Dimension_Value__c || 'Unknown'}: ${percentage.toFixed(2)}%`
                };
            });
            
            const othersPremium = sorted.slice(5).reduce((sum, item) => sum + (item.Annualized_Premium__c || 0), 0);
            if (othersPremium > 0) {
                const othersPercentage = (othersPremium / totalPremium) * 100;
                top5.push({
                    name: 'Others',
                    value: othersPremium,
                    percentage: othersPercentage,
                    label: `Others: ${othersPercentage.toFixed(2)}%`
                });
            }
            
            return top5;
        };
        
        const top5LOB = processDistributionData(this.distributionSnapshots.lob || []);
        const top5Carriers = processDistributionData(this.distributionSnapshots.carrier || []);
        
        const m = this.branchMetrics || {};
        this.bookOfBusinessData = {
            top5LOB,
            top5Carriers,
            branchMetrics: this.branchMetrics,
            formattedMetrics: {
                Total_Active_Policies__c: this.formatNumber(m.Total_Active_Policies__c || 0),
                Personal_Policies_Count__c: this.formatNumber(m.Personal_Policies_Count__c || 0),
                Commercial_Policies_Count__c: this.formatNumber(m.Commercial_Policies_Count__c || 0),
                Total_Annualized_Premium__c: this.formatCurrency(m.Total_Annualized_Premium__c || 0),
                Personal_Premium__c: this.formatCurrency(m.Personal_Premium__c || 0),
                Commercial_Premium__c: this.formatCurrency(m.Commercial_Premium__c || 0),
                New_Policies_Count__c: this.formatNumber(m.New_Policies_Count__c || 0),
                Renew_Policies_Count__c: this.formatNumber(m.Renew_Policies_Count__c || 0),
                Rewritten_Policies_Count__c: this.formatNumber(m.Rewritten_Policies_Count__c || 0),
                Cancelled_Policies__c: this.formatNumber(m.Cancelled_Policies__c || 0)
            }
        };
    }

    processTrendsData() {
        if (!this.trendData || this.trendData.length === 0) {
            this.trendsData = {
                trendData: [],
                labels: [],
                totalCustomers: [],
                lostCustomers: [],
                totalPolicies: [],
                totalPremium: []
            };
            return;
        }
        
        // Filter out entries with invalid dates and map the data
        const validData = this.trendData.filter(d => d.Snapshot_Date__c);
        
        if (validData.length === 0) {
            this.trendsData = {
                trendData: [],
                labels: [],
                totalCustomers: [],
                lostCustomers: [],
                totalPolicies: [],
                totalPremium: []
            };
            return;
        }
        
        this.trendsData = {
            trendData: validData,
            labels: validData.map(d => {
                const date = new Date(d.Snapshot_Date__c);
                return date.toLocaleDateString('en-US', { month: 'short', year: 'numeric' });
            }),
            totalCustomers: validData.map(d => d.Total_Customers__c || 0),
            lostCustomers: validData.map(d => d.Lost_Customers_Count__c || 0),
            totalPolicies: validData.map(d => d.Total_Active_Policies__c || 0),
            totalPremium: validData.map(d => d.Total_Annualized_Premium__c || 0)
        };
    }

    processDistributionTablesData() {
        const formatDistributionItem = (item) => ({
            ...item,
            Policy_Distribution_Percentage__c_Formatted: this.formatPercentage(item.Policy_Distribution_Percentage__c || 0),
            Policy_Count__c_Formatted: this.formatNumber(item.Policy_Count__c || 0),
            Annualized_Premium__c_Formatted: this.formatCurrency(item.Annualized_Premium__c || 0)
        });
        
        const formatCarrierLOBStateItem = (item) => ({
            ...item,
            Policy_Distribution_Percentage__c_Formatted: this.formatPercentage(item.Policy_Distribution_Percentage__c || 0),
            Policy_Count__c_Formatted: this.formatNumber(item.Policy_Count__c || 0),
            Annualized_Premium__c_Formatted: this.formatCurrency(item.Annualized_Premium__c || 0),
            LOB_Value: item.Dimension_Type__c === 'LOB' ? item.Dimension_Value__c : '',
            State_Value: item.Dimension_Type__c === 'State' ? item.Dimension_Value__c : ''
        });
        
        this.distributionTablesData = {
            byState: (this.distributionSnapshots.state || []).map(formatDistributionItem),
            byCarrier: (this.distributionSnapshots.carrier || []).map(formatDistributionItem),
            byLOB: (this.distributionSnapshots.lob || []).map(formatDistributionItem),
            byCarrierLOBState: (this.distributionSnapshots.all || []).map(formatCarrierLOBStateItem)
        };
    }

    processAppendixData() {
        const m = this.branchMetrics || {};
        this.appendixData = {
            summary: {
                totalCustomers: m.Total_Customers__c || 0,
                totalCustomersFormatted: this.formatNumber(m.Total_Customers__c || 0),
                totalPolicies: m.Total_Active_Policies__c || 0,
                totalPoliciesFormatted: this.formatNumber(m.Total_Active_Policies__c || 0),
                totalPremium: m.Total_Annualized_Premium__c || 0,
                totalPremiumFormatted: this.formatCurrency(m.Total_Annualized_Premium__c || 0),
                personalCommercialSplit: `${(m.Personal_Split_Percentage__c || 0).toFixed(1)}/${(m.Commercial_Split_Percentage__c || 0).toFixed(1)}`
            },
            customers: {
                total: m.Total_Customers__c || 0,
                totalFormatted: this.formatNumber(m.Total_Customers__c || 0),
                personal: m.Personal_Customer__c || 0,
                personalFormatted: this.formatNumber(m.Personal_Customer__c || 0),
                commercial: m.Commercial_Customer__c || 0,
                commercialFormatted: this.formatNumber(m.Commercial_Customer__c || 0),
                retained: m.Retained_Customers_Count__c || 0,
                retainedFormatted: this.formatNumber(m.Retained_Customers_Count__c || 0),
                added: m.New_Customers_Count__c || 0,
                addedFormatted: this.formatNumber(m.New_Customers_Count__c || 0),
                lost: m.Lost_Customers_Count__c || 0,
                lostFormatted: this.formatNumber(m.Lost_Customers_Count__c || 0),
                longevity: m.Customer_Longevity__c || 0,
                withEmail: m.Customers_With_Email__c || 0,
                withEmailFormatted: this.formatNumber(m.Customers_With_Email__c || 0)
            },
            policies: {
                totalPremium: m.Total_Annualized_Premium__c || 0,
                totalPremiumFormatted: this.formatCurrency(m.Total_Annualized_Premium__c || 0),
                personalPremium: m.Personal_Premium__c || 0,
                personalPremiumFormatted: this.formatCurrency(m.Personal_Premium__c || 0),
                commercialPremium: m.Commercial_Premium__c || 0,
                commercialPremiumFormatted: this.formatCurrency(m.Commercial_Premium__c || 0),
                totalPolicies: m.Total_Active_Policies__c || 0,
                totalPoliciesFormatted: this.formatNumber(m.Total_Active_Policies__c || 0),
                personalPolicies: m.Personal_Policies_Count__c || 0,
                personalPoliciesFormatted: this.formatNumber(m.Personal_Policies_Count__c || 0),
                commercialPolicies: m.Commercial_Policies_Count__c || 0,
                commercialPoliciesFormatted: this.formatNumber(m.Commercial_Policies_Count__c || 0),
                policiesPerCustomer: m.Policies_Per_Customer__c || 0,
                premiumPerCustomer: m.Premium_Per_Customer__c || 0,
                premiumPerCustomerFormatted: this.formatCurrency(m.Premium_Per_Customer__c || 0),
                premiumPerPolicy: m.Premium_Per_Policy__c || 0,
                premiumPerPolicyFormatted: this.formatCurrency(m.Premium_Per_Policy__c || 0),
                renewals: m.Renew_Policies_Count__c || 0,
                renewalsFormatted: this.formatNumber(m.Renew_Policies_Count__c || 0),
                newBusiness: m.New_Policies_Count__c || 0,
                newBusinessFormatted: this.formatNumber(m.New_Policies_Count__c || 0),
                cancellations: m.Cancelled_Policies__c || 0,
                cancellationsFormatted: this.formatNumber(m.Cancelled_Policies__c || 0),
                rewrites: m.Rewritten_Policies_Count__c || 0,
                rewritesFormatted: this.formatNumber(m.Rewritten_Policies_Count__c || 0)
            }
        };
    }

    // Utility methods
    formatCurrency(value) {
        if (!value) return '$0';
        return new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD', minimumFractionDigits: 0 }).format(value);
    }

    formatNumber(value) {
        if (!value) return '0';
        return new Intl.NumberFormat('en-US').format(value);
    }

    formatPercentage(value) {
        if (!value) return '0%';
        return `${value.toFixed(2)}%`;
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