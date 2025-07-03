import { LightningElement, api } from 'lwc';

export default class RenewalPipelinePolicySummaryCell extends LightningElement {
    @api typeAttributes;
    showSummaryModal = false;
    summaryContent = '';
    modalTitle = '';

    get displayText() {
        if (this.typeAttributes.renewalSummaryReceived) {
            return 'Renewal Summary';
        } else {
            return 'Policy Summary';
        }
    }

    get hasSummary() {
        return this.typeAttributes.renewalSummaryReceived 
            ? this.typeAttributes.renewalSummary 
            : this.typeAttributes.policySummary;
    }

    handleViewClick() {
        let content = '';
        if (this.typeAttributes.renewalSummaryReceived) {
            content = this.typeAttributes.renewalSummary || '';
            this.modalTitle = 'Renewal Summary';
        } else {
            content = this.typeAttributes.policySummary || '';
            this.modalTitle = 'Policy Summary';
        }
        
        // Remove text before HTML tags
        this.summaryContent = this.stripTextBeforeHtml(content);
        this.showSummaryModal = true;
    }

    stripTextBeforeHtml(content) {
        if (!content) return '';
        
        // Find the first HTML tag
        const htmlTagIndex = content.search(/<[^>]*>/);
        if (htmlTagIndex === -1) {
            // No HTML tags found, return the content as is
            return content;
        }
        
        // Get content from the first HTML tag onwards
        let htmlContent = content.substring(htmlTagIndex);
        
        // Remove trailing backticks
        htmlContent = htmlContent.replace(/```\s*$/g, '');
        
        return htmlContent;
    }

    closeSummaryModal() {
        this.showSummaryModal = false;
    }
} 