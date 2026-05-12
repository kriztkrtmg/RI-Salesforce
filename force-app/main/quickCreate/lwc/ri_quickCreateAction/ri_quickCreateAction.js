import { LightningElement, api, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getRawPolicies from '@salesforce/apex/RI_LinkedPolicySummaryController.getRawPolicies';
import getChildPolicies from '@salesforce/apex/RI_QuickCreateController.getChildPolicies';

/**
 * Policy icon mapping based on policy type
 */
const POLICY_TYPE_ICONS = {
    'Homeowners': 'custom:custom25',
    'Personal Auto': 'custom:custom32',
    'Commercial Auto': 'custom:custom32',
    'Umbrella': 'standard:shield',
    'Personal Umbrella': 'standard:shield',
    'Commercial': 'standard:business_hours',
    'default': 'standard:policy'
};

// Branded SVG icon names from ri_iconLibrary. Unknown types fall back to
// 'document' (the same neutral doc glyph that ri_quickCreatePolicyIcon used
// as its default branch).
const POLICY_TYPE_TO_ICON_NAME = {
    'Homeowners': 'home',
    'Personal Auto': 'auto',
    'Flood': 'flood'
};

const STATUS_COLORS = {
    'Pre-Qualification': { bg: '#F9E4D2', text: '#D1412A' },
    'Quoting': { bg: '#FCF2CF', text: '#914123' },
    'Submission to Carrier(s)': { bg: '#EAF5FE', text: '#107CAD' },
    'Submission To Carrier': { bg: '#EAF5FE', text: '#107CAD' },
    'Proposal': { bg: '#F6F2FB', text: '#7526E3' },
    'Pending': { bg: '#FEF1ED', text: '#D83A00' },
    'Not Written (Not Sold)': { bg: '#FFE5E5', text: '#B91C1C' },
    'New': { bg: '#D4FAD4', text: '#0A5E0E' },
    'Renewal Prep': { bg: '#DEF9F3', text: '#0B827C' },
    'No Renewal Shell': { bg: '#E6E9F0', text: '#191919' },
    'CCV Renewal Shell': { bg: '#E6E9F0', text: '#191919' },
    'No Remarket Shell': { bg: '#E6E9F0', text: '#191919' },
    'CCV Remarket Shell': { bg: '#E6E9F0', text: '#191919' },
    'Policy Review': { bg: '#D4FAD4', text: '#0A5E0E' },
    'Cancelled': { bg: '#FEE2E2', text: '#991B1B' },
    'Lost': { bg: '#D1412A', text: '#FFFFFF' },
    'Non-Renewed': { bg: '#E6E9F0', text: '#191919' },
    'Renewal': { bg: '#C8F4E8', text: '#006B54' },
    'Renewed': { bg: '#C8F4E8', text: '#006B54' },
    'Written (Sold)': { bg: '#D4FAD4', text: '#0A5E0E' },
    'Flat Cancelled': { bg: '#edb09c', text: '#923c0a' },
    'Expired': { bg: '#FEE2E2', text: '#991B1B' },
    'Pending Cancellation': { bg: '#FCF2CF', text: '#914123' },
    'Access Restricted': { bg: '#E6E9F0', text: '#191919' },
    'Status Unknown': { bg: '#E6E9F0', text: '#191919' }
};

const DEFAULT_STATUS_COLOR = { bg: '#E6E9F0', text: '#191919' };

/**
 * @description Quick Create Action component - displays policies for an account
 *              with four action sections: Start Quoting, Create Proposal, Submit Policy, Go to Policy Page
 */
export default class Ri_quickCreateAction extends NavigationMixin(LightningElement) {
    // ============================================================
    // API Properties
    // ============================================================
    
    @api accountId;

    /** When set, open the Submission view with this policy ID (e.g. after Save from Won Policy in Add LOB modal). */
    @api openSubmissionPolicyId;

    _showTitle = true;
    @api
    get showTitle() {
        return this._showTitle;
    }
    set showTitle(value) {
        this._showTitle = value === true || value === 'true';
    }

    // ============================================================
    // Tracked Properties
    // ============================================================
    
    @track policies = [];
    @track isLoading = false;
    @track errorMessage = '';
    
    // Section expansion states - accordion behavior (only one open at a time)
    @track isQuotingExpanded = false;
    @track isProposalExpanded = false;
    @track isSubmissionExpanded = false;
    @track isNavigateExpanded = false;

    // Selected policies for each section
    _selectedQuotingPolicyIds = new Set();
    _selectedProposalPolicyIds = new Set();
    @track showRatingMasterView = false;
    @track ratingMasterPolicyIds = [];
    @track showRatingMasterConfirmView = false;
    @track ratingMasterSelectedAddresses = {};
    // Prepared Flood bundles coming out of the multi-confirm modal. Array of
    // { pairedHomePolicyId, floodPolicyId, floodQuoteRequestId }. Passed through to the
    // landing page so submitQuote can skip Flood find-or-create on the hot path.
    @track ratingMasterFloodBundles = [];
    _selectedSubmissionPolicyId = null;
    _rawPolicyRecordsMap = new Map(); // Map<policyId, raw SObject record>

    // Market Access Modal State
    @track isMarketAccessModalOpen = false;
    @track marketAccessPolicyId = null;
    @track marketAccessActionRow = null;

    // View switching
    @track showProposalView = false;
    @track proposalPolicyIds = [];

    @track showSubmissionView = false;
    submissionPolicyId = null;
    _submissionOpenedFromProp = false;

    // ============================================================
    // Wire Service
    // ============================================================
    
    @wire(getRawPolicies, { accountId: '$accountId', filterForQuickCreate: true })
    wiredPolicies(result) {
        this.isLoading = true;
        const { error, data } = result;
        
        if (data) {
            this.processPolicies(data);
            this.errorMessage = '';
            if (this.openSubmissionPolicyId && !this._submissionOpenedFromProp) {
                this._submissionOpenedFromProp = true;
                this.submissionPolicyId = this.openSubmissionPolicyId;
                this.showSubmissionView = true;
            }
        } else if (error) {
            this.errorMessage = this.extractErrorMessage(error);
            this.policies = [];
        }
        
        this.isLoading = false;
    }

    // ============================================================
    // Getters - Section Toggle Icons
    // ============================================================
    
    get quotingToggleIcon() {
        return this.isQuotingExpanded ? 'utility:chevronup' : 'utility:chevrondown';
    }

    get proposalToggleIcon() {
        return this.isProposalExpanded ? 'utility:chevronup' : 'utility:chevrondown';
    }

    get submissionToggleIcon() {
        return this.isSubmissionExpanded ? 'utility:chevronup' : 'utility:chevrondown';
    }

    get navigateToggleIcon() {
        return this.isNavigateExpanded ? 'utility:chevronup' : 'utility:chevrondown';
    }


    // ============================================================
    // Getters - Section Classes (for highlighting expanded section)
    // ============================================================
    
    get quotingSectionClass() {
        return this.isQuotingExpanded ? 'action-section action-section--expanded' : 'action-section';
    }

    get proposalSectionClass() {
        return this.isProposalExpanded ? 'action-section action-section--expanded' : 'action-section';
    }

    get submissionSectionClass() {
        return this.isSubmissionExpanded ? 'action-section action-section--expanded' : 'action-section';
    }

    get navigateSectionClass() {
        return this.isNavigateExpanded ? 'action-section action-section--expanded' : 'action-section';
    }

    // ============================================================
    // Getters - Policy States
    // ============================================================
    
    get hasPolicies() {
        return this.policies && this.policies.length > 0;
    }

    // Flood is auto-bundled with the paired Home submission and is never
    // independently quoted from QuickCreate, so hide it from Start Quoting only.
    // The other sections (Create Proposal, Submit Policy, Go to Policy Page) still show Flood.
    get quotingPolicies() {
        return (this.policies || []).filter(
            (p) => (p.policyType || '').toLowerCase() !== 'flood'
        );
    }

    get hasQuotingPolicies() {
        return this.quotingPolicies.length > 0;
    }

    get anchorPolicy() {
        return this.policies?.find(p => p.isAnchor);
    }

    get anchorPolicyId() {
        return this.anchorPolicy?.id || null;
    }

    // ============================================================
    // Getters - Button Disabled States
    // ============================================================
    
    get isStartQuotingDisabled() {
        return this._selectedQuotingPolicyIds.size === 0;
    }

    get isCreateProposalDisabled() {
        return this._selectedProposalPolicyIds.size === 0;
    }

    get isGotoSubmissionDisabled() {
        return !this._selectedSubmissionPolicyId;
    }

    // ── Selection counts / footer labels ──

    get quotingSelectedCount() {
        return this._selectedQuotingPolicyIds.size;
    }

    get proposalSelectedCount() {
        return this._selectedProposalPolicyIds.size;
    }

    get quotingSelectionLabel() {
        return this.buildSelectionLabel(this.quotingSelectedCount);
    }

    get proposalSelectionLabel() {
        return this.buildSelectionLabel(this.proposalSelectedCount);
    }

    get startQuotingButtonLabel() {
        return `Start Quoting (${this.quotingSelectedCount})`;
    }

    get createProposalButtonLabel() {
        return `Create Proposal (${this.proposalSelectedCount})`;
    }

    buildSelectionLabel(count) {
        return `${count} ${count === 1 ? 'opportunity' : 'opportunities'} selected`;
    }


    // ============================================================
    // Data Processing
    // ============================================================
    
    processPolicies(rawPolicies) {
        // Sort by CreatedDate or Effective Date (oldest first for anchor)
        const sortedPolicies = [...(rawPolicies || [])].sort((a, b) => {
            const dateA = new Date(a.VRNA__Effective_Date__c || a.CreatedDate);
            const dateB = new Date(b.VRNA__Effective_Date__c || b.CreatedDate);
            return dateA - dateB;
        });

        // Store raw records for market access modal
        sortedPolicies.forEach(policy => this._rawPolicyRecordsMap.set(policy.Id, policy));

        this.policies = sortedPolicies.map((policy, index) => {
            const policyType = policy.VRNA__Policy_Type__c || '';
            const packageType = policy.VRNA__Package_Type__c || '';
            const isPackageParent = packageType === 'Package Parent';

            // Build address line from Risk_Address__Street__s if available
            const addressLine = policy.Risk_Address__Street__s || '';

            const status = policy.VRNA__Status__c || '';
            const statusColor = STATUS_COLORS[status] || DEFAULT_STATUS_COLOR;

            return {
                id: policy.Id,
                policyName: policyType || policy.Name || 'Unknown Policy',
                policyType: policyType,
                isPackageParent,
                policyIcon: this.getPolicyIcon(policyType),
                iconName: POLICY_TYPE_TO_ICON_NAME[policyType] || 'document',
                effectiveDateFormatted: this.formatDate(policy.VRNA__Effective_Date__c),
                expirationDateFormatted: this.formatDate(policy.VRNA__Expiration_Date__c),
                addressLine: addressLine,
                status: status,
                hasStatus: !!status,
                statusStyle: `background-color: ${statusColor.bg}; color: ${statusColor.text}`,
                isAnchor: index === 0, // First (oldest) policy is anchor
                identifierTag: policy.Policy_Identifier_Tag__c || '',
                isSelectedForQuoting: this._selectedQuotingPolicyIds.has(policy.Id),
                isSelectedForProposal: this._selectedProposalPolicyIds.has(policy.Id),
                isSelectedForSubmission: this._selectedSubmissionPolicyId === policy.Id,
                quotingItemClass: this._selectedQuotingPolicyIds.has(policy.Id) ? 'policy-item policy-item--selected' : 'policy-item',
                proposalItemClass: this._selectedProposalPolicyIds.has(policy.Id) ? 'policy-item policy-item--selected' : 'policy-item',
                submissionItemClass: this._selectedSubmissionPolicyId === policy.Id ? 'policy-item policy-item--selected' : 'policy-item'
            };
        });
        this._loadChildLobLabels();
    }

    async _loadChildLobLabels() {
        const packageParents = this.policies.filter((p) => p.isPackageParent);
        if (packageParents.length === 0) return;
        const results = await Promise.all(
            packageParents.map((p) =>
                getChildPolicies({ parentPolicyId: p.id })
                    .then((children) => ({ id: p.id, children }))
                    .catch(() => ({ id: p.id, children: [] }))
            )
        );
        const lobMap = new Map();
        for (const { id, children } of results) {
            if (Array.isArray(children) && children.length > 0) {
                const lobNames = children.map((c) => c.policyCoverageType || '').filter(Boolean);
                lobMap.set(id, lobNames.join(', '));
            }
        }
        if (lobMap.size > 0) {
            this.policies = this.policies.map((p) => {
                if (lobMap.has(p.id)) {
                    const label = lobMap.get(p.id);
                    return { ...p, policyName: `${p.policyType || 'Package'} (${label})` };
                }
                return p;
            });
        }
    }

    /**
     * Gets the appropriate icon for a policy type
     */
    getPolicyIcon(policyType) {
        if (!policyType) return POLICY_TYPE_ICONS.default;
        
        for (const [key, icon] of Object.entries(POLICY_TYPE_ICONS)) {
            if (policyType.toLowerCase().includes(key.toLowerCase())) {
                return icon;
            }
        }
        return POLICY_TYPE_ICONS.default;
    }

    /**
     * Formats a date for display
     */
    formatDate(dateValue) {
        if (!dateValue) return '-';
        try {
            const date = new Date(dateValue);
            return date.toLocaleDateString('en-US', {
                month: '2-digit',
                day: '2-digit',
                year: 'numeric'
            });
        } catch (e) {
            return dateValue;
        }
    }

    /**
     * Extracts error message from various error formats
     */
    extractErrorMessage(error) {
        if (typeof error === 'string') return error;
        if (error?.body?.message) return error.body.message;
        if (error?.message) return error.message;
        return 'An unexpected error occurred. Please try again.';
    }

    // ============================================================
    // Event Handlers - Section Toggles (Accordion behavior)
    // ============================================================
    
    handleToggleQuoting() {
        this.isQuotingExpanded = !this.isQuotingExpanded;
        if (this.isQuotingExpanded) {
            this.isProposalExpanded = false;
            this.isSubmissionExpanded = false;
            this.isNavigateExpanded = false;
        }
    }

    handleToggleProposal() {
        this.isProposalExpanded = !this.isProposalExpanded;
        if (this.isProposalExpanded) {
            this.isQuotingExpanded = false;
            this.isSubmissionExpanded = false;
            this.isNavigateExpanded = false;
        }
    }

    handleToggleSubmission() {
        this.isSubmissionExpanded = !this.isSubmissionExpanded;
        if (this.isSubmissionExpanded) {
            this.isQuotingExpanded = false;
            this.isProposalExpanded = false;
            this.isNavigateExpanded = false;
        }
    }

    handleToggleNavigate() {
        this.isNavigateExpanded = !this.isNavigateExpanded;
        if (this.isNavigateExpanded) {
            this.isQuotingExpanded = false;
            this.isProposalExpanded = false;
            this.isSubmissionExpanded = false;
        }
    }

    // ============================================================
    // Event Handlers - Policy Selection
    // ============================================================
    
    handlePolicySelection(event) {
        const section = event.target.dataset.section;
        const policyId = event.target.value;
        const isChecked = event.target.checked;

        switch (section) {
            case 'quoting':
                // Multiple selection for quoting
                if (isChecked) {
                    this._selectedQuotingPolicyIds.add(policyId);
                } else {
                    this._selectedQuotingPolicyIds.delete(policyId);
                }
                break;
            case 'proposal':
                // Multiple selection for proposal
                if (isChecked) {
                    this._selectedProposalPolicyIds.add(policyId);
                } else {
                    this._selectedProposalPolicyIds.delete(policyId);
                }
                break;
            case 'submission':
                // Single selection for submission
                this._selectedSubmissionPolicyId = isChecked ? policyId : null;
                break;
            default:
                break;
        }

        this.refreshPolicySelections();
    }

    /**
     * Refreshes the policy list to reflect current selections
     */
    refreshPolicySelections() {
        this.policies = this.policies.map(policy => ({
            ...policy,
            isSelectedForQuoting: this._selectedQuotingPolicyIds.has(policy.id),
            isSelectedForProposal: this._selectedProposalPolicyIds.has(policy.id),
            isSelectedForSubmission: this._selectedSubmissionPolicyId === policy.id,
            quotingItemClass: this._selectedQuotingPolicyIds.has(policy.id) ? 'policy-item policy-item--selected' : 'policy-item',
            proposalItemClass: this._selectedProposalPolicyIds.has(policy.id) ? 'policy-item policy-item--selected' : 'policy-item',
            submissionItemClass: this._selectedSubmissionPolicyId === policy.id ? 'policy-item policy-item--selected' : 'policy-item'
        }));
    }

    // ============================================================
    // Event Handlers - Action Buttons
    // ============================================================
    
    /**
     * Launches ratingMaster with selected policies
     */
    handleStartQuoting() {
        if (this._selectedQuotingPolicyIds.size > 0) {
            this.ratingMasterPolicyIds = Array.from(this._selectedQuotingPolicyIds);
            this.ratingMasterSelectedAddresses = {};
            this.showRatingMasterConfirmView = true;
        }
    }

    handleRatingMasterConfirmCancel() {
        this.showRatingMasterConfirmView = false;
        this.ratingMasterPolicyIds = [];
    }

    handleRatingMasterConfirm(event) {
        this.ratingMasterSelectedAddresses = event.detail?.policyAddresses || {};
        this.ratingMasterFloodBundles = event.detail?.floodBundles || [];
        this.showRatingMasterConfirmView = false;
        this.showRatingMasterView = true;
    }

    handleRatingMasterBack() {
        this.showRatingMasterView = false;
        this.ratingMasterSelectedAddresses = {};
        this.ratingMasterFloodBundles = [];
    }

    /**
     * Closes the Market Access modal
     */
    handleCloseMarketAccessModal() {
        this.isMarketAccessModalOpen = false;
        this.marketAccessPolicyId = null;
        this.marketAccessActionRow = null;
    }

    /**
     * Handles Create Proposal button click — passes selected policy IDs to ri_quickCreateProposal
     */
    handleCreateProposal() {
        if (this._selectedProposalPolicyIds.size > 0) {
            this.proposalPolicyIds = Array.from(this._selectedProposalPolicyIds);
            this.showProposalView = true;
        }
    }

    /**
     * Handles Back event from ri_quickCreateProposal — returns to action view.
     * Hides the header since we're navigating back, not arriving fresh.
     */
    handleProposalBack() {
        this.showProposalView = false;
        this._showTitle = false;
    }

    /**
     * Handles Goto Submission button click — passes selected policy ID to ri_QuickCreateSubmission
     */
    handleGotoSubmission() {
        if (this._selectedSubmissionPolicyId) {
            this.submissionPolicyId = this._selectedSubmissionPolicyId;
            this.showSubmissionView = true;
        }
    }

    /**
     * Handles Back event from ri_QuickCreateSubmission — returns to action view.
     */
    handleSubmissionBack() {
        this.showSubmissionView = false;
        this._showTitle = false;
    }

    /**
     * Navigates to the clicked policy page
     */
    handleNavigateToPolicy(event) {
        const policyId = event.currentTarget.dataset.policyId;
        if (policyId) {
            this.dispatchEvent(new CustomEvent('saveandexit'));
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: policyId,
                    objectApiName: 'VRNA__Policy__c',
                    actionName: 'view'
                }
            });
        }
    }

    handleChildSaveAndExit() {
        this.dispatchEvent(new CustomEvent('saveandexit'));
    }

    handleProposalComplete() {
        this.showProposalView = false;
        this._showTitle = false;
        this._selectedProposalPolicyIds.clear();
        this.refreshPolicySelections();
    }

    handleSubmissionSaveAndExit() {
        this.dispatchEvent(new CustomEvent('saveandexit'));
    }

    // ============================================================
    // Public Methods
    // ============================================================
    
    /**
     * Gets all current selections
     */
    @api
    getSelections() {
        return {
            accountId: this.accountId,
            anchorPolicyId: this.anchorPolicyId,
            quotingPolicyId: this._selectedQuotingPolicyId,
            proposalPolicyIds: Array.from(this._selectedProposalPolicyIds),
            submissionPolicyId: this._selectedSubmissionPolicyId
        };
    }

    /**
     * Resets all selections
     */
    @api
    reset() {
        this._selectedQuotingPolicyId = null;
        this._selectedProposalPolicyIds.clear();
        this._selectedSubmissionPolicyId = null;
        this.refreshPolicySelections();
    }
}
