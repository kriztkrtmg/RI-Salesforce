import { LightningElement, api, track } from 'lwc';
import getProposedCarriersForPolicy from '@salesforce/apex/RI_RatingMasterController.getProposedCarriersForPolicy';
import submitQuote from '@salesforce/apex/RI_RatingMasterController.submitQuote';
import checkQuoteStatus from '@salesforce/apex/RI_RatingMasterController.checkQuoteStatus';
import getQuoteResults from '@salesforce/apex/RI_RatingMasterController.getQuoteResults';

const RETRY_TIMES = [5000, 8000, 12000, 15000, 20000, 30000, 30000];

export default class Ri_ratingMasterQuotesView extends LightningElement {
    @api policyId;
    @api policyLabel = '';
    @api quoteRequestId;
    @api submitOnLoad = false; // true only when navigating from Submit button

    @track proposedCarriers = [];
    @track prismResults = [];
    @track combinedQuotes = [];
    @track isAddQuoteModalOpen = false;
    @track isLoading = false;

    // Prism submit + poll state
    @track isFetchingQuotes = false;
    @track fetchingStatusText = '';
    @track submitError = null;
    _retryCount = 0;
    _retryTimer;

    connectedCallback() {
        this.loadProposedCarriers();
        if (this.submitOnLoad && this.quoteRequestId) {
            this._submitAndPoll();
        }
    }

    disconnectedCallback() {
        if (this._retryTimer) {
            clearTimeout(this._retryTimer);
        }
    }

    // ── Prism: Submit + Poll ──

    async _submitAndPoll() {
        this.isFetchingQuotes = true;
        this.fetchingStatusText = 'Submitting your quote...';
        this.submitError = null;

        try {
            const transactionId = await submitQuote({ quoteRequestId: this.quoteRequestId });
            if (!transactionId) {
                this.submitError = 'Quote submission failed — no transaction ID returned.';
                this.isFetchingQuotes = false;
                return;
            }
            // Start polling
            this.fetchingStatusText = 'Fetching the carrier details...';
            this._retryCount = 0;
            this._pollForResults();
        } catch (e) {
            this.submitError = e.body?.message || e.message;
            this.isFetchingQuotes = false;
        }
    }

    async _pollForResults() {
        try {
            const statuses = await checkQuoteStatus({ quoteRequestId: this.quoteRequestId });

            // If empty, transaction not persisted yet — retry
            if (!statuses || statuses.length === 0) {
                this._scheduleRetry();
                return;
            }

            const hasPending = statuses.some(s => s.quoteResultStatus === 'PENDING');

            if (!hasPending) {
                await this._fetchAndDisplayResults();
            } else if (this._retryCount < RETRY_TIMES.length) {
                this._scheduleRetry();
            } else {
                // Max retries — show whatever we have
                await this._fetchAndDisplayResults();
            }
        } catch (e) {
            this.submitError = e.body?.message || e.message;
            this.isFetchingQuotes = false;
        }
    }

    _scheduleRetry() {
        const delay = RETRY_TIMES[this._retryCount] || 30000;
        this._retryCount++;
        this._retryTimer = setTimeout(() => this._pollForResults(), delay);
    }

    async _fetchAndDisplayResults() {
        try {
            const results = await getQuoteResults({
                quoteRequestId: this.quoteRequestId,
                makeCallout: true
            });
            this.prismResults = (results || []).map(r => ({ ...r }));
        } catch (e) {
            this.submitError = e.body?.message || e.message;
        } finally {
            this.isFetchingQuotes = false;
            this.buildCombinedQuotes();
        }
    }

    // ── Data Loading ──

    async loadProposedCarriers() {
        if (!this.policyId) {
            this.buildCombinedQuotes();
            return;
        }
        this.isLoading = true;
        try {
            const records = await getProposedCarriersForPolicy({ policyId: this.policyId });
            this.proposedCarriers = records || [];
        } catch (e) {
            console.error('[QuotesView] Failed to load proposed carriers:', e);
            this.proposedCarriers = [];
        } finally {
            this.isLoading = false;
            this.buildCombinedQuotes();
        }
    }

    @api
    refreshQuotes() {
        this.loadProposedCarriers();
    }

    // ── Data Merging ──

    buildCombinedQuotes() {
        const combined = [];

        // 1. Add Prism results (richer data: bridgeURL, statusText, etc.)
        for (const r of this.prismResults) {
            combined.push({
                id: 'prism-' + r.carrierCode,
                carrierName: r.carrierName || '',
                carrierCode: r.carrierCode,
                carrierLogoUrl: r.carrierLogoUrl || null,
                status: r.quoteResultStatus || 'Unknown',
                premium: r.amountPremiumTotal,
                policyTerm: r.policyTerm || '',
                addedDate: this._formatTodayDate(),
                selected: r.quoteResultStatus === 'Quoted',
                bridgeURL: r.bridgeURL || null,
                statusText: r.statusText || null,
                source: 'prism'
            });
        }

        // 2. Add Proposed_Carrier__c records (manual / saved quotes)
        for (const pc of this.proposedCarriers) {
            combined.push({
                id: pc.Id,
                carrierName: pc.Carrier_Name__r?.Name || pc.Name || '',
                carrierCode: null,
                carrierLogoUrl: pc.Carrier_Name__r?.VRNA__Company_Logo_URL__c || null,
                status: 'Manual',
                premium: pc.Premium__c,
                policyTerm: pc.Policy_Term__c ? pc.Policy_Term__c + ' mo.' : '',
                addedDate: this._formatDate(pc.CreatedDate),
                selected: true,
                bridgeURL: null,
                statusText: null,
                source: 'manual'
            });
        }

        this.combinedQuotes = combined;
        this._dispatchSelectionChange();
    }

    // ── Computed Getters ──

    get hasQuotes() {
        return this.combinedQuotes.length > 0;
    }

    get showEmptyState() {
        return !this.isLoading && !this.isFetchingQuotes && !this.hasQuotes;
    }

    get showQuoteRows() {
        return !this.isFetchingQuotes && this.hasQuotes;
    }

    get quoteCount() {
        return this.combinedQuotes.length;
    }

    get quoteCountLabel() {
        return this.quoteCount + ' Quote' + (this.quoteCount !== 1 ? 's' : '');
    }

    get showPolicyHeaderButtons() {
        return !this.isFetchingQuotes && this.hasQuotes;
    }

    get displayQuotes() {
        return this.combinedQuotes.map((q) => ({
            ...q,
            statusBadgeClass: this._getStatusBadgeClass(q.status),
            premiumDisplay: q.premium ? '$' + this._formatNumber(q.premium) : null,
            termDisplay: q.policyTerm ? '/ ' + q.policyTerm : '',
            isFailedOrNoQuote: q.status === 'Failed' || q.status === 'Invalid Data' ||
                q.status === 'Timed Out' || q.status === 'Internal Server Error' ||
                q.status === 'Ineligible',
            isManual: q.source === 'manual',
            hasLogo: !!q.carrierLogoUrl,
            hasError: !!q.statusText,
            showBridge: !!q.bridgeURL && q.status === 'Quoted',
            showVisitCarrier: q.status === 'Failed' || q.status === 'Invalid Data' ||
                q.status === 'Ineligible'
        }));
    }

    get selectedCount() {
        return this.combinedQuotes.filter((q) => q.selected).length;
    }

    // ── Handlers: Buttons ──

    handleRequote() {
        this.dispatchEvent(new CustomEvent('requote'));
    }

    handleOpenAddQuote() {
        this.isAddQuoteModalOpen = true;
    }

    handleCloseAddQuote() {
        this.isAddQuoteModalOpen = false;
    }

    handleSyncFromQuoteRush() {
        console.log('[QuotesView] Sync from QuoteRush clicked');
    }

    handleBridgeClick(event) {
        const code = event.currentTarget.dataset.code;
        console.log('[QuotesView] Bridge clicked', code);
    }

    handleVisitCarrier(event) {
        const code = event.currentTarget.dataset.code;
        console.log('[QuotesView] Visit Carrier clicked', code);
    }

    handleDropdownClick(event) {
        const code = event.currentTarget.dataset.code;
        console.log('[QuotesView] Dropdown clicked', code);
    }

    // ── Handlers: Checkbox ──

    handleQuoteCheckbox(event) {
        const quoteId = event.currentTarget.dataset.id;
        const checked = event.target.checked;
        this.combinedQuotes = this.combinedQuotes.map((q) =>
            q.id === quoteId ? { ...q, selected: checked } : q
        );
        this._dispatchSelectionChange();
    }

    // ── Handlers: Add Quote Modal ──

    handleQuoteCreated() {
        this.isAddQuoteModalOpen = false;
        this.loadProposedCarriers();
    }

    handleFileCleared() {
        // No-op for now; the file was cleared on the server side already
    }

    // ── Private Helpers ──

    _dispatchSelectionChange() {
        this.dispatchEvent(
            new CustomEvent('selectionchange', {
                detail: { selectedCount: this.selectedCount }
            })
        );
    }

    _getStatusBadgeClass(status) {
        const base = 'quotes-status-badge ';
        switch (status) {
            case 'Quoted':
                return base + 'status-quoted';
            case 'Failed':
            case 'Ineligible':
                return base + 'status-failed';
            case 'Manual':
                return base + 'status-manual';
            default:
                return base + 'status-other';
        }
    }

    _formatTodayDate() {
        return new Date().toLocaleDateString('en-US', {
            month: '2-digit',
            day: '2-digit',
            year: 'numeric'
        });
    }

    _formatDate(dateString) {
        if (!dateString) {
            return '';
        }
        return new Date(dateString).toLocaleDateString('en-US', {
            month: '2-digit',
            day: '2-digit',
            year: 'numeric'
        });
    }

    _formatNumber(num) {
        if (num == null) {
            return '';
        }
        return Number(num).toLocaleString('en-US', { minimumFractionDigits: 0, maximumFractionDigits: 0 });
    }
}
