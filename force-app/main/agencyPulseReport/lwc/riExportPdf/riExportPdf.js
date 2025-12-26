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

        doc.text(`Branch: ${branchName}`, margin, yPosition);
        yPosition += lineHeight;
        doc.text(`Agency: ${agencyName}`, margin, yPosition);
        yPosition += lineHeight;
        doc.text(`Snapshot Date: ${snapshotDate}`, margin, yPosition);
        yPosition += lineHeight;
        doc.text(`Generated: ${generatedDate}`, margin, yPosition);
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
                doc.text(`New Policies: ${healthData.newPoliciesFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.totalPoliciesFormatted) {
                doc.text(`Total Policies: ${healthData.totalPoliciesFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.cancelledPoliciesFormatted) {
                doc.text(`Cancelled Policies: ${healthData.cancelledPoliciesFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.totalCustomersFormatted) {
                doc.text(`Total Customers: ${healthData.totalCustomersFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.totalPremiumFormatted) {
                doc.text(`Total Premium: ${healthData.totalPremiumFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.personalPremiumFormatted) {
                doc.text(`Personal Premium: ${healthData.personalPremiumFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.commercialPremiumFormatted) {
                doc.text(`Commercial Premium: ${healthData.commercialPremiumFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            // Show Benefits Premium only if it has a value
            if (healthData.benefitsPremium && healthData.benefitsPremium > 0 && healthData.benefitsPremiumFormatted) {
                doc.text(`Benefits Premium: ${healthData.benefitsPremiumFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            // Show Trucking Premium only if it has a value
            if (healthData.truckingPremium && healthData.truckingPremium > 0 && healthData.truckingPremiumFormatted) {
                doc.text(`Trucking Premium: ${healthData.truckingPremiumFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            
            // Line of Business Distribution
            yPosition += lineHeight;
            doc.setFontSize(12);
            doc.text('Line of Business Distribution', margin, yPosition);
            yPosition += lineHeight;
            doc.setFontSize(10);
            
            if (healthData.personalSplitFormatted) {
                doc.text(`Personal Lines: ${healthData.personalSplitFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (healthData.commercialSplitFormatted) {
                doc.text(`Commercial Lines: ${healthData.commercialSplitFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            // Show Benefits Lines percentage only if it has a value
            if (healthData.benefitsSplit && healthData.benefitsSplit > 0 && healthData.benefitsSplitFormatted) {
                doc.text(`Benefits Lines: ${healthData.benefitsSplitFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            // Show Trucking Lines percentage only if it has a value
            if (healthData.truckingSplit && healthData.truckingSplit > 0 && healthData.truckingSplitFormatted) {
                doc.text(`Trucking Lines: ${healthData.truckingSplitFormatted}`, margin, yPosition);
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
                doc.text(`Policies Per Customer: ${benchmarks.policiesPerCustomer.toFixed(2)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (benchmarks.premiumPerCustomer !== undefined) {
                doc.text(`Premium Per Customer: $${benchmarks.premiumPerCustomer.toFixed(2)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (benchmarks.personalCommercialSplit) {
                doc.text(`Personal/Commercial Split: ${benchmarks.personalCommercialSplit}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (benchmarks.customerLongevity !== undefined) {
                doc.text(`Customer Longevity: ${benchmarks.customerLongevity.toFixed(2)} years`, margin, yPosition);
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

            doc.setFontSize(10);
            const demographics = this.customerDemographicsData;
            if (demographics.policiesPerCustomer !== undefined) {
                doc.text(`Policies Per Customer: ${demographics.policiesPerCustomer.toFixed(2)}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (demographics.premiumPerCustomerFormatted) {
                doc.text(`Premium Per Customer: ${demographics.premiumPerCustomerFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (demographics.customerLongevity !== undefined) {
                doc.text(`Customer Longevity: ${demographics.customerLongevity.toFixed(2)} years`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (demographics.retentionRateFormatted) {
                doc.text(`Retention Rate: ${demographics.retentionRateFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            yPosition += sectionSpacing;
        }

        // Book of Business Section
        if (this.bookOfBusinessData && this.bookOfBusinessData.formattedMetrics) {
            checkNewPage(40);
            doc.setFontSize(16);
            doc.text('Book of Business', margin, yPosition);
            yPosition += lineHeight + 2;

            doc.setFontSize(10);
            const metrics = this.bookOfBusinessData.formattedMetrics;
            Object.keys(metrics).forEach(key => {
                const label = key.replace(/_/g, ' ').replace(/\b\w/g, l => l.toUpperCase());
                doc.text(`${label}: ${metrics[key]}`, margin, yPosition);
                yPosition += lineHeight;
                checkNewPage(lineHeight);
            });
            yPosition += sectionSpacing;
        }

        // Distribution Tables Section
        if (this.distributionTablesData) {
            const distData = this.distributionTablesData;
            
            // By State
            if (distData.byState && distData.byState.length > 0) {
                checkNewPage(40);
                doc.setFontSize(14);
                doc.text('Distribution by State', margin, yPosition);
                yPosition += lineHeight + 2;
                
                doc.setFontSize(9);
                doc.text('State', margin, yPosition);
                doc.text('Policies', margin + 60, yPosition);
                doc.text('Premium', margin + 100, yPosition);
                yPosition += lineHeight;
                
                doc.setLineWidth(0.3);
                doc.line(margin, yPosition, pageWidth - margin, yPosition);
                yPosition += 3;
                
                distData.byState.slice(0, 10).forEach(item => {
                    checkNewPage(lineHeight);
                    doc.text(item.State__c || 'N/A', margin, yPosition);
                    doc.text(String(item.Policies__c || 0), margin + 60, yPosition);
                    doc.text(item.Premium__c ? `$${item.Premium__c.toFixed(2)}` : '$0', margin + 100, yPosition);
                    yPosition += lineHeight;
                });
                yPosition += sectionSpacing;
            }

            // By Carrier
            if (distData.byCarrier && distData.byCarrier.length > 0) {
                checkNewPage(40);
                doc.setFontSize(14);
                doc.text('Distribution by Carrier', margin, yPosition);
                yPosition += lineHeight + 2;
                
                doc.setFontSize(9);
                doc.text('Carrier', margin, yPosition);
                doc.text('Policies', margin + 80, yPosition);
                doc.text('Premium', margin + 120, yPosition);
                yPosition += lineHeight;
                
                doc.setLineWidth(0.3);
                doc.line(margin, yPosition, pageWidth - margin, yPosition);
                yPosition += 3;
                
                distData.byCarrier.slice(0, 10).forEach(item => {
                    checkNewPage(lineHeight);
                    const carrierName = (item.Carrier__c || 'N/A').substring(0, 30);
                    doc.text(carrierName, margin, yPosition);
                    doc.text(String(item.Policies__c || 0), margin + 80, yPosition);
                    doc.text(item.Premium__c ? `$${item.Premium__c.toFixed(2)}` : '$0', margin + 120, yPosition);
                    yPosition += lineHeight;
                });
                yPosition += sectionSpacing;
            }
        }

        // Appendix Section
        if (this.appendixData && this.appendixData.summary) {
            checkNewPage(30);
            doc.setFontSize(16);
            doc.text('Appendix - Summary', margin, yPosition);
            yPosition += lineHeight + 2;

            doc.setFontSize(10);
            const summary = this.appendixData.summary;
            if (summary.totalCustomersFormatted) {
                doc.text(`Total Customers: ${summary.totalCustomersFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (summary.totalPoliciesFormatted) {
                doc.text(`Total Policies: ${summary.totalPoliciesFormatted}`, margin, yPosition);
                yPosition += lineHeight;
            }
            if (summary.totalPremiumFormatted) {
                doc.text(`Total Premium: ${summary.totalPremiumFormatted}`, margin, yPosition);
                yPosition += lineHeight;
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
