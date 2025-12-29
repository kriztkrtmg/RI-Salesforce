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
    @api selectedBranch = '';
    @api selectedAgency = '';
    @api selectedDate = '';
    @api agencyHealthData = {};
    @api peerBenchmarksData = {};
    @api customerDemographicsData = {};
    @api bookOfBusinessData = {};
    @api trendsData = {};
    @api distributionTablesData = {};
    @api appendixData = {};
    
    isExporting = false;
    jsPDFLoaded = false;

    // Helper to get canvas image from a selector
    getCanvasImage(selector) {
        try {
            // Try multiple approaches to find canvas elements
            // Approach 1: Direct document query (works if canvas is in light DOM)
            let container = document.querySelector(selector);
            if (container) {
                const canvas = container.querySelector('canvas');
                if (canvas && canvas.width > 0 && canvas.height > 0) {
                    return canvas.toDataURL('image/png');
                }
            }
            
            // Approach 2: Try querying all canvases and match by parent container
            const allCanvases = document.querySelectorAll('canvas');
            for (const canvas of allCanvases) {
                if (canvas.width > 0 && canvas.height > 0) {
                    // Check if this canvas is in a container matching our selector
                    let parent = canvas.parentElement;
                    let depth = 0;
                    while (parent && depth < 10) {
                        if (parent.hasAttribute && parent.hasAttribute('data-id')) {
                            const dataId = parent.getAttribute('data-id');
                            if (selector.includes(dataId)) {
                                return canvas.toDataURL('image/png');
                            }
                        }
                        parent = parent.parentElement || parent.host; // host for shadow DOM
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
        
        // Wait a bit for charts to be fully rendered
        await new Promise(resolve => setTimeout(resolve, 800));
        
        // Try to get chart images - if canvas elements are accessible
        const chartSelectors = [
            { key: 'customerRetention', selector: '[data-id="customerRetentionChart"]' },
            { key: 'lobPie', selector: '[data-id="lobPieChart"]' },
            { key: 'carrierPie', selector: '[data-id="carrierPieChart"]' },
            { key: 'policiesByMonth', selector: '[data-id="policiesByMonthChart"]' },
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
            // Load jsPDF only - no html2canvas needed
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
            // Ensure library is loaded
            await this.loadLibraries();

            if (!window.jspdf) {
                throw new Error('PDF library not loaded');
            }

            this.showToast('Exporting', 'Generating PDF, please wait...', 'info');

            // Build PDF from data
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
        
        let yPosition = 20; // Start position
        const pageWidth = 210; // A4 width in mm
        const pageHeight = 297; // A4 height in mm
        const margin = 20;
        const lineHeight = 7;
        const sectionSpacing = 10;
        const chartHeight = 60; // Height for charts in mm

        // Helper function to add new page if needed
        const checkNewPage = (requiredSpace) => {
            if (yPosition + requiredSpace > pageHeight - margin) {
                doc.addPage();
                yPosition = margin;
                return true;
            }
            return false;
        };

        // Helper function to add text with word wrap
        const addText = (text, x, y, maxWidth, fontSize = 10) => {
            doc.setFontSize(fontSize);
            const lines = doc.splitTextToSize(text, maxWidth);
            doc.text(lines, x, y);
            return lines.length * (fontSize * 0.4);
        };

        // Helper function to add image to PDF
        const addImage = (imageData, title, width = pageWidth - 2 * margin) => {
            if (!imageData) return false;
            try {
                checkNewPage(chartHeight + 15);
                if (title) {
                    doc.setFontSize(12);
                    doc.text(title, margin, yPosition);
                    yPosition += lineHeight + 2;
                }
                const aspectRatio = 0.75; // Approximate aspect ratio for charts
                const imgHeight = width * aspectRatio;
                doc.addImage(imageData, 'PNG', margin, yPosition, width, imgHeight);
                yPosition += imgHeight + sectionSpacing;
                return true;
            } catch (error) {
                console.warn('Error adding image to PDF:', error);
                return false;
            }
        };

        // Get all chart images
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
        const agencyName = this.selectedAgency || 'All Agencies';
        const snapshotDate = this.selectedDate || 'Latest';
        const generatedDate = new Date().toLocaleDateString('en-US', { 
            year: 'numeric', 
            month: 'long', 
            day: 'numeric' 
        });

        doc.text(`Branch: ${String(branchName)}`, margin, yPosition);
        yPosition += lineHeight;
        doc.text(`Agency: ${String(agencyName)}`, margin, yPosition);
        yPosition += lineHeight;
        doc.text(`Snapshot Date: ${String(snapshotDate)}`, margin, yPosition);
        yPosition += lineHeight;
        doc.text(`Generated: ${String(generatedDate)}`, margin, yPosition);
        yPosition += sectionSpacing;

        // Separator line
        doc.setLineWidth(0.5);
        doc.setDrawColor(200, 200, 200);
        doc.line(margin, yPosition, pageWidth - margin, yPosition);
        yPosition += sectionSpacing;

        // Agency Health Section
        if (this.agencyHealthData) {
            checkNewPage(30);
            doc.setFontSize(16);
            doc.setTextColor(0, 0, 0);
            doc.text('Agency Health', margin, yPosition);
            yPosition += lineHeight + 2;

            doc.setFontSize(10);
            doc.setTextColor(0, 0, 0);
            
            const healthData = this.agencyHealthData;
            if (healthData.newPoliciesFormatted) {
                doc.text(`New Policies: ${String(healthData.newPoliciesFormatted)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.totalPoliciesFormatted) {
                doc.text(`Total Policies: ${String(healthData.totalPoliciesFormatted)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.cancelledPoliciesFormatted) {
                doc.text(`Cancelled Policies: ${String(healthData.cancelledPoliciesFormatted)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.totalCustomersFormatted) {
                doc.text(`Total Customers: ${String(healthData.totalCustomersFormatted)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.totalPremiumFormatted) {
                doc.text(`Total Premium: ${String(healthData.totalPremiumFormatted)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.personalPremiumFormatted) {
                doc.text(`Personal Premium: ${String(healthData.personalPremiumFormatted)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.commercialPremiumFormatted) {
                doc.text(`Commercial Premium: ${String(healthData.commercialPremiumFormatted)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            // Show Benefits Premium only if it has a value
            if (healthData.benefitsPremium && healthData.benefitsPremium > 0 && healthData.benefitsPremiumFormatted) {
                doc.text(`Benefits Premium: ${String(healthData.benefitsPremiumFormatted)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            // Show Trucking Premium only if it has a value
            if (healthData.truckingPremium && healthData.truckingPremium > 0 && healthData.truckingPremiumFormatted) {
                doc.text(`Trucking Premium: ${String(healthData.truckingPremiumFormatted)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            
            // Line of Business Distribution
            yPosition += lineHeight;
            doc.setFontSize(12);
            doc.text('Line of Business Distribution', margin, yPosition);
            yPosition += lineHeight;
            doc.setFontSize(10);
            
            if (healthData.personalSplitFormatted) {
                doc.text(`Personal Lines: ${String(healthData.personalSplitFormatted)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.commercialSplitFormatted) {
                doc.text(`Commercial Lines: ${String(healthData.commercialSplitFormatted)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            // Show Benefits Lines percentage only if it has a value
            if (healthData.benefitsSplit && healthData.benefitsSplit > 0 && healthData.benefitsSplitFormatted) {
                doc.text(`Benefits Lines: ${String(healthData.benefitsSplitFormatted)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            // Show Trucking Lines percentage only if it has a value
            if (healthData.truckingSplit && healthData.truckingSplit > 0 && healthData.truckingSplitFormatted) {
                doc.text(`Trucking Lines: ${String(healthData.truckingSplitFormatted)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            
            yPosition += sectionSpacing;
        }

        // Peer Benchmarks Section
        if (this.peerBenchmarksData) {
            checkNewPage(30);
            doc.setFontSize(16);
            doc.text('Peer Benchmarks', margin, yPosition);
            yPosition += lineHeight + 2;

            doc.setFontSize(10);
            const benchmarks = this.peerBenchmarksData;
            if (benchmarks.policiesPerCustomer !== undefined) {
                doc.text(`Policies Per Customer: ${String(Number(benchmarks.policiesPerCustomer).toFixed(2))}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (benchmarks.premiumPerCustomer !== undefined) {
                doc.text(`Premium Per Customer: $${String(Number(benchmarks.premiumPerCustomer).toFixed(2))}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (benchmarks.personalCommercialSplit) {
                doc.text(`Personal/Commercial Split: ${String(benchmarks.personalCommercialSplit)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (benchmarks.customerLongevity !== undefined) {
                doc.text(`Customer Longevity: ${String(Number(benchmarks.customerLongevity).toFixed(2))} years`, margin, yPosition);
                yPosition += lineHeight;
            }
            yPosition += sectionSpacing;
        }

        // Customer Demographics Section
        if (this.customerDemographicsData) {
            checkNewPage(30);
            doc.setFontSize(16);
            doc.text('Customer Demographics', margin, yPosition);
            yPosition += lineHeight + 2;

            // Add Customer Retention Chart
            if (chartImages.customerRetention) {
                addImage(chartImages.customerRetention, 'Customer Retention');
            }

            // Customer Metrics Table
            doc.setFontSize(12);
            doc.text('Customer Metrics', margin, yPosition);
            yPosition += lineHeight + 2;
            
            doc.setFontSize(9);
            const demographics = this.customerDemographicsData;
            
            const customerMetrics = [
                ['Average Policies Per Customer', demographics.policiesPerCustomer !== undefined && demographics.policiesPerCustomer !== null ? String(Number(demographics.policiesPerCustomer).toFixed(2)) : 'N/A'],
                ['Average Premium Per Customer', demographics.premiumPerCustomerFormatted ? String(demographics.premiumPerCustomerFormatted) : 'N/A'],
                ['Average Premium Per Policy', demographics.premiumPerPolicyFormatted ? String(demographics.premiumPerPolicyFormatted) : 'N/A'],
                ['Customer Longevity (years)', demographics.customerLongevity !== undefined && demographics.customerLongevity !== null ? String(Number(demographics.customerLongevity).toFixed(2)) : 'N/A'],
                ['Customers With Email Addresses', demographics.customersWithEmailFormatted ? String(demographics.customersWithEmailFormatted) : 'N/A'],
                ['Retained', demographics.retainedFormatted ? String(demographics.retainedFormatted) : 'N/A'],
                ['Retention Rate', demographics.retentionRateFormatted ? String(demographics.retentionRateFormatted) : 'N/A'],
                ['Customers With Personal Policies', demographics.personalCustomersFormatted ? String(demographics.personalCustomersFormatted) : 'N/A'],
                ['Customers With Commercial Policies', demographics.commercialCustomersFormatted ? String(demographics.commercialCustomersFormatted) : 'N/A']
            ];
            
            customerMetrics.forEach(([label, value]) => {
                checkNewPage(lineHeight);
                doc.text(String(label), margin, yPosition);
                doc.text(String(value), margin + 100, yPosition);
                yPosition += lineHeight;
            });
            
            yPosition += sectionSpacing;
        }

        // Book of Business Section
        if (this.bookOfBusinessData) {
            checkNewPage(40);
            doc.setFontSize(16);
            doc.text('Book of Business', margin, yPosition);
            yPosition += lineHeight + 2;

            // Add Charts
            if (chartImages.lobPie) {
                addImage(chartImages.lobPie, 'Top 5 Lines of Business By Premium');
            }
            if (chartImages.carrierPie) {
                addImage(chartImages.carrierPie, 'Top 5 Carriers By Premium');
            }
            if (chartImages.policiesByMonth) {
                addImage(chartImages.policiesByMonth, 'Policies Per Month By Type');
            }

            // Detailed Policy Metrics Table
            if (this.bookOfBusinessData.formattedMetrics) {
                doc.setFontSize(12);
                doc.text('Detailed Policy Metrics', margin, yPosition);
                yPosition += lineHeight + 2;
                
                doc.setFontSize(9);
                const metrics = this.bookOfBusinessData.formattedMetrics;
                const metricLabels = {
                    'Total_Active_Policies__c': 'Total Policies In Force',
                    'Personal_Policies_Count__c': 'Personal Policies',
                    'Commercial_Policies_Count__c': 'Commercial Policies',
                    'Total_Annualized_Premium__c': 'Total Annualized Premium',
                    'Personal_Premium__c': 'Personal Annualized Premium',
                    'Commercial_Premium__c': 'Commercial Annualized Premium',
                    'New_Policies_Count__c': 'New Policies',
                    'Renew_Policies_Count__c': 'Renewed Policies',
                    'Rewritten_Policies_Count__c': 'Rewritten Policies',
                    'Cancelled_Policies__c': 'Cancelled Policies'
                };
                
                Object.keys(metrics).forEach(key => {
                    const label = metricLabels[key] || key.replace(/_/g, ' ').replace(/\b\w/g, l => l.toUpperCase());
                    checkNewPage(lineHeight);
                    doc.text(String(label), margin, yPosition);
                    doc.text(String(metrics[key] || 'N/A'), margin + 100, yPosition);
                    yPosition += lineHeight;
                });
            }
            yPosition += sectionSpacing;
        }

        // Trends Section
        if (this.trendsData && this.trendsData.labels && this.trendsData.labels.length > 0) {
            checkNewPage(30);
            doc.setFontSize(16);
            doc.text('Trends', margin, yPosition);
            yPosition += lineHeight + 2;

            // Add Trend Charts
            if (chartImages.totalCustomers) {
                addImage(chartImages.totalCustomers, 'Total Customers Trend');
            }
            if (chartImages.lostCustomers) {
                addImage(chartImages.lostCustomers, 'Lost Customers Trend');
            }
            if (chartImages.totalPolicies) {
                addImage(chartImages.totalPolicies, 'Total Policies In Force Trend');
            }
            if (chartImages.totalPremium) {
                addImage(chartImages.totalPremium, 'Total Annualized Premium Trend');
            }
            
            yPosition += sectionSpacing;
        }

        // Distribution Tables Section
        if (this.distributionTablesData) {
            const distData = this.distributionTablesData;
            
            checkNewPage(30);
            doc.setFontSize(16);
            doc.text('Distribution Tables', margin, yPosition);
            yPosition += lineHeight + 2;
            
            // By State
            if (distData.byState && distData.byState.length > 0) {
                checkNewPage(40);
                doc.setFontSize(14);
                doc.text('In Force Policies By Insured State', margin, yPosition);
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
                doc.text('Carrier Name', margin, yPosition);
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

            // By Carrier/LOB/State
            if (distData.byCarrierLOBState && distData.byCarrierLOBState.length > 0) {
                checkNewPage(40);
                doc.setFontSize(14);
                doc.text('In Force Policies By Carrier / LOB / State', margin, yPosition);
                yPosition += lineHeight + 2;
                
                doc.setFontSize(8);
                doc.text('Carrier', margin, yPosition);
                doc.text('LOB', margin + 35, yPosition);
                doc.text('State', margin + 60, yPosition);
                doc.text('Dist.', margin + 80, yPosition);
                doc.text('Policies', margin + 100, yPosition);
                doc.text('Premium', margin + 140, yPosition);
                yPosition += lineHeight;
                
                doc.setLineWidth(0.3);
                doc.line(margin, yPosition, pageWidth - margin, yPosition);
                yPosition += 3;
                
                distData.byCarrierLOBState.slice(0, 20).forEach(item => {
                    checkNewPage(lineHeight);
                    const carrier = String(item.Dimension_Value__c || 'N/A').substring(0, 12);
                    const lob = String(item.LOB_Value || 'N/A').substring(0, 10);
                    const state = String(item.State_Value || 'N/A').substring(0, 8);
                    const distribution = String(item.Policy_Distribution_Percentage__c_Formatted || 'N/A');
                    const policies = String(item.Policy_Count__c_Formatted || '0');
                    const premium = String(item.Annualized_Premium__c_Formatted || '$0');
                    doc.text(carrier, margin, yPosition);
                    doc.text(lob, margin + 35, yPosition);
                    doc.text(state, margin + 60, yPosition);
                    doc.text(distribution, margin + 80, yPosition);
                    doc.text(policies, margin + 100, yPosition);
                    doc.text(premium, margin + 140, yPosition);
                    yPosition += lineHeight;
                });
                yPosition += sectionSpacing;
            }
        }

        // Appendix Section
        if (this.appendixData) {
            checkNewPage(30);
            doc.setFontSize(16);
            doc.text('Appendix', margin, yPosition);
            yPosition += lineHeight + 2;

            // Summary
            if (this.appendixData.summary) {
                doc.setFontSize(12);
                doc.text('Summary', margin, yPosition);
                yPosition += lineHeight + 2;
                
                doc.setFontSize(9);
                const summary = this.appendixData.summary;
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
            if (this.appendixData.customers) {
                checkNewPage(30);
                doc.setFontSize(12);
                doc.text('Customers', margin, yPosition);
                yPosition += lineHeight + 2;
                
                doc.setFontSize(9);
                const customers = this.appendixData.customers;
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
            if (this.appendixData.policies) {
                checkNewPage(30);
                doc.setFontSize(12);
                doc.text('Policies', margin, yPosition);
                yPosition += lineHeight + 2;
                
                doc.setFontSize(9);
                const policies = this.appendixData.policies;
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
        const sanitizedAgency = agencyName.replace(/[^a-zA-Z0-9]/g, '_');
        const fileName = `Agency_Pulse_Report_${sanitizedBranch}_${sanitizedAgency}_${timestamp}.pdf`;

        // Save PDF - LWS-compliant approach using window.open with blob URL
        const pdfBlob = doc.output('blob');
        const blobUrl = URL.createObjectURL(pdfBlob);
        
        // Use window.open with the blob URL - this is LWS-compliant
        const newWindow = window.open(blobUrl, '_blank');
        
        if (!newWindow) {
            // If popup blocked, try alternative: create data URL and open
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
        
        // Clean up blob URL after a delay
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