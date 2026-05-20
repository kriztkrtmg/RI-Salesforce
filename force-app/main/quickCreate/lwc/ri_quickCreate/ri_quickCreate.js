/**
 * Quick Create LWC Component
 *
 * A multi-step wizard component for rapidly creating Salesforce records.
 * Phase 1 implements account selection with search and create-new functionality.
 *
 * @module ri_quickCreate
 */
import { LightningElement, api, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import searchAccounts from '@salesforce/apex/RI_QuickCreateController.searchAccounts';
import getAccountById from '@salesforce/apex/RI_QuickCreateController.getAccountById';
import getRecentAccounts from '@salesforce/apex/RI_QuickCreateController.getRecentAccounts';
import getRawPolicies from '@salesforce/apex/RI_LinkedPolicySummaryController.getRawPolicies';
import getOutreachesForPolicy from '@salesforce/apex/RI_OutreachFormService.getOutreachesForPolicy';
import getChildPolicies from '@salesforce/apex/RI_QuickCreateController.getChildPolicies';
import HEADER_DESCRIPTION from '@salesforce/label/c.RI_QuickCreate_Header_Description';
import HEADER_LEARN_MORE_URL from '@salesforce/label/c.RI_QuickCreate_Header_LearnMoreUrl';

// Constants
const STEP_ACCOUNT_SEARCH = 'account_search';
const STEP_ACCOUNT_CREATION = 'account_creation';
const STEP_ACCOUNT_ACTION = 'account_action';
const KEY_ARROW_UP = 'ArrowUp';
const KEY_ARROW_DOWN = 'ArrowDown';
const KEY_ENTER = 'Enter';
const KEY_ESCAPE = 'Escape';
const KEY_TAB = 'Tab';
const DEBOUNCE_DELAY_MS = 300;
const MIN_SEARCH_LENGTH = 3;
const PAGE_SIZE = 10;
const SCROLL_THRESHOLD_PX = 50;
const RECENT_ACCOUNTS_LIMIT = 5;

const STATUS_COLORS = {
    'Pre-Qualification': { bg: '#F9E4D2', text: '#D1412A' },
    Quoting: { bg: '#FCF2CF', text: '#914123' },
    'Submission to Carrier(s)': { bg: '#EAF5FE', text: '#107CAD' },
    'Submission To Carrier': { bg: '#EAF5FE', text: '#107CAD' },
    Proposal: { bg: '#F6F2FB', text: '#7526E3' },
    Pending: { bg: '#FEF1ED', text: '#D83A00' },
    'Not Written (Not Sold)': { bg: '#FFE5E5', text: '#B91C1C' },
    New: { bg: '#D4FAD4', text: '#0A5E0E' },
    'Renewal Prep': { bg: '#DEF9F3', text: '#0B827C' },
    'No Renewal Shell': { bg: '#E6E9F0', text: '#191919' },
    'CCV Renewal Shell': { bg: '#E6E9F0', text: '#191919' },
    'No Remarket Shell': { bg: '#E6E9F0', text: '#191919' },
    'CCV Remarket Shell': { bg: '#E6E9F0', text: '#191919' },
    'Policy Review': { bg: '#D4FAD4', text: '#0A5E0E' },
    Cancelled: { bg: '#FEE2E2', text: '#991B1B' },
    Lost: { bg: '#D1412A', text: '#FFFFFF' },
    'Non-Renewed': { bg: '#E6E9F0', text: '#191919' },
    Renewal: { bg: '#C8F4E8', text: '#006B54' },
    Renewed: { bg: '#C8F4E8', text: '#006B54' },
    'Written (Sold)': { bg: '#D4FAD4', text: '#0A5E0E' },
    'Flat Cancelled': { bg: '#edb09c', text: '#923c0a' },
    Expired: { bg: '#FEE2E2', text: '#991B1B' },
    'Pending Cancellation': { bg: '#FCF2CF', text: '#914123' },
    'Access Restricted': { bg: '#E6E9F0', text: '#191919' },
    'Status Unknown': { bg: '#E6E9F0', text: '#191919' },
};

const DEFAULT_STATUS_COLOR = { bg: '#E6E9F0', text: '#191919' };

// Branded SVG icon names from ri_iconLibrary. Unknown types fall back to
// 'document' (matches the default branch of the old ri_quickCreatePolicyIcon).
const POLICY_TYPE_TO_ICON_NAME = {
    'Homeowners': 'home',
    'Personal Auto': 'auto',
    'Flood': 'flood'
};

export default class Ri_quickCreate extends NavigationMixin(LightningElement) {
    // Public API Properties
    @api
    get recordId() {
        return this._recordId;
    }
    set recordId(value) {
        this._recordId = value;
        if (value) {
            this.loadAccountById(value);
        }
    }

    // Tracked State Properties
    @track currentStep = STEP_ACCOUNT_SEARCH;
    @track accounts = [];
    @track recentAccounts = [];
    @track searchValue = '';
    @track selectedAccount = null;
    @track errorMessage = '';
    @track isSearching = false;
    @track isLoadingMore = false;
    @track activeIndex = -1;
    @track addNewHasFocus = false;
    @track _isCheckingPolicies = false;
    @track _accountHasPolicies = false;
    @track _accountPolicies = [];
    @track showPolicyModal = false;
    @track openSubmissionPolicyId = null;
    @track showPolicySaveSpinner = false;
    @track policySaveSpinnerMessage = '';
    @track _currentAccountId = null;
    @track _hasSuggestedLobs = true;
    @track isCallModalOpen = false;
    @track isEmailModalOpen = false;
    @track isIntakeFormModalOpen = false;
    @track intakeFormPolicyId = null;

    // Static labels (from Custom Labels)
    labels = {
        headerDescription: HEADER_DESCRIPTION,
        headerLearnMoreUrl: HEADER_LEARN_MORE_URL,
    };

    // Private Properties
    _recordId = '';
    @track _parsedPolicyData = null;
    _debounceTimer = null;
    _isSelecting = false;
    _currentOffset = 0;
    _hasMoreData = false;
    _currentSearchTerm = '';
    _hasSearched = false;
    _initialFormData = null;
    _anchorPolicyId = null;
    _wiredPoliciesResult = null;

    @wire(getRawPolicies, {
        accountId: '$_currentAccountId',
        filterForQuickCreate: true,
    })
    wiredPolicies(result) {
        this._wiredPoliciesResult = result;
        const { data, error } = result;
        if (data) {
            this._processPolicies(data);
        } else if (error) {
            this._accountHasPolicies = false;
            this._accountPolicies = [];
        }
        this._isCheckingPolicies = false;
    }

    // Lifecycle Hooks
    connectedCallback() {
        this.resetState();
        this.loadRecentAccounts();
        this._handlePageFocus = this._onPageFocus.bind(this);
        window.addEventListener('focus', this._handlePageFocus);
    }

    async loadRecentAccounts() {
        try {
            const results = await getRecentAccounts({ maxResults: RECENT_ACCOUNTS_LIMIT });
            const transformed = (results || []).map((account, index) =>
                this.transformAccountForDisplay(account, index)
            );
            this.recentAccounts = transformed;
            // Seed the displayed list so recent accounts render immediately
            // when no search is active and no account is selected.
            if (
                !this.selectedAccount &&
                this.searchValue.trim().length < MIN_SEARCH_LENGTH
            ) {
                this.accounts = [...transformed];
            }
        } catch (error) {
            // eslint-disable-next-line no-console
            console.error('Error loading recent accounts', error);
        }
    }

    disconnectedCallback() {
        this.clearAllTimers();
        window.removeEventListener('focus', this._handlePageFocus);
    }

    _onPageFocus() {
        if (this._pendingReset) {
            this._pendingReset = false;
            this.resetState();
        }
    }

    // Computed Properties
    get isAccountSearchStep() {
        return this.currentStep === STEP_ACCOUNT_SEARCH;
    }

    get isAccountCreationStep() {
        return this.currentStep === STEP_ACCOUNT_CREATION;
    }

    get isAccountActionStep() {
        return this.currentStep === STEP_ACCOUNT_ACTION;
    }

    get quickCreateContentClass() {
        return this.selectedAccount
            ? 'quick-create-content'
            : 'quick-create-content quick-create-content--search-only';
    }

    get selectedAccountId() {
        return this.selectedAccount?.id || null;
    }

    get isContinueDisabled() {
        return (
            !this.selectedAccount ||
            this._isCheckingPolicies ||
            !this._accountHasPolicies
        );
    }

    get accountPolicies() {
        return this._accountPolicies;
    }

    get hasAccountPolicies() {
        return this._accountPolicies && this._accountPolicies.length > 0;
    }

    get showSuggestedLobsSection() {
        return this._hasSuggestedLobs === true;
    }

    get accountType() {
        return this.selectedAccount?.accountType || 'Personal';
    }

    get selectedAccountType() {
        return this.selectedAccount?.accountType || 'Personal';
    }

    get initialFormData() {
        return this._initialFormData;
    }

    get showDropdown() {
        return !this.selectedAccount;
    }

    get hasAccounts() {
        return this.accounts.length > 0;
    }

    get showAddNewOption() {
        return !this.selectedAccount && !this.isSearching;
    }

    get isShowingRecent() {
        return (
            !this.selectedAccount &&
            this.searchValue.trim().length < MIN_SEARCH_LENGTH
        );
    }

    get hasSearchText() {
        return this.searchValue.trim().length > 0;
    }

    get showNoResults() {
        return (
            this._hasSearched &&
            !this.isSearching &&
            !this.hasAccounts &&
            this.searchValue.length >= MIN_SEARCH_LENGTH
        );
    }

    get showClearButton() {
        return false;
    }

    get showSearchIcon() {
        return !this.selectedAccount;
    }

    get selectedAccountPhoneHref() {
        return this.selectedAccount?.phone
            ? 'tel:' + this.selectedAccount.phone
            : '';
    }

    get selectedAccountEmailHref() {
        return this.selectedAccount?.email
            ? 'mailto:' + this.selectedAccount.email
            : '';
    }

    get isInputDisabled() {
        return this.selectedAccount !== null;
    }

    get addNewItemClass() {
        return `dropdown-item add-new-item${this.addNewHasFocus ? ' is-focused' : ''}`;
    }

    get showDividerBeforeAddNew() {
        return this.showAddNewOption;
    }

    get addNewDisplayName() {
        const parsed = this.parseSearchText(this.searchValue.trim());
        return parsed.accountName || this.searchValue.trim();
    }

    get showMinCharMessage() {
        return (
            !this.selectedAccount &&
            !this.isSearching &&
            this.searchValue.length > 0 &&
            this.searchValue.length < MIN_SEARCH_LENGTH
        );
    }

    // Public API Methods
    @api
    getSelectedAccountId() {
        return this.selectedAccount?.id || null;
    }

    @api
    getSelectedAccount() {
        return this.selectedAccount;
    }

    @api
    async setSelectedAccount(accountId) {
        if (accountId) {
            await this.loadAccountById(accountId);
        } else {
            this.clearSelection();
        }
    }

    @api
    validate() {
        if (this.currentStep === STEP_ACCOUNT_SEARCH && !this.selectedAccount) {
            return {
                isValid: false,
                errorMessage: 'Please select an account to continue.',
            };
        }
        return { isValid: true };
    }

    @api
    reset() {
        this.resetState();
    }

    // Event Handlers
    handleSearchInput(event) {
        const value = event.target.value;
        this.searchValue = value;
        this.errorMessage = '';
        this._hasSearched = false;
        this._currentOffset = 0;
        this._hasMoreData = false;
        this._currentSearchTerm = '';
        this.clearDebounceTimer();
        if (value.length >= MIN_SEARCH_LENGTH) {
            this.isSearching = true;
            this._debounceTimer = setTimeout(() => {
                this.performSearch();
            }, DEBOUNCE_DELAY_MS);
        } else {
            // Below min-search length — fall back to the recent accounts list
            // so the inline panel always shows something relevant.
            this.accounts = [...this.recentAccounts];
            this.isSearching = false;
        }
    }

    handleKeyDown(event) {
        if (!this.showDropdown) {
            return;
        }
        const totalItems =
            this.accounts.length + (this.showAddNewOption ? 1 : 0);
        switch (event.key) {
            case KEY_ARROW_DOWN:
                event.preventDefault();
                this.activeIndex = (this.activeIndex + 1) % totalItems;
                this.updateActiveStates();
                this.scrollActiveItemIntoView();
                break;
            case KEY_ARROW_UP:
                event.preventDefault();
                this.activeIndex =
                    this.activeIndex <= 0
                        ? totalItems - 1
                        : this.activeIndex - 1;
                this.updateActiveStates();
                this.scrollActiveItemIntoView();
                break;
            case KEY_ENTER:
                event.preventDefault();
                if (
                    this.activeIndex >= 0 &&
                    this.activeIndex < this.accounts.length
                ) {
                    this.selectAccount(this.accounts[this.activeIndex]);
                } else if (
                    this.activeIndex === this.accounts.length &&
                    this.showAddNewOption
                ) {
                    this.handleAddNew();
                }
                break;
            case KEY_ESCAPE:
            case KEY_TAB:
                event.preventDefault();
                this.activeIndex = -1;
                this.addNewHasFocus = false;
                break;
            default:
                break;
        }
    }

    handleAccountSelect(event) {
        event.preventDefault();
        this._isSelecting = true;
        const accountId = event.currentTarget.dataset.id;
        const account = this.accounts.find((acc) => acc.id === accountId);
        if (account) {
            this.selectAccount(account);
        }
        this._isSelecting = false;
    }

    handleAccountHover(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (!isNaN(index)) {
            this.activeIndex = index;
            this.addNewHasFocus = false;
            this.updateActiveStates();
        }
    }

    handleAddNewAccount(event) {
        event.preventDefault();
        this._isSelecting = true;
        this.handleAddNew();
        this._isSelecting = false;
    }

    handleAddNewHover() {
        this.activeIndex = this.accounts.length;
        this.addNewHasFocus = true;
        this.updateActiveStates();
    }

    handleClearSelection(event) {
        event.preventDefault();
        this.clearSelection();
    }

    handleCallClick(event) {
        event.preventDefault();
        this.isCallModalOpen = true;
    }

    handleCloseCallModal() {
        this.isCallModalOpen = false;
    }

    handleEmailClick(event) {
        event.preventDefault();
        this.isEmailModalOpen = true;
    }

    handleCloseEmailModal() {
        this.isEmailModalOpen = false;
    }

    handleSendIntakeForm(event) {
        this.intakeFormPolicyId = event.currentTarget.dataset.policyId;
        this.isIntakeFormModalOpen = true;
    }

    handleCloseIntakeFormModal() {
        this.isIntakeFormModalOpen = false;
        this.intakeFormPolicyId = null;
    }

    handleIntakeFormSuccess() {
        const sentPolicyId = this.intakeFormPolicyId;
        this.isIntakeFormModalOpen = false;
        this.intakeFormPolicyId = null;
        if (sentPolicyId) {
            this._accountPolicies = this._accountPolicies.map((p) =>
                p.id === sentPolicyId ? { ...p, intakeFormSent: true } : p
            );
        }
    }

    handleDropdownScroll(event) {
        event.stopPropagation();
        if (this.isLoadingMore || !this._hasMoreData || this.isSearching) {
            return;
        }
        const dropdown = event.target || event.currentTarget;
        if (!dropdown) {
            return;
        }
        const { scrollTop, scrollHeight, clientHeight } = dropdown;
        const distanceFromBottom = scrollHeight - (scrollTop + clientHeight);
        if (distanceFromBottom <= SCROLL_THRESHOLD_PX) {
            this.loadMoreResults();
        }
    }

    // Selection Methods
    selectAccount(account) {
        this.selectedAccount = {
            ...account,
            hasPhoneOrEmail: !!(account.phone || account.email),
            formattedPhone: this.formatPhoneNumber(account.phone),
        };
        this.searchValue = account.name;
        this.activeIndex = -1;
        this.addNewHasFocus = false;
        this.errorMessage = '';
        this._isCheckingPolicies = true;
        this._currentAccountId = account.id;
        this._hasSuggestedLobs = true; /* show Suggested LOBs section until recommendations load */
        this.dispatchEvent(
            new CustomEvent('accountselected', {
                detail: {
                    accountId: account.id,
                    account: account,
                },
            })
        );
    }

    clearSelection() {
        this.selectedAccount = null;
        this.searchValue = '';
        // Restore the recent accounts list so the inline panel isn't empty
        // while the user decides what to do next.
        this.accounts = [...this.recentAccounts];
        this.errorMessage = '';
        this._hasSearched = false;
        this.activeIndex = -1;
        this.addNewHasFocus = false;
        this._currentOffset = 0;
        this._hasMoreData = false;
        this._currentSearchTerm = '';
        this._accountHasPolicies = false;
        this._anchorPolicyId = null;
        this._isCheckingPolicies = false;
        this._accountPolicies = [];
        this._currentAccountId = null;
        requestAnimationFrame(() => {
            const input = this.template.querySelector('.search-input');
            if (input) {
                input.focus();
            }
        });
        this.dispatchEvent(new CustomEvent('accountcleared'));
    }

    handleAddNew() {
        const parsedName = this.parseSearchText(this.searchValue.trim());
        this.activeIndex = -1;
        this.addNewHasFocus = false;
        this.currentStep = STEP_ACCOUNT_CREATION;
        this._initialFormData = {
            searchText: this.searchValue.trim(),
            accountName: parsedName.accountName,
            firstName: parsedName.firstName,
            lastName: parsedName.lastName,
        };
    }

    handleAccountFormCancel() {
        this.currentStep = STEP_ACCOUNT_SEARCH;
        this._initialFormData = null;
    }

    handleAccountCreated(event) {
        const { accountId, parsedPolicyData, hasDocumentParsed } = event.detail;
        this._parsedPolicyData = parsedPolicyData || null;
        const shouldAutoOpenModal = hasDocumentParsed === true;
        this.loadAccountById(accountId).then(() => {
            this._initialFormData = null;
            this.dispatchEvent(
                new CustomEvent('accountcreated', {
                    detail: event.detail,
                })
            );

            this.currentStep = STEP_ACCOUNT_SEARCH;
            this._queuePolicyRecommendationsRefresh();

            // Auto-open policy modal after a brief delay so the
            // opportunity section renders with the selected account
            if (shouldAutoOpenModal) {
                // eslint-disable-next-line @lwc/lwc/no-async-operation
                setTimeout(() => {
                    this.showPolicyModal = true;
                }, 3000);
            }
        });
    }

    // Data Loading Methods
    async performSearch(append = false) {
        try {
            const searchTerm = this.searchValue;
            const offset = append ? this._currentOffset : 0;
            const results = await searchAccounts({
                searchTerm: searchTerm,
                offset: offset,
            });
            const transformedResults = results.map((account, index) =>
                this.transformAccountForDisplay(
                    account,
                    index + (append ? this._currentOffset : 0)
                )
            );
            if (append) {
                this.accounts = [...this.accounts, ...transformedResults];
                this._currentOffset += results.length;
            } else {
                this.accounts = transformedResults;
                this._currentSearchTerm = searchTerm;
                this._currentOffset = results.length;
            }
            this._hasMoreData = results.length === PAGE_SIZE;
            this.activeIndex = -1;
            this.addNewHasFocus = false;
            this._hasSearched = true;
        } catch (error) {
            this.handleError(error, 'Error searching accounts');
            if (!append) {
                this.accounts = [];
            }
        } finally {
            this.isSearching = false;
            this.isLoadingMore = false;
        }
    }

    async loadMoreResults() {
        if (
            this.isLoadingMore ||
            !this._hasMoreData ||
            !this._currentSearchTerm
        ) {
            return;
        }
        if (this.searchValue !== this._currentSearchTerm) {
            return;
        }
        this.isLoadingMore = true;
        // Scroll loading spinner into view
        requestAnimationFrame(() => {
            const loadingEl = this.template.querySelector(
                '.loading-more-container'
            );
            if (loadingEl) {
                loadingEl.scrollIntoView({
                    behavior: 'smooth',
                    block: 'nearest',
                });
            }
        });
        try {
            await this.performSearch(true);
        } catch (error) {
            this.isLoadingMore = false;
            this.handleError(error, 'Error loading more accounts');
        }
    }

    async loadAccountById(accountId) {
        try {
            const account = await getAccountById({ accountId });
            if (account) {
                this.selectAccount(account);
            }
        } catch (error) {
            // Silently handle - account may not exist or user lacks access
        }
    }

    // Footer Handlers
    /** Returns to account search from the account-selected step (footer Back). */
    handleAccountSelectedBack() {
        this.clearSelection();
    }

    handleSaveAndExit() {
        this.resetState();
    }

    handleChildSaveAndExit() {
        this.resetState();
    }

    handleContinue() {
        if (this.isContinueDisabled) return;
        this.currentStep = STEP_ACCOUNT_ACTION;
    }

    handleAddNewLob() {
        this.showPolicyModal = true;
    }

    handleClosePolicyModal() {
        this.showPolicyModal = false;
        this.showPolicySaveSpinner = false;
        this.policySaveSpinnerMessage = '';
        this._parsedPolicyData = null;
    }

    handlePolicySaveStart() {
        this.policySaveSpinnerMessage = 'Hold on tight, policy is being added';
        this.showPolicySaveSpinner = true;
    }

    handlePolicySaveError() {
        this.showPolicySaveSpinner = false;
        this.policySaveSpinnerMessage = '';
    }

    handleSaveNewPolicy() {
        this.showPolicySaveSpinner = false;
        this.policySaveSpinnerMessage = '';
        this.showPolicyModal = false;
        if (this._wiredPoliciesResult) {
            refreshApex(this._wiredPoliciesResult);
        }
        /* First recommendations call may return empty (or section was hidden); after first LOB exists, show section and reload */
        this._restoreSuggestedLobsSectionAndRefresh();
    }

    /** Show full-page loading overlay when "Add X Policy" is clicked from Suggested LOBs. */
    handleLobAddStart(event) {
        const product = event.detail?.product || 'policy';
        const name =
            typeof product === 'string'
                ? product.charAt(0).toUpperCase() + product.slice(1)
                : 'Policy';
        this.policySaveSpinnerMessage = `Adding ${name} policy…`;
        this.showPolicySaveSpinner = true;
    }

    /** Hide full-page loading overlay when add completes (success or error). */
    handleLobAddComplete() {
        this.showPolicySaveSpinner = false;
        this.policySaveSpinnerMessage = '';
    }

    /** Suggested LOBs: hide entire section when no recommendations (consistent with Policy page). */
    handleSuggestedLobsChanged(event) {
        this._hasSuggestedLobs = event.detail.hasRecommendations === true;
    }

    /**
     * Re-show Suggested LOBs if it was hidden after an empty first load, then refresh recommendations (next paint).
     */
    _restoreSuggestedLobsSectionAndRefresh() {
        this._hasSuggestedLobs = true;
        this._queuePolicyRecommendationsRefresh();
    }

    /**
     * Runs after the recommendations component is in the DOM (handles unmount when section was hidden).
     */
    _queuePolicyRecommendationsRefresh() {
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        Promise.resolve().then(() => {
            requestAnimationFrame(() => {
                const el = this.template.querySelector(
                    'c-ri_-policy-recommendations'
                );
                if (el && typeof el.refresh === 'function') {
                    el.refresh();
                }
            });
        });
    }

    /** When a recommended LOB is added from Suggested LOBs (no redirect); refresh Opportunity Information. */
    handleLobAdded() {
        if (this._wiredPoliciesResult) {
            refreshApex(this._wiredPoliciesResult);
        }
        this._queuePolicyRecommendationsRefresh();
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: 'Policy added to opportunity.',
                variant: 'success',
            })
        );
    }

    handleSaveWonPolicy(event) {
        this.showPolicySaveSpinner = false;
        this.policySaveSpinnerMessage = '';
        this.showPolicyModal = false;
        this.openSubmissionPolicyId = event.detail?.wonPolicyId || null;
        this.currentStep = STEP_ACCOUNT_ACTION;
    }

    // Policy Processing
    _processPolicies(policies) {
        if (policies && policies.length > 0) {
            this._accountHasPolicies = true;
            const sorted = [...policies].sort((a, b) => {
                const dateA = new Date(
                    a.VRNA__Effective_Date__c || a.CreatedDate
                );
                const dateB = new Date(
                    b.VRNA__Effective_Date__c || b.CreatedDate
                );
                return dateA - dateB;
            });
            this._anchorPolicyId = sorted[0].Id;
            this._accountPolicies = sorted.map((policy) => {
                const policyType = policy.VRNA__Policy_Type__c || '';
                const department = policy.VRNA__Department__c || '';
                const packageType = policy.VRNA__Package_Type__c || '';
                const isPackageParent = packageType === 'Package Parent';
                const effectiveDate = this.formatPolicyDate(
                    policy.VRNA__Effective_Date__c
                );
                const status = policy.VRNA__Status__c || '';
                const isFromRecommended =
                    (policy.Creation_Source__c || '') === 'Cross-sell';
                const statusColor =
                    STATUS_COLORS[status] || DEFAULT_STATUS_COLOR;
                const isEligiblePolicyType =
                    policyType === 'Personal Auto' ||
                    policyType === 'Homeowners' ||
                    department === 'Trucking';
                const isEligibleStatus =
                    status === 'Quoting' || status === 'Pre-Qualification';
                const isEligibleForIntakeForm =
                    isEligiblePolicyType && isEligibleStatus;
                return {
                    id: policy.Id,
                    policyName: isPackageParent
                        ? `${policyType || policy.Name || 'Unknown Policy'}`
                        : policyType || policy.Name || 'Unknown Policy',
                    policyType,
                    iconName: POLICY_TYPE_TO_ICON_NAME[policyType] || 'document',
                    policyMeta: `Effective Date: ${effectiveDate}`,
                    status,
                    hasStatus: !!status,
                    statusStyle: `background-color: ${statusColor.bg}; color: ${statusColor.text}`,
                    identifierTag: policy.Policy_Identifier_Tag__c || '',
                    isFromRecommended,
                    isEligibleForIntakeForm,
                    intakeFormSent: false,
                    isPackageParent,
                    childLobLabel: '',
                };
            });
            this._loadChildLobLabels();
            this._checkOutreachStatuses();
        } else {
            this._accountHasPolicies = false;
            this._anchorPolicyId = null;
            this._accountPolicies = [];
        }
    }

    async _loadChildLobLabels() {
        const packageParents = this._accountPolicies.filter(
            (p) => p.isPackageParent
        );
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
                const lobNames = children
                    .map((c) => c.policyCoverageType || '')
                    .filter(Boolean);
                lobMap.set(id, lobNames.join(', '));
            }
        }
        if (lobMap.size > 0) {
            this._accountPolicies = this._accountPolicies.map((p) => {
                if (lobMap.has(p.id)) {
                    const label = lobMap.get(p.id);
                    return {
                        ...p,
                        childLobLabel: label,
                        policyName: `${p.policyType || 'Package'} (${label})`,
                    };
                }
                return p;
            });
        }
    }

    async _checkOutreachStatuses() {
        const eligible = this._accountPolicies.filter(
            (p) => p.isEligibleForIntakeForm
        );
        if (eligible.length === 0) return;
        const results = await Promise.all(
            eligible.map((p) =>
                getOutreachesForPolicy({ policyId: p.id })
                    .then((outreaches) => ({ id: p.id, outreaches }))
                    .catch(() => ({ id: p.id, outreaches: [] }))
            )
        );
        const sentMap = new Map();
        for (const { id, outreaches } of results) {
            if (Array.isArray(outreaches) && outreaches.length > 0) {
                const latest = outreaches[0];
                const outreachStatus = (latest.status || '').toUpperCase();
                sentMap.set(id, outreachStatus !== 'ERROR');
            }
        }
        if (sentMap.size > 0) {
            this._accountPolicies = this._accountPolicies.map((p) =>
                sentMap.has(p.id)
                    ? { ...p, intakeFormSent: sentMap.get(p.id) }
                    : p
            );
        }
    }

    getPolicyIcon(policyType) {
        const icons = {
            Homeowners: 'custom:custom25',
            'Personal Auto': 'custom:custom32',
            'Commercial Auto': 'custom:custom32',
            Umbrella: 'standard:shield',
            'Personal Umbrella': 'standard:shield',
            Commercial: 'standard:business_hours',
        };
        if (!policyType) return 'standard:policy';
        for (const [key, icon] of Object.entries(icons)) {
            if (policyType.toLowerCase().includes(key.toLowerCase())) {
                return icon;
            }
        }
        return 'standard:policy';
    }

    formatPolicyDate(dateValue) {
        if (!dateValue) return '-';
        try {
            return new Date(dateValue).toLocaleDateString('en-US', {
                month: '2-digit',
                day: '2-digit',
                year: 'numeric',
            });
        } catch (e) {
            return dateValue;
        }
    }

    // Utility Methods
    transformAccountForDisplay(account, index) {
        return {
            ...account,
            index: index,
            itemClass: this.getItemClass(index === this.activeIndex),
            hasPhoneOrEmail: !!(account.phone || account.email),
            formattedPhone: this.formatPhoneNumber(account.phone),
        };
    }

    getItemClass(isActive) {
        return `dropdown-item account-item${isActive ? ' is-focused' : ''}`;
    }

    updateActiveStates() {
        this.accounts = this.accounts.map((account, index) => ({
            ...account,
            itemClass: this.getItemClass(index === this.activeIndex),
        }));
        this.addNewHasFocus =
            this.showAddNewOption && this.activeIndex === this.accounts.length;
    }

    scrollActiveItemIntoView() {
        requestAnimationFrame(() => {
            const dropdown = this.template.querySelector('.dropdown-container');
            if (!dropdown) {
                return;
            }
            const items = dropdown.querySelectorAll('.dropdown-item');
            if (this.activeIndex >= 0 && this.activeIndex < items.length) {
                const activeItem = items[this.activeIndex];
                if (activeItem) {
                    activeItem.scrollIntoView({
                        block: 'nearest',
                        behavior: 'smooth',
                    });
                }
            }
        });
    }

    parseSearchText(text) {
        const trimmedText = text.trim();
        const titleCaseText = this.toTitleCase(trimmedText);
        const spaceIndex = trimmedText.indexOf(' ');
        if (spaceIndex > 0) {
            return {
                accountName: titleCaseText,
                firstName: this.toTitleCase(
                    trimmedText.substring(0, spaceIndex)
                ),
                lastName: this.toTitleCase(
                    trimmedText.substring(spaceIndex + 1)
                ),
            };
        }
        return {
            accountName: titleCaseText,
            firstName: titleCaseText,
            lastName: '',
        };
    }

    toTitleCase(str) {
        if (!str) {
            return '';
        }
        return str
            .toLowerCase()
            .split(' ')
            .map((word) => word.charAt(0).toUpperCase() + word.slice(1))
            .join(' ');
    }

    formatPhoneNumber(phone) {
        if (!phone) {
            return '';
        }
        //Remove all non-digit characters
        const digits = phone.replace(/\D/g, '');
        // format as (XXX) XXX-XXXX
        if (digits.length >= 10) {
            const areaCode = digits.substring(0, 3);
            const middle = digits.substring(3, 7);
            const last = digits.substring(7, 10);
            return `(${areaCode}) ${middle} ${last}`;
        }
        // Return original if not enough digits
        return phone;
    }

    resetState() {
        this.currentStep = STEP_ACCOUNT_SEARCH;
        this.accounts = [...(this.recentAccounts || [])];
        this.searchValue = '';
        this.selectedAccount = null;
        this.errorMessage = '';
        this.isSearching = false;
        this.isLoadingMore = false;
        this.activeIndex = -1;
        this.addNewHasFocus = false;
        this._recordId = '';
        this._hasSearched = false;
        this._isSelecting = false;
        this._currentOffset = 0;
        this._hasMoreData = false;
        this._currentSearchTerm = '';
        this._initialFormData = null;
        this._accountHasPolicies = false;
        this._anchorPolicyId = null;
        this._isCheckingPolicies = false;
        this._accountPolicies = [];
        this.showPolicyModal = false;
        this.openSubmissionPolicyId = null;
        this.showPolicySaveSpinner = false;
        this.policySaveSpinnerMessage = '';
        this._currentAccountId = null;
        this._wiredPoliciesResult = null;
        this.isCallModalOpen = false;
        this.isEmailModalOpen = false;
        this.isIntakeFormModalOpen = false;
        this.intakeFormPolicyId = null;
    }

    handleError(error, contextMessage) {
        const errorMessage =
            error?.body?.message || error?.message || 'Unknown error';
        this.errorMessage = `${contextMessage}: ${errorMessage}`;
        // eslint-disable-next-line no-console
        console.error(contextMessage, {
            message: errorMessage,
            body: error?.body,
            stack: error?.stack,
        });
    }

    clearDebounceTimer() {
        if (this._debounceTimer) {
            clearTimeout(this._debounceTimer);
            this._debounceTimer = null;
        }
    }

    clearAllTimers() {
        this.clearDebounceTimer();
    }
}
