import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import getPolicyDetails from '@salesforce/apex/RI_QuickCreateProposalController.getPolicyDetails';
import getProposalsForPolicies from '@salesforce/apex/RI_QuickCreateProposalController.getProposalsForPolicies';
import deleteProposal from '@salesforce/apex/RI_QuickCreateProposalController.deleteProposal';
import getContactsForRecord from '@salesforce/apex/RI_EmailController.getContactsForRecord';
import getQuoteDocuments from '@salesforce/apex/RI_QuickCreateProposalController.getQuoteDocuments';
import getSynergyToken from '@salesforce/apex/RI_DocumentUploadController.getSynergyToken';
import getSynergyVDocsBaseUrl from '@salesforce/apex/RI_SynergyHttpService.getSynergyVDocsBaseUrl';

/**
 * Policy icon mapping based on policy type
 */
const POLICY_TYPE_ICONS = {
    Homeowners: 'custom:custom25',
    'Personal Auto': 'custom:custom32',
    'Commercial Auto': 'custom:custom32',
    Umbrella: 'standard:shield',
    'Personal Umbrella': 'standard:shield',
    Commercial: 'standard:business_hours',
    default: 'standard:policy',
};

/**
 * @description Quick Create Proposal component - displays policies with their related quotes
 */
export default class Ri_quickCreateProposal extends NavigationMixin(
    LightningElement
) {
    // ============================================================
    // API Properties
    // ============================================================

    _policies = [];
    _expandedPolicies = new Set();
    _selectedProposals = new Map(); // Map<policyId, Set<proposalId>>
    _policyRecordsMap = new Map(); // Map<policyId, raw SObject record>
    _proposalFilesMap = new Map(); // Map<proposalId, {fileName, docId}>
    _recordId = null;

    /**
     * Operating mode: 'quickCreate' (wizard flow) or 'flexipage' (record page).
     */
    @api source = 'quickCreate';

    @api
    get recordId() {
        return this._recordId;
    }
    set recordId(value) {
        this._recordId = value;
        if (this.isFlexipageMode && value && this._policies.length === 0) {
            this._policies = [value];
            this.initializePolicies();
        }
    }

    @api
    get policies() {
        return this._policies;
    }
    set policies(value) {
        this._policies = value || [];
        if (this._policies.length > 0) {
            this.initializePolicies();
        }
    }

    // ============================================================
    // Tracked Properties
    // ============================================================

    @track policyCards = [];
    @track isLoading = false;
    @track loadingMessage = 'Loading...';
    @track errorMessage = '';
    @track previewPoliciesAndProposals = null;
    @track emailSendPoliciesAndProposals = null;
    @track contactId = null;
    @track _lastSelectedSlides = [];

    // Add/Edit Quote Modal State
    @track isAddQuoteModalOpen = false;
    @track selectedPolicyForQuote = null;
    @track isEditMode = false;
    @track proposalToEdit = null;

    // Market Access Modal State
    @track isMarketAccessModalOpen = false;
    @track marketAccessPolicyId = null;
    @track marketAccessActionRow = null;

    // Step state: Add Quotes → Preview → Email → Success
    @track showPreviewStep = false;
    @track showEmailStep = false;
    @track showSuccessStep = false;

    @track confettiParticles = [];
    @track sentToContactName = '';
    @track sentToEmail = '';

    // Flexipage Wizard Modal State
    @track isFlexipageWizardModalOpen = false;
    @track flexipageWizardStep = 'preview'; // 'preview' | 'email' | 'success'
    @track flexipagePreviewPoliciesAndProposals = null;
    @track isFlexipageWizardLoading = false;
    @track flexipageWizardLoadingMessage = 'Loading...';
    @track flexipageWizardErrorMessage = '';
    @track isFlexipageSuccessModalOpen = false;
    _toastZIndexStyle = null;
    _toastTopStyle = null;


    // ============================================================
    // Lifecycle Hooks
    // ============================================================

    connectedCallback() {
        if (this._policies.length > 0) {
            this.initializePolicies();
        } else if (this.isFlexipageMode && this.recordId) {
            this._policies = [this.recordId];
            this.initializePolicies();
        }
    }


    // ============================================================
    // Wire: Fetch contact for the anchor (oldest) policy
    // ============================================================

    @wire(getContactsForRecord, { recordId: '$anchorPolicyId' })
    wiredContacts({ data, error }) {
        if (data && data.length > 0) {
            this.contactId = data[0].Id;
        } else if (error) {
            console.error('Error fetching contacts:', error);
            this.contactId = null;
        }
    }

    // ============================================================
    // Getters
    // ============================================================

    get hasPolicies() {
        return this.policyCards && this.policyCards.length > 0;
    }

    /**
     * Gets the Anchor policy ID (first policy, oldest created)
     */
    get anchorPolicyId() {
        const anchorPolicy = this.policyCards?.find((p) => p.isAnchor);
        return anchorPolicy?.policyId || null;
    }

    /**
     * Gets the anchor policy name (for PDF template naming)
     */
    get anchorPolicyName() {
        const anchorPolicy = this.policyCards?.find((p) => p.isAnchor);
        return anchorPolicy?.policyName || 'Proposal';
    }

    /**
     * Gets the account ID from the anchor policy
     */
    get anchorAccountId() {
        const anchorPolicy = this.policyCards?.find((p) => p.isAnchor);
        return anchorPolicy?.accountId || null;
    }

    /**
     * Builds flat list of selected proposal rows in the format expected by Apex.
     * Each entry is { Id, CarrierName, Premium__c, Policy_Term__c, Comments__c, Policy__c }.
     */
    get selectedProposalRows() {
        const rows = [];
        this._selectedProposals.forEach((proposalIds, policyId) => {
            const policyCard = this.policyCards.find(
                (p) => p.policyId === policyId
            );
            if (!policyCard) return;
            for (const proposal of policyCard.proposals) {
                if (proposalIds.has(proposal.id)) {
                    const term =
                        proposal.policyTerm && proposal.policyTerm !== '-'
                            ? String(proposal.policyTerm)
                            : '';
                    rows.push({
                        Id: proposal.id,
                        CarrierName: proposal.carrierName,
                        CarrierShortName: proposal.carrierName,
                        CarrierLogoUrl: proposal.carrierLogoUrl || '',
                        Premium__c: String(proposal.premium ?? ''),
                        Policy_Term__c: term,
                        Comments__c: proposal.comments || '',
                        Policy__c: policyId,
                        Competitive_Quote_Flag__c: proposal.competitiveQuoteFlag
                            ? 'true'
                            : 'false',
                    });
                }
            }
        });
        return rows;
    }

    // ============================================================
    // Flexipage Mode Getters
    // ============================================================

    get isFlexipageMode() {
        return this.source === 'flexipage';
    }

    get isQuickCreateMode() {
        return !this.isFlexipageMode;
    }

    get pageWrapperClass() {
        return this.isFlexipageMode ? 'page-wrapper flexipage-wrapper' : 'page-wrapper';
    }

    get loadingOverlayClass() {
        return this.isFlexipageMode ? 'loading-overlay loading-overlay--flexipage' : 'loading-overlay';
    }

    get flexipageProposals() {
        return this.policyCards[0]?.proposals || [];
    }

    get flexipagePolicyId() {
        return this.policyCards[0]?.policyId || null;
    }

    get flexipageAddQuoteLabel() {
        return this.policyCards[0]?.addQuoteLabel || 'Add Quote';
    }

    get hasFlexipageProposals() {
        return this.flexipageProposals.length > 0;
    }

    get flexipageAllSelected() {
        return this.policyCards[0]?.allSelected || false;
    }

    get isFlexipagePreviewDisabled() {
        return this.isContinueDisabled;
    }

    get isFlexipagePreviewStep() {
        return this.flexipageWizardStep === 'preview';
    }

    get isFlexipageEmailStep() {
        return this.flexipageWizardStep === 'email';
    }

    get isFlexipageSuccessStep() {
        return this.flexipageWizardStep === 'success';
    }

    get isFlexipageEmailModalOpen() {
        return this.isFlexipageWizardModalOpen && this.flexipageWizardStep === 'email';
    }

    get flexipageWizardContentClass() {
        return this.flexipageWizardStep === 'email'
            ? 'flexipage-wizard-content'
            : 'flexipage-wizard-content flexipage-wizard-content--fit';
    }

    /**
     * Returns true if no proposals are selected (used internally).
     */
    get isContinueDisabled() {
        let hasSelection = false;
        this._selectedProposals.forEach((proposalIds) => {
            if (proposalIds.size > 0) {
                hasSelection = true;
            }
        });
        return !hasSelection;
    }

    // ============================================================
    // Initialization
    // ============================================================

    async initializePolicies() {
        this._setLoading(true, 'Loading your policies and quotes...');
        this.errorMessage = '';

        try {
            // Extract policy IDs (handle both string IDs and objects)
            const policyIds = this._policies.map((p) =>
                typeof p === 'string' ? p : p.Id || p.policyId
            );

            // Fetch policy details and proposals in parallel
            const [policyRecords, proposalsMap] = await Promise.all([
                getPolicyDetails({ policyIds }),
                getProposalsForPolicies({ policyIds }),
            ]);

            // Expand all policies and store raw records
            policyRecords.forEach((policy) => {
                this._expandedPolicies.add(policy.Id);
                this._policyRecordsMap.set(policy.Id, policy);
            });

            // Load file info for all proposals (non-blocking — updates cards when ready)
            const allProposalIds = Object.values(proposalsMap)
                .flat()
                .map((p) => p.Id);
            this.loadFilesForProposals(
                allProposalIds,
                policyRecords,
                proposalsMap
            );

            // Use policyRecords order (sorted by CreatedDate ASC - oldest first)
            // The first policy (oldest) will be the Anchor
            this.policyCards = policyRecords.map((policy, index) => {
                const proposals = proposalsMap[policy.Id] || [];

                // Initialize selected proposals for this policy
                if (!this._selectedProposals.has(policy.Id)) {
                    this._selectedProposals.set(policy.Id, new Set());
                }

                return this.buildPolicyCard(policy, proposals, index === 0);
            });
        } catch (error) {
            console.error('Error initializing policies:', error);
            this.errorMessage = this.extractErrorMessage(error);
        } finally {
            this._setLoading(false);
        }
    }

    /**
     * Builds a policy card object for display
     */
    buildPolicyCard(policy, proposals, isFirst) {
        const policyId = policy.Id || policy.policyId;
        const policyType =
            policy.VRNA__Policy_Type__c || policy.policyType || '';
        const isExpanded = this._expandedPolicies.has(policyId);
        const selectedSet = this._selectedProposals.get(policyId) || new Set();

        const formattedProposals = proposals.map((prop) =>
            this.formatProposal(prop, selectedSet)
        );
        const allSelected =
            formattedProposals.length > 0 &&
            formattedProposals.every((p) => p.selected);

        return {
            policyId,
            policyName: policyType || policy.Name || 'Unknown Policy',
            policyType,
            policyIcon: this.getPolicyIcon(policyType),
            effectiveDateFormatted: this.formatDate(
                policy.VRNA__Effective_Date__c || policy.effectiveDate
            ),
            accountId: policy.VRNA__Account__c || null,
            accountName: policy.VRNA__Account__r?.Name || '',
            isAnchor: isFirst,
            isExpanded,
            toggleIcon: isExpanded
                ? 'utility:chevronup'
                : 'utility:chevrondown',
            proposals: formattedProposals,
            hasProposals: formattedProposals.length > 0,
            addQuoteLabel:
                formattedProposals.length > 0
                    ? 'Add Another Quote'
                    : 'Add Quote',
            allSelected,
        };
    }

    /**
     * Formats a proposal for display
     */
    /**
     * Loads document info for each proposal from VDocs in parallel.
     * Once loaded, rebuilds policyCards so the File column updates automatically.
     */
    async loadFilesForProposals(proposalIds, policyRecords, proposalsMap) {
        if (!proposalIds || proposalIds.length === 0) return;

        const results = await Promise.allSettled(
            proposalIds.map((id) =>
                getQuoteDocuments({ quoteId: id }).then((docs) => ({
                    id,
                    docs,
                }))
            )
        );

        results.forEach((result) => {
            if (result.status === 'fulfilled') {
                const { id, docs } = result.value;
                if (docs?.length > 0) {
                    this._proposalFilesMap.set(id, {
                        fileName: docs[0].fileName,
                        docId: docs[0].docId,
                    });
                } else {
                    // No file on server — always trust the non-cacheable response
                    this._proposalFilesMap.set(id, { fileName: '', docId: '' });
                }
            }
        });

        // Rebuild cards with updated file info
        this.policyCards = policyRecords.map((policy, index) => {
            const proposals = proposalsMap[policy.Id] || [];
            return this.buildPolicyCard(policy, proposals, index === 0);
        });
    }

    /**
     * Handles file download when user clicks a file link in the table
     */
    async handleFileDownload(event) {
        const docId = event.currentTarget.dataset.docId;
        const fileName = event.currentTarget.dataset.fileName;
        if (!docId) return;

        try {
            const [baseUrl, token] = await Promise.all([
                getSynergyVDocsBaseUrl(),
                getSynergyToken(),
            ]);

            // Use the same download-multiple endpoint with a single docId
            const downloadUrl = `${baseUrl}/download-multiple`;
            const response = await fetch(downloadUrl, {
                method: 'POST',
                headers: {
                    Authorization: 'Bearer ' + token,
                    'Content-Type': 'application/json',
                },
                body: JSON.stringify({ docIds: [docId] }),
            });

            if (!response.ok) throw new Error(`HTTP ${response.status}`);

            const byteArray = await response.arrayBuffer();
            const blob = new Blob([byteArray]);
            const objectUrl = URL.createObjectURL(blob);
            const anchor = document.createElement('a');
            anchor.href = objectUrl;
            // download-multiple returns a ZIP when called from existing usage;
            // use the original file name and let the browser handle content-type
            anchor.download = fileName || 'document';
            anchor.click();
            URL.revokeObjectURL(objectUrl);
        } catch (error) {
            console.error('Error downloading file:', error);
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'File download failed: ' + error.message,
                    variant: 'error',
                })
            );
        }
    }

    formatProposal(proposal, selectedSet) {
        const proposalId = proposal.Id;
        const fileInfo = this._proposalFilesMap.get(proposalId);
        return {
            id: proposalId,
            carrierName:
                proposal.Carrier_Name__r?.Name || proposal.carrierName || '-',
            carrierLogoUrl:
                proposal.Carrier_Name__r?.VRNA__Company_Logo_URL__c || '',
            carrierId: proposal.Carrier_Name__c || '',
            billingCompanyId: proposal.Billing_Company__c || '',
            billingCompanyName: proposal.Billing_Company__r?.Name || '',
            premium: proposal.Premium__c || proposal.premium || 0,
            premiumFormatted: this.formatCurrency(
                proposal.Premium__c || proposal.premium
            ),
            policyTerm: proposal.Policy_Term__c || proposal.policyTerm || '-',
            comments: proposal.Comments__c || proposal.comments || '',
            commentsDisplay: proposal.Comments__c || proposal.comments || '-',
            competitiveQuoteFlag: !!proposal.Competitive_Quote_Flag__c,
            status: proposal.Status__c || '',
            policyId: proposal.Policy__c || '',
            selected: selectedSet.has(proposalId),
            hasFile: !!fileInfo?.fileName,
            fileName: fileInfo?.fileName || '',
            docId: fileInfo?.docId || '',
        };
    }

    /**
     * Gets the appropriate icon for a policy type
     */
    getPolicyIcon(policyType) {
        if (!policyType) return POLICY_TYPE_ICONS.default;

        // Check for partial matches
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
                year: 'numeric',
            });
        } catch (e) {
            return dateValue;
        }
    }

    /**
     * Formats a currency value
     */
    formatCurrency(value) {
        if (value === null || value === undefined) return '-';
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            minimumFractionDigits: 0,
            maximumFractionDigits: 0,
        }).format(value);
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
    // Event Handlers
    // ============================================================

    /**
     * Toggles policy expansion
     */
    handleTogglePolicy(event) {
        const policyId = event.currentTarget.dataset.policyId;

        if (this._expandedPolicies.has(policyId)) {
            this._expandedPolicies.delete(policyId);
        } else {
            this._expandedPolicies.add(policyId);
        }

        this.refreshPolicyCards();
    }

    /**
     * Handles individual proposal selection
     */
    handleProposalToggle(event) {
        const { policyId, proposalId } = event.currentTarget.dataset;
        const isChecked = event.target.checked;

        let selectedSet = this._selectedProposals.get(policyId);
        if (!selectedSet) {
            selectedSet = new Set();
            this._selectedProposals.set(policyId, selectedSet);
        }

        if (isChecked) {
            selectedSet.add(proposalId);
        } else {
            selectedSet.delete(proposalId);
        }

        this.refreshPolicyCards();
    }

    /**
     * Handles select all checkbox for a policy
     */
    handleSelectAllProposals(event) {
        const policyId = event.currentTarget.dataset.policyId;
        const isChecked = event.target.checked;

        const policyCard = this.policyCards.find(
            (p) => p.policyId === policyId
        );
        if (!policyCard) return;

        let selectedSet = this._selectedProposals.get(policyId);
        if (!selectedSet) {
            selectedSet = new Set();
            this._selectedProposals.set(policyId, selectedSet);
        }

        if (isChecked) {
            // Select all proposals for this policy
            policyCard.proposals.forEach((p) => selectedSet.add(p.id));
        } else {
            // Deselect all proposals for this policy
            selectedSet.clear();
        }

        this.refreshPolicyCards();
    }

    /**
     * Opens the Market Access modal for the selected policy
     */
    handleStartQuoting(event) {
        const policyId = event.currentTarget.dataset.policyId;
        const policyRecord = this._policyRecordsMap.get(policyId);

        this.marketAccessPolicyId = policyId;
        this.marketAccessActionRow = policyRecord || {};
        this.isMarketAccessModalOpen = true;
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
     * Opens the Add Quote modal for the specified policy
     */
    handleAddQuote(event) {
        const policyId = event.currentTarget.dataset.policyId;

        // Find the policy card to get the policy name
        const policyCard = this.policyCards.find(
            (p) => p.policyId === policyId
        );

        this.selectedPolicyForQuote = {
            policyId: policyId,
            policyName: policyCard?.policyName || '',
        };

        this.isAddQuoteModalOpen = true;
    }

    /**
     * Closes the Add/Edit Quote modal
     */
    /**
     * Handles file deletion from inside the quote form — clears the table entry immediately,
     * regardless of whether the user saves, cancels, or closes the modal.
     */
    handleFileCleared(event) {
        const { quoteId } = event.detail;
        if (!quoteId) return;

        this._proposalFilesMap.set(quoteId, { fileName: '', docId: '' });

        // Patch the affected proposal row in-place so the table updates immediately
        this.policyCards = this.policyCards.map((card) => ({
            ...card,
            proposals: card.proposals.map((p) => {
                if (p.id !== quoteId) return p;
                return { ...p, hasFile: false, fileName: '', docId: '' };
            }),
        }));
    }

    handleCloseAddQuoteModal() {
        this.isAddQuoteModalOpen = false;
        this.selectedPolicyForQuote = null;
        this.isEditMode = false;
        this.proposalToEdit = null;

        // Reset the quote form
        const quoteForm = this.template.querySelector(
            'c-ri_quick-create-quote'
        );
        if (quoteForm) {
            quoteForm.reset();
        }
    }

    /**
     * Handles successful quote creation/update - refreshes the policy data
     */
    handleQuoteCreated(event) {
        const { policyId, quoteId, fileName, docId } = event.detail;
        const action = this.isEditMode ? 'updated' : 'created';
        console.log(`Quote ${action} for policy:`, policyId);

        // Always update the file map from the event — this clears stale entries when a file
        // was deleted (fileName will be ''), and pre-populates when a file was uploaded.
        if (quoteId) {
            this._proposalFilesMap.set(quoteId, {
                fileName: fileName || '',
                docId: docId || '',
            });
        }

        // Close the modal
        this.isAddQuoteModalOpen = false;
        this.selectedPolicyForQuote = null;
        this.isEditMode = false;
        this.proposalToEdit = null;

        // Refresh the policies to show the new/updated quote
        this.initializePolicies();
    }

    /**
     * Handles Edit action for a proposal
     */
    handleEditProposal(event) {
        const proposalId = event.currentTarget.dataset.proposalId;
        const policyId = event.currentTarget.dataset.policyId;

        // Find the proposal data
        const policyCard = this.policyCards.find(
            (p) => p.policyId === policyId
        );
        const proposal = policyCard?.proposals.find((p) => p.id === proposalId);

        if (proposal) {
            this.proposalToEdit = {
                id: proposal.id,
                carrierId: proposal.carrierId,
                carrierName: proposal.carrierName,
                billingCompanyId: proposal.billingCompanyId,
                premium: proposal.premium,
                policyTerm: proposal.policyTerm,
                status: proposal.status,
                comments: proposal.comments,
            };

            this.selectedPolicyForQuote = {
                policyId: policyId,
                policyName: policyCard?.policyName || '',
            };

            this.isEditMode = true;
            this.isAddQuoteModalOpen = true;
        }
    }

    /**
     * Handles Delete action for a proposal — opens confirmation modal
     */
    isDeleteConfirmOpen = false;
    _proposalIdToDelete = null;

    handleDeleteProposal(event) {
        this._proposalIdToDelete = event.currentTarget.dataset.proposalId;
        this.isDeleteConfirmOpen = true;
    }

    handleCancelDelete() {
        this.isDeleteConfirmOpen = false;
        this._proposalIdToDelete = null;
    }

    async handleConfirmDelete() {
        this.isDeleteConfirmOpen = false;
        this._setLoading(true, 'Deleting quote...');

        try {
            await deleteProposal({ proposalId: this._proposalIdToDelete });

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: 'Quote deleted successfully',
                    variant: 'success',
                })
            );

            await this.initializePolicies();
        } catch (error) {
            console.error('Error deleting proposal:', error);
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error?.body?.message || 'Failed to delete quote',
                    variant: 'error',
                })
            );
        } finally {
            this._proposalIdToDelete = null;
            this._setLoading(false);
        }
    }

    // ============================================================
    // Footer Button Handlers
    // ============================================================

    /**
     * Handles Save and Exit - navigates to the Anchor policy page
     */
    handleSaveAndExit() {
        this.dispatchEvent(new CustomEvent('saveandexit'));
        if (this.anchorPolicyId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.anchorPolicyId,
                    objectApiName: 'VRNA__Policy__c',
                    actionName: 'view',
                },
            });
        } else {
            this[NavigationMixin.Navigate]({
                type: 'standard__namedPage',
                attributes: {
                    pageName: 'home',
                },
            });
        }
    }

    /**
     * Handles Back button across all three steps.
     * Email → Preview → Add Quotes → fires 'back' to parent.
     */
    handleBack() {
        if (this.showEmailStep) {
            this.showEmailStep = false;
            this.emailSendPoliciesAndProposals = null;
            this.showPreviewStep = true;
        } else if (this.showPreviewStep) {
            this.showPreviewStep = false;
            this.previewPoliciesAndProposals = null;
        } else {
            this.dispatchEvent(new CustomEvent('back'));
        }
    }

    /**
     * Handles Create Proposal button.
     * - Add Quotes step: builds selection and advances to Preview step.
     * - Preview step: collects selected slides and advances to Email step.
     */
    handleCreateProposal() {
        if (this.showPreviewStep) {
            const previewModal = this.template.querySelector(
                'c-ri_quick-proposal-preview-modal'
            );
            this._lastSelectedSlides = previewModal
                ? previewModal.getSelectedSlides()
                : [];
            this._setLoading(true, 'Creating proposal...');
            this.emailSendPoliciesAndProposals = this.getSelectedProposals();
            this.showPreviewStep = false;
            this.showEmailStep = true;
            return;
        }

        const selectionData = {};
        this._selectedProposals.forEach((proposalIds, policyId) => {
            if (proposalIds.size > 0) {
                selectionData[policyId] = Array.from(proposalIds);
            }
        });

        if (Object.keys(selectionData).length === 0) {
            return;
        }

        this.previewPoliciesAndProposals = selectionData;
        this.showPreviewStep = true;
    }

    /**
     * Delegates the send action to the inline email component.
     * Triggered by the "Send Proposal" footer button on the Email step.
     */
    handleSendProposal() {
        const emailModal = this.template.querySelector(
            'c-ri_quick-proposal-email-send-modal'
        );
        if (emailModal) {
            emailModal.send();
        }
    }

    /**
     * Handles loading state changes fired by ri_quickProposalPreviewModal.
     */
    handlePreviewLoadingChange(event) {
        this._setLoading(
            event.detail.isLoading,
            'Generating proposal preview...'
        );
    }

    /**
     * Handles 'sendsuccess' event from the email step.
     * Advances to the confetti success page.
     */
    handleEmailSendSuccess(event) {
        this.sentToContactName = event.detail?.contactName || '';
        this.sentToEmail = event.detail?.toEmail || '';
        this.emailSendPoliciesAndProposals = null;
        this.showEmailStep = false;
        this.previewPoliciesAndProposals = null;
        this.showSuccessStep = true;
        this._generateConfettiParticles();
    }

    /**
     * "Save and Exit" on success page — navigate to the anchor policy record.
     */
    handleSuccessSaveAndExit() {
        this.showSuccessStep = false;
        this.confettiParticles = [];
        this.dispatchEvent(new CustomEvent('saveandexit'));
        if (this.anchorPolicyId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.anchorPolicyId,
                    objectApiName: 'VRNA__Policy__c',
                    actionName: 'view',
                },
            });
        } else {
            this[NavigationMixin.Navigate]({
                type: 'standard__namedPage',
                attributes: { pageName: 'home' },
            });
        }
    }

    _generateConfettiParticles() {
        const colors = [
            '#ff6b6b',
            '#ffd93d',
            '#6bcb77',
            '#4d96ff',
            '#ff9a3c',
            '#c77dff',
            '#ff6bcd',
        ];
        const particles = [];
        for (let i = 0; i < 90; i++) {
            const left = Math.random() * 100;
            const duration = (Math.random() * 3 + 3).toFixed(2);
            const delay = (Math.random() * 5).toFixed(2);
            const color = colors[Math.floor(Math.random() * colors.length)];
            const size = (Math.random() * 8 + 6).toFixed(1);
            const drift = ((Math.random() - 0.5) * 160).toFixed(1);
            particles.push({
                id: `cp-${i}`,
                styleString: `left:${left.toFixed(1)}%;width:${size}px;height:${size}px;background-color:${color};animation-duration:${duration}s;animation-delay:${delay}s;--drift:${drift}px`,
            });
        }
        this.confettiParticles = particles;
    }

    /**
     * Handles loading state changes from the email send component.
     */
    handleEmailSendLoadingChange(event) {
        const message = event.detail.message || 'Creating proposal...';
        this._setLoading(event.detail.isLoading, message);
    }

    // ============================================================
    // Flexipage Mode Handlers
    // ============================================================

    /**
     * Opens the Add Quote modal for the single flexipage policy.
     */
    handleFlexipageAddQuote() {
        const policyId = this.flexipagePolicyId;
        const policyCard = this.policyCards.find(p => p.policyId === policyId);
        this.selectedPolicyForQuote = {
            policyId: policyId,
            policyName: policyCard?.policyName || ''
        };
        this.isEditMode = false;
        this.proposalToEdit = null;
        this.isAddQuoteModalOpen = true;
    }

    /**
     * Opens the wizard modal starting at the Preview step.
     */
    handleFlexipagePreview() {
        const selectionData = this.getSelectedProposals();
        if (Object.keys(selectionData).length === 0) return;
        this.flexipagePreviewPoliciesAndProposals = selectionData;
        this.flexipageWizardStep = 'preview';
        this.flexipageWizardErrorMessage = '';
        this.isFlexipageWizardModalOpen = true;
        this._applyToastZIndex();
        this._applyToastTop();
    }

    /**
     * Triggers the popup-modal's close animation, which then fires 'closemodal'.
     */
    handleFlexipageWizardClose() {
        const modal = this.template.querySelector('c-popup-modal[data-id="flexipage-wizard"]');
        if (modal) {
            modal.handleClose();
        } else {
            this.handleCloseFlexipageWizardModal();
        }
    }

    /**
     * Closes the flexipage wizard modal and resets state.
     */
    handleCloseFlexipageWizardModal() {
        this.isFlexipageWizardModalOpen = false;
        this.flexipageWizardStep = 'preview';
        this.flexipagePreviewPoliciesAndProposals = null;
        this.flexipageWizardErrorMessage = '';
        if (!this.isFlexipageSuccessModalOpen) {
            this._removeToastZIndex();
        }
    }

    /**
     * Advances from Preview to Email step inside the flexipage wizard modal.
     */
    handleFlexipageCreateProposal() {
        try {
            const previewModal = this.template.querySelector(
                'c-ri_quick-proposal-preview-modal'
            );
            this._lastSelectedSlides = previewModal ? previewModal.getSelectedSlides() : [];
            this.flexipageWizardErrorMessage = '';
            this._setFlexipageWizardLoading(true, 'Creating proposal...');
            this.emailSendPoliciesAndProposals = this.getSelectedProposals();
            this.flexipageWizardStep = 'email';
        } catch (error) {
            this.flexipageWizardErrorMessage = this.extractErrorMessage(error);
            this._setFlexipageWizardLoading(false);
        }
    }

    /**
     * Goes back one step inside the flexipage wizard modal.
     */
    handleFlexipageWizardBack() {
        this.flexipageWizardErrorMessage = '';
        if (this.flexipageWizardStep === 'email') {
            this.emailSendPoliciesAndProposals = null;
            this.flexipageWizardStep = 'preview';
        } else {
            this.handleCloseFlexipageWizardModal();
        }
    }

    /**
     * Delegates send to the email component inside the flexipage wizard modal.
     */
    handleFlexipageSendProposal() {
        this.flexipageWizardErrorMessage = '';
        const emailModal = this.template.querySelector(
            'c-ri_quick-proposal-email-send-modal'
        );
        if (emailModal) {
            emailModal.send();
        }
    }

    /**
     * Handles email send success inside the flexipage wizard modal.
     */
    handleFlexipageEmailSendSuccess(event) {
        this.sentToContactName = event.detail?.contactName || '';
        this.sentToEmail = event.detail?.toEmail || '';
        this.emailSendPoliciesAndProposals = null;
        this.flexipagePreviewPoliciesAndProposals = null;
        this.flexipageWizardErrorMessage = '';
        // Remove top transform so Success toast shows at bottom (visible via z-index)
        this._removeToastTop();
        // Close wizard modal, open separate success modal
        this.isFlexipageWizardModalOpen = false;
        this.flexipageWizardStep = 'preview';
        this.isFlexipageSuccessModalOpen = true;
        this._generateConfettiParticles();
    }

    handleCloseFlexipageSuccessModal() {
        this.isFlexipageSuccessModalOpen = false;
        this.confettiParticles = [];
        this._removeToastZIndex();
    }

    /**
     * Dismisses the error banner inside the wizard modal.
     */
    handleDismissFlexipageWizardError() {
        this.flexipageWizardErrorMessage = '';
    }

    /**
     * Closes the wizard modal and reloads the policy page.
     */
    handleFlexipageSaveAndExit() {
        this.isFlexipageSuccessModalOpen = false;
        this.confettiParticles = [];
        this._removeToastZIndex();

        // Reload the current record page
        // eslint-disable-next-line no-eval
        try {
            eval("$A.get('e.force:refreshView').fire()");
        } catch (e) {
            window.location.reload();
        }
    }

    handleFlexipagePreviewLoadingChange(event) {
        this._setFlexipageWizardLoading(event.detail.isLoading, 'Generating proposal preview...');
    }

    handleFlexipageEmailLoadingChange(event) {
        const message = event.detail.message || 'Creating proposal...';
        this._setFlexipageWizardLoading(event.detail.isLoading, message);
    }

    // ============================================================
    // Helper Methods
    // ============================================================

    /**
     * Sets the loading state with an optional contextual message.
     */
    _setLoading(value, message) {
        this.isLoading = value;
        if (value && message) {
            this.loadingMessage = message;
        } else if (!value) {
            this.loadingMessage = 'Loading...';
        }
    }

    /**
     * Raises z-index of Salesforce toasts so they render above popup-modal backdrop (z-index 9001).
     * Only changes z-index — no position change.
     */
    _applyToastZIndex() {
        if (this._toastZIndexStyle) return;
        this._toastZIndexStyle = document.createElement('style');
        this._toastZIndexStyle.textContent =
            '.toastContainer, .slds-notify_container { z-index: 99999 !important; }';
        document.head.appendChild(this._toastZIndexStyle);
    }

    _removeToastZIndex() {
        if (this._toastZIndexStyle) {
            this._toastZIndexStyle.remove();
            this._toastZIndexStyle = null;
        }
        this._removeToastTop();
    }

    _applyToastTop() {
        if (this._toastTopStyle) return;
        this._toastTopStyle = document.createElement('style');
        this._toastTopStyle.textContent =
            '.toastContainer, .slds-notify_container { transform: translateY(calc(-100vh + 5rem)) !important; }';
        document.head.appendChild(this._toastTopStyle);
    }

    _removeToastTop() {
        if (this._toastTopStyle) {
            this._toastTopStyle.remove();
            this._toastTopStyle = null;
        }
    }

    _setFlexipageWizardLoading(value, message) {
        this.isFlexipageWizardLoading = value;
        if (value && message) {
            this.flexipageWizardLoadingMessage = message;
        } else if (!value) {
            this.flexipageWizardLoadingMessage = 'Loading...';
        }
    }

    /**
     * Refreshes the policy cards UI
     */
    refreshPolicyCards() {
        this.policyCards = this.policyCards.map((card) => {
            const isExpanded = this._expandedPolicies.has(card.policyId);
            const selectedSet =
                this._selectedProposals.get(card.policyId) || new Set();

            const proposals = card.proposals.map((p) => ({
                ...p,
                selected: selectedSet.has(p.id),
            }));

            const allSelected =
                proposals.length > 0 && proposals.every((p) => p.selected);

            return {
                ...card,
                isExpanded,
                toggleIcon: isExpanded
                    ? 'utility:chevronup'
                    : 'utility:chevrondown',
                proposals,
                allSelected,
            };
        });
    }

    // ============================================================
    // Public Methods
    // ============================================================

    /**
     * Gets all selected proposals grouped by policy
     */
    @api
    getSelectedProposals() {
        const result = {};
        this._selectedProposals.forEach((proposalIds, policyId) => {
            if (proposalIds.size > 0) {
                result[policyId] = Array.from(proposalIds);
            }
        });
        return result;
    }

    /**
     * Gets flat list of all selected proposal IDs
     */
    @api
    getSelectedProposalIds() {
        const allIds = [];
        this._selectedProposals.forEach((proposalIds) => {
            allIds.push(...proposalIds);
        });
        return allIds;
    }
}
