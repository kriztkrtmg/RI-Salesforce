/**
 * @description Agency Pulse Report LWC Component
 * @author System
 * @date 2025
 */
import { LightningElement, track, wire, api } from 'lwc';
import { loadScript } from 'lightning/platformResourceLoader';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import CHARTJS from '@salesforce/resourceUrl/chartjs';
import getAvailableBranches from '@salesforce/apex/RI_AgencyPulseReportController.getAvailableBranches';
import getAvailableAgencies from '@salesforce/apex/RI_AgencyPulseReportController.getAvailableAgencies';
import getLatestSnapshotDate from '@salesforce/apex/RI_AgencyPulseReportController.getLatestSnapshotDate';
import getBranchMetrics from '@salesforce/apex/RI_AgencyPulseReportController.getBranchMetrics';
import getDistributionSnapshots from '@salesforce/apex/RI_AgencyPulseReportController.getDistributionSnapshots';
import getTrendData from '@salesforce/apex/RI_AgencyPulseReportController.getTrendData';
import getDistributionByCarrierLOBState from '@salesforce/apex/RI_AgencyPulseReportController.getDistributionByCarrierLOBState';

export default class AgencyPulseReport extends LightningElement {
    @track selectedBranch = '';
    @track selectedAgency = '';
    @track selectedDate = '';
    @track branches = [];
    @track agencies = [];
    @track branchMetrics = null;
    @track distributionSnapshots = [];
    @track trendData = [];
    @track loading = false;
    @track chartLibraryLoaded = false;
    
    // Chart instances
    @track chartInstances = {};
    
    // Data for different sections - initialized with default values
    @track agencyHealthData = {
        newPoliciesFormatted: '0',
        totalPoliciesFormatted: '0',
        cancelledPoliciesFormatted: '0',
        totalCustomersFormatted: '0',
        newCustomersFormatted: '0',
        lostCustomersFormatted: '0',
        totalPremiumFormatted: '$0',
        personalPremiumFormatted: '$0',
        commercialPremiumFormatted: '$0',
        personalSplitFormatted: '0%',
        commercialSplitFormatted: '0%'
    };
    @track peerBenchmarksData = {
        policiesPerCustomer: 0,
        premiumPerCustomer: 0,
        personalCommercialSplit: '0.0/0.0',
        customerLongevity: 0
    };
    @track customerDemographicsData = {
        policiesPerCustomer: 0,
        premiumPerCustomerFormatted: '$0',
        premiumPerPolicyFormatted: '$0',
        customerLongevity: 0,
        customersWithEmailFormatted: '0',
        retainedFormatted: '0',
        retentionRateFormatted: '0%',
        personalCustomersFormatted: '0',
        commercialCustomersFormatted: '0'
    };
    @track bookOfBusinessData = {
        formattedMetrics: {
            Total_Active_Policies__c: '0',
            Personal_Policies_Count__c: '0',
            Commercial_Policies_Count__c: '0',
            Total_Annualized_Premium__c: '$0',
            Personal_Premium__c: '$0',
            Commercial_Premium__c: '$0',
            New_Policies_Count__c: '0',
            Renew_Policies_Count__c: '0',
            Rewritten_Policies_Count__c: '0',
            Cancelled_Policies__c: '0'
        },
        top5LOB: [],
        top5Carriers: []
    };
    @track trendsData = {
        trendData: [],
        labels: [],
        totalCustomers: [],
        lostCustomers: [],
        totalPolicies: [],
        totalPremium: []
    };
    @track distributionTablesData = {
        byState: [],
        byCarrier: [],
        byLOB: [],
        byCarrierLOBState: []
    };
    @track appendixData = {
        summary: {
            totalCustomersFormatted: '0',
            totalPoliciesFormatted: '0',
            totalPremiumFormatted: '$0',
            personalCommercialSplit: '0.0/0.0'
        },
        customers: {
            totalFormatted: '0',
            personalFormatted: '0',
            commercialFormatted: '0',
            retainedFormatted: '0',
            addedFormatted: '0',
            lostFormatted: '0',
            longevity: 0,
            withEmailFormatted: '0'
        },
        policies: {
            totalPremiumFormatted: '$0',
            personalPremiumFormatted: '$0',
            commercialPremiumFormatted: '$0',
            totalPoliciesFormatted: '0',
            personalPoliciesFormatted: '0',
            commercialPoliciesFormatted: '0',
            policiesPerCustomer: 0,
            premiumPerCustomerFormatted: '$0',
            premiumPerPolicyFormatted: '$0',
            renewalsFormatted: '0',
            newBusinessFormatted: '0',
            cancellationsFormatted: '0',
            rewritesFormatted: '0'
        }
    };


    @wire(getAvailableBranches)
    wiredBranches({ error, data }) {
        if (data) {
            this.branches = data.map(branch => ({ label: branch, value: branch }));
            // Auto-select first branch if no filters are selected yet
            if (this.branches.length > 0 && !this.selectedBranch && !this.selectedAgency) {
                this.selectedBranch = this.branches[0].value;
                // Load data after a small delay to allow agencies to load if they exist
                setTimeout(() => {
                    if (this.selectedBranch || this.selectedAgency) {
                        this.loadData();
                    }
                }, 100);
            }
        } else if (error) {
            this.showError('Error loading branches', error.body?.message || error.message);
        }
    }

    @wire(getAvailableAgencies)
    wiredAgencies({ error, data }) {
        if (data) {
            this.agencies = data.map(agency => ({ label: agency, value: agency }));
            // Auto-select first agency only if no branch was auto-selected
            if (this.agencies.length > 0 && !this.selectedAgency && !this.selectedBranch) {
                this.selectedAgency = this.agencies[0].value;
                // Load data after a small delay
                setTimeout(() => {
                    if (this.selectedBranch || this.selectedAgency) {
                        this.loadData();
                    }
                }, 100);
            }
        } else if (error) {
            this.showError('Error loading agencies', error.body?.message || error.message);
        }
    }

    connectedCallback() {
        this.loadChartLibrary();
        
        // Listen for PDF export request from child component
        this.addEventListener('requestreportelement', this.handleReportElementRequest.bind(this));
    }

    handleReportElementRequest(event) {
        try {
            const reportElement = this.template.querySelector('.scrollable-content');
            if (event.detail && event.detail.callback) {
                if (reportElement) {
                    event.detail.callback(reportElement);
                } else {
                    console.warn('Report element not found');
                    event.detail.callback(null);
                }
            }
        } catch (error) {
            console.error('Error handling report element request:', error);
            if (event.detail && event.detail.callback) {
                event.detail.callback(null);
            }
        }
    }

    // Getter for report content element to pass to export component
    get reportContentElement() {
        return this.template.querySelector('.scrollable-content');
    }

    async loadChartLibrary() {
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

    handleAgencyChange(event) {
        this.selectedAgency = event.detail.value;
        this.loadData();
    }

    handleDateChange(event) {
        // lightning-input returns the value in event.target.value
        this.selectedDate = event.target.value || '';
        if (this.selectedBranch || this.selectedAgency) {
            this.loadData();
        }
    }



    destroyCharts() {
        Object.keys(this.chartInstances).forEach(key => {
            if (this.chartInstances[key]) {
                try {
                    this.chartInstances[key].destroy();
                } catch (e) {
                    console.error('Error destroying chart:', e);
                }
                this.chartInstances[key] = null;
            }
        });
    }

    async loadData() {
        if (!this.selectedBranch && !this.selectedAgency) return;
        
        this.loading = true;
        try {
            // Normalize empty strings to null for Apex
            const branchName = (this.selectedBranch && this.selectedBranch.trim()) || null;
            const agencyName = (this.selectedAgency && this.selectedAgency.trim()) || null;
            
            // Use selected date if provided, otherwise get latest snapshot date
            let snapshotDate = null;
            if (this.selectedDate) {
                snapshotDate = this.selectedDate;
            } else {
                snapshotDate = await getLatestSnapshotDate({ 
                    branchName: branchName, 
                    agencyName: agencyName 
                });
            }
            
            // Load branch metrics
            const metrics = await getBranchMetrics({ 
                branchName: branchName,
                agencyName: agencyName,
                snapshotDate: snapshotDate 
            });
            this.branchMetrics = metrics;
            
            // Load distribution snapshots for different dimensions
            const [lobSnapshots, carrierSnapshots, stateSnapshots, allSnapshots] = await Promise.all([
                getDistributionSnapshots({ 
                    branchName: branchName, 
                    agencyName: agencyName,
                    dimensionType: 'LOB', 
                    snapshotDate: snapshotDate 
                }),
                getDistributionSnapshots({ 
                    branchName: branchName, 
                    agencyName: agencyName,
                    dimensionType: 'Carrier', 
                    snapshotDate: snapshotDate 
                }),
                getDistributionSnapshots({ 
                    branchName: branchName, 
                    agencyName: agencyName,
                    dimensionType: 'State', 
                    snapshotDate: snapshotDate 
                }),
                getDistributionByCarrierLOBState({ 
                    branchName: branchName, 
                    agencyName: agencyName,
                    snapshotDate: snapshotDate 
                })
            ]);
            
            this.distributionSnapshots = {
                lob: lobSnapshots || [],
                carrier: carrierSnapshots || [],
                state: stateSnapshots || [],
                all: allSnapshots || []
            };
            
            // Load trend data
            const trends = await getTrendData({ 
                branchName: branchName, 
                agencyName: agencyName,
                monthsBack: 12 
            });
            this.trendData = trends || [];
            
            // Process data for each section
            this.processAgencyHealthData();
            this.processPeerBenchmarksData();
            this.processCustomerDemographicsData();
            this.processBookOfBusinessData();
            this.processTrendsData();
            this.processDistributionTablesData();
            this.processAppendixData();
            
            // Render charts after data is loaded
            setTimeout(() => {
                this.renderCharts();
            }, 100);
            
        } catch (error) {
            this.showError('Error loading data', error.body?.message || error.message);
        } finally {
            this.loading = false;
        }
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
        
        // Calculate premium percentages from actual premium values
        const totalPremium = m.Total_Premium__c || 0;
        const personalPremium = m.Personal_Premium__c || 0;
        const commercialPremium = m.Commercial_Premium__c || 0;
        
        // Calculate percentages: (premium / total) * 100
        const personalPremiumPercent = totalPremium > 0 ? (personalPremium / totalPremium) * 100 : 0;
        const commercialPremiumPercent = totalPremium > 0 ? (commercialPremium / totalPremium) * 100 : 0;
        
        // Format: Personal as whole number or 1 decimal, Commercial as 2 decimals
        // e.g., 95% and 4.125% -> "95/4.12"
        const personalFormatted = personalPremiumPercent % 1 === 0 
            ? personalPremiumPercent.toFixed(0) 
            : personalPremiumPercent.toFixed(1);
        const commercialFormatted = commercialPremiumPercent.toFixed(2);
        
        this.peerBenchmarksData = {
            policiesPerCustomer: m.Policies_Per_Customer__c || 0,
            benchmarkPoliciesPerCustomer: 1.64, // Industry benchmark
            premiumPerCustomer: m.Premium_Per_Customer__c || 0,
            benchmarkPremiumPerCustomer: 2401, // Industry benchmark
            personalCommercialSplit: `${personalFormatted}/${commercialFormatted}`,
            benchmarkPersonalCommercialSplit: '80.9/19.1',
            customerLongevity: m.Customer_Longevity__c || 0,
            benchmarkLongevity: 3.10 // Industry benchmark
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
        // Helper function to process distribution data and create top 5 + Others
        const processDistributionData = (items) => {
            if (!items || items.length === 0) return [];
            
            // Sort by Annualized_Premium__c descending
            const sorted = [...items].sort((a, b) => {
                const premiumA = a.Annualized_Premium__c || 0;
                const premiumB = b.Annualized_Premium__c || 0;
                return premiumB - premiumA;
            });
            
            // Calculate total premium
            const totalPremium = sorted.reduce((sum, item) => sum + (item.Annualized_Premium__c || 0), 0);
            
            if (totalPremium === 0) return [];
            
            // Get top 5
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
            
            // Calculate Others (sum of remaining items)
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
        
        // Process LOB and Carrier distribution data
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
        this.trendsData = {
            trendData: this.trendData,
            labels: this.trendData.map(d => {
                if (d.Snapshot_Date__c) {
                    const date = new Date(d.Snapshot_Date__c);
                    return date.toLocaleDateString('en-US', { month: 'short', year: 'numeric' });
                }
                return '';
            }),
            totalCustomers: this.trendData.map(d => d.Total_Customers__c || 0),
            lostCustomers: this.trendData.map(d => d.Lost_Customers_Count__c || 0),
            totalPolicies: this.trendData.map(d => d.Total_Active_Policies__c || 0),
            totalPremium: this.trendData.map(d => d.Total_Annualized_Premium__c || 0)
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

    renderCharts() {
        if (!this.chartLibraryLoaded) {
            setTimeout(() => this.renderCharts(), 500);
            return;
        }
        
        // Check if Chart.js is available
        if (!window.Chart) {
            setTimeout(() => this.renderCharts(), 500);
            return;
        }
        
        // Render all charts
        this.renderCustomerRetentionChart();
        this.renderLOBPieChart();
        this.renderCarrierPieChart();
        this.renderPoliciesByMonthChart();
        this.renderTrendsCharts();
    }

    renderCustomerRetentionChart() {
        const chartContainer = this.template.querySelector('[data-id="customerRetentionChart"]');
        if (!chartContainer) return;
        
        // Destroy existing chart if it exists
        if (this.chartInstances.customerRetention) {
            try {
                this.chartInstances.customerRetention.destroy();
            } catch (e) {
                console.error('Error destroying customer retention chart:', e);
            }
        }
        
        if (!window.Chart) return;
        
        // Create canvas element if it doesn't exist
        let canvas = chartContainer.querySelector('canvas');
        if (!canvas) {
            canvas = document.createElement('canvas');
            chartContainer.appendChild(canvas);
        }
        
        const ctx = canvas.getContext('2d');
        const addedValue = this.customerDemographicsData.added || 0;
        const lostValue = this.customerDemographicsData.lost || 0;
        
        // Calculate dynamic max for y-axis based on data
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
                aspectRatio: 3, // Make chart smaller (wider aspect ratio = shorter height)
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
                            const x = bar.x;
                            const y = bar.y - 5;
                            ctx.fillText(value.toString(), x, y);
                            ctx.restore();
                        });
                    });
                }
            }]
        });
    }

    renderLOBPieChart() {
        const chartContainer = this.template.querySelector('[data-id="lobPieChart"]');
        if (!chartContainer) return;
        
        // Destroy existing chart if it exists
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
        
        // Create canvas element if it doesn't exist
        let canvas = chartContainer.querySelector('canvas');
        if (!canvas) {
            canvas = document.createElement('canvas');
            chartContainer.appendChild(canvas);
        }
        
        const ctx = canvas.getContext('2d');
        
        // Color palette
        const colors = [
            '#7B68EE', // Purple
            '#4ECDC4', // Teal
            '#45B7D1', // Light Blue
            '#FFA07A', // Orange
            '#98D8C8', // Light Green
            '#DDA0DD'  // Plum (for Others)
        ];
        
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
                    padding: {
                        top: 60,
                        bottom: 60,
                        left: 120,
                        right: 120
                    }
                },
                plugins: {
                    legend: {
                        display: false // Hide legend as labels are shown on chart
                    },
                    tooltip: {
                        enabled: true
                    }
                }
            },
            plugins: [{
                id: 'datalabels',
                afterDraw: (chart) => {
                    const ctx = chart.ctx;
                    ctx.save();
                    const centerX = chart.chartArea.left + (chart.chartArea.right - chart.chartArea.left) / 2;
                    const centerY = chart.chartArea.top + (chart.chartArea.bottom - chart.chartArea.top) / 2;
                    const radius = Math.min(chart.chartArea.right - chart.chartArea.left, chart.chartArea.bottom - chart.chartArea.top) / 2 - 20;
                    
                    // Set font for measurements
                    ctx.font = '12px Arial';
                    const fontSize = 12;
                    const lineHeight = fontSize * 1.2;
                    
                    // Collect all label positions first
                    const labelPositions = [];
                    const minPercentageToShow = 0.5; // Hide labels for slices < 0.5%
                    
                    chart.data.datasets.forEach((dataset, datasetIndex) => {
                        const meta = chart.getDatasetMeta(datasetIndex);
                        meta.data.forEach((element, index) => {
                            const item = data[index];
                            if (!item) return;
                            
                            // Skip very small slices
                            if (item.percentage < minPercentageToShow) return;
                            
                            // Use the label directly (it already contains the percentage)
                            const label = item.label || `${item.name || 'Unknown'}: ${item.percentage.toFixed(2)}%`;
                            if (!label) return;
                            
                            // Calculate angle for the center of the slice
                            const angle = (element.startAngle + element.endAngle) / 2;
                            
                            // Calculate position on the edge of the pie slice
                            const sliceEdgeX = centerX + Math.cos(angle) * radius;
                            const sliceEdgeY = centerY + Math.sin(angle) * radius;
                            
                            // Measure text width
                            const textMetrics = ctx.measureText(label);
                            const textWidth = textMetrics.width;
                            
                            // Calculate base label position
                            const baseDistance = radius + 60;
                            let labelX = centerX + Math.cos(angle) * baseDistance;
                            let labelY = centerY + Math.sin(angle) * baseDistance;
                            
                            // Store label info for collision detection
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
                    
                    // Separate labels by side (left/right) for better collision detection
                    const leftLabels = labelPositions.filter(lp => !lp.isRightSide);
                    const rightLabels = labelPositions.filter(lp => lp.isRightSide);
                    
                    // Sort each side by Y position (top to bottom)
                    leftLabels.sort((a, b) => a.labelY - b.labelY);
                    rightLabels.sort((a, b) => a.labelY - b.labelY);
                    
                    // Adjust positions to avoid overlaps for each side
                    const minLabelSpacing = lineHeight + 8; // Minimum spacing between labels (increased)
                    const canvasWidth = chart.width;
                    const canvasHeight = chart.height;
                    const padding = 15;
                    
                    const adjustLabelPositions = (labels) => {
                        // Iterative collision resolution - run multiple passes until no collisions
                        let maxIterations = 10;
                        let hasCollisions = true;
                        
                        while (hasCollisions && maxIterations > 0) {
                            hasCollisions = false;
                            
                            for (let i = 0; i < labels.length; i++) {
                                const current = labels[i];
                                
                                // Check for collisions with all other labels
                                for (let j = 0; j < labels.length; j++) {
                                    if (i === j) continue;
                                    
                                    const other = labels[j];
                                    
                                    // Calculate vertical distance
                                    const verticalDistance = Math.abs(current.labelY - other.labelY);
                                    
                                    // If labels are too close vertically, adjust current label
                                    if (verticalDistance < minLabelSpacing) {
                                        hasCollisions = true;
                                        
                                        // Move current label away from other
                                        if (current.labelY >= other.labelY) {
                                            current.labelY = other.labelY + minLabelSpacing;
                                        } else {
                                            current.labelY = other.labelY - minLabelSpacing;
                                        }
                                    }
                                }
                                
                                // Ensure label is within canvas bounds (vertical)
                                if (current.labelY - lineHeight / 2 < padding) {
                                    current.labelY = padding + lineHeight / 2;
                                } else if (current.labelY + lineHeight / 2 > canvasHeight - padding) {
                                    current.labelY = canvasHeight - padding - lineHeight / 2;
                                }
                                
                                // Ensure label is within canvas bounds (horizontal)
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
                    
                    // Adjust positions for both sides
                    adjustLabelPositions(leftLabels);
                    adjustLabelPositions(rightLabels);
                    
                    // Recombine labels (sorted by original index for drawing order)
                    labelPositions.sort((a, b) => a.index - b.index);
                    
                    // Draw labels
                    labelPositions.forEach((labelPos) => {
                        // Set style
                        ctx.fillStyle = '#000';
                        ctx.strokeStyle = '#000';
                        ctx.lineWidth = 1;
                        
                        // Draw connecting line from pie edge to label
                        ctx.beginPath();
                        ctx.moveTo(labelPos.sliceEdgeX, labelPos.sliceEdgeY);
                        ctx.lineTo(labelPos.labelX, labelPos.labelY);
                        ctx.stroke();
                        
                        // Set text alignment
                        if (labelPos.isRightSide) {
                            ctx.textAlign = 'left';
                        } else {
                            ctx.textAlign = 'right';
                        }
                        ctx.textBaseline = 'middle';
                        
                        // Draw label text
                        ctx.fillText(labelPos.label, labelPos.labelX, labelPos.labelY);
                    });
                    
                    ctx.restore();
                }
            }]
        });
    }

    renderCarrierPieChart() {
        const chartContainer = this.template.querySelector('[data-id="carrierPieChart"]');
        if (!chartContainer) return;
        
        // Destroy existing chart if it exists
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
        
        // Create canvas element if it doesn't exist
        let canvas = chartContainer.querySelector('canvas');
        if (!canvas) {
            canvas = document.createElement('canvas');
            chartContainer.appendChild(canvas);
        }
        
        const ctx = canvas.getContext('2d');
        
        // Color palette
        const colors = [
            '#7B68EE', // Purple
            '#4ECDC4', // Teal
            '#45B7D1', // Light Blue
            '#FFA07A', // Orange
            '#98D8C8', // Light Green
            '#DDA0DD'  // Plum (for Others)
        ];
        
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
                    padding: {
                        top: 60,
                        bottom: 60,
                        left: 150,
                        right: 150
                    }
                },
                plugins: {
                    legend: {
                        display: false // Hide legend as labels are shown on chart
                    },
                    tooltip: {
                        enabled: true
                    }
                }
            },
            plugins: [{
                id: 'datalabels',
                afterDraw: (chart) => {
                    const ctx = chart.ctx;
                    ctx.save();
                    const centerX = chart.chartArea.left + (chart.chartArea.right - chart.chartArea.left) / 2;
                    const centerY = chart.chartArea.top + (chart.chartArea.bottom - chart.chartArea.top) / 2;
                    const radius = Math.min(chart.chartArea.right - chart.chartArea.left, chart.chartArea.bottom - chart.chartArea.top) / 2 - 20;
                    
                    // Set font for measurements
                    ctx.font = '12px Arial';
                    const fontSize = 12;
                    const lineHeight = fontSize * 1.2;
                    
                    // Collect all label positions first
                    const labelPositions = [];
                    const minPercentageToShow = 0.5; // Hide labels for slices < 0.5%
                    
                    chart.data.datasets.forEach((dataset, datasetIndex) => {
                        const meta = chart.getDatasetMeta(datasetIndex);
                        meta.data.forEach((element, index) => {
                            const item = data[index];
                            if (!item) return;
                            
                            // Skip very small slices
                            if (item.percentage < minPercentageToShow) return;
                            
                            // Use the label directly (it already contains the percentage)
                            const label = item.label || `${item.name || 'Unknown'}: ${item.percentage.toFixed(2)}%`;
                            if (!label) return;
                            
                            // Calculate angle for the center of the slice
                            const angle = (element.startAngle + element.endAngle) / 2;
                            
                            // Calculate position on the edge of the pie slice
                            const sliceEdgeX = centerX + Math.cos(angle) * radius;
                            const sliceEdgeY = centerY + Math.sin(angle) * radius;
                            
                            // Measure text width
                            const textMetrics = ctx.measureText(label);
                            const textWidth = textMetrics.width;
                            
                            // Calculate base label position
                            const baseDistance = radius + 60;
                            let labelX = centerX + Math.cos(angle) * baseDistance;
                            let labelY = centerY + Math.sin(angle) * baseDistance;
                            
                            // Store label info for collision detection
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
                    
                    // Separate labels by side (left/right) for better collision detection
                    const leftLabels = labelPositions.filter(lp => !lp.isRightSide);
                    const rightLabels = labelPositions.filter(lp => lp.isRightSide);
                    
                    // Sort each side by Y position (top to bottom)
                    leftLabels.sort((a, b) => a.labelY - b.labelY);
                    rightLabels.sort((a, b) => a.labelY - b.labelY);
                    
                    // Adjust positions to avoid overlaps for each side
                    const minLabelSpacing = lineHeight + 8; // Minimum spacing between labels (increased)
                    const canvasWidth = chart.width;
                    const canvasHeight = chart.height;
                    const padding = 15;
                    
                    const adjustLabelPositions = (labels) => {
                        // Iterative collision resolution - run multiple passes until no collisions
                        let maxIterations = 10;
                        let hasCollisions = true;
                        
                        while (hasCollisions && maxIterations > 0) {
                            hasCollisions = false;
                            
                            for (let i = 0; i < labels.length; i++) {
                                const current = labels[i];
                                
                                // Check for collisions with all other labels
                                for (let j = 0; j < labels.length; j++) {
                                    if (i === j) continue;
                                    
                                    const other = labels[j];
                                    
                                    // Calculate vertical distance
                                    const verticalDistance = Math.abs(current.labelY - other.labelY);
                                    
                                    // If labels are too close vertically, adjust current label
                                    if (verticalDistance < minLabelSpacing) {
                                        hasCollisions = true;
                                        
                                        // Move current label away from other
                                        if (current.labelY >= other.labelY) {
                                            current.labelY = other.labelY + minLabelSpacing;
                                        } else {
                                            current.labelY = other.labelY - minLabelSpacing;
                                        }
                                    }
                                }
                                
                                // Ensure label is within canvas bounds (vertical)
                                if (current.labelY - lineHeight / 2 < padding) {
                                    current.labelY = padding + lineHeight / 2;
                                } else if (current.labelY + lineHeight / 2 > canvasHeight - padding) {
                                    current.labelY = canvasHeight - padding - lineHeight / 2;
                                }
                                
                                // Ensure label is within canvas bounds (horizontal)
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
                    
                    // Adjust positions for both sides
                    adjustLabelPositions(leftLabels);
                    adjustLabelPositions(rightLabels);
                    
                    // Recombine labels (sorted by original index for drawing order)
                    labelPositions.sort((a, b) => a.index - b.index);
                    
                    // Draw labels
                    labelPositions.forEach((labelPos) => {
                        // Set style
                        ctx.fillStyle = '#000';
                        ctx.strokeStyle = '#000';
                        ctx.lineWidth = 1;
                        
                        // Draw connecting line from pie edge to label
                        ctx.beginPath();
                        ctx.moveTo(labelPos.sliceEdgeX, labelPos.sliceEdgeY);
                        ctx.lineTo(labelPos.labelX, labelPos.labelY);
                        ctx.stroke();
                        
                        // Set text alignment
                        if (labelPos.isRightSide) {
                            ctx.textAlign = 'left';
                        } else {
                            ctx.textAlign = 'right';
                        }
                        ctx.textBaseline = 'middle';
                        
                        // Draw label text
                        ctx.fillText(labelPos.label, labelPos.labelX, labelPos.labelY);
                    });
                    
                    ctx.restore();
                }
            }]
        });
    }

    renderPoliciesByMonthChart() {
        const chartContainer = this.template.querySelector('[data-id="policiesByMonthChart"]');
        if (!chartContainer) return;
        
        // Destroy existing chart if it exists
        if (this.chartInstances.policiesByMonth) {
            try {
                this.chartInstances.policiesByMonth.destroy();
            } catch (e) {
                console.error('Error destroying policies by month chart:', e);
            }
        }
        
        if (!window.Chart) return;
        
        // Create canvas element if it doesn't exist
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

        // Calculate dynamic max for y-axis based on data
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
                    padding: {
                        top: 10,
                        bottom: 10,
                        left: 10,
                        right: 10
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
                },
                plugins: {
                    legend: {
                        display: false
                    },
                    tooltip: {
                        enabled: true
                    }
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
                                const x = bar.x;
                                const y = bar.y;
                                ctx.fillStyle = '#000';
                                ctx.font = 'bold 12px Arial';
                                ctx.textAlign = 'center';
                                ctx.textBaseline = 'bottom';
                                ctx.fillText(value.toString(), x, y - 5);
                            }
                        });
                    });
                    ctx.restore();
                }
            }]
        });
    }

    renderTrendsCharts() {
        if (!this.trendsData.labels || this.trendsData.labels.length === 0) return;
        
        // Total Customers Chart
        this.renderTrendChart('totalCustomersChart', 'Total Customers', this.trendsData.totalCustomers);
        // Lost Customers Chart
        this.renderTrendChart('lostCustomersChart', 'Lost Customers', this.trendsData.lostCustomers);
        // Total Policies Chart
        this.renderTrendChart('totalPoliciesChart', 'Total Policies In Force', this.trendsData.totalPolicies);
        // Total Premium Chart
        this.renderTrendChart('totalPremiumChart', 'Total Annualized Premium', this.trendsData.totalPremium);
    }

    renderTrendChart(chartId, title, data) {
        const chartContainer = this.template.querySelector(`[data-id="${chartId}"]`);
        if (!chartContainer) return;
        
        // Destroy existing chart if it exists
        if (this.chartInstances[chartId]) {
            try {
                this.chartInstances[chartId].destroy();
            } catch (e) {
                console.error(`Error destroying ${chartId} chart:`, e);
            }
        }
        
        if (!window.Chart) return;
        
        // Create canvas element if it doesn't exist
        let canvas = chartContainer.querySelector('canvas');
        if (!canvas) {
            canvas = document.createElement('canvas');
            chartContainer.appendChild(canvas);
        }
        
        const ctx = canvas.getContext('2d');
        const isCurrency = chartId === 'totalPremiumChart';
        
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
                        
                        // Format the value
                        let labelText;
                        if (isCurrency) {
                            labelText = this.formatCurrency(value);
                        } else {
                            labelText = this.formatNumber(value);
                        }
                        
                        // Draw the label above the point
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

    // Utility methods
    calculateDynamicMax(maxValue) {
        // Handle edge cases
        if (!maxValue || maxValue === 0) return 10;
        
        // For very small values, ensure they're visible
        if (maxValue < 5) return 10;
        if (maxValue < 10) return 20;
        
        // Calculate a nice rounded maximum value
        // Find the order of magnitude
        const magnitude = Math.pow(10, Math.floor(Math.log10(maxValue)));
        const normalized = maxValue / magnitude;
        
        // Round up to the next nice number (1, 2, 5, 10, 20, 50, 100, etc.)
        let niceNumber;
        if (normalized <= 1) niceNumber = 1;
        else if (normalized <= 2) niceNumber = 2;
        else if (normalized <= 5) niceNumber = 5;
        else niceNumber = 10;
        
        // Calculate base max
        let baseMax = niceNumber * magnitude;
        
        // If the maxValue is close to the baseMax, go to the next nice number
        if (maxValue > baseMax * 0.8) {
            if (niceNumber === 1) niceNumber = 2;
            else if (niceNumber === 2) niceNumber = 5;
            else if (niceNumber === 5) niceNumber = 10;
            else niceNumber = 20;
            baseMax = niceNumber * magnitude;
        }
        
        // Add 10% padding for better visualization (reduced from 20% to keep scale tighter)
        const paddedMax = baseMax * 1.1;
        
        // Round to nearest nice number for cleaner ticks
        const roundedMax = Math.ceil(paddedMax);
        
        return roundedMax;
    }

    calculateStepSize(maxValue) {
        // Calculate appropriate step size for ticks based on max value
        if (maxValue <= 10) return 2;
        if (maxValue <= 50) return 5;
        if (maxValue <= 100) return 10;
        if (maxValue <= 500) return 50;
        if (maxValue <= 1000) return 100;
        if (maxValue <= 5000) return 500;
        return Math.ceil(maxValue / 10);
    }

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



    get peerBenchmarkItems() {
        if (!this.peerBenchmarksData) return [];
        
        const data = this.peerBenchmarksData;
        const items = [];
        
        // Policies Per Customer
        const policiesPerCust = data.policiesPerCustomer || 0;
        const policiesBenchmark = data.benchmarkPoliciesPerCustomer || 0;
        const isPoliciesAbove = policiesPerCust >= policiesBenchmark;
        items.push({
            key: 'policiesPerCustomer',
            title: 'Policies Per Customer',
            currentValue: policiesPerCust.toFixed(2),
            benchmarkValue: policiesBenchmark.toFixed(2),
            status: isPoliciesAbove ? 'ABOVE' : 'BELOW',
            statusClass: isPoliciesAbove ? 'slds-badge slds-badge_success' : 'slds-badge slds-badge_warning',
            isAbove: isPoliciesAbove,
            description: 'Average number of policies in force for each customer'
        });
        
        // Premium Per Customer
        const premiumPerCust = data.premiumPerCustomer || 0;
        const premiumBenchmark = data.benchmarkPremiumPerCustomer || 0;
        const isPremiumAbove = premiumPerCust >= premiumBenchmark;
        items.push({
            key: 'premiumPerCustomer',
            title: 'Premium Per Customer',
            currentValue: this.formatCurrency(premiumPerCust),
            benchmarkValue: this.formatCurrency(premiumBenchmark),
            status: isPremiumAbove ? 'ABOVE' : 'BELOW',
            statusClass: isPremiumAbove ? 'slds-badge slds-badge_success' : 'slds-badge slds-badge_warning',
            isAbove: isPremiumAbove,
            description: 'Average PIF premium for each customer'
        });
        
        // Personal/Commercial Split
        const split = data.personalCommercialSplit || '0/0';
        const splitBenchmark = data.benchmarkPersonalCommercialSplit || '80.9/19.1';
        const personalPercent = parseFloat(split.split('/')[0]) || 0;
        const benchmarkPersonal = parseFloat(splitBenchmark.split('/')[0]) || 0;
        const isSplitAbove = personalPercent >= benchmarkPersonal;
        items.push({
            key: 'personalCommercialSplit',
            title: 'Personal / Commercial Split',
            currentValue: split,
            benchmarkValue: splitBenchmark,
            status: isSplitAbove ? 'ABOVE' : 'BELOW',
            statusClass: isSplitAbove ? 'slds-badge slds-badge_success' : 'slds-badge slds-badge_warning',
            isAbove: isSplitAbove,
            description: 'The ratio of personal and commercial policies based on premium. A ratio of 50/50 indicates a balanced book'
        });
        
        // Customer Longevity
        const longevity = data.customerLongevity || 0;
        const longevityBenchmark = data.benchmarkLongevity || 0;
        const isLongevityAbove = longevity >= longevityBenchmark;
        items.push({
            key: 'customerLongevity',
            title: 'Customer Longevity',
            currentValue: longevity.toFixed(2),
            benchmarkValue: longevityBenchmark.toFixed(2),
            status: isLongevityAbove ? 'ABOVE' : 'BELOW',
            statusClass: isLongevityAbove ? 'slds-badge slds-badge_success' : 'slds-badge slds-badge_warning',
            isAbove: isLongevityAbove,
            description: 'Average time (years) that a customer has been with your agency'
        });
        
        return items;
    }

    get showBenefitsPremium() {
        return this.agencyHealthData && 
               this.agencyHealthData.benefitsPremium && 
               this.agencyHealthData.benefitsPremium > 0;
    }

    get showTruckingPremium() {
        return this.agencyHealthData && 
               this.agencyHealthData.truckingPremium && 
               this.agencyHealthData.truckingPremium > 0;
    }

    get showBenefitsSplit() {
        return this.agencyHealthData && 
               this.agencyHealthData.benefitsSplit != null && 
               this.agencyHealthData.benefitsSplit !== undefined &&
               this.agencyHealthData.benefitsSplit > 0 &&
               this.agencyHealthData.benefitsSplitFormatted;
    }

    get showTruckingSplit() {
        return this.agencyHealthData && 
               this.agencyHealthData.truckingSplit != null && 
               this.agencyHealthData.truckingSplit !== undefined &&
               this.agencyHealthData.truckingSplit > 0 &&
               this.agencyHealthData.truckingSplitFormatted;
    }

    get lobDistributionCount() {
        let count = 0;
        if (this.agencyHealthData && this.agencyHealthData.personalSplitFormatted) count++;
        if (this.agencyHealthData && this.agencyHealthData.commercialSplitFormatted) count++;
        if (this.showBenefitsSplit) count++;
        if (this.showTruckingSplit) count++;
        return count;
    }

    get lobColumnClass() {
        const count = this.lobDistributionCount;
        if (count === 2 || count === 4) {
            return 'slds-size_1-of-2';
        } else if (count === 3) {
            return 'slds-size_1-of-3';
        }
        return 'slds-size_1-of-2';
    }

    get premiumCount() {
        let count = 0;
        // Total Premium is always shown
        if (this.agencyHealthData && this.agencyHealthData.totalPremiumFormatted) count++;
        if (this.agencyHealthData && this.agencyHealthData.personalPremium && this.agencyHealthData.personalPremium > 0) count++;
        if (this.agencyHealthData && this.agencyHealthData.commercialPremium && this.agencyHealthData.commercialPremium > 0) count++;
        if (this.showBenefitsPremium) count++;
        if (this.showTruckingPremium) count++;
        return count;
    }

    get premiumColumnClass() {
        const count = this.premiumCount;
        if (count === 1) {
            return 'slds-size_1-of-1';
        } else if (count === 2 || count === 4 || count === 5) {
            return 'slds-size_1-of-2';
        } else if (count === 3) {
            return 'slds-size_1-of-3';
        }
        return 'slds-size_1-of-2';
    }
}