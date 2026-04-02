import { LightningElement, api, track } from 'lwc';
import getPolicyDetails from '@salesforce/apex/RI_RatingMasterController.getPolicyDetails';
import getCarrierData from '@salesforce/apex/RI_RatingMasterController.getCarrierData';
import getQuotingSession from '@salesforce/apex/RI_RatingMasterController.getQuotingSession';

const DEV_POLICY_IDS = ['a0WOu000002wHH3MAM', 'a0WOu000002wHIfMAM'];

const LOB_MAP = {
    'Homeowners': 'HOME',
    'Personal Auto': 'AUTO',
    'Flood': 'FLOOD'
};

// Default nav items per LOB — will be dynamic later
const NAV_ITEMS_BY_LOB = {
    AUTO: [
        { id: 'nav-carriers', label: 'Select Carriers', isActive: true },
        { id: 'nav-vehicles', label: 'Vehicles', isActive: false },
        { id: 'nav-drivers', label: 'Drivers', isActive: false },
        { id: 'nav-additional', label: 'Additional Information', isActive: false }
    ],
    HOME: [
        { id: 'nav-carriers', label: 'Select Carriers', isActive: true },
        { id: 'nav-property', label: 'Property', isActive: false },
        { id: 'nav-additional', label: 'Additional Information', isActive: false }
    ]
};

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

    @track policies = [];
    @track selectedPolicyId;
    @track quotingCarriers = [];
    @track exploreCarriers = [];
    @track isExploreExpanded = false;
    @track isFullQuote = true;
    @track allCarriersSelected = true;
    @track isLoading = false;
    @track error;
    @track isQuotingMode = false;
    @track showConfirmationModal = false;
    @track quoteRequestId;
    @track questionHeaders = [];
    @track selectedCarrierCodes = [];
    @track resumeHeaderIndex = 0;
    @track hasExistingSession = false;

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
                navItems: NAV_ITEMS_BY_LOB[p.lob || LOB_MAP[p.policyType]] || []
            }));
            this.selectedPolicyId = this.policies[0]?.id;
            console.log('[RatingMaster] Selected policy:', this.selectedPolicyId);
            await this.checkExistingSession();
            if (!this.isQuotingMode) {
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

                if (session.resumeHeaderIndex >= 0) {
                    // Resume at the question header where user left off
                    this.resumeHeaderIndex = session.resumeHeaderIndex;
                    this.isQuotingMode = true;
                    console.log('[RatingMaster] Resuming at header index:', this.resumeHeaderIndex);
                } else {
                    // Session exists but user was still at carrier selection
                    this.isQuotingMode = false;
                    console.log('[RatingMaster] Existing session at carrier selection stage');
                }
            } else {
                this.hasExistingSession = false;
                this.quoteRequestId = null;
                this.questionHeaders = [];
                this.resumeHeaderIndex = 0;
            }
        } catch (e) {
            console.error('[RatingMaster] Session check failed:', e);
            this.hasExistingSession = false;
        }
    }

    buildPolicyLabel(policy) {
        return policy.name || policy.policyType || 'Policy';
    }

    // ── Computed: Sidebar ──

    get displayPolicies() {
        return this.policies.map(p => ({
            ...p,
            accordionClass: 'policy-accordion' + (p.isSelected ? ' selected' : ''),
            lobDotClass: 'lob-dot lob-' + (p.lob || '').toLowerCase(),
            progressLabel: p.progress + '%',
            displayNavItems: (p.navItems || []).map(n => ({
                ...n,
                itemClass: 'nav-item' + (n.isActive ? ' active' : '')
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
        return !this.isQuotingMode;
    }

    // ── Handlers: Sidebar ──

    async handlePolicySelect(event) {
        const policyId = event.currentTarget.dataset.id;
        if (policyId === this.selectedPolicyId) {
            return;
        }
        this.selectedPolicyId = policyId;
        this.isQuotingMode = false;
        this.policies = this.policies.map(p => ({
            ...p,
            isSelected: p.id === policyId,
            isExpanded: p.id === policyId
        }));
        await this.checkExistingSession();
        if (!this.isQuotingMode) {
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
        this.isQuotingMode = true;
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
        this.isQuotingMode = false;
        // Keep session data (quoteRequestId, questionHeaders, hasExistingSession)
        // Reload carriers and pre-select the ones from the existing QR
        this.loadCarrierDataWithSelection();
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
