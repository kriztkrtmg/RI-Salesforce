import { LightningElement, api, track } from 'lwc';
const COUNTDOWN_TIME_IN_SECONDS = 15;
export default class Ri_BrizaQuoteTable extends LightningElement {
    @api policyId;
    @track selectedRowKeys = [];

    @track modals = {
        requoteModal: false,
        restartQuoteModal: false,
        coverageModal: false
    };
    
    @track selectedRowData = null;
    @track actionRowData = {};
    @track countdown = 0;
    @track _countdownInterval = null;
    @track _quotes = [];

    @api
    set quotes(value) {
        this._quotes = value;
        if (this.hasQueuedQuote) {
            this.startQueuedCountdown();
        } else {
            this.stopQueuedCountdown();
        }
    }
    get quotes() {
        return this._quotes;
    }

    disconnectedCallback() {
        this.stopQueuedCountdown();
    }  
    get hasInvalidQuotesSelected() {
        // Disable if no quotes are selected or if selected quotes are invalid
        return this.selectedRowKeys.length === 0 || !this.validateQuote(this.getSelectedQuotes());
    }

    get quoteData() {
        if (!this.quotes || !Array.isArray(this.quotes)) {
            return [];
        }
        return this.quotes.map(quote => ({
            ...quote,
            policyPremium: this.formatPremium(quote.policyPremium),
            monthsOfCoverage: quote.monthsOfCoverage ? quote.monthsOfCoverage : 'N/A',
            failureReason: this.formatFailuresByProperty(quote.failures, 'reason'),
            failureResponsible: this.formatFailuresByProperty(quote.failures, 'responsible')
        }));
    }

    get hasQuotes() {
        return Array.isArray(this.quotes) && this.quotes.length > 0;
    }

    formatPremium(premium) {
        if (!premium || premium === null || premium === undefined) {
            return 'N/A';
        }
        
        const numericPremium = parseFloat(premium);
        if (isNaN(numericPremium)) {
            return 'N/A';
        }
        
        // Format to max 2 decimal places, removing trailing zeros
        return '$' + parseFloat(numericPremium.toFixed(2)).toString();
    }

    formatFailuresByProperty(failures, property) {
        if (!failures || !Array.isArray(failures)) {
            return '';
        }
        return failures.map(failure => failure[property]).join(', ');
    }

    handleRowSelection(event) {
        this.selectedRowKeys = event.detail.selectedRows.map(row => row.id);
    }

    handleSaveQuote() {
        const selectedQuotes = this.getSelectedQuotes();
        if (!this.validateQuote(selectedQuotes)) {
            // Optionally show a message to the user here
            console.warn('Cannot save: No valid selected quote with premium > 0');
            return;
        }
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
            { label: 'Carrier', type: 'carrierIcon', typeAttributes: { carrierSlug: { fieldName: 'carrierName' } }, initialWidth: 180 },
            // { label: 'Carrier Name', fieldName: 'carrierName', wrapText: true, initialWidth: 130 },
            { label: 'Premium', fieldName: 'policyPremium', wrapText: true, initialWidth: 110 },
            { label: 'Term (In Months)', fieldName: 'monthsOfCoverage', wrapText: true, initialWidth: 140 },
            { label: 'Status', fieldName: 'status', wrapText: true, initialWidth: 100 },
            { label: 'Remarks', fieldName: 'failureReason', wrapText: true },
            { label: 'Bridge', fieldName: 'externalQuoteUrl', type: 'url', wrapText: true,  typeAttributes: { label: 'Link', target: '_blank' }, initialWidth: 100 },
            { label: 'Coverages', fieldName: 'coverage', type: 'button', wrapText: true, typeAttributes: { label: 'Answer', name: 'coverage', variant: 'base' } }
        ];
    }

    handleRefreshQuote() {
        this.stopQueuedCountdown();
        this.dispatchEvent(new CustomEvent('refreshquote'));
    }

    handleCoverageModalOpen() {
        this.modals.coverageModal = true;
    }

    handleCoverageModalClose() {
        this.modals.coverageModal = false;
    }

    handleRequoteModalOpen() {
        this.modals.requoteModal = true;
    }

    handleRequoteModalClose() {
        this.modals.requoteModal = false;
    }

    handleRestartQuoteModalOpen() {
        this.modals.restartQuoteModal = true;
    }

    handleRestartQuoteModalClose() {
        this.modals.restartQuoteModal = false;
    }

    handleRequote() {
        this.modals.requoteModal = false;
        this.dispatchEvent(new CustomEvent('requote'));
    }

    handleRestartQuote() {
        this.modals.restartQuoteModal = false;
        this.dispatchEvent(new CustomEvent('restartquote'));
    }

    handleRowAction(event) {
        const { action, row } = event.detail;
        
        if (action.name === 'coverage') {
            // Store the selected row data for the modal
            this.actionRowData.id = row.id;
            this.actionRowData.carrierName = row.carrierName;
            this.handleCoverageModalOpen();
        }
    }

    handleCoverageSubmitted() {
        this.handleCoverageModalClose();
        this.handleRefreshQuote();
    }

    get hasQueuedQuote() {
        return (this.quotes || []).some(q => q.status && q.status.toLowerCase() === 'queued');
    }

    startQueuedCountdown() {
        if (this._countdownInterval) {
            clearInterval(this._countdownInterval);
        }
        this.countdown = COUNTDOWN_TIME_IN_SECONDS;
        this._countdownInterval = setInterval(() => {
            this.countdown -= 1;
            if (this.countdown <= 0) {
                clearInterval(this._countdownInterval);
                this._countdownInterval = null;
                this.handleRefreshQuote();
            }
        }, 1000);
    }

    stopQueuedCountdown() {
        if (this._countdownInterval) {
            clearInterval(this._countdownInterval);
            this._countdownInterval = null;
        }
        this.countdown = 0;
    }

   
}