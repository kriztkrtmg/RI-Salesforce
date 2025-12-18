import { LightningElement, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

// Import Apex methods
import getTotalCustomersByBranch from '@salesforce/apex/RI_AnalyticsDashboardService.getTotalCustomersByBranch';
import getTotalPoliciesInForceByBranch from '@salesforce/apex/RI_AnalyticsDashboardService.getTotalPoliciesInForceByBranch';
import getTotalPremiumByBranch from '@salesforce/apex/RI_AnalyticsDashboardService.getTotalPremiumByBranch';
import getDepartmentWisePremiumByBranch from '@salesforce/apex/RI_AnalyticsDashboardService.getDepartmentWisePremiumByBranch';
import getDepartmentPremiumPercentageSplit from '@salesforce/apex/RI_AnalyticsDashboardService.getDepartmentPremiumPercentageSplit';
import getNewPoliciesByBranch from '@salesforce/apex/RI_AnalyticsDashboardService.getNewPoliciesByBranch';
import getCancelledPoliciesByBranch from '@salesforce/apex/RI_AnalyticsDashboardService.getCancelledPoliciesByBranch';
import getPolicyCountPerDepartmentByBranch from '@salesforce/apex/RI_AnalyticsDashboardService.getPolicyCountPerDepartmentByBranch';
import getNewCustomersByBranch from '@salesforce/apex/RI_AnalyticsDashboardService.getNewCustomersByBranch';

export default class Ri_analyticsDashboard extends LightningElement {
    @track isLoading = false;
    @track error;

    // Chart data
    @track totalCustomersData = [];
    @track totalPoliciesData = [];
    @track totalPremiumData = [];
    @track departmentPremiumData = [];
    @track departmentSplitData = [];
    @track newPoliciesData = [];
    @track cancelledPoliciesData = [];
    @track policyCountData = [];
    @track newCustomersData = [];

    // Combined data for grouped charts
    @track newCancelledPoliciesData = [];
    @track policyCountDepartmentData = [];

    // Current date filter
    currentStartDate;
    currentEndDate;

    connectedCallback() {
        // Load initial data without date filter
        this.loadAllChartData();
    }

    handleDateRangeChange(event) {
        const { startDate, endDate } = event.detail;
        this.currentStartDate = startDate;
        this.currentEndDate = endDate;

        // Reload all data with new date filter
        this.loadAllChartData();
    }

    async loadAllChartData() {
        this.isLoading = true;
        this.error = null;

        try {
            // Load all chart data in parallel
            const [
                totalCustomers,
                totalPolicies,
                totalPremium,
                departmentPremium,
                departmentSplit,
                newPolicies,
                cancelledPolicies,
                policyCount,
                newCustomers
            ] = await Promise.all([
                this.loadChartData(getTotalCustomersByBranch),
                this.loadChartData(getTotalPoliciesInForceByBranch),
                this.loadChartData(getTotalPremiumByBranch),
                this.loadChartData(getDepartmentWisePremiumByBranch),
                this.loadChartData(getDepartmentPremiumPercentageSplit),
                this.loadChartData(getNewPoliciesByBranch),
                this.loadChartData(getCancelledPoliciesByBranch),
                this.loadChartData(getPolicyCountPerDepartmentByBranch),
                this.loadChartData(getNewCustomersByBranch)
            ]);

            // Update chart data
            this.totalCustomersData = totalCustomers;
            this.totalPoliciesData = totalPolicies;
            this.totalPremiumData = totalPremium;
            this.departmentPremiumData = departmentPremium;
            this.departmentSplitData = departmentSplit;
            this.newPoliciesData = newPolicies;
            this.cancelledPoliciesData = cancelledPolicies;
            this.policyCountData = policyCount;
            this.newCustomersData = newCustomers;

            // Create combined datasets for grouped charts
            this.newCancelledPoliciesData = this.combineNewCancelledData(newPolicies, cancelledPolicies);
            this.policyCountDepartmentData = policyCount;

        } catch (error) {
            this.error = 'Error loading dashboard data: ' + error.body?.message || error.message;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Data Load Error',
                    message: this.error,
                    variant: 'error',
                })
            );
        } finally {
            this.isLoading = false;
        }
    }

    async loadChartData(apexMethod) {
        try {
            const result = await apexMethod({
                startDate: this.currentStartDate,
                endDate: this.currentEndDate
            });
            return result || [];
        } catch (error) {
            console.error('Error loading chart data:', error);
            throw error;
        }
    }

    combineNewCancelledData(newPolicies, cancelledPolicies) {
        const combined = [];

        // Create a map of branches
        const branchMap = new Map();

        // Add new policies data
        newPolicies.forEach(item => {
            if (!branchMap.has(item.branch)) {
                branchMap.set(item.branch, { branch: item.branch, new: 0, cancelled: 0 });
            }
            branchMap.get(item.branch).new = item.value;
        });

        // Add cancelled policies data
        cancelledPolicies.forEach(item => {
            if (!branchMap.has(item.branch)) {
                branchMap.set(item.branch, { branch: item.branch, new: 0, cancelled: 0 });
            }
            branchMap.get(item.branch).cancelled = item.value;
        });

        // Convert to DTO format for grouped bar chart
        branchMap.forEach((data, branch) => {
            if (data.new > 0) {
                combined.push({
                    branch: branch,
                    category: 'New Policies',
                    department: 'New Policies',
                    value: data.new
                });
            }
            if (data.cancelled > 0) {
                combined.push({
                    branch: branch,
                    category: 'Cancelled Policies',
                    department: 'Cancelled Policies',
                    value: data.cancelled
                });
            }
        });

        return combined;
    }
}
