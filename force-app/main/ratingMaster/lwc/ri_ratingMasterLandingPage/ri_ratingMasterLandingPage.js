import { LightningElement, api, track } from 'lwc';
import getPolicyDetails from '@salesforce/apex/RI_RatingMasterController.getPolicyDetails';
import getCarrierData from '@salesforce/apex/RI_RatingMasterController.getCarrierData';
import getQuotingSession from '@salesforce/apex/RI_RatingMasterController.getQuotingSession';
import submitQuote from '@salesforce/apex/RI_RatingMasterController.submitQuote';
import checkQuoteStatus from '@salesforce/apex/RI_RatingMasterController.checkQuoteStatus';
import getQuoteResults from '@salesforce/apex/RI_RatingMasterController.getQuoteResults';
import saveQuotes from '@salesforce/apex/RI_RatingMasterController.saveQuotes';

const DEV_POLICY_IDS = ['a0WOu000002wHH3MAM', 'a0WOu000002wHIfMAM'];

const LOB_MAP = {
    'Homeowners': 'HOME',
    'Personal Auto': 'AUTO',
    'Flood': 'FLOOD'
};

const DEFAULT_NAV_ITEM = { id: 'nav-carriers', label: 'Select Carriers', isActive: true };

export default class Ri_ratingMasterLandingPage extends LightningElement {
    @api
    get policyIds() {
        return this._policyIds;
    }
    set policyIds(value) {
        this._policyIds = value && value.length > 0 ? value : DEV_POLICY_IDS;
        if (this._initialized) {
            this.loadPolicies();
        }
    }

    _policyIds = DEV_POLICY_IDS;
    _initialized = false;
    @track _navLoading = false;

    @track policies = [];
    @track selectedPolicyId;
    @track quotingCarriers = [];
    @track exploreCarriers = [];
    @track isExploreExpanded = false;
    @track isFullQuote = true;
    @track allCarriersSelected = true;
    @track isLoading = false;
    @track error;
    @track showConfirmationModal = false;
    @track quoteRequestId;
    @track questionHeaders = [];
    @track selectedCarrierCodes = [];
    @track resumeHeaderIndex = 0;
    @track hasExistingSession = false;

    // Prism submission + results
    @track currentView = 'carriers'; // 'carriers' | 'questions' | 'quotes'
    @track isSubmitting = false;
    @track isPolling = false;
    @track quoteResults = [];
    @track pollingError;
    _retryCount = 0;
    _retryTimer;

    connectedCallback() {
        this._initialized = true;
        this.loadPolicies();
    }

    // ── Data Loading ──

    async loadPolicies() {
        console.log('[RatingMaster] Loading policies for IDs:', this._policyIds);
        try {
            const result = await getPolicyDetails({ policyIds: this._policyIds });
            console.log('[RatingMaster] Policies loaded:', result.length, result);
            this.policies = result.map((p, index) => ({
                ...p,
                lob: p.lob || LOB_MAP[p.policyType] || p.policyType,
                label: this.buildPolicyLabel(p),
                progress: 0,
                isSelected: index === 0,
                isExpanded: index === 0,
                navItems: [{ ...DEFAULT_NAV_ITEM }]
            }));
            this.selectedPolicyId = this.policies[0]?.id;
            console.log('[RatingMaster] Selected policy:', this.selectedPolicyId);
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
            this.allCarriersSelected = this.quotingCarriers.every(c => c.selected);
            this.isExploreExpanded = false;
            console.log('[RatingMaster] Tables populated — quoting:', this.quotingCarriers.length, ', explore:', this.exploreCarriers.length);
        } catch (e) {
            console.error('[RatingMaster] Failed to load carrier data:', e);
            this.error = e.body?.message || e.message;
            this.quotingCarriers = [];
            this.exploreCarriers = [];
        } finally {
            this.isLoading = false;
        }
    }

    async checkExistingSession() {
        try {
            const session = await getQuotingSession({ policyId: this.selectedPolicyId });
            console.log('[RatingMaster] Session check:', session);

            if (session.hasExistingSession) {
                this.quoteRequestId = session.quoteRequestId;
                this.questionHeaders = session.headers || [];
                this.hasExistingSession = true;
                this.isFullQuote = session.isFullQuote !== false;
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
                this.hasExistingSession = false;
                this.quoteRequestId = null;
                this.questionHeaders = [];
                this.resumeHeaderIndex = 0;
                this.updateSelectedPolicyNavItems();
            }
        } catch (e) {
            console.error('[RatingMaster] Session check failed:', e);
            this.hasExistingSession = false;
        }
    }

    @track activeHeaderIndex = -1;

    updateSelectedPolicyNavItems() {
        const idx = this.policies.findIndex(p => p.id === this.selectedPolicyId);
        if (idx < 0) return;
        const isOnCarriers = this.currentView === 'carriers';
        const navItems = [
            { id: 'nav-carriers', label: 'Select Carriers', navIndex: -1, isActive: isOnCarriers, isCompleted: !isOnCarriers && this.activeHeaderIndex >= 0 },
            ...this.questionHeaders.map((h, i) => ({
                id: 'nav-' + h.apiName,
                label: h.label,
                navIndex: i,
                isActive: i === this.activeHeaderIndex,
                isCompleted: i < this.activeHeaderIndex
            }))
        ];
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
        return this.quotingCarriers.map(c => ({
            ...c,
            hasLogo: !!c.logoUrl,
            popularityStyle: `width: ${c.popularity || 0}%`,
            popularityLabel: (c.popularity || 0) + '%',
            credentialLabel: c.hasCredential ? 'Manage' : 'Set Login',
            credentialAction: c.hasCredential ? 'manage' : 'setLogin'
        }));
    }

    get toggleTrackClass() {
        return 'toggle-track' + (this.isFullQuote ? ' on' : '');
    }

    // ── Computed: Table 2 ──

    get exploreMarketLabel() {
        return this.exploreCarriers.length + ' markets available for you';
    }

    get displayExploreCarriers() {
        return this.exploreCarriers.map(c => ({
            ...c,
            hasLogo: !!c.logoUrl,
            popularityStyle: `width: ${c.popularity || 0}%`,
            popularityLabel: (c.popularity || 0) + '%'
        }));
    }

    get chevronClass() {
        return 'chevron' + (this.isExploreExpanded ? ' expanded' : '');
    }

    get hasError() {
        return !!this.error;
    }

    get isCarrierMode() {
        return this.currentView === 'carriers';
    }

    get isQuotesMode() {
        return this.currentView === 'quotes';
    }

    get quotedCount() {
        return this.quoteResults.filter(r => r.quoteResultStatus === 'Quoted').length;
    }

    get todayDate() {
        return new Date().toLocaleDateString('en-US', { month: '2-digit', day: '2-digit', year: 'numeric' });
    }

    get isQuestionsView() {
        return this.currentView === 'questions';
    }

    get isSubmittingView() {
        return this.currentView === 'submitting';
    }

    get isPollingView() {
        return this.currentView === 'polling';
    }

    get hasQuoteResults() {
        return this.quoteResults.length > 0;
    }

    get selectedPolicyLabel() {
        const p = this.policies.find(p => p.id === this.selectedPolicyId);
        return p ? p.label : '';
    }

    get selectedQuoteCount() {
        return this.quoteResults.filter(r => r.selected).length;
    }

    // ── Handlers: Sidebar ──

    async handlePolicySelect(event) {
        const policyId = event.currentTarget.dataset.id;
        if (policyId === this.selectedPolicyId) {
            return;
        }
        this.selectedPolicyId = policyId;
        this.currentView = 'carriers';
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

    // ── Handlers: Table 1 ──

    handleSelectAllCarriers(event) {
        const checked = event.target.checked;
        this.allCarriersSelected = checked;
        this.quotingCarriers = this.quotingCarriers.map(c => ({ ...c, selected: checked }));
    }

    handleCarrierSelect(event) {
        const carrierId = event.currentTarget.dataset.id;
        this.quotingCarriers = this.quotingCarriers.map(c =>
            c.id === carrierId ? { ...c, selected: !c.selected } : c
        );
        this.allCarriersSelected = this.quotingCarriers.every(c => c.selected);
    }

    handleFullQuoteToggle() {
        this.isFullQuote = !this.isFullQuote;
    }

    handleStartQuoting() {
        const selectedCarriers = this.quotingCarriers.filter(c => c.selected);
        if (selectedCarriers.length === 0) {
            this.error = 'Please select at least one carrier.';
            return;
        }
        this.selectedCarrierCodes = selectedCarriers.map(c => c.carrierCode).filter(Boolean);
        console.log('[RatingMaster] Opening confirmation modal — policy:', this.selectedPolicyId, ', carriers:', this.selectedCarrierCodes);
        this.showConfirmationModal = true;
    }

    stopPropagation(event) {
        event.stopPropagation();
    }

    handleConfirmationCancel() {
        this.showConfirmationModal = false;
    }

    handleConfirmationConfirm(event) {
        const detail = event.detail;
        this.quoteRequestId = detail.quoteRequestId;
        this.questionHeaders = detail.headers || [];
        this.hasExistingSession = true;
        this.resumeHeaderIndex = 0;
        this.showConfirmationModal = false;
        this.currentView = 'questions';
        this.updateSelectedPolicyNavItems();
        console.log('[RatingMaster] Confirmation complete — QR:', this.quoteRequestId, ', headers:', this.questionHeaders.length);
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

    handleCredentialAction(event) {
        const carrierId = event.currentTarget.dataset.id;
        const action = event.currentTarget.dataset.action;
        // TODO: Open credential management modal
    }

    // ── Handlers: Table 2 ──

    handleToggleExplore() {
        this.isExploreExpanded = !this.isExploreExpanded;
    }

    handleVisitCarrier(event) {
        const url = event.currentTarget.dataset.url;
        if (url && url !== '#') {
            window.open(url, '_blank');
        }
    }

    handleRequestAppointment(event) {
        const carrierId = event.currentTarget.dataset.id;
        // TODO: Open appointment request modal
    }

    handleBackToCarriers() {
        this.currentView = 'carriers';
        this.activeHeaderIndex = -1;
        this.updateSelectedPolicyNavItems();
        // Keep session data (quoteRequestId, questionHeaders, hasExistingSession)
        // Reload carriers and pre-select the ones from the existing QR
        this.loadCarrierDataWithSelection();
    }

    // ── Prism: Submit + Poll + Results ──

    static RETRY_TIMES = [5000, 8000, 12000, 15000, 20000, 30000, 30000];

    async handleQuestionSubmit(event) {
        const qrId = event.detail.quoteRequestId;
        this.isSubmitting = true;
        this.currentView = 'submitting';
        this.pollingError = null;

        try {
            const transactionId = await submitQuote({ quoteRequestId: qrId });
            if (!transactionId) {
                this.pollingError = 'Quote submission failed — no transaction ID returned.';
                this.isSubmitting = false;
                this.currentView = 'quotes';
                return;
            }
            // Start polling
            this.isSubmitting = false;
            this.isPolling = true;
            this.currentView = 'polling';
            this._retryCount = 0;
            this._pollForResults();
        } catch (e) {
            this.isSubmitting = false;
            this.isPolling = false;
            this.pollingError = e.body?.message || e.message;
            this.currentView = 'quotes';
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
                // All carriers finished
                await this._fetchAndDisplayResults();
            } else if (this._retryCount < Ri_ratingMasterLandingPage.RETRY_TIMES.length) {
                this._scheduleRetry();
            } else {
                // Max retries — show whatever we have
                await this._fetchAndDisplayResults();
            }
        } catch (e) {
            this.isPolling = false;
            this.pollingError = e.body?.message || e.message;
            this.currentView = 'quotes';
        }
    }

    _scheduleRetry() {
        const delay = Ri_ratingMasterLandingPage.RETRY_TIMES[this._retryCount] || 30000;
        this._retryCount++;
        this._retryTimer = setTimeout(() => this._pollForResults(), delay);
    }

    async _fetchAndDisplayResults() {
        this.isPolling = false;
        try {
            const results = await getQuoteResults({
                quoteRequestId: this.quoteRequestId,
                makeCallout: true
            });
            this.quoteResults = (results || []).map(r => ({
                ...r,
                selected: r.quoteResultStatus === 'Quoted',
                statusBadgeClass: 'quotes-status-badge ' +
                    (r.quoteResultStatus === 'Quoted' ? 'status-quoted' :
                     r.quoteResultStatus === 'Failed' ? 'status-failed' : 'status-other'),
                isFailedOrNoQuote: r.quoteResultStatus !== 'Quoted'
            }));

            this.currentView = 'quotes';
        } catch (e) {
            this.pollingError = e.body?.message || e.message;
            this.currentView = 'quotes';
        }
    }

    handleQuoteCheckbox(event) {
        const code = event.target.dataset.code;
        const checked = event.target.checked;
        this.quoteResults = this.quoteResults.map(r =>
            r.carrierCode === code ? { ...r, selected: checked } : r
        );
    }

    handleQuotesBack() {
        this.currentView = 'carriers';
        this.loadCarrierDataWithSelection();
    }

    async _saveSelectedQuotes() {
        const selectedCodes = this.quoteResults
            .filter(r => r.selected && r.quoteResultStatus === 'Quoted')
            .map(r => r.carrierCode);
        if (selectedCodes.length > 0) {
            await saveQuotes({
                quoteRequestId: this.quoteRequestId,
                selectedCarrierCodes: selectedCodes
            });
        }
    }

    async handleSaveAndExit(event) {
        try {
            await this._saveSelectedQuotes();
            // TODO: Navigate away / close the tool
        } catch (e) {
            this.pollingError = e.body?.message || e.message;
        }
    }

    async handleCreateProposal(event) {
        try {
            await this._saveSelectedQuotes();
            // TODO: Open quickCreateProposal flow
        } catch (e) {
            this.pollingError = e.body?.message || e.message;
        }
    }

    disconnectedCallback() {
        if (this._retryTimer) {
            clearTimeout(this._retryTimer);
        }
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

            this.quotingCarriers = (result.raterCarriers || []).map(c => ({
                ...c,
                selected: savedCodes.size > 0 ? savedCodes.has(c.carrierCode) : true,
                commission: c.commission || c.commissionStatement || ''
            }));
            this.exploreCarriers = (result.exploreCarriers || []).map(c => ({
                ...c,
                commission: c.commission || c.commissionStatement || ''
            }));
            this.allCarriersSelected = this.quotingCarriers.every(c => c.selected);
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