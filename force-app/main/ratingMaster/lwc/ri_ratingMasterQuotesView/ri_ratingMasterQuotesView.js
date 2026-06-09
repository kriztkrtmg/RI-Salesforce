import { LightningElement, api, track } from 'lwc';
import getProposedCarriersForPolicy from '@salesforce/apex/RI_RatingMasterController.getProposedCarriersForPolicy';
import hasRaterCarrierForPolicy from '@salesforce/apex/RI_RatingMasterController.hasRaterCarrierForPolicy';
import submitQuote from '@salesforce/apex/RI_RatingMasterController.submitQuote';
import checkQuoteStatus from '@salesforce/apex/RI_RatingMasterController.checkQuoteStatus';
import getQuoteResults from '@salesforce/apex/RI_RatingMasterController.getQuoteResults';

const RETRY_TIMES = [5000, 8000, 12000, 15000, 20000, 30000, 30000];

// QR statuses that mean the user hasn't finished Q&A. The submit-on-load loop refuses to
// dispatch a Prism call for these — a stale or out-of-band navigation must not push a
// partially-answered policy into the Prism batch.
const INCOMPLETE_QR_STATUSES = new Set(['Answering Questions', 'Beginning Quoting']);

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

    // Array of { floodQuoteRequestId, floodPolicyId, pairedHomePolicyId, label, hasTransaction }
    // Flood is auto-bundled on Home submit; these cards poll Prism directly (no resubmit).
    @api
    get floodCards() {
        return this._floodCards;
    }
    set floodCards(value) {
        this._floodCards = value || [];
        this._initFloodCards();
    }

    @api submitOnLoad = false;

    _policies = [];
    _floodCards = [];
    @track policyCards = [];
    @track floodPolicyCards = [];
    @track isAddQuoteModalOpen = false;
    @track addQuotePolicyId;
    @track addQuotePolicyLabel = '';

    _retryTimers = {}; // per-card (policyId or floodQrId) timers
    _retryCounts = {}; // per-card retry counts
    _initialized = false;
    // Track which cards have already had their carriers loaded / Prism submit
    // kicked off. The parent re-renders whenever floodCards reloads, and that
    // re-emits `policies` as a fresh array reference — without these guards we
    // would re-submit to Prism and wipe results on every parent re-render.
    _carriersLoadedFor = new Set();
    _submitDispatchedFor = new Set();
    _floodPollStartedFor = new Set();
    // Tracks the last floodPolicyId we successfully kicked a load for, keyed by
    // floodQuoteRequestId. Switches to "force reload" semantics so that a card
    // transitioning from null (initial emission, before @future stamp) to a real
    // Policy__c retriggers _loadFloodProposedCarriers.
    _floodCarriersLoadedIdByQrId = {};

    connectedCallback() {
        this._initialized = true;
        this._initPolicyCards();
        this._initFloodCards();
    }

    disconnectedCallback() {
        Object.values(this._retryTimers).forEach((t) => clearTimeout(t));
    }

    _initPolicyCards() {
        if (!this._initialized || this._policies.length === 0) {
            return;
        }
        // Merge into existing cards by policyId so in-flight state (prismResults,
        // isFetchingQuotes, submitError) survives parent re-renders.
        const existingByPolicyId = {};
        for (const c of this.policyCards) {
            existingByPolicyId[c.policyId] = c;
        }
        this.policyCards = this._policies.map((p) => {
            const existing = existingByPolicyId[p.id];
            if (existing) {
                return {
                    ...existing,
                    policyLabel: p.label,
                    quoteRequestId: p.quoteRequestId || existing.quoteRequestId || null,
                    pairedFloodQuoteRequestId:
                        p.pairedFloodQuoteRequestId || existing.pairedFloodQuoteRequestId || null,
                    qrStatus: p.qrStatus || existing.qrStatus || null
                };
            }
            return {
                policyId: p.id,
                policyLabel: p.label,
                quoteRequestId: p.quoteRequestId || null,
                pairedFloodQuoteRequestId: p.pairedFloodQuoteRequestId || null,
                qrStatus: p.qrStatus || null,
                proposedCarriers: [],
                prismResults: [],
                combinedQuotes: [],
                isFetchingQuotes: false,
                fetchingStatusText: '',
                submitError: null,
                isLoading: true,
                // Whether this policy has rater carriers (the rater table shows on Select
                // Carriers). Gates the Re-Quote action. Resolved alongside proposed carriers;
                // defaults to true so we never hide Re-Quote before the check returns.
                hasRaterCarriers: true
            };
        });

        // Load proposed carriers once per policy.
        this._policies.forEach((p) => {
            if (!this._carriersLoadedFor.has(p.id)) {
                this._carriersLoadedFor.add(p.id);
                this._loadProposedCarriers(p.id);
            }
        });

        // Submit to Prism exactly once per policy per session — and only when the parent
        // confirmed that policy's QR has cleared Q&A. The landing page's navigation logic
        // is the primary guard; this filter is defense against any future code path that
        // lands a still-Answering-Questions policy here (e.g., stale tab, manual nav).
        if (this.submitOnLoad) {
            this.policyCards
                .filter((c) => !!c.quoteRequestId && !this._submitDispatchedFor.has(c.policyId))
                .forEach((c) => {
                    if (INCOMPLETE_QR_STATUSES.has(c.qrStatus)) {
                        console.warn(
                            '[QuotesView] Skipping submit — policy still in',
                            c.qrStatus,
                            'for',
                            c.policyId
                        );
                        this._submitDispatchedFor.add(c.policyId);
                        const idx = this.policyCards.findIndex((card) => card.policyId === c.policyId);
                        if (idx !== -1) {
                            this._updateCard(idx, {
                                isFetchingQuotes: false,
                                isLoading: false,
                                submitError:
                                    'This policy still has unanswered questions. Finish the Q&A before submitting.'
                            });
                        }
                        return;
                    }
                    this._submitDispatchedFor.add(c.policyId);
                    this._submitAndPoll(c.policyId);
                });
        }
    }

    // ── Flood Card Lifecycle ──

    _initFloodCards() {
        if (!this._initialized) {
            return;
        }
        // Merge into existing cards by floodQuoteRequestId so in-flight polling
        // state survives parent re-renders (parent reloads floodCards after the
        // Home submit, which re-emits a fresh array reference here).
        const existingByQrId = {};
        for (const c of this.floodPolicyCards) {
            existingByQrId[c.floodQuoteRequestId] = c;
        }
        this.floodPolicyCards = this._floodCards.map((c) => {
            const existing = existingByQrId[c.floodQuoteRequestId];
            const hasTransaction = !!c.hasTransaction || (existing && existing.hasTransaction);
            if (existing) {
                return {
                    ...existing,
                    label: c.label || existing.label,
                    // Prefer the latest non-null floodPolicyId. The first emission can
                    // arrive before the @future stamp on Flood QR's Policy__c lands —
                    // a later emission carries the real id, and we must switch to it
                    // so _loadFloodProposedCarriers can finally run.
                    floodPolicyId: c.floodPolicyId || existing.floodPolicyId,
                    hasTransaction
                };
            }
            return {
                floodQuoteRequestId: c.floodQuoteRequestId,
                floodPolicyId: c.floodPolicyId,
                pairedHomePolicyId: c.pairedHomePolicyId,
                label: c.label || 'Flood',
                hasTransaction,
                prismResults: [],
                proposedCarriers: [],
                // Polling only starts when Home is actively submitted (via
                // _ensureFloodPolling). On revisits we hydrate from cache instead.
                isFetchingQuotes: false,
                fetchingStatusText: '',
                submitError: null,
                // Rater-carrier availability for the Flood policy; gates the Flood Re-Quote
                // action. Resolved with proposed carriers, defaults to true (see Home/Auto).
                hasRaterCarriers: true
            };
        });

        // On Quotes revisit (no fresh submit), only manual Proposed_Carrier__c records
        // are surfaced — same as Home. Live Prism results only render when Home is
        // actively submitted, via _ensureFloodPolling.
        this.floodPolicyCards.forEach((card) => {
            if (!card.floodPolicyId) return;
            const lastLoadedId = this._floodCarriersLoadedIdByQrId[card.floodQuoteRequestId];
            if (lastLoadedId === card.floodPolicyId) return;
            this._floodCarriersLoadedIdByQrId[card.floodQuoteRequestId] = card.floodPolicyId;
            this._loadFloodProposedCarriers(card.floodQuoteRequestId, card.floodPolicyId);
        });
    }

    async _loadFloodProposedCarriers(floodQrId, floodPolicyId) {
        if (!floodPolicyId) return;
        const raterPromise = this._fetchRaterAvailability(floodPolicyId);
        try {
            const records = await getProposedCarriersForPolicy({ policyId: floodPolicyId });
            console.log(
                '[QuotesView] Flood proposed carriers fetch',
                { floodQrId, floodPolicyId, recordCount: (records || []).length, records }
            );
            const idx = this.floodPolicyCards.findIndex((c) => c.floodQuoteRequestId === floodQrId);
            if (idx === -1) return;
            const hasRaterCarriers = await raterPromise;
            this._updateFloodCard(idx, { proposedCarriers: records || [], hasRaterCarriers });
        } catch (e) {
            console.error('[QuotesView] Failed to load Flood proposed carriers for', floodPolicyId, e);
        }
    }

    async _pollFloodResults(floodQrId) {
        const idx = this.floodPolicyCards.findIndex((c) => c.floodQuoteRequestId === floodQrId);
        if (idx === -1) return;

        try {
            const statuses = await checkQuoteStatus({ quoteRequestId: floodQrId });
            const retryCount = this._retryCounts[floodQrId] || 0;
            const canRetry = retryCount < RETRY_TIMES.length;
            console.log('[prism-next] Flood checkQuoteStatus', {
                floodQrId,
                attempt: retryCount,
                statuses
            });

            // Empty response = Transaction_Id__c @future hasn't committed yet OR Prism
            // returned nothing. Retry within the bounded window, then give up.
            if (!statuses || statuses.length === 0) {
                if (canRetry) {
                    this._scheduleFloodRetry(floodQrId);
                } else {
                    await this._fetchAndDisplayFloodResults(floodQrId);
                }
                return;
            }

            const hasPending = statuses.some((s) => s.quoteResultStatus === 'PENDING');
            if (!hasPending) {
                await this._fetchAndDisplayFloodResults(floodQrId);
            } else if (canRetry) {
                this._scheduleFloodRetry(floodQrId);
            } else {
                await this._fetchAndDisplayFloodResults(floodQrId);
            }
        } catch (e) {
            this._updateFloodCard(idx, {
                submitError: e.body?.message || e.message,
                isFetchingQuotes: false
            });
        }
    }

    _scheduleFloodRetry(floodQrId) {
        const count = this._retryCounts[floodQrId] || 0;
        const delay = RETRY_TIMES[count] || 30000;
        this._retryCounts[floodQrId] = count + 1;
        this._retryTimers[floodQrId] = setTimeout(() => this._pollFloodResults(floodQrId), delay);
    }

    async _fetchAndDisplayFloodResults(floodQrId) {
        const idx = this.floodPolicyCards.findIndex((c) => c.floodQuoteRequestId === floodQrId);
        if (idx === -1) return;

        try {
            const results = await getQuoteResults({
                quoteRequestId: floodQrId,
                makeCallout: true
            });
            console.log('[prism-next] Flood getQuoteResults', { floodQrId, results });
            this._updateFloodCard(idx, {
                prismResults: (results || []).map((r) => ({ ...r })),
                isFetchingQuotes: false
            });
        } catch (e) {
            this._updateFloodCard(idx, {
                submitError: e.body?.message || e.message,
                isFetchingQuotes: false
            });
        }
    }

    _updateFloodCard(idx, updates) {
        this.floodPolicyCards = this.floodPolicyCards.map((c, i) =>
            i === idx ? { ...c, ...updates } : c
        );
    }

    // Kick off Flood polling using only the Flood QR ID. If the flood card isn't
    // in state yet (parent's floodCards hasn't refreshed), synthesize a minimal
    // placeholder so polling results have somewhere to render.
    _ensureFloodPolling(floodQrId, pairedHomePolicyId, homeLabel, options) {
        if (!floodQrId) return;
        const skipTimer = options && options.skipTimer === true;

        const idx = this.floodPolicyCards.findIndex((c) => c.floodQuoteRequestId === floodQrId);
        if (idx === -1) {
            this.floodPolicyCards = [
                ...this.floodPolicyCards,
                {
                    floodQuoteRequestId: floodQrId,
                    floodPolicyId: null,
                    pairedHomePolicyId,
                    label: 'Flood — ' + (homeLabel || 'Homeowners'),
                    hasTransaction: true,
                    prismResults: [],
                    proposedCarriers: [],
                    isFetchingQuotes: true,
                    fetchingStatusText: 'Submitting your quote...',
                    submitError: null,
                    hasRaterCarriers: true
                }
            ];
        } else {
            this._updateFloodCard(idx, {
                hasTransaction: true,
                isFetchingQuotes: true,
                // Keep Flood's status text in sync with Home's submit/fetch phases.
                fetchingStatusText: skipTimer
                    ? 'Submitting your quote...'
                    : 'Waiting for Flood carrier responses...'
            });
        }

        // The caller may ask us only to mirror the Home card's spinner state without
        // actually kicking off a poll timer (used right when Home starts submitting so
        // both spinners appear together). The real poll starts after Home returns.
        if (skipTimer || this._floodPollStartedFor.has(floodQrId)) return;

        this._floodPollStartedFor.add(floodQrId);
        this._retryCounts[floodQrId] = 0;
        this._retryTimers[floodQrId] = setTimeout(() => this._pollFloodResults(floodQrId), 3000);
    }

    // ── Proposed Carrier Loading ──

    async _loadProposedCarriers(policyId) {
        const idx = this.policyCards.findIndex((c) => c.policyId === policyId);
        if (idx === -1) return;

        // Resolve rater availability in parallel and apply it together with the proposed
        // carriers (and isLoading=false) so the empty state and the Re-Quote button settle in
        // the same render — no flash of a button that's about to be hidden.
        const raterPromise = this._fetchRaterAvailability(policyId);
        try {
            const records = await getProposedCarriersForPolicy({ policyId });
            console.log(
                '[QuotesView] Home/Auto proposed carriers fetch',
                { policyId, recordCount: (records || []).length, records }
            );
            const hasRaterCarriers = await raterPromise;
            this._updateCard(idx, { proposedCarriers: records || [], hasRaterCarriers, isLoading: false });
        } catch (e) {
            console.error('[QuotesView] Failed to load proposed carriers for', policyId, e);
            const hasRaterCarriers = await raterPromise;
            this._updateCard(idx, { proposedCarriers: [], hasRaterCarriers, isLoading: false });
        }
        this._buildCombinedForCard(idx);
    }

    // Mirrors the rater-table visibility on the Select Carriers step: TRUE when the policy has
    // rater carriers available. Drives whether the Re-Quote action is shown on a Quotes card —
    // no rater carriers means there is nothing to re-rate. Never rejects: on error it defaults
    // to TRUE so a transient failure can't hide a legitimate Re-Quote.
    async _fetchRaterAvailability(policyId) {
        try {
            return await hasRaterCarrierForPolicy({ policyId });
        } catch (e) {
            console.error('[QuotesView] Rater availability check failed for', policyId, e);
            return true;
        }
    }

    // ── Prism: Submit + Poll ──

    async _submitAndPoll(policyId) {
        const idx = this.policyCards.findIndex((c) => c.policyId === policyId);
        if (idx === -1) return;

        const qrId = this.policyCards[idx].quoteRequestId;
        if (!qrId) return;

        this._updateCard(idx, {
            isFetchingQuotes: true,
            fetchingStatusText: 'Submitting your quote...',
            submitError: null
        });

        // Server submits Home + Flood sequentially in the same transaction, but to the
        // user it should feel parallel. Flip the paired Flood card to its fetching
        // state at the same moment Home starts so both spinners appear together.
        const cardAtStart = this.policyCards[idx];
        if (cardAtStart && cardAtStart.pairedFloodQuoteRequestId) {
            this._ensureFloodPolling(
                cardAtStart.pairedFloodQuoteRequestId,
                cardAtStart.policyId,
                cardAtStart.policyLabel,
                { skipTimer: true }
            );
        }

        try {
            const card = this.policyCards[idx];
            const floodQrId = card.pairedFloodQuoteRequestId || null;
            const transactionId = await submitQuote({
                quoteRequestId: qrId,
                floodQuoteRequestId: floodQrId
            });
            console.log('[prism-next] submitQuote → transactionId', {
                policyId,
                qrId,
                floodQrId,
                transactionId
            });
            if (!transactionId) {
                this._updateCard(idx, {
                    submitError: 'Quote submission failed — no transaction ID returned.',
                    isFetchingQuotes: false
                });
                return;
            }
            this._updateCard(idx, { fetchingStatusText: 'Fetching the carrier details...' });
            this._retryCounts[policyId] = 0;
            // Home's submit kicks off the Flood submission server-side (fast path when
            // floodQrId was supplied, fallback otherwise). Notify the parent so it can
            // refresh the Flood section now that Transaction_Id__c will soon be populated.
            this.dispatchEvent(new CustomEvent('homesubmitted', { detail: { policyId } }));
            this._pollForResults(policyId);
            // Start Flood polling right now — don't wait for the parent's flood-cards
            // refresh. The @future that stamps Transaction_Id__c on the Flood QR hasn't
            // committed yet, but checkQuoteStatus gracefully returns [] in that window
            // and our retry loop picks it up once the field lands.
            if (card.pairedFloodQuoteRequestId) {
                this._ensureFloodPolling(
                    card.pairedFloodQuoteRequestId,
                    card.policyId,
                    card.policyLabel
                );
            }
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

        const qrId = this.policyCards[idx].quoteRequestId;
        if (!qrId) return;

        try {
            const statuses = await checkQuoteStatus({ quoteRequestId: qrId });
            console.log('[prism-next] Home checkQuoteStatus', {
                policyId,
                qrId,
                attempt: this._retryCounts[policyId],
                statuses
            });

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

        const qrId = this.policyCards[idx].quoteRequestId;
        if (!qrId) return;

        try {
            const results = await getQuoteResults({
                quoteRequestId: qrId,
                makeCallout: true
            });
            console.log('[prism-next] Home getQuoteResults', { policyId, qrId, results });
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
                // Carry the saved carrier code so a saved Quoting-Tool quote clusters under
                // the same carrier as a freshly-returned response quote (matched on code).
                carrierCode: pc.Quoting_Carrier_Code__c || null,
                carrierLogoUrl:
                    pc.Carrier_Logo_URL__c || pc.Carrier_Name__r?.VRNA__Company_Logo_URL__c || null,
                status: pc.Source__c === 'Quoting Tool' ? 'Rater' : 'Manual',
                premium: pc.Premium__c,
                policyTerm: pc.Policy_Term__c ? pc.Policy_Term__c + ' mo.' : '',
                addedDate: this._formatDate(pc.CreatedDate),
                // Raw timestamp kept for sorting saved quotes within a carrier (newest first).
                addedDateValue: pc.CreatedDate || '',
                // Manual rows are already Proposed_Carrier__c records — don't pre-check
                // them. Only fresh Quoted Prism rows default to checked. Save and Exit
                // ignores Manual selections regardless.
                selected: false,
                bridgeURL: pc.Bridge_URL__c || null,
                statusText: null,
                source: 'manual'
            });
        }

        this._updateCard(idx, { combinedQuotes: combined });
        this._dispatchSelectionChange();
    }

    // ── Computed Getters ──

    get displayPolicyCards() {
        // Index the already-decorated Flood cards by paired Home policy ID so each
        // Home card can render its own nested Flood section.
        const floodByHomeId = {};
        for (const f of this.displayFloodCards) {
            if (f.pairedHomePolicyId) {
                floodByHomeId[f.pairedHomePolicyId] = f;
            }
        }
        return this.policyCards.map((card) => {
            const quotes = card.combinedQuotes || [];
            const hasQuotes = quotes.length > 0;
            const floodSection = floodByHomeId[card.policyId] || null;
            return {
                ...card,
                hasQuotes,
                showQuoteRows: !card.isFetchingQuotes && hasQuotes,
                showEmptyState: !card.isLoading && !card.isFetchingQuotes && !hasQuotes,
                showHeaderButtons: !card.isFetchingQuotes && hasQuotes,
                showCountBadge: !card.isFetchingQuotes && hasQuotes,
                showAddButton: !card.isFetchingQuotes,
                floodSection,
                hasFloodSection: !!floodSection,
                quoteCountLabel: (() => {
                    const successCount = quotes.filter(
                        (q) => q.status === 'Quoted' || q.status === 'Manual' || q.status === 'Rater'
                    ).length;
                    return successCount + ' Quote' + (successCount > 1 ? 's' : '');
                })(),
                quoteGroups: this._buildQuoteGroups(quotes)
            };
        });
    }

    get totalSelectedCount() {
        let count = 0;
        for (const card of this.policyCards) {
            count += (card.combinedQuotes || []).filter((q) => q.selected).length;
        }
        for (const fc of this.floodPolicyCards) {
            // Only live Flood response rows are selectable (saved/manual rows have no checkbox).
            count += (fc.prismResults || []).filter((r) =>
                r._selected !== undefined ? r._selected : r.quoteResultStatus === 'Quoted'
            ).length;
        }
        return count;
    }

    get displayFloodCards() {
        return this.floodPolicyCards.map((card) => {
            const prismRows = (card.prismResults || []).map((r) => ({
                id: 'flood-prism-' + (r.carrierCode || r.transactionId),
                carrierName: r.carrierName || '',
                carrierCode: r.carrierCode,
                carrierLogoUrl: r.carrierLogoUrl || null,
                status: r.quoteResultStatus || 'Unknown',
                premium: r.amountPremiumTotal,
                policyTerm: r.policyTerm || '',
                addedDate: this._formatTodayDate(),
                selected: r._selected !== undefined ? r._selected : r.quoteResultStatus === 'Quoted',
                bridgeURL: r.bridgeURL || null,
                statusText: r.statusText || null,
                source: 'prism'
            }));
            const manualRows = (card.proposedCarriers || []).map((pc) => ({
                id: pc.Id,
                carrierName: pc.Carrier_Name__r?.Name || pc.Name || '',
                // Carry the saved carrier code so a saved Quoting-Tool quote clusters under
                // the same carrier as a freshly-returned response quote (matched on code).
                carrierCode: pc.Quoting_Carrier_Code__c || null,
                carrierLogoUrl:
                    pc.Carrier_Logo_URL__c || pc.Carrier_Name__r?.VRNA__Company_Logo_URL__c || null,
                status: pc.Source__c === 'Quoting Tool' ? 'Rater' : 'Manual',
                premium: pc.Premium__c,
                policyTerm: pc.Policy_Term__c ? pc.Policy_Term__c + ' mo.' : '',
                addedDate: this._formatDate(pc.CreatedDate),
                // Raw timestamp kept for sorting saved quotes within a carrier (newest first).
                addedDateValue: pc.CreatedDate || '',
                // Manual rows already exist as Proposed_Carrier__c — leave them unchecked
                // by default. Save and Exit ignores Manual selections regardless.
                selected: pc._selected !== undefined ? pc._selected : false,
                bridgeURL: pc.Bridge_URL__c || null,
                statusText: null,
                source: 'manual'
            }));
            const combined = [...prismRows, ...manualRows];
            const hasQuotes = combined.length > 0;
            const successCount = combined.filter((q) => q.status === 'Quoted' || q.status === 'Manual' || q.status === 'Rater').length;
            return {
                ...card,
                quoteGroups: this._buildQuoteGroups(combined),
                hasQuotes,
                showQuoteRows: !card.isFetchingQuotes && hasQuotes,
                showEmptyState: !card.isFetchingQuotes && !hasQuotes,
                // Hide the count until polling settles so the badge doesn't bounce
                // (e.g. "3 Quotes" → "4 Quotes" once Prism finishes returning rows).
                showCountBadge: !card.isFetchingQuotes && hasQuotes,
                // Match the Home/Auto rule: hide the manual "+" while results are still
                // in flight; reveal it once the polling/result fetch settles.
                showAddButton: !card.isFetchingQuotes,
                quoteCountLabel: successCount + ' Quote' + (successCount === 1 ? '' : 's')
            };
        });
    }

    get hasFloodCards() {
        return this.floodPolicyCards && this.floodPolicyCards.length > 0;
    }

    // ── Public Methods ──

    /**
     * Returns selected proposal data for the Create Proposal flow.
     * Only includes Proposed_Carrier__c records (manual quotes with real IDs).
     */
    /**
     * Returns the carrier codes the user has checked on rows that came from a fresh
     * Prism result and finished as 'Quoted', grouped by Quote_Request__c Id. Used by
     * the parent Save and Exit flow to drive RI_RatingMasterController.saveQuotes —
     * Failed and Manual rows are intentionally excluded so the parent doesn't need
     * to filter (and so the user's check state on those rows is a no-op on save).
     */
    @api
    getFreshQuoteSelections() {
        const selections = [];

        for (const card of this.policyCards) {
            if (!card.quoteRequestId) continue;
            const carrierCodes = (card.combinedQuotes || [])
                .filter(
                    (q) =>
                        q.selected &&
                        q.source === 'prism' &&
                        q.status === 'Quoted' &&
                        !!q.carrierCode
                )
                .map((q) => q.carrierCode);
            if (carrierCodes.length > 0) {
                selections.push({ quoteRequestId: card.quoteRequestId, carrierCodes });
            }
        }

        for (const fc of this.floodPolicyCards) {
            if (!fc.floodQuoteRequestId) continue;
            const carrierCodes = (fc.prismResults || [])
                .filter((r) => {
                    const isSelected =
                        r._selected !== undefined ? r._selected : r.quoteResultStatus === 'Quoted';
                    return isSelected && r.quoteResultStatus === 'Quoted' && !!r.carrierCode;
                })
                .map((r) => r.carrierCode);
            if (carrierCodes.length > 0) {
                selections.push({ quoteRequestId: fc.floodQuoteRequestId, carrierCodes });
            }
        }

        return selections;
    }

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
        const homeCard = this.policyCards.find((c) => c.policyId === policyId);
        const floodCard = !homeCard
            ? this.floodPolicyCards.find((c) => c.floodPolicyId === policyId)
            : null;
        this.addQuotePolicyId = policyId;
        this.addQuotePolicyLabel = homeCard?.policyLabel || floodCard?.label || '';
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
        const url = event.currentTarget.dataset.bridgeUrl;
        if (!url) {
            return;
        }
        window.open(url, '_blank', 'noopener,noreferrer');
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

    handleFloodQuoteCheckbox(event) {
        const quoteId = event.currentTarget.dataset.id;
        const floodQrId = event.currentTarget.dataset.floodQrId;
        const checked = event.target.checked;

        const idx = this.floodPolicyCards.findIndex((c) => c.floodQuoteRequestId === floodQrId);
        if (idx === -1) return;

        // Flood rows come from either prismResults or proposedCarriers. Mirror the
        // selection onto the corresponding row so displayFloodCards picks it up.
        const card = this.floodPolicyCards[idx];
        const updatedManual = (card.proposedCarriers || []).map((pc) =>
            pc.Id === quoteId ? { ...pc, _selected: checked } : pc
        );
        const updatedPrism = (card.prismResults || []).map((r) => {
            const rowId = 'flood-prism-' + (r.carrierCode || r.transactionId);
            return rowId === quoteId ? { ...r, _selected: checked } : r;
        });
        this._updateFloodCard(idx, {
            proposedCarriers: updatedManual,
            prismResults: updatedPrism
        });
        this._dispatchSelectionChange();
    }

    // ── Handlers: Add Quote Modal ──

    handleQuoteCreated() {
        const policyId = this.addQuotePolicyId;
        this.isAddQuoteModalOpen = false;
        this.addQuotePolicyId = null;
        this.addQuotePolicyLabel = '';
        if (!policyId) return;
        // Route refresh to Home or Flood depending on which policy the modal was scoped to.
        if (this.policyCards.some((c) => c.policyId === policyId)) {
            this._loadProposedCarriers(policyId);
            return;
        }
        const floodCard = this.floodPolicyCards.find((c) => c.floodPolicyId === policyId);
        if (floodCard) {
            this._loadFloodProposedCarriers(floodCard.floodQuoteRequestId, floodCard.floodPolicyId);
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

    // Split decorated rows into three display sections, each rendered only when non-empty:
    //   "Quoted"             — fresh carrier responses that returned a price
    //   "Saved Quotes"       — previously-saved Proposed_Carrier__c rows (manual + saved rater)
    //   "Failed & Timed Out" — every error/timeout response row
    // Sections appear in that order; every section after the first gets the divider class.
    _buildQuoteGroups(quotes) {
        const decorated = (quotes || []).map((q) => this._decorateQuote(q));
        const sections = [
            {
                key: 'quoted',
                label: 'Quoted',
                variant: 'quoted',
                quotes: decorated.filter((q) => q.source === 'prism' && !q.isErrorRow)
            },
            {
                key: 'failed',
                label: 'Failed & Timed Out',
                variant: 'failed',
                quotes: decorated.filter((q) => q.isErrorRow)
            },
            {
                key: 'saved',
                label: 'Saved Quotes',
                variant: 'saved',
                // Saved quotes group under their carrier: the carrier (logo/name) renders once
                // and its quotes attach beneath it, newest first.
                quotes: this._groupSavedByCarrier(
                    decorated.filter((q) => q.source === 'manual' && !q.isErrorRow)
                )
            }
        ];
        const groups = [];
        for (const section of sections) {
            if (section.quotes.length === 0) {
                continue;
            }
            groups.push({
                key: section.key,
                label: section.label,
                quotes: section.quotes,
                groupClass: groups.length > 0 ? 'quote-group quote-group--divider' : 'quote-group',
                labelClass: `quote-group-label quote-group-label--${section.variant}`
            });
        }
        return groups;
    }

    // Clusters saved quotes by carrier (code when available, else carrier name), preserving the
    // order each carrier first appears and ordering each carrier's quotes newest-first. Flags
    // every row so the carrier (logo/name) renders only on the first row of its group and the
    // following same-carrier rows attach beneath it without a divider.
    _groupSavedByCarrier(rows) {
        const keyOf = (r) => (r.carrierCode || r.carrierName || '').toString().trim().toUpperCase();
        const order = [];
        const byKey = new Map();
        for (const r of rows) {
            const key = keyOf(r);
            if (!byKey.has(key)) {
                byKey.set(key, []);
                order.push(key);
            }
            byKey.get(key).push(r);
        }
        const grouped = [];
        for (const key of order) {
            const cluster = byKey.get(key);
            cluster.sort((a, b) => (b.addedDateValue || '').localeCompare(a.addedDateValue || ''));
            grouped.push(...cluster);
        }
        grouped.forEach((row, i) => {
            const prev = grouped[i - 1];
            const next = grouped[i + 1];
            const isContinuation = !!prev && keyOf(prev) === keyOf(row);
            const isFollowedBySameCarrier = !!next && keyOf(next) === keyOf(row);
            row.isCarrierLead = !isContinuation;
            row.rowClass = [
                'quote-row',
                isContinuation ? 'quote-row--carrier-grouped' : '',
                isFollowedBySameCarrier ? 'quote-row--attached' : ''
            ]
                .filter(Boolean)
                .join(' ');
        });
        return grouped;
    }

    _decorateQuote(q) {
        const isErrorRow =
            q.status === 'Failed' ||
            q.status === 'Invalid Data' ||
            q.status === 'Timed Out' ||
            q.status === 'Internal Server Error' ||
            q.status === 'Ineligible' ||
            !!q.statusText;
        return {
            ...q,
            statusBadgeClass: this._getStatusBadgeClass(q.status),
            premiumDisplay: q.premium ? '$' + this._formatNumber(q.premium) : null,
            termDisplay: q.policyTerm ? '/ ' + q.policyTerm : '',
            isErrorRow,
            // Only live "Quoted" response rows are selectable — Failed/Timed Out and Saved
            // Quotes rows render without a checkbox.
            showCheckbox: q.source === 'prism' && !isErrorRow,
            // Carrier renders on every row by default; the Saved Quotes grouping flips this to
            // false on continuation rows so a carrier's logo/name shows only once.
            isCarrierLead: true,
            // Date is only shown for saved quotes; live "Quoted" response rows and error rows
            // leave the date column empty.
            showDate: q.source === 'manual' && !isErrorRow,
            hasLogo: !!q.carrierLogoUrl,
            hasError: !!q.statusText,
            // Status badge only renders for error/timeout rows; successfully quoted rows
            // leave the rightmost column empty per the redesign.
            showStatusBadge: isErrorRow,
            rowClass: isErrorRow ? 'quote-row quote-row--failed' : 'quote-row',
            showBridge: !!q.bridgeURL
        };
    }

    _getStatusBadgeClass(status) {
        switch (status) {
            case 'Quoted':
                return 'quote-badge badge-quoted';
            case 'Failed':
            case 'Ineligible':
                return 'quote-badge badge-failed';
            case 'Manual':
            case 'Rater':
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
