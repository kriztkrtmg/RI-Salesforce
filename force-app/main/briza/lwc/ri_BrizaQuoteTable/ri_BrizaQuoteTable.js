import { LightningElement, api, track } from 'lwc';

export default class ri_BrizaQuoteTable extends LightningElement {
    @api quotes;
    @api policyId;
    @track selectedRowKeys = [];

    get hasInvalidQuotesSelected() {
        // Disable if no quotes are selected or if selected quotes are invalid
        return this.selectedRowKeys.length === 0 || !this.validateQuote(this.getSelectedQuotes());
    }

    get quoteData() {
        if (!this.quotes || !Array.isArray(this.quotes)) {
            console.log('No valid quotes array');
            return [];
        }
        return this.quotes.map(quote => ({
            ...quote,
            policyPremium: quote.policyPremium ? quote.policyPremium : 'N/A',
            monthsOfCoverage: quote.monthsOfCoverage ? quote.monthsOfCoverage : 'N/A',
            failureReason: this.formatFailuresByProperty(quote.failures, 'reason'),
            failureResponsible: this.formatFailuresByProperty(quote.failures, 'responsible')
        }));
    }

    formatFailuresByProperty(failures, property) {
        if (!failures || !Array.isArray(failures)) {
            return '';
        }
        return failures.map(failure => failure[property]).join(', ');
    }

    handleRowSelection(event) {
        this.selectedRowKeys = event.detail.selectedRows.map(row => row.id);
        console.log('Selected row keys:', this.selectedRowKeys);
    }

    handleSaveQuote() {
        const selectedQuotes = this.getSelectedQuotes();
        if (!this.validateQuote(selectedQuotes)) {
            // Optionally show a message to the user here
            console.warn('Cannot save: No valid selected quote with premium > 0');
            return;
        }
        console.log('Save quote button clicked', JSON.stringify(selectedQuotes));
        this.dispatchEvent(new CustomEvent('savequote', { detail: { quotes: selectedQuotes } }));
    }

    getSelectedQuotes() {
        if (!this.selectedRowKeys || this.selectedRowKeys.length === 0) {
            return [];
        }
        return this.quotes.filter(q => this.selectedRowKeys.includes(q.id));
    }

    validateQuote(selectedQuotes) {
        if (!selectedQuotes || selectedQuotes.length === 0) {
            return false;
        }
        // Only allow if all selected quotes have a numeric policyPremium > 0
        return selectedQuotes.every(q => {
            const premium = parseFloat(q.policyPremium);
            return !isNaN(premium) && premium > 0;
        });
    }

    get columns() {
        return [
            { label: 'Carrier Name', fieldName: 'carrierName', wrapText: true },
            { label: 'Policy Premium', fieldName: 'policyPremium', wrapText: true },
            { label: 'Months of Coverage', fieldName: 'monthsOfCoverage', wrapText: true, initialWidth: 80 },
            { label: 'Status', fieldName: 'status', wrapText: true, initialWidth: 100 },
            { label: 'Failure Reason', fieldName: 'failureReason', wrapText: true },
            { label: 'Failure Responsible', fieldName: 'failureResponsible', wrapText: true }
        ];
    }

    handleRefreshQuote() {
        // Implement refresh logic if needed
        this.dispatchEvent(new CustomEvent('refreshquote'));
        console.log('Refresh quote button clicked');
    }
}