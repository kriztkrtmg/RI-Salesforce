import { LightningElement, api, track, wire } from 'lwc';
import getPolicyDetails from '@salesforce/apex/RI_RatingMasterController.getPolicyDetails';
import getCarrierData from '@salesforce/apex/RI_RatingMasterController.getCarrierData';
import getQuotingSession from '@salesforce/apex/RI_RatingMasterController.getQuotingSession';
import hasRaterCarrierForPolicy from '@salesforce/apex/RI_RatingMasterController.hasRaterCarrierForPolicy';
import getPolicyQuoteRequestStatuses from '@salesforce/apex/RI_RatingMasterController.getPolicyQuoteRequestStatuses';
import markQuoteRequestReadyToSubmit from '@salesforce/apex/RI_RatingMasterController.markQuoteRequestReadyToSubmit';
import startQuoting from '@salesforce/apex/RI_RatingMasterController.startQuoting';
import updateQuoteRequestCarriers from '@salesforce/apex/RI_RatingMasterController.updateQuoteRequestCarriers';
import getFloodCardsForPolicies from '@salesforce/apex/RI_RatingMasterController.getFloodCardsForPolicies';
import saveQuotes from '@salesforce/apex/RI_RatingMasterController.saveQuotes';
import hasBackOfficePermission from '@salesforce/apex/RI_RNQ_Controller.hasBackOfficePermission';
import getSlugToPolicyTypeMap from '@salesforce/apex/Ri_BrizaController.getSlugToPolicyTypeMap';
import quoteRushVisibility from '@salesforce/customPermission/RNG_Quoterush_Visibility';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import POLICY_QR_LEADID_FIELD from '@salesforce/schema/VRNA__Policy__c.QuoteRush_LeadId__c';

const LOB_MAP = {
    'Homeowners': 'HOME',
    'Personal Auto': 'AUTO',
    'Flood': 'FLOOD'
};

const POLICY_TYPE_ICON_MAP = {
    'Homeowners': 'home',
    'Personal Auto': 'auto',
    'Flood': 'flood'
};
const DEFAULT_POLICY_ICON = 'tag';

const DEFAULT_NAV_ITEM = { id: 'nav-carriers', label: 'Select Carriers', isActive: true };

// Statuses where the user still has questions to answer for that policy. A missing entry
// in the status map (no QR yet) is also treated as incomplete for navigation purposes.
const INCOMPLETE_QR_STATUSES = new Set(['Answering Questions', 'Beginning Quoting']);

export default class Ri_ratingMasterLandingPage extends LightningElement {
    @api
    get policyIds() {
        return this._policyIds;
    }
    set policyIds(value) {
        this._policyIds = value && value.length > 0 ? value : [];
        if (this._initialized) {
            this.loadPolicies();
        }
    }

    // Selected address per policy, provided by the multi-confirmation modal.
    // Shape: { [policyId]: { type, street, city, state, postalCode, country } }
    // Consumed later when looking up / linking Property__c records.
    @api selectedAddresses = {};

    // Caller-supplied entry point. 'policyHeader' enables the standalone Flood path
    // (Flood policies render in the sidebar instead of being filtered). Anything else
    // (including undefined for QuickCreate) keeps the existing Home-only sidebar.
    @api source;

    // Prepared Flood bundles from the multi-confirmation modal.
    // Shape: [{ pairedHomePolicyId, floodPolicyId, floodQuoteRequestId }, ...]
    // Used by quotesViewPolicies to stamp pairedFloodQuoteRequestId on each Home card so
    // the Quotes view can pass it to submitQuote and skip the submit-time find-or-create.
    // Same-address Homes are blocked at the multi-confirm modal, so every Home owns its
    // own Flood QR here — no sibling suppression needed.
    @api
    get floodBundles() {
        return this._floodBundles;
    }
    set floodBundles(value) {
        this._floodBundles = value || [];
        this._floodQrByHomeId = {};
        for (const b of this._floodBundles) {
            if (!b || !b.pairedHomePolicyId) {
                continue;
            }
            this._floodQrByHomeId[b.pairedHomePolicyId] = b.floodQuoteRequestId || null;
        }
    }
    _floodBundles = [];
    _floodQrByHomeId = {};

    _policyIds = [];
    _initialized = false;
    _policyQuoteRequestIds = {}; // policyId → quoteRequestId for all policies
    // policyId → latest non-(Completed|Abandoned) QR Status__c. Empty until first map load.
    // Read by `nextPolicyId` and the resume picker; refreshed after each Ready-to-Submit flip.
    _policyQrStatusById = {};
    @track _navLoading = false;

    @track policies = [];
    @track selectedPolicyId;
    @track quotingCarriers = [];
    @track exploreCarriers = [];
    // Flood carriers (only populated when the policy is Homeowners). Mirrors the
    // quotingCarriers shape so the Flood table can reuse the same row template.
    @track floodCarriers = [];
    // Persisted Flood carrier selection from the resumed session — restores Flood checkboxes
    // on revisit instead of auto-selecting all (which would re-rate Flood the user deselected).
    _resumedFloodCarrierCodes = [];
    @track allFloodCarriersSelected = false;
    @track isExploreExpanded = false;
    @track isFullQuote = false;
    @track allCarriersSelected = true;
    @track isLoading = false;
    @track isSavingAndExiting = false;
    @track _saveAndExitHasSelections = false;
    @track error;
    @track validationError = null;
    @track quoteRequestId;
    @track questionHeaders = [];
    @track selectedCarrierCodes = [];
    @track resumeHeaderIndex = 0;
    @track hasExistingSession = false;

    // View state
    @track currentView = 'carriers'; // 'carriers' | 'questions' | 'quotes'
    @track pollingError;
    @track _quotesSelectedCount = 0;
    @track _quotesSubmitOnLoad = false;
    // Flood cards passed to the Quotes view — one per Home that auto-bundled a Flood submit.
    // Populated right before the Quotes view transition; kept separate from `policies` so the
    // sidebar never shows Flood.
    @track floodCards = [];
    _carrierDataUnavailable = false;

    // Back-office permission set bypasses appointment requirement and hides the column.
    @track hideAppointment = false;

    // Briza slug→policyType map (e.g. {'bop':'Business Owners', ...}). Loaded once on connect.
    // A Commercial policy whose Policy_Type__c is one of these values is quotable via Briza,
    // mirroring ri_PolicyPipelineMarketAccess.isBrizaAvailable from the legacy flow.
    @track _brizaPolicyTypeMap = {};

    // Inline error shown in the QuoteRush card when lead creation/redirect fails
    // (replaces the toast that createQuoteRushLead would otherwise raise).
    @track quoteRushError = '';

    // Inline success shown in the QuoteRush card when a lead is created/opened.
    @track quoteRushSuccess = '';

    // Tell the headless createQuoteRushLead invoker to report failures via the `error`
    // event (rendered inline above) instead of a toast. Bound field because LWC templates
    // don't accept literal `={true}` and a bare attribute would resolve to '' (falsy).
    quoteRushSuppressToast = true;

    // After a successful sync from the rating-master card, land the user on the policy
    // record (not a reload of this page). Bound field — see the LWC-boolean note above.
    syncNavigateToRecord = true;

    // Selected policy's QuoteRush_LeadId__c, read reactively via LDS so the card flips
    // between "Go to QuoteRush" (create) and "Sync from QuoteRush" (sync) automatically —
    // including right after createQuoteRushLead writes the id (no page reload needed).
    _selectedPolicyQrLeadId;

    @wire(getRecord, { recordId: '$selectedPolicyId', fields: [POLICY_QR_LEADID_FIELD] })
    wiredSelectedPolicyQrLead({ data }) {
        if (data) {
            this._selectedPolicyQrLeadId = getFieldValue(data, POLICY_QR_LEADID_FIELD);
        }
    }

    // Appointment request modal state
    @track openSetRequest = false;
    @track activeCarrierAccountId;
    @track activePolicyType;
    @track activeRiskState;

    // Set/Edit Login modal state — driven by ri_credentialModal
    @track openSetLogin = false;
    @track activeLoginCarrier;
    @track activeLoginState = '';
    @track activeLoginPolicyType = '';
    @track activeLoginMode = 'add';

    @wire(hasBackOfficePermission)
    wiredBackOfficePermission({ data, error }) {
        if (data !== undefined) {
            this.hideAppointment = data === true;
        } else if (error) {
            console.error('[RatingMaster] hasBackOfficePermission failed:', error);
            this.hideAppointment = false;
        }
    }


    connectedCallback() {
        this._initialized = true;
        this._loadBrizaPolicyTypeMap();
        this.loadPolicies();
    }

    async _loadBrizaPolicyTypeMap() {
        try {
            this._brizaPolicyTypeMap = await getSlugToPolicyTypeMap();
        } catch (e) {
            console.error('[RatingMaster] Failed to load Briza policy-type map:', e);
            this._brizaPolicyTypeMap = {};
        }
    }

    // ── Data Loading ──

    async loadPolicies() {
        console.log('[RatingMaster] Loading policies for IDs:', this._policyIds);
        try {
            const rawResult = await getPolicyDetails({ policyIds: this._policyIds });
            console.log('[RatingMaster] Policies loaded:', rawResult.length, rawResult);

            // Flood is auto-bundled as a side-effect of Home's submit — never show it in the
            // sidebar, even if a user accidentally selected a Flood policy in Quick Create.
            // Exception: when opened from ri_PolicyHeader (source='policyHeader'), Flood is
            // surfaced as an independent policy so a Flood record page's Start Quoting
            // action can quote it directly.
            const allowFlood = this.source === 'policyHeader';
            const result = (rawResult || []).filter((p) => {
                const lob = p.lob || LOB_MAP[p.policyType] || p.policyType;
                return lob !== 'FLOOD' || allowFlood;
            });
            if (result.length !== (rawResult || []).length) {
                console.log(
                    '[RatingMaster] Filtered',
                    (rawResult || []).length - result.length,
                    'Flood policies out of sidebar'
                );
            }

            // Pick the first policy still mid-Q&A; if every selected policy is already
            // 'Ready to Submit', fall back to the last selected so the user reviews the
            // final header before the Quotes view fires the Prism batch.
            let startIndex = 0;
            try {
                const visibleIds = result.map((p) => p.id);
                const statusByPolicyId = await getPolicyQuoteRequestStatuses({
                    policyIds: visibleIds,
                });
                this._policyQrStatusById = statusByPolicyId || {};

                let firstIncomplete = -1;
                for (let i = 0; i < result.length; i++) {
                    const status = this._policyQrStatusById[result[i].id];
                    if (!status || INCOMPLETE_QR_STATUSES.has(status)) {
                        firstIncomplete = i;
                        break;
                    }
                }
                startIndex = firstIncomplete >= 0 ? firstIncomplete : result.length - 1;
                console.log(
                    '[RatingMaster] QR statuses:',
                    this._policyQrStatusById,
                    '→ startIndex:',
                    startIndex
                );
            } catch (e) {
                console.warn(
                    '[RatingMaster] QR status check failed, defaulting to first policy:',
                    e
                );
                this._policyQrStatusById = {};
            }

            this.policies = result.map((p, index) => ({
                ...p,
                lob: p.lob || LOB_MAP[p.policyType] || p.policyType,
                label: this.buildPolicyLabel(p),
                progress: 0,
                isSelected: index === startIndex,
                isExpanded: index === startIndex,
                navItems: [{ ...DEFAULT_NAV_ITEM }]
            }));
            this.selectedPolicyId = this.policies[startIndex]?.id;
            console.log('[RatingMaster] Selected policy:', this.selectedPolicyId, '(index:', startIndex, ')');
            await this.checkExistingSession();
            if (this.currentView === 'carriers') {
                this.loadCarrierData();
            }
        } catch (e) {
            console.error('[RatingMaster] Failed to load policies:', e);
            this.error = e.body?.message || e.message;
        }
    }

    async loadCarrierData() {
        if (!this.selectedPolicyId) {
            return;
        }
        console.log('[RatingMaster] Loading carrier data for policy:', this.selectedPolicyId);
        this.isLoading = true;
        this.error = null;
        try {
            const result = await getCarrierData({ policyId: this.selectedPolicyId });
            console.log('[RatingMaster] Carrier data received — rater:', result.raterCarriers?.length, ', explore:', result.exploreCarriers?.length);
            console.log('[RatingMaster] Rater carriers:', result.raterCarriers);
            console.log('[RatingMaster] Explore carriers:', result.exploreCarriers);
            this.quotingCarriers = (result.raterCarriers || []).map(c => ({
                ...c,
                selected: true,
                commission: c.commission || c.commissionStatement || ''
            }));
            this.exploreCarriers = (result.exploreCarriers || []).map(c => ({
                ...c,
                commission: c.commission || c.commissionStatement || ''
            }));
            // Flood is optional with Home. On resume, restore the saved selection (deselected
            // Flood stays unchecked) instead of auto-selecting all — otherwise revisiting
            // re-checks Flood and a Flood rate goes out. Fresh start (no session) defaults on.
            const resumedFloodCodes = this.hasExistingSession
                ? new Set(this._resumedFloodCarrierCodes || [])
                : null;
            this.floodCarriers = (result.floodCarriers || []).map(c => ({
                ...c,
                selected: resumedFloodCodes ? resumedFloodCodes.has(c.carrierCode) : true,
                commission: c.commission || c.commissionStatement || ''
            }));
            this.allCarriersSelected = this.quotingCarriers.every(c => c.selected);
            this.allFloodCarriersSelected = this.floodCarriers.length > 0
                && this.floodCarriers.every(c => c.selected);
            this.isExploreExpanded = false;
            console.log('[RatingMaster] Tables populated — quoting:', this.quotingCarriers.length, ', explore:', this.exploreCarriers.length);
        } catch (e) {
            console.error('[RatingMaster] Failed to load carrier data:', e);
            this.quotingCarriers = [];
            this.exploreCarriers = [];
            this.floodCarriers = [];
        } finally {
            this.isLoading = false;
            // Reflect the loaded carrier data: mark the truly-empty state, and ALWAYS rebuild
            // the sidebar nav so "Select Carriers" appears exactly when the rater table does,
            // regardless of load order vs checkExistingSession.
            this._carrierDataUnavailable =
                this.currentView === 'carriers' &&
                this.quotingCarriers.length === 0 &&
                this.exploreCarriers.length === 0 &&
                this.floodCarriers.length === 0;
            this.updateSelectedPolicyNavItems();
        }
    }

    async checkExistingSession() {
        try {
            const [session, hasRaterCarriers] = await Promise.all([
                getQuotingSession({ policyId: this.selectedPolicyId }),
                this._policyHasRaterCarriers(this.selectedPolicyId)
            ]);
            console.log('[RatingMaster] Session check:', session, 'hasRaterCarriers:', hasRaterCarriers);

            // Only resume a saved session when the policy currently has rater carriers to quote.
            // A policy with no rater carriers can only browse the explore market, so an existing
            // Quote_Request__c — often a stale/orphaned Q&A session left over from before carrier
            // appointments changed — must NOT resurrect the dynamic question headers or the
            // "Select Carriers" step. We leave the QR untouched in the DB and simply ignore it
            // here; the carriers view then renders just the market table (or the no-markets
            // message). This is intentionally policy-type-agnostic: the rater gate alone decides.
            if (session.hasExistingSession && hasRaterCarriers) {
                this.quoteRequestId = session.quoteRequestId;
                this._policyQuoteRequestIds[this.selectedPolicyId] = session.quoteRequestId;
                this.questionHeaders = session.headers || [];
                this.hasExistingSession = true;
                this._resumedFloodCarrierCodes = session.floodCarrierCodes || [];
                // Full-quote feature not yet shipped — force quick-quote regardless of saved session value.
                this.isFullQuote = false;
                this.updateSelectedPolicyNavItems();

                if (session.resumeHeaderIndex >= 0) {
                    // Resume at the question header where user left off
                    this.resumeHeaderIndex = session.resumeHeaderIndex;
                    this.currentView = 'questions';
                    console.log('[RatingMaster] Resuming at header index:', this.resumeHeaderIndex);
                } else {
                    // Session exists but user was still at carrier selection
                    this.currentView = 'carriers';
                    console.log('[RatingMaster] Existing session at carrier selection stage');
                }
            } else {
                if (session.hasExistingSession && !hasRaterCarriers) {
                    console.log(
                        '[RatingMaster] Ignoring existing session for no-rater policy — showing market only:',
                        session.quoteRequestId
                    );
                }
                this.hasExistingSession = false;
                this._resumedFloodCarrierCodes = [];
                this.quoteRequestId = null;
                this.questionHeaders = [];
                this.resumeHeaderIndex = 0;
                // Force the carriers/market view so the ignored session can't leave us stranded
                // on a stale Questions view from a prior check.
                this.currentView = 'carriers';
                this.updateSelectedPolicyNavItems();
            }
        } catch (e) {
            console.error('[RatingMaster] Session check failed:', e);
            this.hasExistingSession = false;
        }
    }

    // Whether this policy currently has rater carriers to quote — the same gate that surfaces
    // the rater table on Select Carriers and the Re-Quote action on the Quotes view. On error
    // defaults to true so a transient failure never discards a legitimate in-progress session.
    async _policyHasRaterCarriers(policyId) {
        try {
            return await hasRaterCarrierForPolicy({ policyId });
        } catch (e) {
            console.warn('[RatingMaster] Rater availability check failed; assuming available', e);
            return true;
        }
    }

    @track activeHeaderIndex = -1;

    updateSelectedPolicyNavItems() {
        const idx = this.policies.findIndex(p => p.id === this.selectedPolicyId);
        if (idx < 0) return;
        const navItems = [];
        // "Select Carriers" is the quoting-carrier selection step. Show it when the rater
        // table is present (carriers view), the Home flood sub-section exists, OR we're
        // already in the rater quoting flow (question headers loaded — e.g. resumed straight
        // into questions before carrier data reloads, where quotingCarriers is still empty).
        // Only explore-only / Briza / no-rater policies (no headers, no rater table) hide it.
        if (this.showRaterSection || this.hasFloodSection || this.questionHeaders.length > 0) {
            navItems.push({
                id: 'nav-carriers',
                label: 'Select Carriers',
                navIndex: -1,
                isActive: this.currentView === 'carriers',
                isCompleted: this.currentView !== 'carriers'
            });
        }
        navItems.push(...this.questionHeaders.map((h, i) => ({
            id: 'nav-' + h.apiName,
            label: h.label,
            navIndex: i,
            isActive: i === this.activeHeaderIndex,
            isCompleted: this.currentView === 'questions' && i < this.activeHeaderIndex
        })));
        this.policies = this.policies.map((p, i) =>
            i === idx ? { ...p, navItems } : p
        );
    }

    handleHeaderChange(event) {
        this.activeHeaderIndex = event.detail.index;
        this.updateSelectedPolicyNavItems();
    }

    handleNavItemClick(event) {
        event.stopPropagation();
        if (this.isLoading || this._navLoading) return;
        const navIndex = parseInt(event.currentTarget.dataset.navIndex, 10);

        if (navIndex === -1) {
            // "Select Carriers" clicked
            if (this.currentView !== 'carriers') {
                this.handleBackToCarriers();
            }
            return;
        }

        // Header clicked — tell question step to navigate without validation
        if (this.currentView === 'carriers') {
            this.currentView = 'questions';
            this.resumeHeaderIndex = navIndex;
            this.activeHeaderIndex = navIndex;
            this.updateSelectedPolicyNavItems();
        } else if (this.currentView === 'questions' && navIndex !== this.activeHeaderIndex) {
            // Immediately update sidebar highlight
            this.activeHeaderIndex = navIndex;
            this.updateSelectedPolicyNavItems();

            const questionStep = this.template.querySelector('c-ri_rating-master-question-step');
            if (questionStep) {
                this._navLoading = true;
                questionStep.navigateToHeader(navIndex).finally(() => {
                    this._navLoading = false;
                });
            }
        }
    }

    buildPolicyLabel(policy) {
        return policy.name || policy.policyType || 'Policy';
    }

    // ── Computed: Sidebar ──

    get navListClass() {
        return 'nav-list' + (this._navLoading ? ' loading' : '');
    }

    get displayPolicies() {
        return this.policies.map(p => ({
            ...p,
            accordionClass: 'policy-accordion' + (p.isSelected ? ' selected' : ''),
            lob: p.lob,
            iconName: POLICY_TYPE_ICON_MAP[p.policyType] || DEFAULT_POLICY_ICON,
            progressLabel: p.progress + '%',
            progressBadgeClass: 'progress-badge' + (p.isSelected ? ' progress-badge-active' : ' progress-badge-default'),
            displayNavItems: (p.navItems || []).map(n => ({
                ...n,
                itemClass: 'nav-item' + (n.isActive ? ' active' : '') + (n.isCompleted ? ' completed' : ''),
                dotClass: 'nav-dot',
                navIndex: String(n.navIndex)
            }))
        }));
    }

    // ── Computed: Table 1 ──

    get selectedCarrierCount() {
        return this.quotingCarriers.filter(c => c.selected).length;
    }

    get selectedCarrierLabel() {
        const count = this.selectedCarrierCount;
        return count + (count === 1 ? ' carrier' : ' carriers') + ' selected for quoting';
    }

    get displayQuotingCarriers() {
        const sorted = [...this.quotingCarriers].sort(
            (a, b) => (b.popularity || 0) - (a.popularity || 0)
        );
        const topPopularity = sorted.length > 0 ? (sorted[0].popularity || 0) : 0;
        return sorted.map((c, i) => ({
            ...c,
            hasLogo: !!c.logoUrl,
            popularityPillClass:
                'popularity-pill' +
                (i === 0 && topPopularity > 0 ? ' popularity-pill-top' : ''),
            popularityLabel: (c.popularity || 0) + '%',
            appointmentStatus: c.appointmentStatus || 'Request Now',
            setRequest: c.setRequest !== false,
            credentialLabel: c.hasCredential ? 'Manage' : 'Set Login',
            credentialAction: c.hasCredential ? 'manage' : 'setLogin',
            credentialBtnClass: c.hasCredential
                ? 'btn btn-outline-table btn-credential-manage'
                : 'btn btn-outline-table btn-credential-setlogin'
        }));
    }

    // ── Computed: Flood section ──

    get hasFloodSection() {
        return this._activePolicyType === 'Homeowners' && this.floodCarriers.length > 0;
    }

    get selectedFloodCarrierCount() {
        return this.floodCarriers.filter(c => c.selected).length;
    }

    get displayFloodCarriers() {
        const sorted = [...this.floodCarriers].sort(
            (a, b) => (b.popularity || 0) - (a.popularity || 0)
        );
        const topPopularity = sorted.length > 0 ? (sorted[0].popularity || 0) : 0;
        return sorted.map((c, i) => ({
            ...c,
            hasLogo: !!c.logoUrl,
            popularityPillClass:
                'popularity-pill' +
                (i === 0 && topPopularity > 0 ? ' popularity-pill-top' : ''),
            popularityLabel: (c.popularity || 0) + '%',
            appointmentStatus: c.appointmentStatus || 'Request Now',
            setRequest: c.setRequest !== false,
            credentialLabel: c.hasCredential ? 'Manage' : 'Set Login',
            credentialAction: c.hasCredential ? 'manage' : 'setLogin',
            credentialBtnClass: c.hasCredential
                ? 'btn btn-outline-table btn-credential-manage'
                : 'btn btn-outline-table btn-credential-setlogin'
        }));
    }

    // ── Computed: Start Quoting button ──

    get startQuotingDisabled() {
        // Require at least one Home (rater) carrier. Flood is optional — Home can be quoted
        // independently; Flood is only rated when its carriers are selected. Selecting only
        // Flood (zero Home carriers) still blocks, since this flow is anchored on Home.
        return this.selectedCarrierCount === 0;
    }

    get startQuotingButtonClass() {
        return 'btn btn-primary' + (this.startQuotingDisabled ? ' btn-disabled' : '');
    }

    get showAppointmentColumn() {
        return !this.hideAppointment;
    }

    get _selectedPolicy() {
        return this.policies.find(p => p.id === this.selectedPolicyId);
    }

    get _activePolicyState() {
        return this._selectedPolicy?.state || '';
    }

    get _activePolicyType() {
        return this._selectedPolicy?.policyType || '';
    }

    get activePolicyConfirmedAddress() {
        if (!this.selectedPolicyId) {
            return null;
        }
        return this.selectedAddresses?.[this.selectedPolicyId] || null;
    }

    get toggleTrackClass() {
        return 'toggle-track' + (this.isFullQuote ? ' on' : '');
    }

    // ── Computed: Table 2 ──

    get exploreMarketLabel() {
        return this.exploreCarriers.length + ' markets available for you';
    }

    get displayExploreCarriers() {
        const sorted = [...this.exploreCarriers].sort(
            (a, b) => (b.popularity || 0) - (a.popularity || 0)
        );
        const topPopularity = sorted.length > 0 ? (sorted[0].popularity || 0) : 0;
        return sorted.map((c, i) => ({
            ...c,
            hasLogo: !!c.logoUrl,
            portalUrl: this._normalizePortalUrl(c.portalUrl),
            popularityPillClass:
                'popularity-pill' +
                (i === 0 && topPopularity > 0 ? ' popularity-pill-top' : ''),
            popularityLabel: (c.popularity || 0) + '%'
        }));
    }

    _normalizePortalUrl(url) {
        if (!url) return '';
        const trimmed = url.trim();
        if (!trimmed) return '';
        return trimmed.startsWith('http') ? trimmed : `https://${trimmed}`;
    }

    get chevronClass() {
        return 'chevron' + (this.isExploreExpanded ? ' expanded' : '');
    }

    get hasError() {
        return !!this.error;
    }

    get showFullPageLoading() {
        return this.isLoading || this.isSavingAndExiting;
    }

    get fullPageLoadingText() {
        if (this.isSavingAndExiting) {
            return this._saveAndExitHasSelections ? 'Saving your quotes...' : 'Exiting...';
        }
        return 'Loading carriers...';
    }

    get isCarrierMode() {
        return this.currentView === 'carriers';
    }

    get showCarrierSection() {
        // Always render the carrier section in carriers view — even if the
        // current selection happens to have no rater/explore/flood rows.
        // Hiding the section entirely (the old behavior tied to
        // `_carrierDataUnavailable`) left standalone Flood users staring at a
        // blank page with no way to navigate.
        return this.currentView === 'carriers';
    }

    // One clear "nothing to quote" message instead of a blank carrier section. Shown only
    // after load determines there are no rater/explore/flood rows AND no alternative quoting
    // path (Briza / QuoteRush) for the selected policy.
    get showNoMarketsMessage() {
        return this.showCarrierSection
            && this._carrierDataUnavailable
            && !this.isBrizaAvailable
            && !this.isQuoteViaQuoteRushAvailable;
    }

    get hasQuotingCarriers() {
        return this.quotingCarriers.length > 0;
    }

    // Briza replaces the Salesforce-rater section for Commercial policies, mirroring the
    // legacy `isQuoteOnSalesforceAvailable = !isBrizaAvailable` rule. Hide the rater table
    // whenever Briza is the quoting path for the selected policy.
    get showRaterSection() {
        return this.hasQuotingCarriers && !this.isBrizaAvailable;
    }

    // Commercial policy whose type is one of Briza's supported products → quote via Briza.
    get isBrizaAvailable() {
        const p = this._selectedPolicy;
        if (!p) {
            return false;
        }
        return p.department === 'Commercial'
            && !!this._brizaPolicyTypeMap
            && Object.values(this._brizaPolicyTypeMap).includes(p.policyType);
    }

    // FL Personal-lines policy + QuoteRush custom permission → expose the QuoteRush card.
    get isQuoteViaQuoteRushAvailable() {
        const p = this._selectedPolicy;
        if (!p) {
            return false;
        }
        // QuoteRush is FL personal-lines property quoting, so gate on the property's FL-ness,
        // most-authoritative first: the user-confirmed address from the confirmation step
        // (also what lands in the QR payload's stateOrProvinceCode) → policy risk-address
        // state → issuing-state picklist. Flood policies often have blank risk/issuing state,
        // so the confirmed address is what surfaces the card; the issuing picklist is also
        // stale/wrong on many policies (e.g. a GA property showing issuing=FL).
        const confirmedState = this.selectedAddresses?.[this.selectedPolicyId]?.state;
        const quoteRushState = confirmedState || p.riskState || p.state;
        return quoteRushState === 'FL' && p.department === 'Personal' && quoteRushVisibility;
    }

    // When the selected policy already has a QuoteRush lead, the card offers "Sync from
    // QuoteRush" (pull quotes back) instead of "Go to QuoteRush" (create + open portal).
    get policyHasQuoteRushLead() {
        return !!this._selectedPolicyQrLeadId;
    }

    // Card title tracks the action: "Sync via QuoteRush" once a lead exists, else the
    // default "Quote via QuoteRush".
    get quoteRushCardTitle() {
        return this.policyHasQuoteRushLead ? 'Sync via QuoteRush' : 'Quote via QuoteRush';
    }

    get hasExploreCarriers() {
        return this.exploreCarriers.length > 0;
    }

    get isQuotesMode() {
        return this.currentView === 'quotes';
    }

    get isQuestionsView() {
        return this.currentView === 'questions';
    }


    get nextPolicyId() {
        // Find the next selected policy still needing Q&A, scanning in selection order.
        // Returning null means every selected policy is 'Ready to Submit' (or beyond),
        // and the caller can safely advance to the Quotes view for the Prism batch.
        for (const p of this.policies) {
            if (p.id === this.selectedPolicyId) {
                continue;
            }
            const status = this._policyQrStatusById[p.id];
            if (!status || INCOMPLETE_QR_STATUSES.has(status)) {
                return p.id;
            }
        }
        return null;
    }

    get isLastPolicy() {
        return !this.nextPolicyId;
    }

    get selectedPolicyLabel() {
        const p = this.policies.find(p => p.id === this.selectedPolicyId);
        return p ? p.label : '';
    }

    get selectedQuoteCount() {
        return this._quotesSelectedCount;
    }

    get contentGridClass() {
        return this.currentView === 'quotes' ? 'content-grid content-grid-two-col' : 'content-grid';
    }

    get showRightPanel() {
        return this.currentView !== 'quotes';
    }

    get showInfoBanner() {
        return this.currentView === 'carriers' || this.currentView === 'questions';
    }

    get quotesStaticItemClass() {
        return 'static-item' + (this.currentView === 'quotes' ? ' static-item-active' : '');
    }

    get quotesViewPolicies() {
        // Pair the Flood QR by Home only when it survived the live Flood-selection gate
        // (floodCards = getFloodCardsForPolicies, filtered by the Home QR's _floodCarrierCodes).
        // Using the confirm-time _floodQrByHomeId would stamp a Flood QR even after the user
        // deselected Flood, making the Quotes view briefly poll/show Flood before it clears.
        const floodQrByHome = {};
        for (const f of (this.floodCards || [])) {
            if (f.pairedHomePolicyId) {
                floodQrByHome[f.pairedHomePolicyId] = f.floodQuoteRequestId || null;
            }
        }
        return this.policies.map(p => ({
            id: p.id,
            label: p.label,
            quoteRequestId: this._policyQuoteRequestIds[p.id] || null,
            // Present only while Flood is still selected for this Home (gated above). When
            // present, submitQuote takes the Flood fast path — no server-side find-or-create.
            pairedFloodQuoteRequestId: floodQrByHome[p.id] || null,
            // Quotes view gates its auto-submit on this so a policy still in
            // 'Answering Questions' can never be sent to Prism with partial data.
            qrStatus: this._policyQrStatusById[p.id] || null
        }));
    }

    // ── Handlers: Sidebar ──

    async handlePolicySelect(event) {
        const policyId = event.currentTarget.dataset.id;
        if (policyId === this.selectedPolicyId && this.currentView !== 'quotes') {
            return;
        }
        this.selectedPolicyId = policyId;
        this.currentView = 'carriers';
        this._carrierDataUnavailable = false;
        this.policies = this.policies.map(p => ({
            ...p,
            isSelected: p.id === policyId,
            isExpanded: p.id === policyId
        }));
        await this.checkExistingSession();
        if (this.currentView === 'carriers') {
            this.loadCarrierData();
        }
    }

    async handleQuotesNavClick() {
        this._quotesSubmitOnLoad = false;
        await this._loadFloodCards();
        this.currentView = 'quotes';
        this.policies = this.policies.map(p => ({
            ...p,
            isExpanded: false
        }));
    }

    async _loadFloodCards() {
        const homeIds = this.policies
            .filter((p) => (p.lob || '').toUpperCase() === 'HOME')
            .map((p) => p.id);
        if (homeIds.length === 0) {
            this.floodCards = [];
            return;
        }
        try {
            const cards = await getFloodCardsForPolicies({ policyIds: homeIds });
            this.floodCards = cards || [];
            console.log('[RatingMaster] Loaded', this.floodCards.length, 'Flood cards for Quotes view');
        } catch (e) {
            console.error('[RatingMaster] Flood card fetch failed:', e);
            this.floodCards = [];
        }
    }

    // Quotes view emits this as soon as a Home submitQuote call returns. The Flood QR is
    // created synchronously server-side during that same call, so right now is the first
    // moment we can see the paired Flood cards in the database.
    handleHomeSubmitted() {
        this._loadFloodCards();
    }

    handleRequote(event) {
        const policyId = event.detail?.policyId || this.selectedPolicyId;
        this.selectedPolicyId = policyId;
        this._quotesSubmitOnLoad = false;
        this.activeHeaderIndex = -1;
        this.currentView = 'carriers';
        this.policies = this.policies.map(p => ({
            ...p,
            isSelected: p.id === policyId,
            isExpanded: p.id === policyId
        }));
        this.updateSelectedPolicyNavItems();
        this.loadCarrierDataWithSelection();
    }

    handleQuoteSelectionChange(event) {
        this._quotesSelectedCount = event.detail.selectedCount;
    }

    // ── Handlers: Table 1 ──

    handleSelectAllCarriers(event) {
        const checked = event.target.checked;
        this.allCarriersSelected = checked;
        this.quotingCarriers = this.quotingCarriers.map(c => ({ ...c, selected: checked }));
        this.validationError = null;
    }

    handleCarrierSelect(event) {
        const carrierId = event.currentTarget.dataset.id;
        this.quotingCarriers = this.quotingCarriers.map(c =>
            c.id === carrierId ? { ...c, selected: !c.selected } : c
        );
        this.allCarriersSelected = this.quotingCarriers.every(c => c.selected);
        this.validationError = null;
    }

    handleSelectAllFloodCarriers(event) {
        const checked = event.target.checked;
        this.allFloodCarriersSelected = checked;
        this.floodCarriers = this.floodCarriers.map(c => ({ ...c, selected: checked }));
        this.validationError = null;
    }

    handleFloodCarrierSelect(event) {
        const carrierId = event.currentTarget.dataset.id;
        this.floodCarriers = this.floodCarriers.map(c =>
            c.id === carrierId ? { ...c, selected: !c.selected } : c
        );
        this.allFloodCarriersSelected = this.floodCarriers.length > 0
            && this.floodCarriers.every(c => c.selected);
        this.validationError = null;
    }

    handleDismissValidationError() {
        this.validationError = null;
    }

    handleFloodCredentialAction(event) {
        const carrierId = event.currentTarget.dataset.id;
        const action = event.currentTarget.dataset.action;
        const carrier = this.floodCarriers.find(c => c.id === carrierId);
        if (!carrier) {
            return;
        }
        this.activeLoginCarrier = {
            carrierCode: carrier.carrierCode,
            carrierName: carrier.name
        };
        this.activeLoginState = this._activePolicyState || '';
        this.activeLoginPolicyType = 'Flood';
        this.activeLoginMode = action === 'manage' ? 'edit' : 'add';
        this.openSetLogin = true;
    }

    handleFloodRequestAppointment(event) {
        const accountId = event.detail?.accountId;
        if (!accountId) {
            return;
        }
        this.activeCarrierAccountId = accountId;
        this.activePolicyType = 'Flood';
        this.activeRiskState = this._activePolicyState;
        this.openSetRequest = true;
    }

    handleFullQuoteToggle() {
        this.isFullQuote = !this.isFullQuote;
    }

    async handleStartQuoting() {
        const selectedCarriers = this.quotingCarriers.filter(c => c.selected);
        const selectedFloodCarriers = this.hasFloodSection
            ? this.floodCarriers.filter(c => c.selected)
            : [];
        if (!this.validateSelectedCarriers(selectedCarriers, selectedFloodCarriers)) {
            return;
        }
        this.selectedCarrierCodes = selectedCarriers.map(c => c.carrierCode).filter(Boolean);
        const selectedFloodCarrierCodes = selectedFloodCarriers
            .map(c => c.carrierCode)
            .filter(Boolean);
        this.isLoading = true;
        this.error = null;
        try {
            let quoteRequestId = this.hasExistingSession ? this.quoteRequestId : null;
            let headers;
            if (quoteRequestId) {
                console.log('[RatingMaster] Updating existing QR:', quoteRequestId, ', flood:', selectedFloodCarrierCodes);
                headers = await updateQuoteRequestCarriers({
                    quoteRequestId,
                    carrierCodes: this.selectedCarrierCodes,
                    isFullQuote: this.isFullQuote,
                    floodCarrierCodes: selectedFloodCarrierCodes
                });
            } else {
                console.log('[RatingMaster] Creating QR — policy:', this.selectedPolicyId, ', carriers:', this.selectedCarrierCodes, ', flood:', selectedFloodCarrierCodes);
                const addr = this.selectedAddresses?.[this.selectedPolicyId] || {};
                const addressData = {
                    street: addr.street || '',
                    city: addr.city || '',
                    state: addr.state || '',
                    postalCode: addr.postalCode || '',
                    county: addr.county || ''
                };
                const result = await startQuoting({
                    policyId: this.selectedPolicyId,
                    carrierCodes: this.selectedCarrierCodes,
                    isFullQuote: this.isFullQuote,
                    addressData,
                    floodCarrierCodes: selectedFloodCarrierCodes
                });
                quoteRequestId = result.quoteRequestId;
                headers = result.headers;
            }
            this.quoteRequestId = quoteRequestId;
            this._policyQuoteRequestIds[this.selectedPolicyId] = quoteRequestId;
            this.questionHeaders = headers || [];
            this.hasExistingSession = true;
            this.resumeHeaderIndex = 0;
            this.currentView = 'questions';
            this.updateSelectedPolicyNavItems();
            console.log('[RatingMaster] Start complete — QR:', quoteRequestId, ', headers:', this.questionHeaders.length);
        } catch (e) {
            console.error('[RatingMaster] Start quoting failed:', e);
            this.error = e.body?.message || e.message;
        } finally {
            this.isLoading = false;
        }
    }

    handleLogoError(event) {
        // Logo failed to load — hide it and show name instead
        const img = event.target;
        img.style.display = 'none';
        const nameSpan = document.createElement('span');
        nameSpan.className = 'carrier-name bold';
        nameSpan.textContent = img.alt;
        img.parentElement.appendChild(nameSpan);
    }

    validateSelectedCarriers(selectedCarriers, selectedFloodCarriers) {
        if (!selectedCarriers || selectedCarriers.length === 0) {
            this._showValidationError(
                'Carrier(s) Selection Required',
                'Please select one or more carriers to continue.'
            );
            return false;
        }

        // Flood is optional with Home — no longer required to proceed. When no Flood carrier
        // is selected, only Home is rated (submitQuote skips the Flood bundle).
        const allSelected = selectedFloodCarriers
            ? [...selectedCarriers, ...selectedFloodCarriers]
            : selectedCarriers;
        const needsAppointment = !this.hideAppointment && allSelected.some(
            c => (c.appointmentStatus || 'Request Now') !== 'Appointed'
        );
        const needsCredentials = allSelected.some(c => !c.hasCredential);

        if (needsAppointment || needsCredentials) {
            const issues = [];
            if (needsAppointment) issues.push('complete carrier appointment');
            if (needsCredentials) issues.push('set login credentials');
            this._showValidationError(
                'Action Required',
                `Please ${issues.join(' and ')} for all selected carriers before proceeding.`
            );
            return false;
        }

        this.validationError = null;
        return true;
    }

    _showValidationError(title, message) {
        this.validationError = { title, message };
    }

    handleCredentialAction(event) {
        const carrierId = event.currentTarget.dataset.id;
        const action = event.currentTarget.dataset.action;
        const carrier = this.quotingCarriers.find(c => c.id === carrierId);
        if (!carrier) {
            return;
        }
        this.activeLoginCarrier = {
            carrierCode: carrier.carrierCode,
            carrierName: carrier.name
        };
        this.activeLoginState = this._activePolicyState || '';
        this.activeLoginPolicyType = this._activePolicyType || '';
        this.activeLoginMode = action === 'manage' ? 'edit' : 'add';
        this.openSetLogin = true;
    }

    handleLoginSaved() {
        this.openSetLogin = false;
        this.activeLoginCarrier = null;
        this.validationError = null;
        // Refresh credential status from server so the row flips Set Login → Manage.
        this.loadCarrierDataWithSelection();
    }

    handleLoginClose() {
        this.openSetLogin = false;
        this.activeLoginCarrier = null;
    }

    // ── Handlers: Table 2 ──

    handleToggleExplore() {
        this.isExploreExpanded = !this.isExploreExpanded;
    }

    // QuoteRush card → delegate to the headless createQuoteRushLead invoker, which
    // creates/reuses the QR lead and opens the QuoteRush portal for the selected policy.
    handleQuoteViaQuoteRush() {
        this.quoteRushError = ''; // clear prior outcome before retrying
        this.quoteRushSuccess = '';
        const createQuoteRushLead = this.template.querySelector('c-create-quote-rush-lead');
        if (createQuoteRushLead) {
            createQuoteRushLead.invoke();
        }
    }

    // Inline error from the headless createQuoteRushLead invoker (suppress-toast mode).
    handleQuoteRushError(event) {
        this.quoteRushSuccess = '';
        this.quoteRushError = event.detail?.message || 'Failed to create QuoteRush Lead';
    }

    // Inline success from the headless createQuoteRushLead invoker.
    handleQuoteRushSuccess(event) {
        this.quoteRushError = '';
        this.quoteRushSuccess = event.detail?.message || 'QuoteRush lead ready.';
    }

    // "Sync from QuoteRush" → delegate to the embedded ri_SyncQuoteRushLead invoker, which
    // pulls the lead's quotes back into Salesforce and reloads on success (legacy behavior).
    handleSyncFromQuoteRush() {
        this.quoteRushError = '';
        this.quoteRushSuccess = '';
        const sync = this.template.querySelector('c-ri_-sync-quote-rush-lead');
        if (sync) {
            sync.invoke();
        }
    }

    handleRequestAppointment(event) {
        const accountId = event.detail?.accountId;
        if (!accountId) {
            return;
        }
        this.activeCarrierAccountId = accountId;
        this.activePolicyType = this._activePolicyType;
        this.activeRiskState = this._activePolicyState;
        this.openSetRequest = true;
    }

    handleAppointmentClose() {
        this.openSetRequest = false;
        this.activeCarrierAccountId = null;
    }

    handleAppointmentSaved() {
        this.openSetRequest = false;
        this.activeCarrierAccountId = null;
        this.validationError = null;
        // Refresh appointment status pills from server
        this.loadCarrierDataWithSelection();
    }

    handleAppointmentError(event) {
        // Child closes the modal via its own finally; render the cause in the
        // shared validationError banner so it sits in the same spot as the
        // Start-Quoting validation messages.
        const message = event?.detail?.message || 'Failed to create appointment request.';
        this._showValidationError('Appointment Request Failed', message);
    }

    handleSetLoading(event) {
        // carrierAppointmentRequest fires this while it's mid-callout — surface optional spinner.
        if (typeof event?.detail?.isLoading === 'boolean') {
            this.isLoading = event.detail.isLoading;
        }
    }

    handleBackToCarriers() {
        this.currentView = 'carriers';
        this.activeHeaderIndex = -1;
        this.updateSelectedPolicyNavItems();
        // Keep session data (quoteRequestId, questionHeaders, hasExistingSession)
        // Reload carriers and pre-select the ones from the existing QR
        this.loadCarrierDataWithSelection();
    }

    // ── Prism: Submit triggers Quotes tab ──

    handleQuestionSubmit() {
        // After the last question header is answered, advance directly to the next
        // policy's carriers (if any) or to the Quotes view. The Summary step was
        // removed pending future enhancement.
        return this._advanceAfterQuestions();
    }

    async _advanceAfterQuestions() {
        // User just cleared the last header of the current policy — mark its QR ready so
        // resume/next-policy logic can tell it from policies still mid-Q&A. Refresh the
        // status cache from the server in case sibling policies were edited via the
        // sidebar in this session (saveAnswers flips them back to 'Answering Questions').
        if (this.quoteRequestId) {
            try {
                await markQuoteRequestReadyToSubmit({ quoteRequestId: this.quoteRequestId });
                this._policyQrStatusById = {
                    ...this._policyQrStatusById,
                    [this.selectedPolicyId]: 'Ready to Submit'
                };
            } catch (e) {
                console.error('[RatingMaster] markQuoteRequestReadyToSubmit failed:', e);
            }
            try {
                const refreshed = await getPolicyQuoteRequestStatuses({
                    policyIds: this.policies.map((p) => p.id)
                });
                this._policyQrStatusById = refreshed || {};
            } catch (e) {
                console.warn('[RatingMaster] QR status refresh failed:', e);
            }
        }

        const nextId = this.nextPolicyId;
        if (nextId) {
            // Navigate to next policy's carrier selection
            this.selectedPolicyId = nextId;
            this.currentView = 'carriers';
            this.activeHeaderIndex = -1;
            this.questionHeaders = [];
            this.quoteRequestId = null;
            this.hasExistingSession = false;
            this.resumeHeaderIndex = 0;
            this.policies = this.policies.map(p => ({
                ...p,
                isSelected: p.id === nextId,
                isExpanded: p.id === nextId
            }));
            this.updateSelectedPolicyNavItems();
            await this.checkExistingSession();
            if (this.currentView === 'carriers') {
                this.loadCarrierData();
            }
        } else {
            // All policies done — go to Quotes and trigger parallel Prism submissions.
            // On resume we land on the last policy with QR data, so earlier policies
            // may never have had checkExistingSession run for them. Backfill any
            // missing quoteRequestIds so ri_ratingMasterQuotesView can submit all.
            await this._ensureAllQuoteRequestIds();
            // Flood cards are resolved after Home's submit completes, so we only prep the
            // paired list here — the Quotes view will refresh once submissions return.
            await this._loadFloodCards();
            this._quotesSubmitOnLoad = true;
            this.currentView = 'quotes';
            this.pollingError = null;
            this.policies = this.policies.map(p => ({
                ...p,
                isExpanded: false
            }));
        }
    }

    async _ensureAllQuoteRequestIds() {
        const missing = this.policies.filter(p => !this._policyQuoteRequestIds[p.id]);
        if (missing.length === 0) return;
        const results = await Promise.all(
            missing.map(p =>
                getQuotingSession({ policyId: p.id })
                    .then(session => ({ id: p.id, session }))
                    .catch(err => {
                        console.error('[RatingMaster] Session preload failed for', p.id, err);
                        return { id: p.id, session: null };
                    })
            )
        );
        for (const { id, session } of results) {
            if (session?.hasExistingSession && session.quoteRequestId) {
                this._policyQuoteRequestIds[id] = session.quoteRequestId;
            }
        }
    }

    async handleSaveAndExit() {
        // Branch: if the user checked any fresh-Quoted Prism rows, persist them as
        // Proposed_Carrier__c records before navigating. Failed and Manual rows are
        // filtered out by the QuotesView API, so saveQuotes only sees codes that
        // RI_RMQuoteResultHelper.createProposedCarriers can map. Navigation runs
        // regardless of save outcome — Save and Exit always exits.
        const quotesView = this.template.querySelector('c-ri_rating-master-quotes-view');
        const selections = quotesView ? quotesView.getFreshQuoteSelections() : [];

        this._saveAndExitHasSelections = selections.length > 0;
        this.isSavingAndExiting = true;
        try {
            if (selections.length > 0) {
                try {
                    await Promise.all(
                        selections.map(({ quoteRequestId, carrierCodes }) =>
                            saveQuotes({ quoteRequestId, selectedCarrierCodes: carrierCodes })
                        )
                    );
                } catch (e) {
                    console.error('[RatingMaster] saveQuotes failed during Save and Exit', e);
                }
            }
            this.dispatchEvent(new CustomEvent('saveandexit'));
        } finally {
            this.isSavingAndExiting = false;
        }
    }

    // ── Policy Helpers ──

    get _anchorPolicyId() {
        return this.policies[0]?.id || null;
    }

    get anchorAccountId() {
        return this.policies[0]?.accountId || '';
    }


    async loadCarrierDataWithSelection() {
        if (!this.selectedPolicyId) {
            return;
        }
        this.isLoading = true;
        this.error = null;
        try {
            const result = await getCarrierData({ policyId: this.selectedPolicyId });

            // Get carrier codes from existing session to mark them as selected
            const savedCodes = new Set();
            if (this.hasExistingSession && this.quoteRequestId) {
                const session = await getQuotingSession({ policyId: this.selectedPolicyId });
                if (session.carrierCodes) {
                    session.carrierCodes.split(',').forEach(c => savedCodes.add(c.trim()));
                }
            }

            console.log('[RatingMaster] Saved carrier codes from QR:', [...savedCodes]);

            // Flood selection comes from getQuotingSession's floodCarrierCodes (stashed
            // on the Home QR's JSON_Payload__c).
            const savedFloodCodes = new Set();
            if (this.hasExistingSession && this.quoteRequestId) {
                const session = await getQuotingSession({ policyId: this.selectedPolicyId });
                if (session.floodCarrierCodes) {
                    session.floodCarrierCodes.forEach(c => savedFloodCodes.add(c));
                }
            }

            this.quotingCarriers = (result.raterCarriers || []).map(c => ({
                ...c,
                selected: savedCodes.size > 0 ? savedCodes.has(c.carrierCode) : true,
                commission: c.commission || c.commissionStatement || ''
            }));
            this.exploreCarriers = (result.exploreCarriers || []).map(c => ({
                ...c,
                commission: c.commission || c.commissionStatement || ''
            }));
            this.floodCarriers = (result.floodCarriers || []).map(c => ({
                ...c,
                // Restore exactly what's saved on the QR: an empty saved set means the user
                // deselected Flood, so it stays unchecked (don't fall back to selecting all).
                // Only a fresh start (no session) defaults Flood checked.
                selected: this.hasExistingSession ? savedFloodCodes.has(c.carrierCode) : true,
                commission: c.commission || c.commissionStatement || ''
            }));
            this.allCarriersSelected = this.quotingCarriers.every(c => c.selected);
            this.allFloodCarriersSelected = this.floodCarriers.length > 0
                && this.floodCarriers.every(c => c.selected);
            this.isExploreExpanded = false;

            console.log('[RatingMaster] Carriers loaded with selection — selected:', this.quotingCarriers.filter(c => c.selected).length, '/', this.quotingCarriers.length);
        } catch (e) {
            console.error('[RatingMaster] Failed to load carriers with selection:', e);
            this.error = e.body?.message || e.message;
        } finally {
            this.isLoading = false;
        }
    }
}