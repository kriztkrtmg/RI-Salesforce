import { LightningElement, api } from 'lwc';

export default class ri_BrizaQuoteTable extends LightningElement {
    @api quotes;
    @api policyId;

    connectedCallback() {
        console.log('policyId : ', this.policyId);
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
            failures: this.formatFailures(quote.failures)
        }));
    }

    formatFailures(failures) {
        if (!failures || !Array.isArray(failures)) {
            return '';
        }
        
        return failures.map(failure => 
            `${failure.reason} (${failure.responsible})`
        ).join('; ');
    }

    handleSaveQuote() {
        console.log('Save quote button clicked');
        this.dispatchEvent(new CustomEvent('savequote', { detail: { quotes: this.quoteData } }));
    }

    connectedCallback() {
        console.log('quotes : ', JSON.stringify(this.quotes));
    }

    get columns() {
        return [
            { label: 'Carrier Name', fieldName: 'carrierName', wrapText: true },
            { label: 'Policy Premium', fieldName: 'policyPremium', wrapText: true },
            { label: 'Months of Coverage', fieldName: 'monthsOfCoverage', wrapText: true },
            { label: 'Status', fieldName: 'status', wrapText: true },
            { label: 'Failures', fieldName: 'failures', wrapText: true }
        ];
    }
}