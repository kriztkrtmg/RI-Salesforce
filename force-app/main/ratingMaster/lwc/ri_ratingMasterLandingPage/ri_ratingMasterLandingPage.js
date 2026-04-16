import { LightningElement, api, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getPolicyDetails from '@salesforce/apex/RI_RatingMasterController.getPolicyDetails';
import getCarrierData from '@salesforce/apex/RI_RatingMasterController.getCarrierData';
import getQuotingSession from '@salesforce/apex/RI_RatingMasterController.getQuotingSession';
import getPoliciesWithQuoteRequests from '@salesforce/apex/RI_RatingMasterController.getPoliciesWithQuoteRequests';
import getContactsForRecord from '@salesforce/apex/RI_EmailController.getContactsForRecord';

const DEV_POLICY_IDS = ['a0WOu000002wHH3MAM', 'a0WOu000002wHIfMAM'];

const LOB_MAP = {
    'Homeowners': 'HOME',
    'Personal Auto': 'AUTO',
    'Flood': 'FLOOD'
};

const DEFAULT_NAV_ITEM = { id: 'nav-carriers', label: 'Select Carriers', isActive: true };
const SUMMARY_NAV_INDEX = -2;

export default class Ri_ratingMasterLandingPage extends NavigationMixin(LightningElement) {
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
    _policyQuoteRequestIds = {}; // policyId → quoteRequestId for all policies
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

    // View state
    @track currentView = 'carriers'; // 'carriers' | 'questions' | 'quotes'
    @track pollingError;
    @track _quotesSelectedCount = 0;
    @track _quotesSubmitOnLoad = false;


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

            // Find the last policy with existing QR data to auto-select on resume
            let startIndex = 0;
            try {
                const idsWithQR = await getPoliciesWithQuoteRequests({
                    policyIds: this._policyIds,
                });
                const qrSet = new Set(idsWithQR || []);
                // Walk backwards — pick the last policy that has QR data
                for (let i = result.length - 1; i >= 0; i--) {
                    if (qrSet.has(result[i].id)) {
                        startIndex = i;
                        break;
                    }
                }
                console.log(
                    '[RatingMaster] Policies with QR:',
                    idsWithQR,
                    '→ startIndex:',
                    startIndex
                );
            } catch (e) {
                console.warn(
                    '[RatingMaster] QR check failed, defaulting to first policy:',
                    e
                );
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
                this._policyQuoteRequestIds[this.selectedPolicyId] = session.quoteRequestId;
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
        const isOnSummary = this.currentView === 'summary';
        const navItems = [
            {
                id: 'nav-carriers',
                label: 'Select Carriers',
                navIndex: -1,
                isActive: this.currentView === 'carriers',
                isCompleted: this.currentView !== 'carriers'
            },
            ...this.questionHeaders.map((h, i) => ({
                id: 'nav-' + h.apiName,
                label: h.label,
                navIndex: i,
                isActive: i === this.activeHeaderIndex,
                isCompleted: isOnSummary || (this.currentView === 'questions' && i < this.activeHeaderIndex)
            }))
        ];
        if (this.questionHeaders.length > 0) {
            navItems.push({
                id: 'nav-summary',
                label: 'Summary',
                navIndex: SUMMARY_NAV_INDEX,
                isActive: isOnSummary,
                isCompleted: false
            });
        }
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

        if (navIndex === SUMMARY_NAV_INDEX) {
            // "Summary" clicked — only navigate if we have question headers loaded
            if (this.questionHeaders.length > 0 && this.currentView !== 'summary') {
                this.currentView = 'summary';
                this.activeHeaderIndex = SUMMARY_NAV_INDEX;
                this.updateSelectedPolicyNavItems();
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

    get showFullPageLoading() {
        return this.isLoading || this.proposalLoading;
    }

    get fullPageLoadingText() {
        if (this.proposalLoading) {
            if (this._proposalLoadingMessage) return this._proposalLoadingMessage;
            return 'Loading...';
        }
        return 'Loading carriers...';
    }

    get isCarrierMode() {
        return this.currentView === 'carriers';
    }

    get isQuotesMode() {
        return this.currentView === 'quotes';
    }

    get isQuestionsView() {
        return this.currentView === 'questions';
    }

    get isSummaryView() {
        return this.currentView === 'summary';
    }

    get nextPolicyId() {
        const idx = this.policies.findIndex(p => p.id === this.selectedPolicyId);
        if (idx >= 0 && idx < this.policies.length - 1) {
            return this.policies[idx + 1].id;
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
        const twoCol = this.currentView === 'quotes' || this.currentView === 'proposal';
        return twoCol ? 'content-grid content-grid-two-col' : 'content-grid';
    }

    get showRightPanel() {
        return this.currentView !== 'quotes' && this.currentView !== 'proposal';
    }

    get showInfoBanner() {
        return this.currentView === 'carriers' || this.currentView === 'questions';
    }

    get quotesStaticItemClass() {
        return 'static-item' + (this.currentView === 'quotes' ? ' static-item-active' : '');
    }

    get quotesViewPolicies() {
        return this.policies.map(p => ({
            id: p.id,
            label: p.label,
            quoteRequestId: this._policyQuoteRequestIds[p.id] || null
        }));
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

    handleQuotesNavClick() {
        this._quotesSubmitOnLoad = false;
        this.currentView = 'quotes';
        this.policies = this.policies.map(p => ({
            ...p,
            isExpanded: false
        }));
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
        this._policyQuoteRequestIds[this.selectedPolicyId] = detail.quoteRequestId;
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

    // ── Prism: Submit triggers Quotes tab ──

    handleQuestionSubmit() {
        // Navigate to Summary page after all questions are answered
        this.currentView = 'summary';
        this.activeHeaderIndex = SUMMARY_NAV_INDEX;
        this.updateSelectedPolicyNavItems();
    }

    handleSummaryBack() {
        // Return to the last question header
        const lastIdx = this.questionHeaders.length - 1;
        this.currentView = 'questions';
        this.activeHeaderIndex = lastIdx;
        this.resumeHeaderIndex = lastIdx;
        this.updateSelectedPolicyNavItems();
    }

    async handleSummaryContinue() {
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
            // All policies done — go to Quotes and trigger parallel Prism submissions
            this._quotesSubmitOnLoad = true;
            this.currentView = 'quotes';
            this.pollingError = null;
            this.policies = this.policies.map(p => ({
                ...p,
                isExpanded: false
            }));
        }
    }

    handleSaveAndExit() {
        const accountId = this.anchorAccountId;
        if (accountId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: accountId,
                    objectApiName: 'Account',
                    actionName: 'view',
                },
            });
        }
    }

    // ── Proposal Inline View ──

    @track proposalStep = 'preview'; // 'preview' | 'email' | 'success'
    @track proposalPoliciesAndProposals = null;
    @track proposalSelectedRows = [];
    @track proposalSelectedSlides = [];
    @track proposalContactId = null;
    @track proposalLoading = false;
    _proposalLoadingMessage = '';
    _proposalLoadingLocked = false;

    @wire(getContactsForRecord, { recordId: '$_anchorPolicyId' })
    wiredContacts({ data }) {
        if (data && data.length > 0) {
            this.proposalContactId = data[0].Id;
        }
    }

    get _anchorPolicyId() {
        return this.policies[0]?.id || null;
    }

    get anchorPolicyName() {
        return this.policies[0]?.label || '';
    }

    get anchorAccountId() {
        return this.policies[0]?.accountId || '';
    }

    get isProposalMode() {
        return this.currentView === 'proposal';
    }

    get isProposalPreviewStep() {
        return this.currentView === 'proposal' && this.proposalStep === 'preview';
    }

    get isProposalEmailStep() {
        return this.currentView === 'proposal' && this.proposalStep === 'email';
    }

    get proposalsStaticItemClass() {
        return 'static-item' + (this.currentView === 'proposal' ? ' static-item-active' : '');
    }

    handleCreateProposal() {
        const quotesView = this.template.querySelector('c-ri_rating-master-quotes-view');
        if (!quotesView) return;

        const { policiesAndProposals, selectedProposalRows } = quotesView.getSelectedProposalData();
        if (Object.keys(policiesAndProposals).length === 0) {
            this.pollingError = 'Please select at least one quote to create a proposal.';
            return;
        }

        this.pollingError = null;
        this.proposalPoliciesAndProposals = policiesAndProposals;
        this.proposalSelectedRows = selectedProposalRows;
        this._proposalLoadingMessage = 'Generating proposal preview...';
        this._proposalLoadingLocked = true;
        this.proposalStep = 'preview';
        this.currentView = 'proposal';
        this.policies = this.policies.map(p => ({
            ...p,
            isExpanded: false
        }));
    }

    handleProposalBack() {
        if (this.proposalStep === 'email') {
            this.proposalStep = 'preview';
        } else {
            this.currentView = 'quotes';
            this._quotesSubmitOnLoad = false;
        }
    }

    handleProposalLoadingChange(event) {
        const isLoading = event.detail?.isLoading || false;
        const message = event.detail?.message || '';

        if (isLoading) {
            this.proposalLoading = true;
            // Only override if we don't already have an explicit message set
            if (message && !this._proposalLoadingLocked) {
                this._proposalLoadingMessage = message;
            }
        } else {
            this.proposalLoading = false;
            this._proposalLoadingLocked = false;
        }
    }

    handleProposalContinueToEmail() {
        const previewModal = this.template.querySelector('c-ri_quick-proposal-preview-modal');
        this.proposalSelectedSlides = previewModal ? previewModal.getSelectedSlides() : [];
        console.log('[RatingMaster] Proposal → Email step data:', {
            policyId: this._anchorPolicyId,
            policyName: this.anchorPolicyName,
            accountId: this.anchorAccountId,
            contactId: this.proposalContactId,
            policiesAndProposals: this.proposalPoliciesAndProposals,
            selectedRows: this.proposalSelectedRows,
            selectedSlides: this.proposalSelectedSlides
        });
        this._proposalLoadingMessage = 'Creating proposal...';
        this._proposalLoadingLocked = true;
        this.proposalLoading = true;
        this.proposalStep = 'email';
    }

    handleProposalSendEmail() {
        this._proposalLoadingMessage = 'Sending proposal...';
        this.proposalLoading = true;
        const emailModal = this.template.querySelector('c-ri_quick-proposal-email-send-modal');
        if (emailModal) {
            emailModal.send();
        }
    }

    handleProposalEmailSuccess() {
        this.proposalLoading = false;

        // Email component already shows its own toast — just reset and go back to Quotes
        this.proposalStep = 'preview';
        this.proposalPoliciesAndProposals = null;
        this.proposalSelectedRows = [];
        this.proposalSelectedSlides = [];
        this._proposalLoadingMessage = '';
        this._quotesSubmitOnLoad = false;
        this.currentView = 'quotes';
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