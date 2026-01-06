/**
 * @description Export to PDF Component for Agency Pulse Report
 * @author System
 * @date 2025
 */
import { LightningElement, api } from 'lwc';
import { loadScript } from 'lightning/platformResourceLoader';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import JSPDF from '@salesforce/resourceUrl/jspdf';

export default class RiExportPdf extends LightningElement {
    // Input properties - raw data
    @api selectedBranch = '';
    @api selectedPeriodType = '';
    @api selectedPeriodValue = '';
    @api chartLibraryLoaded = false;
    
    _branchMetrics = null;
    _comparisonData = [];
    _distributionSnapshots = null;
    _trendData = [];
    
    isExporting = false;
    jsPDFLoaded = false;

    // Processed data for PDF generation
    processedAgencyHealth = null;
    processedPeerBenchmarks = null;
    processedCustomerDemographics = null;
    processedBookOfBusiness = null;
    processedDistribution = null;
    processedAppendix = null;

    @api
    set branchMetrics(value) {
        this._branchMetrics = value;
        if (value) {
            this.processData();
        }
    }
    get branchMetrics() {
        return this._branchMetrics;
    }

    @api
    set comparisonData(value) {
        this._comparisonData = value || [];
    }
    get comparisonData() {
        return this._comparisonData;
    }

    @api
    set distributionSnapshots(value) {
        this._distributionSnapshots = value;
        if (value) {
            this.processDistributionData();
        }
    }
    get distributionSnapshots() {
        return this._distributionSnapshots;
    }

    @api
    set trendData(value) {
        this._trendData = value || [];
    }
    get trendData() {
        return this._trendData;
    }

    // Process all data when branchMetrics changes
    processData() {
        if (!this._branchMetrics) return;

        const m = this._branchMetrics;

        // Process Agency Health data
        this.processedAgencyHealth = {
            newPoliciesFormatted: this.formatNumber(m.New_Policies_Count__c || 0),
            totalPoliciesFormatted: this.formatNumber(m.Total_Active_Policies__c || 0),
            cancelledPoliciesFormatted: this.formatNumber(m.Cancelled_Policies__c || 0),
            newCustomersFormatted: this.formatNumber(m.New_Customers_Count__c || 0),
            totalCustomersFormatted: this.formatNumber(m.Total_Customers__c || 0),
            lostCustomersFormatted: this.formatNumber(m.Lost_Customers_Count__c || 0),
            totalPremiumFormatted: this.formatCurrency(m.Total_Annualized_Premium__c || 0),
            personalPremiumFormatted: this.formatCurrency(m.Personal_Premium__c || 0),
            commercialPremiumFormatted: this.formatCurrency(m.Commercial_Premium__c || 0),
            benefitsPremium: m.Benefits_Premium__c || 0,
            benefitsPremiumFormatted: this.formatCurrency(m.Benefits_Premium__c || 0),
            truckingPremium: m.Trucking_Premium__c || 0,
            truckingPremiumFormatted: this.formatCurrency(m.Trucking_Premium__c || 0),
            personalSplitFormatted: `${(m.Personal_Split_Percentage__c || 0).toFixed(2)}%`,
            commercialSplitFormatted: `${(m.Commercial_Split_Percentage__c || 0).toFixed(2)}%`,
            benefitsSplit: m.Benefits_Split_Percentage__c || 0,
            benefitsSplitFormatted: `${(m.Benefits_Split_Percentage__c || 0).toFixed(2)}%`,
            truckingSplit: m.Trucking_Split_Percentage__c || 0,
            truckingSplitFormatted: `${(m.Trucking_Split_Percentage__c || 0).toFixed(2)}%`
        };

        // Process Peer Benchmarks data with comparison
        const snapshotMonth = this.extractMonthFromDate(m.Snapshot_Date__c);
        
        this.processedPeerBenchmarks = {
            snapshotMonth: snapshotMonth,
            policiesPerCustomer: m.Policies_Per_Customer__c || 0,
            policiesPerCustomerBenchmark: m.Avg_Policies_Per_Customer__c || 0,
            policiesPerCustomerStatus: (m.Policies_Per_Customer__c || 0) >= (m.Avg_Policies_Per_Customer__c || 0) ? 'ABOVE' : 'BELOW',
            premiumPerCustomer: m.Premium_Per_Customer__c || 0,
            premiumPerCustomerBenchmark: m.Avg_Premium_Per_Customer__c || 0,
            premiumPerCustomerStatus: (m.Premium_Per_Customer__c || 0) >= (m.Avg_Premium_Per_Customer__c || 0) ? 'ABOVE' : 'BELOW',
            personalCommercialSplit: `${(m.Personal_Split_Percentage__c || 0).toFixed(1)}/${(m.Commercial_Split_Percentage__c || 0).toFixed(1)}`,
            personalCommercialSplitBenchmark: `${(m.Avg_Personal_Split_Percentage__c || 0).toFixed(1)}/${(m.Avg_Commercial_Split_Percentage__c || 0).toFixed(1)}`,
            personalCommercialSplitStatus: (m.Personal_Split_Percentage__c || 0) >= (m.Avg_Personal_Split_Percentage__c || 0) ? 'ABOVE' : 'BELOW',
            customerLongevity: m.Customer_Longevity__c || 0,
            customerLongevityBenchmark: m.Avg_Customer_Longevity__c || 0,
            customerLongevityStatus: (m.Customer_Longevity__c || 0) >= (m.Avg_Customer_Longevity__c || 0) ? 'ABOVE' : 'BELOW'
        };

        // Process Customer Demographics data with comparison
        const comparisonMetric = this._comparisonData && this._comparisonData.length > 0 ? this._comparisonData[0] : null;
        
        this.processedCustomerDemographics = {
            hasComparison: !!comparisonMetric,
            current: {
                policiesPerCustomer: (m.Policies_Per_Customer__c || 0).toFixed(2),
                premiumPerCustomer: this.formatCurrency(m.Premium_Per_Customer__c || 0),
                premiumPerPolicy: this.formatCurrency(m.Premium_Per_Policy__c || 0),
                customerLongevity: (m.Customer_Longevity__c || 0).toFixed(2),
                customersWithEmail: this.formatNumber(m.Customers_With_Email__c || 0),
                retained: this.formatNumber(m.Retained_Customers_Count__c || 0),
                retentionRate: `${(m.Customer_Retention_Rate__c || 0).toFixed(2)}%`,
                newCustomers: this.formatNumber(m.New_Customers_Count__c || 0),
                lostCustomers: this.formatNumber(m.Lost_Customers_Count__c || 0)
            },
            previous: comparisonMetric ? {
                policiesPerCustomer: (comparisonMetric.Policies_Per_Customer__c || 0).toFixed(2),
                premiumPerCustomer: this.formatCurrency(comparisonMetric.Premium_Per_Customer__c || 0),
                premiumPerPolicy: this.formatCurrency(comparisonMetric.Premium_Per_Policy__c || 0),
                customerLongevity: (comparisonMetric.Customer_Longevity__c || 0).toFixed(2),
                customersWithEmail: this.formatNumber(comparisonMetric.Customers_With_Email__c || 0),
                retained: this.formatNumber(comparisonMetric.Retained_Customers_Count__c || 0),
                retentionRate: `${(comparisonMetric.Customer_Retention_Rate__c || 0).toFixed(2)}%`
            } : null,
            currentPeriodLabel: this.formatDateLabel(m.Snapshot_Date__c),
            previousPeriodLabel: comparisonMetric ? this.formatDateLabel(comparisonMetric.Snapshot_Date__c) : ''
        };

        // Process Book of Business data with comparison
        this.processedBookOfBusiness = {
            hasComparison: !!comparisonMetric,
            current: {
                totalPolicies: this.formatNumber(m.Total_Active_Policies__c || 0),
                personalPolicies: this.formatNumber(m.Personal_Policies_Count__c || 0),
                commercialPolicies: this.formatNumber(m.Commercial_Policies_Count__c || 0),
                truckingPolicies: this.formatNumber(m.Trucking_Policies_Count__c || 0),
                benefitsPolicies: this.formatNumber(m.Benefits_Policies_Count__c || 0),
                totalPremium: this.formatCurrency(m.Total_Annualized_Premium__c || 0),
                personalPremium: this.formatCurrency(m.Personal_Premium__c || 0),
                commercialPremium: this.formatCurrency(m.Commercial_Premium__c || 0),
                newPolicies: this.formatNumber(m.New_Policies_Count__c || 0),
                renewedPolicies: this.formatNumber(m.Renew_Policies_Count__c || 0),
                rewrittenPolicies: this.formatNumber(m.Rewritten_Policies_Count__c || 0),
                cancelledPolicies: this.formatNumber(m.Cancelled_Policies__c || 0)
            },
            previous: comparisonMetric ? {
                totalPolicies: this.formatNumber(comparisonMetric.Total_Active_Policies__c || 0),
                personalPolicies: this.formatNumber(comparisonMetric.Personal_Policies_Count__c || 0),
                commercialPolicies: this.formatNumber(comparisonMetric.Commercial_Policies_Count__c || 0),
                truckingPolicies: this.formatNumber(comparisonMetric.Trucking_Policies_Count__c || 0),
                benefitsPolicies: this.formatNumber(comparisonMetric.Benefits_Policies_Count__c || 0),
                totalPremium: this.formatCurrency(comparisonMetric.Total_Annualized_Premium__c || 0),
                personalPremium: this.formatCurrency(comparisonMetric.Personal_Premium__c || 0),
                commercialPremium: this.formatCurrency(comparisonMetric.Commercial_Premium__c || 0),
                newPolicies: this.formatNumber(comparisonMetric.New_Policies_Count__c || 0),
                renewedPolicies: this.formatNumber(comparisonMetric.Renew_Policies_Count__c || 0),
                rewrittenPolicies: this.formatNumber(comparisonMetric.Rewritten_Policies_Count__c || 0),
                cancelledPolicies: this.formatNumber(comparisonMetric.Cancelled_Policies__c || 0)
            } : null,
            currentPeriodLabel: this.formatDateLabel(m.Snapshot_Date__c),
            previousPeriodLabel: comparisonMetric ? this.formatDateLabel(comparisonMetric.Snapshot_Date__c) : ''
        };

        // Process Appendix data
        this.processedAppendix = {
            summary: {
                totalCustomersFormatted: this.formatNumber(m.Total_Customers__c || 0),
                totalPoliciesFormatted: this.formatNumber(m.Total_Active_Policies__c || 0),
                totalPremiumFormatted: this.formatCurrency(m.Total_Annualized_Premium__c || 0),
                personalCommercialSplit: `${(m.Personal_Split_Percentage__c || 0).toFixed(1)}/${(m.Commercial_Split_Percentage__c || 0).toFixed(1)}`
            },
            customers: {
                totalFormatted: this.formatNumber(m.Total_Customers__c || 0),
                personalFormatted: this.formatNumber(m.Personal_Customer__c || 0),
                commercialFormatted: this.formatNumber(m.Commercial_Customer__c || 0),
                retainedFormatted: this.formatNumber(m.Retained_Customers_Count__c || 0),
                addedFormatted: this.formatNumber(m.New_Customers_Count__c || 0),
                lostFormatted: this.formatNumber(m.Lost_Customers_Count__c || 0),
                longevity: (m.Customer_Longevity__c || 0).toFixed(1),
                withEmailFormatted: this.formatNumber(m.Customers_With_Email__c || 0)
            },
            policies: {
                totalPremiumFormatted: this.formatCurrency(m.Total_Annualized_Premium__c || 0),
                personalPremiumFormatted: this.formatCurrency(m.Personal_Premium__c || 0),
                commercialPremiumFormatted: this.formatCurrency(m.Commercial_Premium__c || 0),
                totalPoliciesFormatted: this.formatNumber(m.Total_Active_Policies__c || 0),
                personalPoliciesFormatted: this.formatNumber(m.Personal_Policies_Count__c || 0),
                commercialPoliciesFormatted: this.formatNumber(m.Commercial_Policies_Count__c || 0),
                policiesPerCustomer: (m.Policies_Per_Customer__c || 0).toFixed(2),
                premiumPerCustomerFormatted: this.formatCurrency(m.Premium_Per_Customer__c || 0),
                premiumPerPolicyFormatted: this.formatCurrency(m.Premium_Per_Policy__c || 0),
                renewalsFormatted: this.formatNumber(m.Renew_Policies_Count__c || 0),
                newBusinessFormatted: this.formatNumber(m.New_Policies_Count__c || 0),
                cancellationsFormatted: this.formatNumber(m.Cancelled_Policies__c || 0),
                rewritesFormatted: this.formatNumber(m.Rewritten_Policies_Count__c || 0)
            }
        };
    }

    // Process distribution data
    processDistributionData() {
        if (!this._distributionSnapshots) return;

        this.processedDistribution = {
            byState: this.formatDistributionRecords(this._distributionSnapshots.State || []),
            byCarrier: this.formatDistributionRecords(this._distributionSnapshots.Carrier || []),
            byLOB: this.formatDistributionRecords(this._distributionSnapshots.LOB || [])
        };
    }

    formatDistributionRecords(records) {
        return records.map(record => ({
            ...record,
            Policy_Distribution_Percentage__c_Formatted: this.formatPercentage(record.Policy_Distribution_Percentage__c),
            Policy_Count__c_Formatted: this.formatNumber(record.Policy_Count__c),
            Annualized_Premium__c_Formatted: this.formatCurrency(record.Annualized_Premium__c)
        }));
    }

    // Formatting helpers
    formatNumber(value) {
        if (value == null) return '0';
        return new Intl.NumberFormat('en-US').format(value);
    }

    formatCurrency(value) {
        if (value == null) return '$0.00';
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            minimumFractionDigits: 2,
            maximumFractionDigits: 2
        }).format(value);
    }

    formatPercentage(value) {
        if (value == null) return '0.00%';
        return value.toFixed(2) + '%';
    }

    extractMonthFromDate(dateString) {
        if (!dateString) return '';
        try {
            const date = new Date(dateString);
            return date.toLocaleDateString('en-US', { month: 'long' });
        } catch (e) {
            return '';
        }
    }

    formatDateLabel(dateString) {
        if (!dateString) return '';
        try {
            const date = new Date(dateString);
            return date.toLocaleDateString('en-US', { month: 'long', year: 'numeric' });
        } catch (e) {
            return '';
        }
    }

    // Helper to get canvas image from a selector
    getCanvasImage(selector) {
        try {
            let container = document.querySelector(selector);
            if (container) {
                const canvas = container.querySelector('canvas');
                if (canvas && canvas.width > 0 && canvas.height > 0) {
                    return canvas.toDataURL('image/png');
                }
            }
            
            const allCanvases = document.querySelectorAll('canvas');
            for (const canvas of allCanvases) {
                if (canvas.width > 0 && canvas.height > 0) {
                    let parent = canvas.parentElement;
                    let depth = 0;
                    while (parent && depth < 10) {
                        if (parent.hasAttribute && parent.hasAttribute('data-id')) {
                            const dataId = parent.getAttribute('data-id');
                            if (selector.includes(dataId)) {
                                return canvas.toDataURL('image/png');
                            }
                        }
                        parent = parent.parentElement || parent.host;
                        depth++;
                    }
                }
            }
        } catch (error) {
            console.warn(`Could not capture chart from ${selector}:`, error);
        }
        return null;
    }

    // Helper to get all chart images
    async getAllChartImages() {
        const chartImages = {};
        
        await new Promise(resolve => setTimeout(resolve, 800));
        
        const chartSelectors = [
            { key: 'customerRetention', selector: '[data-id="customerRetentionChart"]' },
            { key: 'lobPie', selector: '[data-id="lobPieChart"]' },
            { key: 'carrierPie', selector: '[data-id="carrierPieChart"]' },
            { key: 'policyChartCurrent', selector: '[data-id="policyChartCurrent"]' },
            { key: 'policyChartPrevious', selector: '[data-id="policyChartPrevious"]' },
            { key: 'totalCustomers', selector: '[data-id="totalCustomersChart"]' },
            { key: 'lostCustomers', selector: '[data-id="lostCustomersChart"]' },
            { key: 'totalPolicies', selector: '[data-id="totalPoliciesChart"]' },
            { key: 'totalPremium', selector: '[data-id="totalPremiumChart"]' }
        ];
        
        chartSelectors.forEach(({ key, selector }) => {
            const img = this.getCanvasImage(selector);
            if (img) {
                chartImages[key] = img;
            }
        });
        
        return chartImages;
    }

    async connectedCallback() {
        await this.loadLibraries();
    }

    async loadLibraries() {
        try {
            if (!this.jsPDFLoaded) {
                await loadScript(this, JSPDF);
                this.jsPDFLoaded = true;
            }
        } catch (error) {
            console.error('Error loading PDF library:', error);
            this.showToast('Error', 'Failed to load PDF library', 'error');
        }
    }

    async handleExportToPDF() {
        if (this.isExporting) {
            return;
        }

        this.isExporting = true;

        try {
            await this.loadLibraries();

            if (!window.jspdf) {
                throw new Error('PDF library not loaded');
            }

            this.showToast('Exporting', 'Generating PDF, please wait...', 'info');

            await this.buildPDFFromData();

        } catch (error) {
            console.error('Error exporting to PDF:', error);
            const errorMessage = error?.message || error?.toString() || 'Unknown error';
            this.showToast('Error', `Failed to export PDF: ${errorMessage}`, 'error');
            this.isExporting = false;
        }
    }

    async buildPDFFromData() {
        const { jsPDF } = window.jspdf;
        const doc = new jsPDF('p', 'mm', 'a4');
        
        let yPosition = 20;
        const pageWidth = 210;
        const pageHeight = 297;
        const margin = 20;
        const lineHeight = 7;
        const sectionSpacing = 10;

        const checkNewPage = (requiredSpace) => {
            if (yPosition + requiredSpace > pageHeight - margin) {
                doc.addPage();
                yPosition = margin;
                return true;
            }
            return false;
        };

        const addImage = (imageData, title, width = pageWidth - 2 * margin) => {
            if (!imageData) return false;
            try {
                checkNewPage(65);
                if (title) {
                    doc.setFontSize(12);
                    doc.text(title, margin, yPosition);
                    yPosition += lineHeight + 2;
                }
                const aspectRatio = 0.75;
                const imgHeight = width * aspectRatio;
                doc.addImage(imageData, 'PNG', margin, yPosition, width, imgHeight);
                yPosition += imgHeight + sectionSpacing;
                return true;
            } catch (error) {
                console.warn('Error adding image to PDF:', error);
                return false;
            }
        };

        const chartImages = await this.getAllChartImages();

        // Header
        doc.setFontSize(20);
        doc.setTextColor(0, 0, 0);
        doc.text('Agency Pulse Report', pageWidth / 2, yPosition, { align: 'center' });
        yPosition += 10;

        // Filter information
        doc.setFontSize(10);
        doc.setTextColor(100, 100, 100);
        const branchName = this.selectedBranch || 'All Branches';
        const periodInfo = `${this.selectedPeriodType || 'Monthly'} - ${this.selectedPeriodValue || 'Latest'}`;
        const generatedDate = new Date().toLocaleDateString('en-US', { 
            year: 'numeric', 
            month: 'long', 
            day: 'numeric' 
        });

        doc.text(`Branch: ${String(branchName)}`, margin, yPosition);
        yPosition += lineHeight;
        doc.text(`Period: ${String(periodInfo)}`, margin, yPosition);
        yPosition += lineHeight;
        doc.text(`Generated: ${String(generatedDate)}`, margin, yPosition);
        yPosition += sectionSpacing;

        // Separator line
        doc.setLineWidth(0.5);
        doc.setDrawColor(200, 200, 200);
        doc.line(margin, yPosition, pageWidth - margin, yPosition);
        yPosition += sectionSpacing;

        // Agency Health Section
        if (this.processedAgencyHealth) {
            checkNewPage(50);
            doc.setFontSize(16);
            doc.setTextColor(0, 0, 0);
            doc.text('Agency Health', margin, yPosition);
            yPosition += lineHeight + 3;

            const healthData = this.processedAgencyHealth;
            
            // Policies Overview
            doc.setFontSize(12);
            doc.setTextColor(60, 60, 60);
            doc.text('Policies Overview', margin, yPosition);
            yPosition += lineHeight + 2;
            
            doc.setFontSize(10);
            doc.setTextColor(0, 0, 0);
            doc.text(`New Policies: ${String(healthData.newPoliciesFormatted)}`, margin + 5, yPosition);
            yPosition += lineHeight;
            doc.text(`Total Policies: ${String(healthData.totalPoliciesFormatted)}`, margin + 5, yPosition);
            yPosition += lineHeight;
            doc.text(`Cancelled Policies: ${String(healthData.cancelledPoliciesFormatted)}`, margin + 5, yPosition);
            yPosition += lineHeight + 3;
            
            // Customers Overview
            checkNewPage(25);
            doc.setFontSize(12);
            doc.setTextColor(60, 60, 60);
            doc.text('Customers Overview', margin, yPosition);
            yPosition += lineHeight + 2;
            
            doc.setFontSize(10);
            doc.setTextColor(0, 0, 0);
            doc.text(`New Customers: ${String(healthData.newCustomersFormatted)}`, margin + 5, yPosition);
            yPosition += lineHeight;
            doc.text(`Total Customers: ${String(healthData.totalCustomersFormatted)}`, margin + 5, yPosition);
            yPosition += lineHeight;
            doc.text(`Lost Customers: ${String(healthData.lostCustomersFormatted)}`, margin + 5, yPosition);
            yPosition += lineHeight + 3;
            
            // Premium Overview
            checkNewPage(30);
            doc.setFontSize(12);
            doc.setTextColor(60, 60, 60);
            doc.text('Premium Overview', margin, yPosition);
            yPosition += lineHeight + 2;
            
            doc.setFontSize(10);
            doc.setTextColor(0, 0, 0);
            doc.text(`Total Premium: ${String(healthData.totalPremiumFormatted)}`, margin + 5, yPosition);
            yPosition += lineHeight;
            doc.text(`Personal Premium: ${String(healthData.personalPremiumFormatted)}`, margin + 5, yPosition);
            yPosition += lineHeight;
            doc.text(`Commercial Premium: ${String(healthData.commercialPremiumFormatted)}`, margin + 5, yPosition);
            yPosition += lineHeight;
            
            if (healthData.truckingPremium && healthData.truckingPremium > 0) {
                doc.text(`Trucking Premium: ${String(healthData.truckingPremiumFormatted)}`, margin + 5, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.benefitsPremium && healthData.benefitsPremium > 0) {
                doc.text(`Benefits Premium: ${String(healthData.benefitsPremiumFormatted)}`, margin + 5, yPosition);
                yPosition += lineHeight;
            }
            yPosition += 3;
            
            // Line of Business Distribution
            checkNewPage(25);
            doc.setFontSize(12);
            doc.setTextColor(60, 60, 60);
            doc.text('Line of Business Distribution', margin, yPosition);
            yPosition += lineHeight + 2;
            
            doc.setFontSize(10);
            doc.setTextColor(0, 0, 0);
            doc.text(`Personal Lines: ${String(healthData.personalSplitFormatted)}`, margin + 5, yPosition);
            yPosition += lineHeight;
            doc.text(`Commercial Lines: ${String(healthData.commercialSplitFormatted)}`, margin + 5, yPosition);
            yPosition += lineHeight;
            
            if (healthData.truckingSplit && healthData.truckingSplit > 0) {
                doc.text(`Trucking Lines: ${String(healthData.truckingSplitFormatted)}`, margin + 5, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.benefitsSplit && healthData.benefitsSplit > 0) {
                doc.text(`Benefits Lines: ${String(healthData.benefitsSplitFormatted)}`, margin + 5, yPosition);
                yPosition += lineHeight;
            }
            
            yPosition += sectionSpacing;
        }

        // Peer Benchmarks Section
        if (this.processedPeerBenchmarks) {
            checkNewPage(50);
            doc.setFontSize(16);
            doc.setTextColor(0, 0, 0);
            doc.text('Peer Benchmarks', margin, yPosition);
            yPosition += lineHeight + 3;
            
            const benchmarks = this.processedPeerBenchmarks;
            const monthLabel = benchmarks.snapshotMonth || 'Current';
            
            // Policies Per Customer
            checkNewPage(20);
            doc.setFontSize(12);
            doc.setTextColor(60, 60, 60);
            doc.text('Policies Per Customer', margin, yPosition);
            doc.setFontSize(9);
            doc.setTextColor(255, 255, 255);
            const policiesStatusColor = benchmarks.policiesPerCustomerStatus === 'ABOVE' ? [34, 139, 34] : [255, 69, 0];
            doc.setFillColor(policiesStatusColor[0], policiesStatusColor[1], policiesStatusColor[2]);
            doc.rect(margin + 80, yPosition - 4, 15, 5, 'F');
            doc.text(benchmarks.policiesPerCustomerStatus, margin + 81, yPosition);
            yPosition += lineHeight + 2;
            
            doc.setFontSize(10);
            doc.setTextColor(0, 0, 0);
            doc.text(`${String(Number(benchmarks.policiesPerCustomer).toFixed(2))} (${monthLabel})  <  ${String(Number(benchmarks.policiesPerCustomerBenchmark).toFixed(2))} (Benchmark)`, margin + 5, yPosition);
            yPosition += lineHeight;
            doc.setFontSize(9);
            doc.setTextColor(100, 100, 100);
            doc.text('Average number of policies in force for each customer', margin + 5, yPosition);
            yPosition += lineHeight + 3;
            
            // Premium Per Customer
            checkNewPage(20);
            doc.setFontSize(12);
            doc.setTextColor(60, 60, 60);
            doc.text('Premium Per Customer', margin, yPosition);
            doc.setFontSize(9);
            doc.setTextColor(255, 255, 255);
            const premiumStatusColor = benchmarks.premiumPerCustomerStatus === 'ABOVE' ? [34, 139, 34] : [255, 69, 0];
            doc.setFillColor(premiumStatusColor[0], premiumStatusColor[1], premiumStatusColor[2]);
            doc.rect(margin + 80, yPosition - 4, 15, 5, 'F');
            doc.text(benchmarks.premiumPerCustomerStatus, margin + 81, yPosition);
            yPosition += lineHeight + 2;
            
            doc.setFontSize(10);
            doc.setTextColor(0, 0, 0);
            const premiumCurrent = '$' + Number(benchmarks.premiumPerCustomer).toFixed(2);
            const premiumBench = '$' + Number(benchmarks.premiumPerCustomerBenchmark).toFixed(2);
            const premiumComparison = benchmarks.premiumPerCustomerStatus === 'ABOVE' ? '>' : '<';
            doc.text(`${String(premiumCurrent)} (${monthLabel})  ${premiumComparison}  ${String(premiumBench)} (Benchmark)`, margin + 5, yPosition);
            yPosition += lineHeight;
            doc.setFontSize(9);
            doc.setTextColor(100, 100, 100);
            doc.text('Average PIF (Policy In Force) premium for each customer', margin + 5, yPosition);
            yPosition += lineHeight + 3;
            
            // Personal/Commercial Split
            checkNewPage(20);
            doc.setFontSize(12);
            doc.setTextColor(60, 60, 60);
            doc.text('Personal / Commercial Split', margin, yPosition);
            doc.setFontSize(9);
            doc.setTextColor(255, 255, 255);
            const splitStatusColor = benchmarks.personalCommercialSplitStatus === 'ABOVE' ? [34, 139, 34] : [255, 69, 0];
            doc.setFillColor(splitStatusColor[0], splitStatusColor[1], splitStatusColor[2]);
            doc.rect(margin + 80, yPosition - 4, 15, 5, 'F');
            doc.text(benchmarks.personalCommercialSplitStatus, margin + 81, yPosition);
            yPosition += lineHeight + 2;
            
            doc.setFontSize(10);
            doc.setTextColor(0, 0, 0);
            const splitComparison = benchmarks.personalCommercialSplitStatus === 'ABOVE' ? '>' : '<';
            doc.text(`${String(benchmarks.personalCommercialSplit)} (${monthLabel})  ${splitComparison}  ${String(benchmarks.personalCommercialSplitBenchmark)} (Benchmark)`, margin + 5, yPosition);
            yPosition += lineHeight;
            doc.setFontSize(9);
            doc.setTextColor(100, 100, 100);
            doc.text('The ratio of personal and commercial policies based on premium.', margin + 5, yPosition);
            yPosition += lineHeight + 3;
            
            // Customer Longevity
            checkNewPage(20);
            doc.setFontSize(12);
            doc.setTextColor(60, 60, 60);
            doc.text('Customer Longevity', margin, yPosition);
            doc.setFontSize(9);
            doc.setTextColor(255, 255, 255);
            const longevityStatusColor = benchmarks.customerLongevityStatus === 'ABOVE' ? [34, 139, 34] : [255, 69, 0];
            doc.setFillColor(longevityStatusColor[0], longevityStatusColor[1], longevityStatusColor[2]);
            doc.rect(margin + 80, yPosition - 4, 15, 5, 'F');
            doc.text(benchmarks.customerLongevityStatus, margin + 81, yPosition);
            yPosition += lineHeight + 2;
            
            doc.setFontSize(10);
            doc.setTextColor(0, 0, 0);
            const longevityCurrent = Number(benchmarks.customerLongevity).toFixed(2);
            const longevityBench = Number(benchmarks.customerLongevityBenchmark).toFixed(2);
            const longevityComparison = benchmarks.customerLongevityStatus === 'ABOVE' ? '>' : '<';
            doc.text(`${String(longevityCurrent)} (${monthLabel})  ${longevityComparison}  ${String(longevityBench)} (Benchmark)`, margin + 5, yPosition);
            yPosition += lineHeight;
            doc.setFontSize(9);
            doc.setTextColor(100, 100, 100);
            doc.text('Average time (years) that a customer has been with your agency', margin + 5, yPosition);
            yPosition += lineHeight;
            
            yPosition += sectionSpacing;
        }

        // Customer Demographics Section
        if (this.processedCustomerDemographics) {
            checkNewPage(30);
            doc.setFontSize(16);
            doc.setTextColor(0, 0, 0);
            doc.text('Customer Demographics', margin, yPosition);
            yPosition += lineHeight + 2;

            if (chartImages.customerRetention) {
                addImage(chartImages.customerRetention, 'Customer Retention');
            }

            const demographics = this.processedCustomerDemographics;
            
            // Customer Metrics Table
            checkNewPage(40);
            doc.setFontSize(10);
            doc.setTextColor(0, 0, 0);
            
            // Table headers
            doc.setFontSize(9);
            doc.setTextColor(60, 60, 60);
            doc.setFont(undefined, 'bold');
            doc.text('Metric', margin, yPosition);
            
            if (demographics.hasComparison) {
                doc.text(String(demographics.previousPeriodLabel), margin + 70, yPosition);
                doc.text(String(demographics.currentPeriodLabel), margin + 120, yPosition);
                doc.text('Change', margin + 160, yPosition);
            } else {
                doc.text(String(demographics.currentPeriodLabel), margin + 120, yPosition);
            }
            yPosition += lineHeight;
            
            doc.setLineWidth(0.3);
            doc.setDrawColor(200, 200, 200);
            doc.line(margin, yPosition, pageWidth - margin, yPosition);
            yPosition += 3;
            
            doc.setFont(undefined, 'normal');
            doc.setTextColor(0, 0, 0);
            
            // Define metrics to display
            const metricsToDisplay = [
                { label: 'Average Policies Per Customer', currentKey: 'policiesPerCustomer', previousKey: 'policiesPerCustomer' },
                { label: 'Average Premium Per Customer', currentKey: 'premiumPerCustomer', previousKey: 'premiumPerCustomer' },
                { label: 'Average Premium Per Policy', currentKey: 'premiumPerPolicy', previousKey: 'premiumPerPolicy' },
                { label: 'Customer Longevity (years)', currentKey: 'customerLongevity', previousKey: 'customerLongevity' },
                { label: 'Customers With Email Addresses', currentKey: 'customersWithEmail', previousKey: 'customersWithEmail' },
                { label: 'Retained', currentKey: 'retained', previousKey: 'retained' },
                { label: 'Retention Rate', currentKey: 'retentionRate', previousKey: 'retentionRate' }
            ];
            
            metricsToDisplay.forEach(metric => {
                checkNewPage(lineHeight);
                const currentValue = demographics.current[metric.currentKey] || 'N/A';
                
                doc.text(String(metric.label), margin, yPosition);
                
                if (demographics.hasComparison && demographics.previous) {
                    const previousValue = demographics.previous[metric.previousKey] || 'N/A';
                    doc.text(String(previousValue), margin + 70, yPosition);
                    doc.text(String(currentValue), margin + 120, yPosition);
                    
                    // Calculate change (simplified - you can enhance this)
                    doc.text('-', margin + 160, yPosition);
                } else {
                    doc.text(String(currentValue), margin + 120, yPosition);
                }
                yPosition += lineHeight;
            });
            
            yPosition += sectionSpacing;
        }

        // Book of Business Section
        if (this.processedBookOfBusiness) {
            checkNewPage(40);
            doc.setFontSize(16);
            doc.setTextColor(0, 0, 0);
            doc.text('Book of Business', margin, yPosition);
            yPosition += lineHeight + 2;

            if (chartImages.lobPie) {
                addImage(chartImages.lobPie, 'Top 5 Lines of Business By Premium');
            }
            if (chartImages.carrierPie) {
                addImage(chartImages.carrierPie, 'Top 5 Carriers By Premium');
            }
            if (chartImages.policyChartPrevious) {
                addImage(chartImages.policyChartPrevious, `Policies (${this.processedBookOfBusiness.previousPeriodLabel})`);
            }
            if (chartImages.policyChartCurrent) {
                addImage(chartImages.policyChartCurrent, `Policies (${this.processedBookOfBusiness.currentPeriodLabel})`);
            }

            const bookData = this.processedBookOfBusiness;
            
            // Detailed Policy Metrics Table
            checkNewPage(50);
            doc.setFontSize(12);
            doc.text('Detailed Policy Metrics', margin, yPosition);
            yPosition += lineHeight + 2;
            
            // Table headers
            doc.setFontSize(9);
            doc.setTextColor(60, 60, 60);
            doc.setFont(undefined, 'bold');
            doc.text('Metric', margin, yPosition);
            
            if (bookData.hasComparison) {
                doc.text(String(bookData.previousPeriodLabel), margin + 70, yPosition);
                doc.text(String(bookData.currentPeriodLabel), margin + 120, yPosition);
                doc.text('Change', margin + 160, yPosition);
            } else {
                doc.text(String(bookData.currentPeriodLabel), margin + 120, yPosition);
            }
            yPosition += lineHeight;
            
            doc.setLineWidth(0.3);
            doc.setDrawColor(200, 200, 200);
            doc.line(margin, yPosition, pageWidth - margin, yPosition);
            yPosition += 3;
            
            doc.setFont(undefined, 'normal');
            doc.setTextColor(0, 0, 0);
            
            // Define metrics to display
            const bookMetrics = [
                { label: 'Total Policies In Force', currentKey: 'totalPolicies', previousKey: 'totalPolicies' },
                { label: 'Personal Policies', currentKey: 'personalPolicies', previousKey: 'personalPolicies' },
                { label: 'Commercial Policies', currentKey: 'commercialPolicies', previousKey: 'commercialPolicies' },
                { label: 'Trucking Policies', currentKey: 'truckingPolicies', previousKey: 'truckingPolicies' },
                { label: 'Benefits Policies', currentKey: 'benefitsPolicies', previousKey: 'benefitsPolicies' },
                { label: 'Total Annualized Premium', currentKey: 'totalPremium', previousKey: 'totalPremium' },
                { label: 'Personal Premium', currentKey: 'personalPremium', previousKey: 'personalPremium' },
                { label: 'Commercial Premium', currentKey: 'commercialPremium', previousKey: 'commercialPremium' },
                { label: 'New Policies', currentKey: 'newPolicies', previousKey: 'newPolicies' },
                { label: 'Renewed Policies', currentKey: 'renewedPolicies', previousKey: 'renewedPolicies' },
                { label: 'Rewritten Policies', currentKey: 'rewrittenPolicies', previousKey: 'rewrittenPolicies' },
                { label: 'Cancelled Policies', currentKey: 'cancelledPolicies', previousKey: 'cancelledPolicies' }
            ];
            
            bookMetrics.forEach(metric => {
                checkNewPage(lineHeight);
                const currentValue = bookData.current[metric.currentKey] || 'N/A';
                
                doc.text(String(metric.label), margin, yPosition);
                
                if (bookData.hasComparison && bookData.previous) {
                    const previousValue = bookData.previous[metric.previousKey] || 'N/A';
                    doc.text(String(previousValue), margin + 70, yPosition);
                    doc.text(String(currentValue), margin + 120, yPosition);
                    
                    // Calculate change (simplified)
                    doc.text('-', margin + 160, yPosition);
                } else {
                    doc.text(String(currentValue), margin + 120, yPosition);
                }
                yPosition += lineHeight;
            });
            
            yPosition += sectionSpacing;
        }

        // Trends Section
        if (this._trendData && this._trendData.length > 0) {
            checkNewPage(30);
            doc.setFontSize(16);
            doc.setTextColor(0, 0, 0);
            doc.text('Trends', margin, yPosition);
            yPosition += lineHeight + 2;

            if (chartImages.totalCustomers) {
                addImage(chartImages.totalCustomers, 'Total Customers');
            }
            if (chartImages.lostCustomers) {
                addImage(chartImages.lostCustomers, 'Lost Customers');
            }
            if (chartImages.totalPolicies) {
                addImage(chartImages.totalPolicies, 'Total Policies');
            }
            if (chartImages.totalPremium) {
                addImage(chartImages.totalPremium, 'Total Premium');
            }
            
            yPosition += sectionSpacing;
        }

        // Distribution Tables Section
        if (this.processedDistribution) {
            const distData = this.processedDistribution;
            
            checkNewPage(30);
            doc.setFontSize(16);
            doc.setTextColor(0, 0, 0);
            doc.text('Distribution Tables', margin, yPosition);
            yPosition += lineHeight + 2;
            
            // By State
            if (distData.byState && distData.byState.length > 0) {
                checkNewPage(40);
                doc.setFontSize(14);
                doc.text('In Force Policies By State', margin, yPosition);
                yPosition += lineHeight + 2;
                
                doc.setFontSize(9);
                doc.text('State', margin, yPosition);
                doc.text('Distribution', margin + 40, yPosition);
                doc.text('Policies', margin + 80, yPosition);
                doc.text('Annual Premium', margin + 120, yPosition);
                yPosition += lineHeight;
                
                doc.setLineWidth(0.3);
                doc.line(margin, yPosition, pageWidth - margin, yPosition);
                yPosition += 3;
                
                distData.byState.forEach(item => {
                    checkNewPage(lineHeight);
                    const state = String(item.Dimension_Value__c || 'N/A').substring(0, 15);
                    const distribution = String(item.Policy_Distribution_Percentage__c_Formatted || 'N/A');
                    const policies = String(item.Policy_Count__c_Formatted || '0');
                    const premium = String(item.Annualized_Premium__c_Formatted || '$0');
                    doc.text(state, margin, yPosition);
                    doc.text(distribution, margin + 40, yPosition);
                    doc.text(policies, margin + 80, yPosition);
                    doc.text(premium, margin + 120, yPosition);
                    yPosition += lineHeight;
                });
                yPosition += sectionSpacing;
            }

            // By Carrier
            if (distData.byCarrier && distData.byCarrier.length > 0) {
                checkNewPage(40);
                doc.setFontSize(14);
                doc.text('In Force Policies By Carrier', margin, yPosition);
                yPosition += lineHeight + 2;
                
                doc.setFontSize(9);
                doc.text('Carrier', margin, yPosition);
                doc.text('Distribution', margin + 50, yPosition);
                doc.text('Policies', margin + 90, yPosition);
                doc.text('Annual Premium', margin + 130, yPosition);
                yPosition += lineHeight;
                
                doc.setLineWidth(0.3);
                doc.line(margin, yPosition, pageWidth - margin, yPosition);
                yPosition += 3;
                
                distData.byCarrier.forEach(item => {
                    checkNewPage(lineHeight);
                    const carrier = String(item.Dimension_Value__c || 'N/A').substring(0, 20);
                    const distribution = String(item.Policy_Distribution_Percentage__c_Formatted || 'N/A');
                    const policies = String(item.Policy_Count__c_Formatted || '0');
                    const premium = String(item.Annualized_Premium__c_Formatted || '$0');
                    doc.text(carrier, margin, yPosition);
                    doc.text(distribution, margin + 50, yPosition);
                    doc.text(policies, margin + 90, yPosition);
                    doc.text(premium, margin + 130, yPosition);
                    yPosition += lineHeight;
                });
                yPosition += sectionSpacing;
            }

            // By LOB
            if (distData.byLOB && distData.byLOB.length > 0) {
                checkNewPage(40);
                doc.setFontSize(14);
                doc.text('In Force Policies By Line of Business', margin, yPosition);
                yPosition += lineHeight + 2;
                
                doc.setFontSize(9);
                doc.text('Line of Business', margin, yPosition);
                doc.text('Distribution', margin + 50, yPosition);
                doc.text('Policies', margin + 90, yPosition);
                doc.text('Annual Premium', margin + 130, yPosition);
                yPosition += lineHeight;
                
                doc.setLineWidth(0.3);
                doc.line(margin, yPosition, pageWidth - margin, yPosition);
                yPosition += 3;
                
                distData.byLOB.forEach(item => {
                    checkNewPage(lineHeight);
                    const lob = String(item.Dimension_Value__c || 'N/A').substring(0, 25);
                    const distribution = String(item.Policy_Distribution_Percentage__c_Formatted || 'N/A');
                    const policies = String(item.Policy_Count__c_Formatted || '0');
                    const premium = String(item.Annualized_Premium__c_Formatted || '$0');
                    doc.text(lob, margin, yPosition);
                    doc.text(distribution, margin + 50, yPosition);
                    doc.text(policies, margin + 90, yPosition);
                    doc.text(premium, margin + 130, yPosition);
                    yPosition += lineHeight;
                });
                yPosition += sectionSpacing;
            }
        }

        // Appendix Section
        if (this.processedAppendix) {
            checkNewPage(30);
            doc.setFontSize(16);
            doc.setTextColor(0, 0, 0);
            doc.text('Appendix', margin, yPosition);
            yPosition += lineHeight + 2;

            // Summary
            if (this.processedAppendix.summary) {
                doc.setFontSize(12);
                doc.setTextColor(60, 60, 60);
                doc.text('Summary', margin, yPosition);
                yPosition += lineHeight + 2;
                
                doc.setFontSize(9);
                doc.setTextColor(0, 0, 0);
                const summary = this.processedAppendix.summary;
                const summaryData = [
                    ['Total Customers', String(summary.totalCustomersFormatted || 'N/A')],
                    ['Total Policies In Force', String(summary.totalPoliciesFormatted || 'N/A')],
                    ['Total Annualized Premium', String(summary.totalPremiumFormatted || 'N/A')],
                    ['Personal/Commercial Premium Split', String(summary.personalCommercialSplit || 'N/A')]
                ];
                
                summaryData.forEach(([label, value]) => {
                    checkNewPage(lineHeight);
                    doc.text(String(label), margin, yPosition);
                    doc.text(String(value), margin + 100, yPosition);
                    yPosition += lineHeight;
                });
                yPosition += sectionSpacing;
            }

            // Customers
            if (this.processedAppendix.customers) {
                checkNewPage(30);
                doc.setFontSize(12);
                doc.setTextColor(60, 60, 60);
                doc.text('Customers', margin, yPosition);
                yPosition += lineHeight + 2;
                
                doc.setFontSize(9);
                doc.setTextColor(0, 0, 0);
                const customers = this.processedAppendix.customers;
                const customerData = [
                    ['Total Customers', String(customers.totalFormatted || 'N/A')],
                    ['Customers With Personal Policies', String(customers.personalFormatted || 'N/A')],
                    ['Customers With Commercial Policies', String(customers.commercialFormatted || 'N/A')],
                    ['Retained', String(customers.retainedFormatted || 'N/A')],
                    ['Added', String(customers.addedFormatted || 'N/A')],
                    ['Lost', String(customers.lostFormatted || 'N/A')],
                    ['Longevity (years)', String(customers.longevity || 'N/A')],
                    ['Customers With Email Addresses', String(customers.withEmailFormatted || 'N/A')]
                ];
                
                customerData.forEach(([label, value]) => {
                    checkNewPage(lineHeight);
                    doc.text(String(label), margin, yPosition);
                    doc.text(String(value), margin + 100, yPosition);
                    yPosition += lineHeight;
                });
                yPosition += sectionSpacing;
            }

            // Policies
            if (this.processedAppendix.policies) {
                checkNewPage(30);
                doc.setFontSize(12);
                doc.setTextColor(60, 60, 60);
                doc.text('Policies', margin, yPosition);
                yPosition += lineHeight + 2;
                
                doc.setFontSize(9);
                doc.setTextColor(0, 0, 0);
                const policies = this.processedAppendix.policies;
                const policyData = [
                    ['Total Annualized Premium', String(policies.totalPremiumFormatted || 'N/A')],
                    ['Personal Annualized Premium', String(policies.personalPremiumFormatted || 'N/A')],
                    ['Commercial Annualized Premium', String(policies.commercialPremiumFormatted || 'N/A')],
                    ['Total Policies In Force', String(policies.totalPoliciesFormatted || 'N/A')],
                    ['Personal Policies', String(policies.personalPoliciesFormatted || 'N/A')],
                    ['Commercial Policies', String(policies.commercialPoliciesFormatted || 'N/A')],
                    ['Average Policies Per Customer', String(policies.policiesPerCustomer || 'N/A')],
                    ['Average Premium Per Customer', String(policies.premiumPerCustomerFormatted || 'N/A')],
                    ['Average Premium Per Policy', String(policies.premiumPerPolicyFormatted || 'N/A')],
                    ['Renewals', String(policies.renewalsFormatted || 'N/A')],
                    ['New Business', String(policies.newBusinessFormatted || 'N/A')],
                    ['Cancellations', String(policies.cancellationsFormatted || 'N/A')],
                    ['Rewrites', String(policies.rewritesFormatted || 'N/A')]
                ];
                
                policyData.forEach(([label, value]) => {
                    checkNewPage(lineHeight);
                    doc.text(String(label), margin, yPosition);
                    doc.text(String(value), margin + 100, yPosition);
                    yPosition += lineHeight;
                });
            }
        }

        // Generate filename
        const timestamp = new Date().getTime();
        const sanitizedBranch = branchName.replace(/[^a-zA-Z0-9]/g, '_');
        const fileName = `Agency_Pulse_Report_${sanitizedBranch}_${timestamp}.pdf`;

        // Save PDF
        const pdfBlob = doc.output('blob');
        const blobUrl = URL.createObjectURL(pdfBlob);
        
        const newWindow = window.open(blobUrl, '_blank');
        
        if (!newWindow) {
            const pdfDataUrl = doc.output('dataurlstring');
            const dataWindow = window.open();
            if (dataWindow) {
                dataWindow.document.write(`
                    <html>
                        <head><title>${fileName}</title></head>
                        <body style="margin:0;padding:0;">
                            <embed width="100%" height="100%" src="${pdfDataUrl}" type="application/pdf" />
                        </body>
                    </html>
                `);
                dataWindow.document.close();
            } else {
                throw new Error('Popup blocked. Please allow popups for this site to view the PDF.');
            }
        }
        
        setTimeout(() => {
            URL.revokeObjectURL(blobUrl);
        }, 1000);

        this.showToast('Success', 'PDF generated successfully and opened in new window.', 'success');
        this.isExporting = false;
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
            mode: 'dismissable'
        });
        this.dispatchEvent(evt);
    }
}