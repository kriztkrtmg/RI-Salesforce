import { LightningElement, api, track } from 'lwc';
import getProposedCarriersForPolicy from '@salesforce/apex/RI_RatingMasterController.getProposedCarriersForPolicy';
import submitQuote from '@salesforce/apex/RI_RatingMasterController.submitQuote';
import checkQuoteStatus from '@salesforce/apex/RI_RatingMasterController.checkQuoteStatus';
import getQuoteResults from '@salesforce/apex/RI_RatingMasterController.getQuoteResults';

const RETRY_TIMES = [5000, 8000, 12000, 15000, 20000, 30000, 30000];

export default class Ri_ratingMasterQuotesView extends LightningElement {
    // Array of { id, label } — one card per policy
    @api
    get policies() {
        return this._policies;
    }
    set policies(value) {
        this._policies = value || [];
        this._initPolicyCards();
    }

    @api quoteRequestId;
    @api submitOnLoad = false;

    _policies = [];
    @track policyCards = [];
    @track isAddQuoteModalOpen = false;
    @track addQuotePolicyId;
    @track addQuotePolicyLabel = '';

    _retryTimers = {}; // per-policy timers
    _retryCounts = {}; // per-policy retry counts
    _initialized = false;

    connectedCallback() {
        this._initialized = true;
        this._initPolicyCards();
    }

    disconnectedCallback() {
        Object.values(this._retryTimers).forEach((t) => clearTimeout(t));
    }

    _initPolicyCards() {
        if (!this._initialized || this._policies.length === 0) {
            return;
        }
        this.policyCards = this._policies.map((p) => ({
            policyId: p.id,
            policyLabel: p.label,
            proposedCarriers: [],
            prismResults: [],
            combinedQuotes: [],
            isFetchingQuotes: false,
            fetchingStatusText: '',
            submitError: null,
            isLoading: true
        }));

        // Load data for each policy
        this._policies.forEach((p) => {
            this._loadProposedCarriers(p.id);
        });

        // Submit to Prism for the policy that has the quoteRequestId
        if (this.submitOnLoad && this.quoteRequestId) {
            const card = this.policyCards.find(
                (c) => c.policyId === this._getSubmitPolicyId()
            );
            if (card) {
                this._submitAndPoll(card.policyId);
            }
        }
    }

    _getSubmitPolicyId() {
        // The quoteRequestId belongs to the selected policy in the parent
        // For now, use the first policy that matches or fall back to first
        // The parent already tracks selectedPolicyId — we match it via the QR
        return this._policies.length > 0 ? this._policies[0].id : null;
    }

    // ── Proposed Carrier Loading ──

    async _loadProposedCarriers(policyId) {
        const idx = this.policyCards.findIndex((c) => c.policyId === policyId);
        if (idx === -1) return;

        try {
            const records = await getProposedCarriersForPolicy({ policyId });
            this._updateCard(idx, { proposedCarriers: records || [], isLoading: false });
        } catch (e) {
            console.error('[QuotesView] Failed to load proposed carriers for', policyId, e);
            this._updateCard(idx, { proposedCarriers: [], isLoading: false });
        }
        this._buildCombinedForCard(idx);
    }

    // ── Prism: Submit + Poll ──

    async _submitAndPoll(policyId) {
        const idx = this.policyCards.findIndex((c) => c.policyId === policyId);
        if (idx === -1) return;

        this._updateCard(idx, {
            isFetchingQuotes: true,
            fetchingStatusText: 'Submitting your quote...',
            submitError: null
        });

        try {
            const transactionId = await submitQuote({ quoteRequestId: this.quoteRequestId });
            if (!transactionId) {
                this._updateCard(idx, {
                    submitError: 'Quote submission failed — no transaction ID returned.',
                    isFetchingQuotes: false
                });
                return;
            }
            this._updateCard(idx, { fetchingStatusText: 'Fetching the carrier details...' });
            this._retryCounts[policyId] = 0;
            this._pollForResults(policyId);
        } catch (e) {
            this._updateCard(idx, {
                submitError: e.body?.message || e.message,
                isFetchingQuotes: false
            });
        }
    }

    async _pollForResults(policyId) {
        const idx = this.policyCards.findIndex((c) => c.policyId === policyId);
        if (idx === -1) return;

        try {
            const statuses = await checkQuoteStatus({ quoteRequestId: this.quoteRequestId });

            if (!statuses || statuses.length === 0) {
                this._scheduleRetry(policyId);
                return;
            }

            const hasPending = statuses.some((s) => s.quoteResultStatus === 'PENDING');

            if (!hasPending) {
                await this._fetchAndDisplayResults(policyId);
            } else if (this._retryCounts[policyId] < RETRY_TIMES.length) {
                this._scheduleRetry(policyId);
            } else {
                await this._fetchAndDisplayResults(policyId);
            }
        } catch (e) {
            this._updateCard(idx, {
                submitError: e.body?.message || e.message,
                isFetchingQuotes: false
            });
        }
    }

    _scheduleRetry(policyId) {
        const count = this._retryCounts[policyId] || 0;
        const delay = RETRY_TIMES[count] || 30000;
        this._retryCounts[policyId] = count + 1;
        this._retryTimers[policyId] = setTimeout(() => this._pollForResults(policyId), delay);
    }

    async _fetchAndDisplayResults(policyId) {
        const idx = this.policyCards.findIndex((c) => c.policyId === policyId);
        if (idx === -1) return;

        try {
            const results = await getQuoteResults({
                quoteRequestId: this.quoteRequestId,
                makeCallout: true
            });
            this._updateCard(idx, {
                prismResults: (results || []).map((r) => ({ ...r })),
                isFetchingQuotes: false
            });
        } catch (e) {
            this._updateCard(idx, {
                submitError: e.body?.message || e.message,
                isFetchingQuotes: false
            });
        }
        this._buildCombinedForCard(idx);
    }

    // ── Immutable Card Update ──

    _updateCard(idx, updates) {
        this.policyCards = this.policyCards.map((c, i) =>
            i === idx ? { ...c, ...updates } : c
        );
    }

    // ── Data Merging (per card) ──

    _buildCombinedForCard(idx) {
        const card = this.policyCards[idx];
        if (!card) return;

        const combined = [];

        for (const r of card.prismResults) {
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

        for (const pc of card.proposedCarriers) {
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

        this._updateCard(idx, { combinedQuotes: combined });
        this._dispatchSelectionChange();
    }

    // ── Computed Getters ──

    get displayPolicyCards() {
        return this.policyCards.map((card) => {
            const quotes = card.combinedQuotes || [];
            const hasQuotes = quotes.length > 0;
            return {
                ...card,
                hasQuotes,
                showQuoteRows: !card.isFetchingQuotes && hasQuotes,
                showEmptyState: !card.isLoading && !card.isFetchingQuotes && !hasQuotes,
                showHeaderButtons: !card.isFetchingQuotes && hasQuotes,
                quoteCountLabel: (() => {
                    const successCount = quotes.filter(
                        (q) => q.status === 'Quoted' || q.status === 'Manual'
                    ).length;
                    return successCount + ' Quote' + (successCount !== 1 ? 's' : '');
                })(),
                displayQuotes: quotes.map((q) => ({
                    ...q,
                    statusBadgeClass: this._getStatusBadgeClass(q.status),
                    premiumDisplay: q.premium ? '$' + this._formatNumber(q.premium) : null,
                    termDisplay: q.policyTerm ? '/ ' + q.policyTerm : '',
                    isFailedOrNoQuote:
                        q.status === 'Failed' ||
                        q.status === 'Invalid Data' ||
                        q.status === 'Timed Out' ||
                        q.status === 'Internal Server Error' ||
                        q.status === 'Ineligible',
                    hasLogo: !!q.carrierLogoUrl,
                    hasError: !!q.statusText,
                    showBridge: !!q.bridgeURL && q.status === 'Quoted',
                    showVisitCarrier:
                        q.status === 'Failed' ||
                        q.status === 'Invalid Data' ||
                        q.status === 'Ineligible'
                }))
            };
        });
    }

    get totalSelectedCount() {
        let count = 0;
        for (const card of this.policyCards) {
            count += (card.combinedQuotes || []).filter((q) => q.selected).length;
        }
        return count;
    }

    // ── Public Methods ──

    /**
     * Returns selected proposal data for the Create Proposal flow.
     * Only includes Proposed_Carrier__c records (manual quotes with real IDs).
     */
    @api
    getSelectedProposalData() {
        const policiesAndProposals = {};
        const selectedProposalRows = [];

        for (const card of this.policyCards) {
            const selectedManual = (card.combinedQuotes || []).filter(
                (q) => q.selected && q.source === 'manual'
            );
            if (selectedManual.length > 0) {
                policiesAndProposals[card.policyId] = selectedManual.map((q) => q.id);
                for (const q of selectedManual) {
                    const pc = (card.proposedCarriers || []).find((r) => r.Id === q.id);
                    selectedProposalRows.push({
                        Id: q.id,
                        CarrierName: q.carrierName,
                        CarrierShortName: q.carrierName,
                        CarrierLogoUrl: q.carrierLogoUrl || '',
                        Premium__c: q.premium ? String(q.premium) : '',
                        Policy_Term__c: q.policyTerm ? q.policyTerm.replace(' mo.', '') : '',
                        Comments__c: pc?.Comments__c || '',
                        Policy__c: card.policyId,
                        Competitive_Quote_Flag__c: pc?.Competitive_Quote_Flag__c ? 'true' : 'false'
                    });
                }
            }
        }

        return { policiesAndProposals, selectedProposalRows };
    }

    // ── Handlers: Buttons ──

    handleRequote(event) {
        const policyId = event.currentTarget.dataset.policyId;
        this.dispatchEvent(new CustomEvent('requote', { detail: { policyId } }));
    }

    handleOpenAddQuote(event) {
        const policyId = event.currentTarget.dataset.policyId;
        const card = this.policyCards.find((c) => c.policyId === policyId);
        this.addQuotePolicyId = policyId;
        this.addQuotePolicyLabel = card?.policyLabel || '';
        this.isAddQuoteModalOpen = true;
    }

    handleCloseAddQuote() {
        this.isAddQuoteModalOpen = false;
        this.addQuotePolicyId = null;
        this.addQuotePolicyLabel = '';
    }

    handleSyncFromQuoteRush() {
        console.log('[QuotesView] Sync from QuoteRush clicked');
    }

    handleBridgeClick(event) {
        console.log('[QuotesView] Bridge clicked', event.currentTarget.dataset.code);
    }

    handleVisitCarrier(event) {
        console.log('[QuotesView] Visit Carrier clicked', event.currentTarget.dataset.code);
    }

    handleDropdownClick(event) {
        console.log('[QuotesView] Dropdown clicked', event.currentTarget.dataset.code);
    }

    // ── Handlers: Checkbox ──

    handleQuoteCheckbox(event) {
        const quoteId = event.currentTarget.dataset.id;
        const policyId = event.currentTarget.dataset.policyId;
        const checked = event.target.checked;

        const idx = this.policyCards.findIndex((c) => c.policyId === policyId);
        if (idx === -1) return;

        const updatedQuotes = this.policyCards[idx].combinedQuotes.map((q) =>
            q.id === quoteId ? { ...q, selected: checked } : q
        );
        this._updateCard(idx, { combinedQuotes: updatedQuotes });
        this._dispatchSelectionChange();
    }

    // ── Handlers: Add Quote Modal ──

    handleQuoteCreated() {
        const policyId = this.addQuotePolicyId;
        this.isAddQuoteModalOpen = false;
        this.addQuotePolicyId = null;
        this.addQuotePolicyLabel = '';
        if (policyId) {
            this._loadProposedCarriers(policyId);
        }
    }

    handleFileCleared() {
        // No-op
    }

    // ── Private Helpers ──

    _dispatchSelectionChange() {
        this.dispatchEvent(
            new CustomEvent('selectionchange', {
                detail: { selectedCount: this.totalSelectedCount }
            })
        );
    }

    _getStatusBadgeClass(status) {
        switch (status) {
            case 'Quoted':
                return 'quote-badge badge-quoted';
            case 'Failed':
            case 'Ineligible':
                return 'quote-badge badge-failed';
            case 'Manual':
                return 'quote-badge badge-manual';
            case 'Internal Server Error':
                return 'quote-badge badge-failed';
            default:
                return 'quote-badge badge-other';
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
        if (!dateString) return '';
        return new Date(dateString).toLocaleDateString('en-US', {
            month: '2-digit',
            day: '2-digit',
            year: 'numeric'
        });
    }

    _formatNumber(num) {
        if (num == null) return '';
        return Number(num).toLocaleString('en-US', {
            minimumFractionDigits: 0,
            maximumFractionDigits: 0
        });
    }
}
