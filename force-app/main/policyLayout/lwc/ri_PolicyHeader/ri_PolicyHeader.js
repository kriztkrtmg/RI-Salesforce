import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue, updateRecord, deleteRecord } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import { encodeDefaultFieldValues } from 'lightning/pageReferenceUtils';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import CHANGE_REQUEST_OBJECT from '@salesforce/schema/VRNA__Change_Request_Endorsement__c';
import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import POLICY_RECORD_TYPE_ID_FIELD from '@salesforce/schema/VRNA__Policy__c.RecordTypeId';
import getRawPolicies from '@salesforce/apex/RI_LinkedPolicySummaryController.getRawPolicies';
import checkPolicyAndRedirect from '@salesforce/apex/RI_Policy_Check_Duplicate_Renewal.checkPolicyAndRedirect';
import markAsLost from '@salesforce/apex/RI_PolicyPipelineExtractor.markAsLost';
import updateXDate from '@salesforce/apex/RI_PolicyPipelineExtractor.updateXDate';
// import syncQuoteRushLeadInfo from '@salesforce/apex/RI_QuoteRushController.syncQuoteRushLeadInfo';
import getActionsForPolicy from '@salesforce/apex/RI_PolicyActionConfigController.getActionsForPolicy';
import getOutreachesForPolicy from '@salesforce/apex/RI_OutreachFormService.getOutreachesForPolicy';
import updateFollowUp from '@salesforce/apex/RI_PolicyPipelineExtractor.updateFollowUp';
// import hasQuoterushVisibility from '@salesforce/customPermission/RNG_Quoterush_Visibility';
// import hasChangeRecordTypePermission from '@salesforce/customPermission/RNG_Change_Record_Type';
// import hasDeleteButtonPermission from '@salesforce/customPermission/RNG_Delete_Button_Visibility';
// import hasInsertBillingPermission from '@salesforce/customPermission/RNG_Insert_Billing_Permission';
// import hasEditComplianceTaskPermission from '@salesforce/customPermission/RNG_Edit_Compliance_Task_Permission_Set';
// import hasBypassObjectValidationRules from '@salesforce/customPermission/Bypass_Object_Validation_Rules';
import { getCancellationText, formatDate } from 'c/policyUtils';

// Policy fields
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import EFFECTIVE_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Effective_Date__c';
import ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';
import INITIAL_PREMIUM_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Premium_Amount__c';
import POLICY_ISSUING_STATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.Name';
import EXPIRATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';
import BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import BILLING_FREQUENCY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Frequency__c';
import NEXT_X_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Next_X_Date__c';
import TARGET_PREMIUM_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Target_Premium__c';
import CANCELLATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Cancellation_Date__c';
import QUOTERUSH_LEADID_FIELD from '@salesforce/schema/VRNA__Policy__c.QuoteRush_LeadId__c';

// ==================== CONSTANTS ====================
const POLICY_FIELDS = [
    POLICY_TYPE_FIELD,
    STATUS_FIELD,
    EFFECTIVE_DATE_FIELD,
    ACCOUNT_FIELD,
    INITIAL_PREMIUM_FIELD,
    POLICY_ISSUING_STATE_FIELD,
    DEPARTMENT_FIELD,
    NAME_FIELD,
    EXPIRATION_DATE_FIELD,
    'VRNA__Policy__c.VRNA__Account__r.Name',
    'VRNA__Policy__c.VRNA__Account__r.Owner.Name',
    'VRNA__Policy__c.VRNA__Account__r.VRNA__Date_First_Policy_Written__c',
    'VRNA__Policy__c.VRNA__Account__r.Customer_Tier__c',
    'VRNA__Policy__c.VRNA__Account__r.VRNA__Referral_Source__c',
    'VRNA__Policy__c.VRNA__Account__r.Partner__c',
    'VRNA__Policy__c.VRNA__Account__r.Partner__r.Name',
    'VRNA__Policy__c.VRNA__Account__r.Customer_Name__c',
    'VRNA__Policy__c.VRNA__Account__r.Customer_Name__r.Name',
    'VRNA__Policy__c.VRNA__Account__r.RecordType.Name',
    'VRNA__Policy__c.VRNA__Account__r.CreatedDate',
    'VRNA__Policy__c.RecordType.Name',
    'VRNA__Policy__c.RecordType.DeveloperName',
    'VRNA__Policy__c.Risk_Address__Street__s',
    BILLING_TYPE_FIELD,
    BILLING_FREQUENCY_FIELD,
    'VRNA__Policy__c.Active_Policy__c',
    'VRNA__Policy__c.Is_Claimable__c',
    'VRNA__Policy__c.Is_Policy_Claimed__c',
    'VRNA__Policy__c.VRNA__Superseded_By__c',
    'VRNA__Policy__c.VRNA__Superseded_By__r.Policy_Follow_Up_Date__c',
    'VRNA__Policy__c.VRNA__Superseded_By__r.Policy_Follow_Up_Reason__c',
    'VRNA__Policy__c.VRNA__Superseded_By__r.VRNA__Effective_Date__c',
    'VRNA__Policy__c.VRNA__Billing_Company__c',
    'VRNA__Policy__c.VRNA__Billing_Company__r.Name',
    'VRNA__Policy__c.VRNA__Billing_Company__r.Carrier_Portal_URL__c',
    NEXT_X_DATE_FIELD,
    TARGET_PREMIUM_FIELD,
    CANCELLATION_DATE_FIELD,
    QUOTERUSH_LEADID_FIELD,
    'VRNA__Policy__c.VRNA__Annualized_Premium__c',
    'VRNA__Policy__c.Policy_Follow_Up_Date__c',
    'VRNA__Policy__c.Policy_Follow_Up_Reason__c',
    'VRNA__Policy__c.Policy_Follow_Up_Notes__c',
    'VRNA__Policy__c.VRNA__Prior_Expired_Policy__c',
    'VRNA__Policy__c.VRNA__Prior_Expired_Policy__r.VRNA__Status__c',
    'VRNA__Policy__c.VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c',
    'VRNA__Policy__c.VRNA__LOBs_Parent_Policy__c',
    'VRNA__Policy__c.Payment_Type__c',
    'VRNA__Policy__c.Has_Winback_Prospect__c'
];

// Status constants for button visibility
const STATUS = {
    PRE_QUAL: 'Pre-Qualification',
    QUOTING: 'Quoting',
    SUBMISSION: 'Submission to Carrier(s)',
    PROPOSAL: 'Proposal',
    PENDING: 'Pending',
    NOT_WRITTEN: 'Not Written (Not Sold)',
    WRITTEN_SOLD: 'Written (Sold)',
    NEW: 'New',
    RENEWAL: 'Renewal',
    REWRITTEN: 'Rewritten',
    EXPIRED: 'Expired',
    CANCELLED: 'Cancelled',
    FLAT_CANCELLED: 'Flat Cancelled',
    PENDING_CANCELLATION: 'Pending Cancellation',
    NON_RENEWED: 'Non-Renewed',
    RENEWAL_PREP: 'Renewal Prep',
    POLICY_REVIEW: 'Policy Review',
    AOR_PROSPECT: 'AOR Prospect'
};

// Status groupings for common checks
// const PROSPECTIVE_QUOTING_STATUSES = [STATUS.PRE_QUAL, STATUS.QUOTING, STATUS.SUBMISSION, STATUS.PROPOSAL];
// const PROSPECTIVE_WON_LOST_STATUSES = [STATUS.PRE_QUAL, STATUS.QUOTING, STATUS.SUBMISSION, STATUS.PROPOSAL, STATUS.PENDING];
// const REMARKET_WON_LOST_STATUSES = [STATUS.RENEWAL_PREP, STATUS.POLICY_REVIEW, STATUS.QUOTING, STATUS.SUBMISSION, STATUS.PROPOSAL, STATUS.PENDING];
// const REMARKET_QUOTING_STATUSES = [STATUS.RENEWAL_PREP, STATUS.POLICY_REVIEW, STATUS.QUOTING, STATUS.SUBMISSION, STATUS.PROPOSAL];
const CANCELLATION_STATUSES = [STATUS.CANCELLED, STATUS.FLAT_CANCELLED, STATUS.PENDING_CANCELLATION];
const VALID_ACTIVE_STATUSES = new Set([STATUS.NEW, STATUS.RENEWAL, STATUS.REWRITTEN, STATUS.PENDING_CANCELLATION, STATUS.NON_RENEWED]);

// Status badge styling map
const STATUS_BADGE_MAP = {
    'Active': { label: 'Active', bgColor: '#D4FAD4', textColor: '#0A5E0E' },
    'Expiring': { label: 'Expiring', bgColor: '#F9E4D2', textColor: '#9A0A0D' },
    'Expired': { label: 'Expired', bgColor: '#E8E8E8', textColor: '#706E6B' },
    'Cancelled': { label: 'Cancelled', bgColor: '#E8E8E8', textColor: '#706E6B' },
    'Flat Cancelled': { label: 'Flat Cancelled', bgColor: '#E8E8E8', textColor: '#706E6B' },
    'Pending Cancellation': { label: 'Pending Cancellation', bgColor: '#E8E8E8', textColor: '#706E6B' },
    'Non-Renewed': { label: 'Non-Renewed', bgColor: '#F8D7DA', textColor: '#721C24' },
    'Pre-Qualification': { label: 'Pre-Qualification', bgColor: '#F9E4D2', textColor: '#9A0A0D' },
    'Quoting': { label: 'Quoting', bgColor: '#FCF2CF', textColor: '#914123' },
    'Proposal': { label: 'Proposal', bgColor: '#FCF2CF', textColor: '#914123' },
    'Pending': { label: 'Pending', bgColor: '#FCF2CF', textColor: '#914123' },
    'New': { label: 'New', bgColor: '#FFF4E5', textColor: '#E65100' }
};

const DEFAULT_STATUS_BADGE = { label: '', bgColor: '#F5F7FC', textColor: '#191919' };
const MS_PER_DAY = 1000 * 60 * 60 * 24;
/** Must match ri_PolicyRecommendations OPEN_QUOTING_SESSION_KEY */
const OPEN_QUOTING_SESSION_KEY = 'VRNA_crossSellOpenQuotingPolicyId';

export default class RiPolicyHeader extends NavigationMixin(LightningElement) {
    @api recordId;
    @api isDashboardView = false;

    // State variables
    policyRecord;
    error;
    accountPolicies = [];
    categorizedPolicies = [];
    categorizedOpportunities = [];
    accountId;
    wiredPolicyResult;
    wiredPoliciesResult;
    _hasRefreshed = false;
    _previousRecordId = null;
    _previousAccountId = null;
    _pageRef = null;
    _openQuotingFromStateDone = false;

    // UI State
    isDropdownOpen = false;
    isPolicyDropdownOpen = false;

    // Modal States
    isCallModalOpen = false;
    isEmailModalOpen = false;
    isExploreMarketsModalOpen = false;
    isRatingMasterFlowOpen = false;
    ratingMasterPolicyIds = [];
    isSendProposalModalOpen = false;
    isMarkAsLostModalOpen = false;
    isMarkAsLostLoading = false;
    isSubmitPolicyModalOpen = false;
    isRenewPolicyModalOpen = false;
    isRenewalPrepFormModalOpen = false;
    isReviewRenewalMode = false;
    isRequestDocumentModalOpen = false;
    isSetXDateModalOpen = false;
    isSetXDateLoading = false;
    nextXDateValue = null;
    isChangeRecordTypeModalOpen = false;
    isChangeRecordTypeLoading = false;
    selectedRecordTypeId = null;
    policyRecordTypes = [];
    isQuoteAssistModalOpen = false;
    isAddOpportunityModalOpen = false;
    addOpportunityFlowInputVariables = [];
    isUpdateFollowUpModalOpen = false;
    followUpLoading = false;
    isEsignModalOpen = false;
    isWaiverModalOpen = false;
    isMortgageEmailModalOpen = false;
    isSendOutreachModalOpen = false;

    changeRequestRecordTypeIds = { pl: null, cl: null };

    // Dynamic Actions (all 3 sections driven by Custom Metadata)
    dynamicPrimaryActions = [];
    dynamicSecondaryActions = [];
    moreActions = [];
    _wiredOutreachesResult = null;
    _outreachesForPolicy = [];
    actionsLoading = false;
    moreActionsLoading = false;
    moreActionsError = null;

    // ==================== WIRE ADAPTERS ====================
    @wire(getRecord, { recordId: '$recordId', fields: POLICY_FIELDS })
    wiredPolicy(result) {
        this.wiredPolicyResult = result;
        const { error, data } = result;
        if (data) {
            // Check if this is a fresh load (no previous recordId or recordId changed)
            const isNewRecord = !this._previousRecordId || this._previousRecordId !== this.recordId;
            
            this.policyRecord = data;
            this.error = undefined;
            const newAccountId = getFieldValue(this.policyRecord, ACCOUNT_FIELD);
            const accountIdChanged = this.accountId !== newAccountId;
            this.accountId = newAccountId;

            // Load dynamic More Actions configuration
            this.loadMoreActions();
            
            // Refresh data on initial load or when recordId changes to ensure fresh data
            if (isNewRecord && !this._hasRefreshed) {
                this._previousRecordId = this.recordId;
                this._hasRefreshed = true;
                // Small delay to ensure all wire adapters are ready
                setTimeout(() => {
                    this.refreshData();
                }, 150);
            } else if (accountIdChanged) {
                // If accountId changed, refresh account policies to update account value
                this._previousAccountId = this.accountId;
                setTimeout(() => {
                    this.refreshAccountPolicies();
                }, 100);
            }
        } else if (error) {
            this.error = error;
            this.policyRecord = undefined;
            this.accountId = undefined;
        }
    }

    @wire(getOutreachesForPolicy, { policyId: '$recordId' })
    wiredOutreaches(result) {
        this._wiredOutreachesResult = result;
        const { data } = result;
        this._outreachesForPolicy = Array.isArray(data) ? data : [];
    }

    @wire(getRawPolicies, { accountId: '$accountId' })
    wiredPolicies(result) {
        this.wiredPoliciesResult = result;
        const { error, data } = result;
        if (data) {
            const categorized = this.categorizePolicies(data || []);
            this.accountPolicies = data;
            this.categorizedPolicies = categorized.policies || [];
            this.categorizedOpportunities = categorized.opportunities || [];
            
            // Refresh account policies when accountId changes to ensure fresh account value
            if (this.accountId && this._previousAccountId !== this.accountId) {
                this._previousAccountId = this.accountId;
                // Small delay to ensure refresh happens after data is set
                setTimeout(() => {
                    this.refreshAccountPolicies();
                }, 100);
            }
        } else if (error) {
            console.error('Error fetching policies', error);
            this.accountPolicies = [];
            this.categorizedPolicies = [];
            this.categorizedOpportunities = [];
        }
    }

    @wire(getObjectInfo, { objectApiName: CHANGE_REQUEST_OBJECT })
    wiredChangeRequestObjectInfo({ error, data }) {
        if (data) {
            const recordTypes = data.recordTypeInfos;
            for (const recordTypeId in recordTypes) {
                const recordType = recordTypes[recordTypeId];
                const name = recordType.name || '';
                if (name.includes('PL')) {
                    this.changeRequestRecordTypeIds.pl = recordTypeId;
                } else if (name.includes('CL')) {
                    this.changeRequestRecordTypeIds.cl = recordTypeId;
                }
            }
        } else if (error) {
            console.error('Error loading Change Request object info:', error);
        }
    }

    @wire(getObjectInfo, { objectApiName: POLICY_OBJECT })
    wiredPolicyObjectInfo({ error, data }) {
        if (data) {
            const recordTypes = data.recordTypeInfos;
            const availableTypes = [];
            for (const recordTypeId in recordTypes) {
                const recordType = recordTypes[recordTypeId];
                // Exclude Master record type and only include available record types
                if (recordType.available && !recordType.master) {
                    availableTypes.push({
                        label: recordType.name,
                        value: recordTypeId
                    });
                }
            }
            // Sort alphabetically by label for consistent display
            this.policyRecordTypes = availableTypes.sort((a, b) => a.label.localeCompare(b.label));
        } else if (error) {
            console.error('Error loading Policy object info:', error);
            this.policyRecordTypes = [];
        }
    }

    @wire(CurrentPageReference)
    wiredPageRef({ data }) {
        this._pageRef = data;
        this._maybeOpenQuotingFromState();
    }

    // ==================== LIFECYCLE HOOKS ====================
    connectedCallback() {
        this._boundHandleOutsideClick = this.handleOutsideClick.bind(this);
        this._boundHandleScroll = this.handleScroll.bind(this);
        document.addEventListener('click', this._boundHandleOutsideClick);
        window.addEventListener('scroll', this._boundHandleScroll, true);
    }

    renderedCallback() {
        // Track recordId changes to reset refresh flag and open-quoting state
        if (this.recordId && this._previousRecordId !== this.recordId) {
            this._previousRecordId = this.recordId;
            this._hasRefreshed = false;
            this._openQuotingFromStateDone = false;
        }
        this._maybeOpenQuotingFromState();
    }

    /**
     * When URL state has openQuoting=1 (e.g. from cross-sell Start Quoting), open Explore Markets
     * modal and auto-launch the quoting tool on the new policy page.
     * Navigate state is often missing on standard__recordPage; cross-sell also sets sessionStorage.
     */
    _maybeOpenQuotingFromState() {
        if (!this.recordId || this._openQuotingFromStateDone) return;
        let openQuoting = false;
        let openMarketplaceOnly = false; // cross-sell: show Marketplace only, don't auto-open Quote on Salesforce
        const state = this._pageRef?.state || {};
        // State may be namespaced (e.g. c__openQuoting) when passed via URL
        openQuoting =
            state.openQuoting === '1' ||
            state.openQuoting === true ||
            state.c__openQuoting === '1' ||
            state.c__openQuoting === true;
        // Navigate state is often missing on standard__recordPage; cross-sell sets sessionStorage
        if (!openQuoting) {
            try {
                const pendingId = sessionStorage.getItem(OPEN_QUOTING_SESSION_KEY);
                if (pendingId && pendingId === this.recordId) {
                    openQuoting = true;
                    openMarketplaceOnly = true; // from cross-sell: open Marketplace to choose route (Quote Rush, etc.)
                    sessionStorage.removeItem(OPEN_QUOTING_SESSION_KEY);
                }
            } catch (e) {
                /* ignore */
            }
        }
        if (!openQuoting) return;
        this._openQuotingFromStateDone = true;
        // Defer so Explore Markets modal and market access are rendered
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => this._handleAthenaStartQuoting({ openMarketplaceOnly }), 800);
    }

    /**
     * Opens Explore Markets modal. If openMarketplaceOnly is false, also auto-launches the quoting tool
     * (Quote on Salesforce / address screen). For cross-sell (openMarketplaceOnly true), user stays on
     * Marketplace to choose route (Quote on Salesforce, Quote via Quote Rush, etc.).
     */
    _handleAthenaStartQuoting(payload = {}) {
        this.isExploreMarketsModalOpen = true;
        if (payload.openMarketplaceOnly) return; // cross-sell: only show Marketplace, don't auto-open quoting tool
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            try {
                const marketAccess = this.template.querySelector('c-ri-_-policy-pipeline-market-access');
                if (marketAccess && typeof marketAccess.autoLaunchQuotingTool === 'function') {
                    marketAccess.autoLaunchQuotingTool();
                }
            } catch (err) {
                /* Modal is open — user can click "Quote on Salesforce" manually */
            }
        }, 600);
    }

    async refreshData() {
        // Refresh policy record and related data to ensure fresh data on page load/refresh
        const refreshPromises = [];

        if (this.wiredPolicyResult) {
            refreshPromises.push(refreshApex(this.wiredPolicyResult).catch(error => {
                console.error('Error refreshing policy data:', error);
            }));
        }

        if (this.wiredPoliciesResult) {
            refreshPromises.push(refreshApex(this.wiredPoliciesResult).catch(error => {
                console.error('Error refreshing account policies data:', error);
            }));
        }

        // Wait for all refreshes to complete
        await Promise.all(refreshPromises);
    }

    /**
     * Call after any action that modifies the policy.
     * Refreshes local wire data and notifies parent components (e.g. pipeline drawer/table).
     */
    async notifyPolicyChanged() {
        await this.refreshData();
        this.dispatchEvent(new CustomEvent('policyupdated', { bubbles: true, composed: true }));
    }

    async refreshAccountPolicies() {
        // Refresh account policies to ensure fresh account value
        if (this.wiredPoliciesResult) {
            try {
                await refreshApex(this.wiredPoliciesResult);
            } catch (error) {
                console.error('Error refreshing account policies:', error);
            }
        }
    }

    disconnectedCallback() {
        if (this._boundHandleOutsideClick) {
            document.removeEventListener('click', this._boundHandleOutsideClick);
        }
        if (this._boundHandleScroll) {
            window.removeEventListener('scroll', this._boundHandleScroll, true);
        }
    }

    // ==================== HELPER METHODS ====================
    categorizePolicies(allPolicies) {
        const policies = [];
        const opportunities = [];

        for (const policy of allPolicies) {
            const recordTypeDevName = policy.RecordType?.DeveloperName || '';
            const originalStatus = policy.VRNA__Status__c || '';

            if (originalStatus === STATUS.AOR_PROSPECT) continue;

            if (this.isWrittenPolicy(policy, recordTypeDevName)) {
                policies.push(policy);
            } else if (this.isProspectiveOpportunity(recordTypeDevName) || this.isRemarketOpportunity(recordTypeDevName)) {
                opportunities.push(policy);
            }
        }

        return { policies, opportunities };
    }

    isWrittenPolicy(policy, recordTypeDevName) {
        if (!recordTypeDevName) return false;
        if (recordTypeDevName.startsWith('Written')) return true;
        if (recordTypeDevName.startsWith('Remarket')) {
            return this.hasWrittenSoldStatus(policy);
        }
        return false;
    }

    hasWrittenSoldStatus(policy) {
        if (!policy.VRNA__Status__c) return false;
        const status = policy.VRNA__Status__c;
        return status === STATUS.NEW || status.includes('Written');
    }

    isProspectiveOpportunity(recordTypeDevName) {
        return recordTypeDevName && recordTypeDevName.startsWith('Prospective');
    }

    isRemarketOpportunity(recordTypeDevName) {
        return recordTypeDevName && recordTypeDevName.startsWith('Remarket');
    }

    isPolicyActiveRealTime(policy) {
        const status = policy.VRNA__Status__c;
        const effectiveDate = policy.VRNA__Effective_Date__c;
        const expirationDate = policy.VRNA__Expiration_Date__c;

        if (!VALID_ACTIVE_STATUSES.has(status)) return false;
        
        // Both dates are required for all statuses
        if (!effectiveDate || !expirationDate) return false;
        
        const today = this.getTodayMidnight();
        const expDate = this.toMidnight(new Date(expirationDate));
        return expDate >= today;
    }

    hasStatus(statuses) {
        return Array.isArray(statuses) && statuses.includes(this.status);
    }

    get meetsBillingConditions() {
        const billingType = getFieldValue(this.policyRecord, BILLING_TYPE_FIELD);
        const billingFrequency = getFieldValue(this.policyRecord, BILLING_FREQUENCY_FIELD);
        return billingType === 'Agency' && billingFrequency === 'Annual';
    }

    // Date helper methods
    getTodayMidnight() {
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        return today;
    }

    toMidnight(date) {
        date.setHours(0, 0, 0, 0);
        return date;
    }

    calculateDaysBetween(date1, date2) {
        if (!date1 || !date2) return null;
        const d1 = this.toMidnight(new Date(date1));
        const d2 = this.toMidnight(new Date(date2));
        return Math.floor((d2 - d1) / MS_PER_DAY);
    }

    isDateInPast(dateString) {
        if (!dateString) return false;
        const date = this.toMidnight(new Date(dateString));
        return date < this.getTodayMidnight();
    }

    isDateToday(dateString) {
        if (!dateString) return false;
        const date = this.toMidnight(new Date(dateString));
        return date.getTime() === this.getTodayMidnight().getTime();
    }

    formatDateWithLabel(dateString, futureLabel, pastLabel) {
        if (!dateString) return '';
        const formattedDate = formatDate(dateString);
        return this.isDateInPast(dateString) ? `${pastLabel} ${formattedDate}` : `${futureLabel} ${formattedDate}`;
    }

    formatFollowUpDateLabel(dateString) {
        if (!dateString) return '';
        if (this.isDateToday(dateString)) return 'Follow Up Today';
        const formattedDate = formatDate(dateString);
        return this.isDateInPast(dateString) ? `Overdue since ${formattedDate}` : `Follow Up on ${formattedDate}`;
    }

    formatDaysWithOverdue(days) {
        if (days === null || days === undefined) return '';
        if (days === 0) return 'Today';
        const absDays = Math.abs(days);
        const dayLabel = absDays === 1 ? 'Day' : 'Days';
        return days < 0 ? `${absDays} ${dayLabel} Overdue` : `${absDays} ${dayLabel}`;
    }

    getAccountValue() {
        if (!this.accountPolicies?.length) return 0;
        let totalPremium = 0;
        for (const policy of this.accountPolicies) {
            if (this.isPolicyActiveRealTime(policy)) {
                totalPremium += policy.VRNA__Initial_Premium_Amount__c || 0;
            }
        }
        return totalPremium;
    }

    formatPremiumDisplay(primary, secondary) {
        const primaryDisplay = primary === 0 ? '-' : `$${primary.toLocaleString()}`;
        const secondaryDisplay = secondary === 0 ? '-' : `$${secondary.toLocaleString()}`;
        return `${primaryDisplay} | ${secondaryDisplay}`;
    }

    getAccountFieldValue(fieldPath) {
        return this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.[fieldPath]?.value;
    }

    getNestedAccountFieldValue(path1, path2) {
        return this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.[path1]?.value?.fields?.[path2]?.value;
    }

    // ==================== CORE GETTERS ====================
    get policyType() {
        const basePolicyType = getFieldValue(this.policyRecord, POLICY_TYPE_FIELD) || '';
        const riskAddressStreet = getFieldValue(this.policyRecord, 'VRNA__Policy__c.Risk_Address__Street__s');
        if (riskAddressStreet?.trim()) {
            return `${basePolicyType} - ${riskAddressStreet.trim()}`;
        }
        return basePolicyType;
    }

    get department() {
        return getFieldValue(this.policyRecord, DEPARTMENT_FIELD);
    }

    get addOpportunityFlowApiName() {
        const accountRecordTypeName = this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.RecordType?.value?.fields?.Name?.value || '';
        return accountRecordTypeName.toLowerCase().includes('business')
            ? 'Veruna_Commercial_Track'
            : 'Veruna_Personal_Track';
    }

    get policyIconName() {
        const dept = this.department;
        if (dept === 'Personal') return 'standard:person_account';
        if (dept === 'Commercial') return 'standard:account';
        if (dept === 'Trucking') return 'custom:custom98';
        return 'standard:custom';
    }

    get status() {
        return getFieldValue(this.policyRecord, STATUS_FIELD) || '';
    }

    get statusTag() {
        return STATUS_BADGE_MAP[this.status] || { ...DEFAULT_STATUS_BADGE, label: this.status };
    }

    get statusBadgeStyle() {
        return `background-color: ${this.statusTag.bgColor}; color: ${this.statusTag.textColor};`;
    }

    get effectiveDate() {
        return formatDate(getFieldValue(this.policyRecord, EFFECTIVE_DATE_FIELD));
    }

    get expirationDate() {
        return formatDate(getFieldValue(this.policyRecord, EXPIRATION_DATE_FIELD));
    }

    get cancellationDate() {
        return formatDate(getFieldValue(this.policyRecord, CANCELLATION_DATE_FIELD));
    }

    get isPolicyExpired() {
        if (!this.isWritten) return false;
        const expirationDate = getFieldValue(this.policyRecord, EXPIRATION_DATE_FIELD);
        if (!expirationDate) return false;
        return this.toMidnight(new Date(expirationDate)) < this.getTodayMidnight();
    }

    get dateLabel() {
        const status = this.status;

        // Cancelled policies - show cancellation date
        if (this.isWritten && CANCELLATION_STATUSES.includes(status)) {
            const cancellationDateValue = getFieldValue(this.policyRecord, CANCELLATION_DATE_FIELD);
            return cancellationDateValue ? getCancellationText(cancellationDateValue) : '';
        }

        // Not Written status - show next x-date
        if ((this.isProspective || this.isRemarket) && status === STATUS.NOT_WRITTEN) {
            const nextXDate = getFieldValue(this.policyRecord, NEXT_X_DATE_FIELD);
            return this.formatFollowUpDateLabel(nextXDate);
        }

        // Written - show expiration
        if (this.isWritten) {
            const expirationDateValue = getFieldValue(this.policyRecord, EXPIRATION_DATE_FIELD);
            if (expirationDateValue) {
                if (this.isDateToday(expirationDateValue)) return 'Expires today';
                if (this.isPolicyExpired) return `Expired on ${this.expirationDate}`;
                return `Expires on ${this.expirationDate}`;
            }
            return '';
        }

        // Others - show effective date
        const effectiveDateValue = getFieldValue(this.policyRecord, EFFECTIVE_DATE_FIELD);
        if (effectiveDateValue) {
            if (this.isDateToday(effectiveDateValue)) return 'Effective today';
            return `Effective from ${this.effectiveDate}`;
        }
        return '';
    }

    // ==================== ACCOUNT GETTERS ====================
    get accountName() {
        return this.getAccountFieldValue('Name') || '';
    }

    get accountOwner() {
        return this.getNestedAccountFieldValue('Owner', 'Name') || '';
    }

    get ownerInitials() {
        if (!this.accountOwner) return '';
        return this.accountOwner.split(' ').map(n => n[0]).join('');
    }

    get tier() {
        return this.getAccountFieldValue('Customer_Tier__c') || '';
    }

    get recordType() {
        return this.policyRecord?.fields?.RecordType?.value?.fields?.Name?.value || '';
    }

    get recordTypeDeveloperName() {
        return this.policyRecord?.fields?.RecordType?.value?.fields?.DeveloperName?.value || '';
    }

    get basePolicyType() {
        return getFieldValue(this.policyRecord, POLICY_TYPE_FIELD) || '';
    }

    get currentRecordTypeId() {
        return this.policyRecord?.fields?.RecordTypeId?.value || null;
    }

    get recordTypeOptions() {
        // Filter out the current record type from the options
        return this.policyRecordTypes.filter(rt => rt.value !== this.currentRecordTypeId);
    }

    get hasRecordTypeOptions() {
        return this.recordTypeOptions.length > 0;
    }

    get leadSource() {
        return this.getAccountFieldValue('VRNA__Referral_Source__c') || '';
    }

    get isReferralPartner() {
        return this.leadSource === 'Referral Partner';
    }

    get partnerName() {
        return this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.Partner__r?.value?.fields?.Name?.value || '';
    }

    get partnerId() {
        return this.getAccountFieldValue('Partner__c');
    }

    get partnerUrl() {
        return this.partnerId ? `/${this.partnerId}` : '#';
    }

    get accountUrl() {
        const accountId = getFieldValue(this.policyRecord, ACCOUNT_FIELD);
        return accountId ? `/${accountId}` : '#';
    }

    get policyUrl() {
        return this.recordId ? `/${this.recordId}` : '#';
    }

    // ==================== RECORD TYPE GETTERS ====================
    get isProspective() {
        return this.recordType?.toLowerCase().includes('prospective') || false;
    }

    get isWritten() {
        return this.recordType?.toLowerCase().includes('written') || false;
    }

    get isRemarket() {
        return this.recordType?.toLowerCase().includes('remarket') || false;
    }

    get isNormalView() {
        return !this.isDashboardView;
    }

    // ==================== CUSTOMER SINCE GETTERS ====================
    get isExistingCustomer() {
        return !!this.getAccountFieldValue('VRNA__Date_First_Policy_Written__c');
    }

    get isSuspectOrProspectAccount() {
        const accountRecordTypeName = this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.RecordType?.value?.fields?.Name?.value || '';
        return accountRecordTypeName === 'Individual Account - Suspect / Prospect' ||
            accountRecordTypeName === 'Business Account - Suspect / Prospect';
    }

    get customerSince() {
        if (!this.isWritten || this.isSuspectOrProspectAccount) return '';
        const firstPolicyDate = this.getAccountFieldValue('VRNA__Date_First_Policy_Written__c');
        return formatDate(firstPolicyDate);
    }

    get customerSinceProspective() {
        if (!this.isProspective) return '';
        const firstPolicyDate = this.getAccountFieldValue('VRNA__Date_First_Policy_Written__c');
        return formatDate(firstPolicyDate);
    }

    get showCustomerSinceProspective() {
        return this.isProspective && !!this.customerSinceProspective;
    }

    get customerSinceRemarket() {
        if (!this.isRemarket || this.isSuspectOrProspectAccount) return '';
        const firstPolicyDate = this.getAccountFieldValue('VRNA__Date_First_Policy_Written__c');
        return formatDate(firstPolicyDate);
    }

    get showCustomerSinceRemarket() {
        // For Remarket: always show customer since (if date exists)
        return this.isRemarket && !!this.customerSinceRemarket;
    }

    // ==================== PROSPECTIVE FIELD GETTERS ====================
    get accountCreationDate() {
        if (!this.isProspective) return '';
        const createdDate = this.getAccountFieldValue('CreatedDate');
        if (!createdDate) return '';
        const dateOnly = createdDate.split('T')[0];
        return formatDate(dateOnly);
    }

    get showAccountCreationDate() {
        // For Prospective: show if not existing customer
        // For non-Not Written: can show alongside Days to Effective
        // For Not Written: can show alongside Days to Next Follow-Up
        if (!this.isProspective) return false;
        return !this.isExistingCustomer;
    }

    get showCustomerSinceInAccountCreationSection() {
        // For Prospective: show if existing customer (has written policy)
        // For non-Not Written: can show alongside Days to Effective
        // For Not Written: can show alongside Days to Next Follow-Up
        if (!this.isProspective) return false;
        return this.isExistingCustomer;
    }

    get daysToEffective() {
        if (!this.isProspective) return null;
        const effectiveDate = getFieldValue(this.policyRecord, EFFECTIVE_DATE_FIELD);
        return effectiveDate ? this.calculateDaysBetween(this.getTodayMidnight(), effectiveDate) : null;
    }

    get showDaysToEffective() {
        // For Prospective (non Not Written status): show if effective date exists
        return this.isProspective && 
            this.status !== STATUS.NOT_WRITTEN &&
            !!getFieldValue(this.policyRecord, EFFECTIVE_DATE_FIELD);
    }

    get formattedDaysToEffective() {
        const days = this.daysToEffective;
        if (days === null || days === undefined) return '';
        const effectiveDate = getFieldValue(this.policyRecord, EFFECTIVE_DATE_FIELD);
        if (effectiveDate && this.isDateToday(effectiveDate)) return 'Today';
        return this.formatDaysWithOverdue(days);
    }

    get targetPremium() {
        if (!this.isProspective && !this.isRemarket) return null;
        return getFieldValue(this.policyRecord, TARGET_PREMIUM_FIELD);
    }

    get accountValue() {
        return this.getAccountValue();
    }

    get targetPremiumDisplay() {
        if (!this.isProspective && !this.isRemarket) return '';
        return this.formatPremiumDisplay(this.targetPremium || 0, this.accountValue || 0);
    }

    get daysToNextFollowUp() {
        if (!(this.isProspective || this.isRemarket) || this.status !== STATUS.NOT_WRITTEN) return null;
        const followUpDate = getFieldValue(this.policyRecord, NEXT_X_DATE_FIELD);
        return followUpDate ? this.calculateDaysBetween(this.getTodayMidnight(), followUpDate) : null;
    }

    get showDaysToNextFollowUp() {
        return (this.isProspective || this.isRemarket) &&
            this.status === STATUS.NOT_WRITTEN &&
            !!getFieldValue(this.policyRecord, NEXT_X_DATE_FIELD);
    }

    get formattedDaysToNextFollowUp() {
        return this.formatDaysWithOverdue(this.daysToNextFollowUp);
    }

    // ==================== REMARKET FIELD GETTERS ====================
    get daysToEffectiveRemarket() {
        if (!this.isRemarket) return null;
        const effectiveDateRemarket = getFieldValue(this.policyRecord, EFFECTIVE_DATE_FIELD);
        return effectiveDateRemarket ? this.calculateDaysBetween(this.getTodayMidnight(), effectiveDateRemarket) : null;
    }

    get showDaysToEffectiveRemarket() {
        // For Remarket (non Not Written status): show if effective date exists
        if (!this.isRemarket) return false;
        if (this.status === STATUS.NOT_WRITTEN) return false;
        return !!getFieldValue(this.policyRecord, EFFECTIVE_DATE_FIELD);
    }

    get formattedDaysToEffectiveRemarket() {
        return this.formatDaysWithOverdue(this.daysToEffectiveRemarket);
    }

    // ==================== WRITTEN FIELD GETTERS ====================
    get daysToExpireWritten() {
        if (!this.isWritten) return null;
        const expirationDate = getFieldValue(this.policyRecord, EXPIRATION_DATE_FIELD);
        return expirationDate ? this.calculateDaysBetween(this.getTodayMidnight(), expirationDate) : null;
    }

    get showDaysToExpireWritten() {
        if (!this.isWritten) return false;
        return !CANCELLATION_STATUSES.includes(this.status) && !!getFieldValue(this.policyRecord, EXPIRATION_DATE_FIELD);
    }

    get formattedDaysToExpireWritten() {
        const days = this.daysToExpireWritten;
        if (days === null || days === undefined) return '';
        return this.isPolicyExpired ? 'Expired' : this.formatDaysWithOverdue(days);
    }

    get expiredTextClass() {
        return this.isPolicyExpired ? 'detail-value expired-text' : 'detail-value';
    }

    get daysToCancel() {
        if (!this.isWritten || this.status !== STATUS.PENDING_CANCELLATION) return null;
        const cancellationDate = getFieldValue(this.policyRecord, CANCELLATION_DATE_FIELD);
        return cancellationDate ? this.calculateDaysBetween(this.getTodayMidnight(), cancellationDate) : null;
    }

    get showDaysToCancel() {
        return this.isWritten && this.status === STATUS.PENDING_CANCELLATION &&
            !!getFieldValue(this.policyRecord, CANCELLATION_DATE_FIELD);
    }

    get formattedDaysToCancel() {
        return this.formatDaysWithOverdue(this.daysToCancel);
    }

    get daysSinceCancellation() {
        if (!this.isWritten) return null;
        if (this.status !== STATUS.CANCELLED && this.status !== STATUS.FLAT_CANCELLED) return null;
        const cancellationDate = getFieldValue(this.policyRecord, CANCELLATION_DATE_FIELD);
        return cancellationDate ? this.calculateDaysBetween(cancellationDate, this.getTodayMidnight()) : null;
    }

    get showDaysSinceCancellation() {
        if (!this.isWritten) return false;
        return (this.status === STATUS.CANCELLED || this.status === STATUS.FLAT_CANCELLED) &&
            !!getFieldValue(this.policyRecord, CANCELLATION_DATE_FIELD);
    }

    get formattedDaysSinceCancellation() {
        return this.formatDaysWithOverdue(this.daysSinceCancellation);
    }

    get initialPremiumAmount() {
        return getFieldValue(this.policyRecord, INITIAL_PREMIUM_FIELD);
    }

    get annualizedPremium() {
        const initialPremium = getFieldValue(this.policyRecord, INITIAL_PREMIUM_FIELD);
        return initialPremium ? `$${initialPremium.toLocaleString()}` : '$0';
    }

    get initialPremiumDisplay() {
        if (!this.isWritten) return this.annualizedPremium;
        return this.formatPremiumDisplay(this.initialPremiumAmount || 0, this.accountValue || 0);
    }

    // ==================== DASHBOARD GETTERS ====================
    get issuingCarrier() {
        return this.policyRecord?.fields?.VRNA__Billing_Company__r?.value?.fields?.Name?.value || '';
    }

    get riskState() {
        return getFieldValue(this.policyRecord, POLICY_ISSUING_STATE_FIELD) || '';
    }

    get formattedEffectiveFrom() {
        return formatDate(getFieldValue(this.policyRecord, EFFECTIVE_DATE_FIELD));
    }

    get policiesCount() {
        if (!this.accountPolicies?.length) return 0;
        return this.accountPolicies.filter(policy =>
            policy.RecordType?.DeveloperName?.startsWith('Written') && this.isPolicyActiveRealTime(policy)
        ).length;
    }

    get opportunitiesCount() {
        if (!this.accountPolicies?.length) return 0;
        return this.accountPolicies.filter(({ RecordType }) =>
            RecordType?.DeveloperName?.startsWith('Prospective') ||
            RecordType?.DeveloperName?.startsWith('Remarket')
        ).length;
    }

    get policiesLabel() {
        return '';
    }

    get policiesDisplayValue() {
        return '';
    }

    get writtenPolicies() {
        return this.accountPolicies
            .filter(policy => policy.RecordType?.Name?.toLowerCase().includes('written'))
            .map(policy => ({ ...policy, url: `/${policy.Id}` }));
    }

    get hasWrittenPolicies() {
        return this.writtenPolicies.length > 0;
    }

    get hasSupersededPolicy() {
        if (!this.policyRecord) return false;
        const supersededBy = getFieldValue(this.policyRecord, 'VRNA__Policy__c.VRNA__Superseded_By__c');
        return supersededBy !== null && supersededBy !== undefined;
    }

    get isChildPolicy() {
        if (!this.policyRecord) return false;
        const parentPolicyId = getFieldValue(this.policyRecord, 'VRNA__Policy__c.VRNA__LOBs_Parent_Policy__c');
        return parentPolicyId !== null && parentPolicyId !== undefined;
    }

    get showActionButtons() {
        return !this.isChildPolicy;
    }

    // ==================== PROSPECTIVE BUTTON VISIBILITY ====================
    get isEligibleForIntakeForm() {
        const policyType = getFieldValue(this.policyRecord, POLICY_TYPE_FIELD) || '';
        const department = getFieldValue(this.policyRecord, DEPARTMENT_FIELD) || '';
        return policyType === 'Personal Auto' || policyType === 'Homeowners' || department === 'Trucking';
    }

    // get showSendIntakeForm() {
    //     return this.isEligibleForIntakeForm;
    // }

    // get showStartQuoting() {
    //     return this.isProspective && this.hasStatus(PROSPECTIVE_QUOTING_STATUSES);
    // }

    // get showStartQuotingNonProposal() {
    //     return this.showStartQuoting && !this.isProposalStage;
    // }

    // get showStartQuotingProposalStage() {
    //     return this.showStartQuoting && this.isProposalStage;
    // }

    // get showSendProposal() {
    //     return this.isProspective && this.hasStatus([STATUS.QUOTING, STATUS.SUBMISSION, STATUS.PROPOSAL]);
    // }

    // get showSendProposalNonProposal() {
    //     return this.showSendProposal && !this.isProposalStage;
    // }

    // get showSendProposalProposalStage() {
    //     return this.showSendProposal && this.isProposalStage;
    // }

    // get isProposalStage() {
    //     return this.isProspective && this.status === STATUS.PROPOSAL;
    // }

    // get showInsertBillingPrimary() {
    //     // if (!this.isProspective) return false;
    //     // const statusMatch = this.status === STATUS.PENDING || this.status === STATUS.WRITTEN_SOLD;
    //     return this.meetsBillingConditions();
    // }

    // get showSetXDate() {
    //     return (this.isProspective || this.isRemarket) && this.status === STATUS.NOT_WRITTEN;
    // }

    // get showWon() {
    //     return this.isProspective && this.hasStatus(PROSPECTIVE_WON_LOST_STATUSES);
    // }

    // get showLost() {
    //     if (this.isProspective) return this.hasStatus(PROSPECTIVE_WON_LOST_STATUSES);
    //     if (this.isRemarket) return this.hasStatus(REMARKET_WON_LOST_STATUSES);
    //     return false;
    // }

    // get showWonLostGroup() {
    //     return this.isProspective && this.hasStatus(PROSPECTIVE_WON_LOST_STATUSES);
    // }

    // get showRequestDocument() {
    //     return (this.isProspective || this.isRemarket) && this.status === STATUS.PENDING;
    // }

    // get showRequestDocumentProspective() {
    //     return this.showRequestDocument && this.isProspective;
    // }

    // get showRequestDocumentRemarket() {
    //     return this.showRequestDocument && this.isRemarket;
    // }

    // ==================== WRITTEN BUTTON VISIBILITY ====================
    // get showRenewPolicy() {
    //     return !this.hasSupersededPolicy;
    // }

    // get showRemarket() {
    //     return !this.hasSupersededPolicy;
    // }

    // get showCancel() {
    //     return this.isWritten && [STATUS.NEW, STATUS.RENEWAL, STATUS.REWRITTEN].includes(this.status);
    // }

    // get showReinstate() {
    //     return this.isWritten && [STATUS.CANCELLED, STATUS.PENDING_CANCELLATION, STATUS.FLAT_CANCELLED].includes(this.status);
    // }

    // get showPolicyChange() {
    //     return this.isWritten;
    // }

    // get writtenPrimaryButton() {
    //     if (!this.isWritten) return null;
    //     const status = this.status;

    //     if (status === STATUS.NEW || status === STATUS.RENEWAL || status === STATUS.REWRITTEN || status === STATUS.EXPIRED) {
    //         return this.showRenewPolicy ? 'Renew' : null;
    //     }
    //     if (status === STATUS.CANCELLED || status === STATUS.PENDING_CANCELLATION || status === STATUS.FLAT_CANCELLED) {
    //         return this.showReinstate ? 'Reinstate' : null;
    //     }
    //     if (status === STATUS.NON_RENEWED) {
    //         return this.showRemarket ? 'Remarket' : null;
    //     }
    //     return null;
    // }

    // get writtenSecondaryButtons() {
    //     if (!this.isWritten) return [];
    //     const status = this.status;
    //     const primaryBtn = this.writtenPrimaryButton;
    //     const secondaryButtons = [];

    //     const addIfNotPrimary = (condition, buttonName) => {
    //         if (condition && primaryBtn !== buttonName) secondaryButtons.push(buttonName);
    //     };

    //     if (status === STATUS.NEW || status === STATUS.RENEWAL || status === STATUS.REWRITTEN) {
    //         addIfNotPrimary(this.showCancel, 'Cancel');
    //         addIfNotPrimary(this.showPolicyChange, 'Policy Change');
    //     } else if (status === STATUS.CANCELLED || status === STATUS.PENDING_CANCELLATION || status === STATUS.FLAT_CANCELLED) {
    //         addIfNotPrimary(this.showRemarket, 'Remarket');
    //         addIfNotPrimary(this.showPolicyChange, 'Policy Change');
    //     } else if (status === STATUS.NON_RENEWED) {
    //         addIfNotPrimary(this.showPolicyChange, 'Policy Change');
    //     }

    //     return secondaryButtons;
    // }

    // get hasWrittenSecondaryButtons() {
    //     return this.writtenSecondaryButtons.length > 0;
    // }

    // get shouldShowWrittenPrimaryButton() {
    //     return this.writtenPrimaryButton !== null;
    // }

    // get hasMultipleSecondaryButtons() {
    //     return this.writtenSecondaryButtons.length > 1;
    // }

    // get showCancelAsSecondary() {
    //     return this.writtenSecondaryButtons.includes('Cancel');
    // }

    // get showRemarketAsSecondary() {
    //     return this.writtenSecondaryButtons.includes('Remarket');
    // }

    // get showPolicyChangeAsSecondary() {
    //     return this.writtenSecondaryButtons.includes('Policy Change');
    // }

    // get isRenewPolicyPrimary() {
    //     return this.primaryButton === 'Renew';
    // }

    // get isReinstatePrimary() {
    //     return this.primaryButton === 'Reinstate';
    // }

    // get isRemarketPrimary() {
    //     return this.primaryButton === 'Remarket';
    // }

    // ==================== REMARKET BUTTON VISIBILITY ====================
    // get showQuoteAssistPrimary() {
    //     return this.isRemarket && this.hasStatus(REMARKET_QUOTING_STATUSES);
    // }

    // get showStartQuotingRemarketPrimary() {
    //     return this.isRemarket && this.hasStatus(REMARKET_QUOTING_STATUSES);
    // }

    get showCarrierLogin() {
        // if (!this.isRemarket || this.status !== STATUS.RENEWAL_PREP) return false;
        const billingCompany = getFieldValue(this.policyRecord, 'VRNA__Policy__c.VRNA__Billing_Company__c');
        const billingCompanyPortalUrl = this.policyRecord?.fields?.VRNA__Billing_Company__r?.value?.fields?.Carrier_Portal_URL__c?.value;
        return billingCompany && billingCompanyPortalUrl;
    }

    get carrierPortalUrl() {
        return this.policyRecord?.fields?.VRNA__Billing_Company__r?.value?.fields?.Carrier_Portal_URL__c?.value || '';
    }

    get formattedCarrierPortalUrl() {
        const portalUrl = this.carrierPortalUrl;
        if (!portalUrl) return '';
        const trimmedUrl = portalUrl.trim();
        if (!trimmedUrl) return '';
        return trimmedUrl.startsWith('http') ? trimmedUrl : `https://${trimmedUrl}`;
    }

    // get showReviewRenewal() {
    //     return this.isRemarket && this.status === STATUS.POLICY_REVIEW;
    // }

    // get showAddQuote() {
    //     return this.isRemarket && this.hasStatus([STATUS.QUOTING, STATUS.SUBMISSION, STATUS.PROPOSAL]);
    // }

    // get showRenewalPrepForm() {
    //     return false;
    // }

    // get showRenewalPrepFormDropdown() {
    //     return this.isRemarket && this.status === STATUS.RENEWAL_PREP;
    // }

    // get showMarkAsRenewed() {
    //     return this.isRemarket && this.hasStatus(REMARKET_WON_LOST_STATUSES);
    // }

    // get showInsertBillingRemarket() {
    //     if (!this.isRemarket) return false;
    //     const statusMatch = this.status === STATUS.PENDING || this.status === STATUS.WRITTEN_SOLD;
    //     return statusMatch && this.meetsBillingConditions();
    // }

    // get showRemarketWonLostGroup() {
    //     return this.isRemarket && this.hasStatus(REMARKET_WON_LOST_STATUSES);
    // }

    // get showSendProposalRemarketPrimary() {
    //     return this.isRemarket && this.hasStatus([STATUS.QUOTING, STATUS.SUBMISSION, STATUS.PROPOSAL]);
    // }

    // get showStartQuotingRemarketDropdown() {
    //     return this.isRemarket && this.hasStatus(REMARKET_QUOTING_STATUSES);
    // }

    // ==================== DROPDOWN VISIBILITY ====================
    // get showQuoteAssistDropdown() {
    //     return this.isProspective && this.hasStatus(PROSPECTIVE_QUOTING_STATUSES);
    // }

    // get showSendProposalDropdown() {
    //     return this.isProspective && this.status === STATUS.PRE_QUAL;
    // }

    // get showInsertBillingDropdown() {
    //     return this.isWritten && this.meetsBillingConditions();
    // }

    // get showCreateComplianceTask() {
    //     return this.isWritten && (hasEditComplianceTaskPermission || hasBypassObjectValidationRules);
    // }

    get showSendDecPageAndInvoiceToMortgagee() {
        const paymentType = getFieldValue(this.policyRecord, 'VRNA__Policy__c.Payment_Type__c');
        return paymentType === 'Mortgagee Pay';
    }

    get showClaimPolicy() {
        // if (!this.isWritten) return false;
        const isClaimable = getFieldValue(this.policyRecord, 'VRNA__Policy__c.Is_Claimable__c');
        const isPolicyClaimed = getFieldValue(this.policyRecord, 'VRNA__Policy__c.Is_Policy_Claimed__c');
        return isClaimable === true && isPolicyClaimed === false;
    }

    // get showAcordApplication() {
    //     return true;
    // }

    // get showAcordCancellation() {
    //     return true;
    // }

    // get showQuoteViaQuoteRush() {
    //     return false;
    // }

    get showSyncQuoteRush() {
        // Visibility conditions:
        // 1. Record Type is Prospective or Remarket
        // 2. Policy Issuing State = "FL"
        // 3. User has custom permission "RNG_Quoterush_Visibility"
        // 4. Policy Type is one of: "Homeowners", "Renters", "Condominium", "Dwelling Fire", or "Flood"
        // 5. Has a valid QuoteRush Lead ID
        const issuingState = getFieldValue(this.policyRecord, POLICY_ISSUING_STATE_FIELD);
        const policyType = getFieldValue(this.policyRecord, POLICY_TYPE_FIELD);
        const quoteRushLeadId = getFieldValue(this.policyRecord, QUOTERUSH_LEADID_FIELD);
        
        const validPolicyTypes = ['Homeowners', 'Renters', 'Condominium', 'Dwelling Fire', 'Flood'];
        // const isProspectiveOrRemarket = this.isProspective || this.isRemarket;
        
        // return hasQuoterushVisibility && 
        //        isProspectiveOrRemarket && 
        //        issuingState === 'FL' && 
        //        validPolicyTypes.includes(policyType) &&
        //        !!quoteRushLeadId;

        return issuingState === 'FL' && 
               validPolicyTypes.includes(policyType) &&
               !!quoteRushLeadId;
    }

    // get showChangeRecordType() {
    //     return hasChangeRecordTypePermission;
    // }

    // get showDelete() {
    //     return hasDeleteButtonPermission;
    // }

    // ==================== PRIMARY BUTTON LOGIC ====================
    // get primaryButton() {
    //     if (this.isProspective) {
    //         if (this.status === STATUS.PRE_QUAL) {
    //             return this.showSendIntakeForm ? 'Send Intake Form' : 'Start Quoting';
    //         }
    //         if (this.status === STATUS.QUOTING || this.status === STATUS.SUBMISSION) {
    //             return 'Start Quoting';
    //         }
    //         if (this.status === STATUS.PROPOSAL) {
    //             return 'Send Proposal';
    //         }
    //         if (this.status === STATUS.PENDING) {
    //             if (this.showRequestDocument) return 'Request Document';
    //             if (this.showInsertBillingPrimary) return 'Insert Billing';
    //             return 'Won';
    //         }
    //         if (this.status === STATUS.NOT_WRITTEN) {
    //             return 'Set X-Date';
    //         }
    //     } else if (this.isWritten) {
    //         return this.writtenPrimaryButton;
    //     } else if (this.isRemarket) {
    //         if (this.hasStatus(REMARKET_QUOTING_STATUSES)) {
    //             return 'Start Quoting';
    //         }
    //         if (this.status === STATUS.PENDING) {
    //             if (this.showRequestDocument) return 'Request Document';
    //             if (this.showInsertBillingRemarket) return 'Insert Billing';
    //             return 'Mark as Renewed';
    //         }
    //         if (this.status === STATUS.NOT_WRITTEN) {
    //             return 'Set X-Date';
    //         }
    //     }
    //     return null;
    // }

    // ==================== BUTTON CLASS GETTERS ====================
    // get sendIntakeFormClass() {
    //     return this.primaryButton === 'Send Intake Form' ? 'btn-primary-dark' : 'btn-primary';
    // }

    // get startQuotingClass() {
    //     // If Sync QuoteRush is visible, it takes priority as dark, so Start Quoting is lighter
    //     if (this.showSyncQuoteRush) {
    //         return 'btn-primary';
    //     }
    //     return this.primaryButton === 'Start Quoting' ? 'btn-primary-dark' : 'btn-primary';
    // }

    // get syncQuoteRushClass() {
    //     return 'btn-primary-dark';
    // }

    // get sendProposalClass() {
    //     return this.primaryButton === 'Send Proposal' ? 'btn-primary-dark' : 'btn-primary';
    // }

    // get quoteAssistClass() {
    //     return this.primaryButton === 'Quote Assist' ? 'btn-primary-dark' : 'btn-primary';
    // }

    // get renewalPrepFormClass() {
    //     return this.primaryButton === 'Renewal Prep Form' ? 'btn-primary-dark' : 'btn-primary';
    // }

    // get carrierLoginClass() {
    //     return 'btn-primary';
    // }

    // get reviewRenewalClass() {
    //     return 'btn-primary';
    // }

    // get insertBillingClass() {
    //     return this.primaryButton === 'Insert Billing' ? 'btn-primary-dark' : 'btn-primary';
    // }

    // get requestDocumentClass() {
    //     return this.primaryButton === 'Request Document' ? 'btn-primary-dark' : 'btn-primary';
    // }

    // get setXDateClass() {
    //     return this.primaryButton === 'Set X-Date' ? 'btn-primary-dark' : 'btn-primary';
    // }

    // get renewPolicyClass() {
    //     return this.primaryButton === 'Renew' ? 'btn-primary-dark' : 'btn-primary';
    // }

    // get remarketClass() {
    //     return this.primaryButton === 'Remarket' ? 'btn-primary-dark' : 'btn-primary';
    // }

    // get reinstateButtonClass() {
    //     return this.writtenPrimaryButton === 'Reinstate' ? 'btn-primary-dark' : 'btn-primary';
    // }

    // get wonButtonClass() {
    //     return 'btn-secondary-left';
    // }

    // get lostButtonClass() {
    //     return 'btn-secondary-right';
    // }

    // get markAsRenewedButtonClass() {
    //     return 'btn-secondary-left';
    // }

    // get wonButtonLabel() {
    //     return 'Won';
    // }

    // get issueDocumentsClass() {
    //     return this.showPolicyChange ? 'btn-secondary-right' : 'btn-secondary-left';
    // }

    // ==================== MODAL DATA GETTERS ====================
    get selectedPolicy() {
        return {
            Id: this.recordId,
            Name: getFieldValue(this.policyRecord, NAME_FIELD),
            VRNA__Expiration_Date__c: getFieldValue(this.policyRecord, EXPIRATION_DATE_FIELD),
        };
    }

    get policyActionRow() {
        if (!this.policyRecord) return null;
        return {
            Id: this.recordId,
            VRNA__Department__c: getFieldValue(this.policyRecord, DEPARTMENT_FIELD),
            VRNA__Policy_Type__c: getFieldValue(this.policyRecord, POLICY_TYPE_FIELD),
            VRNA__Policy_Issuing_State_picklist__c: getFieldValue(this.policyRecord, POLICY_ISSUING_STATE_FIELD)
        };
    }

    get markAsLostPipelineType() {
        return this.isRemarket ? 'renewal_pipeline' : null;
    }

    get minDate() {
        const today = new Date();
        const year = today.getFullYear();
        const month = String(today.getMonth() + 1).padStart(2, '0');
        const day = String(today.getDate()).padStart(2, '0');
        return `${year}-${month}-${day}`;
    }

    // ==================== EVENT HANDLERS ====================
    toggleDropdown(event) {
        event.stopPropagation();
        this.isDropdownOpen = !this.isDropdownOpen;
    }

    togglePolicyDropdown(event) {
        event.stopPropagation();
        this.isPolicyDropdownOpen = !this.isPolicyDropdownOpen;
    }

    handleScroll() {
        if (this.isDropdownOpen) this.isDropdownOpen = false;
        if (this.isPolicyDropdownOpen) this.isPolicyDropdownOpen = false;
    }

    handleOutsideClick(event) {
        const moreActionsDropdown = this.template.querySelector('.more-actions');
        if (moreActionsDropdown && !moreActionsDropdown.contains(event.target) && this.isDropdownOpen) {
            this.isDropdownOpen = false;
        }

        const policyDropdown = this.template.querySelector('.policy-dropdown');
        if (policyDropdown && !policyDropdown.contains(event.target) && this.isPolicyDropdownOpen) {
            this.isPolicyDropdownOpen = false;
        }
    }

    // ==================== ACTION HANDLERS ====================
    // -------------------- Dynamic Action Dispatcher --------------------
    /**
     * Handles dynamic action button clicks from the More Actions dropdown.
     * Dispatches to the appropriate handler method based on metadata config.
     */
    handleDynamicAction(event) {
        const handlerMethod = event.currentTarget.dataset.handler;
        if (handlerMethod && typeof this[handlerMethod] === 'function') {
            this[handlerMethod]();
        } else {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: `Action handler '${handlerMethod}' is not implemented`,
                variant: 'error'
            }));
        }
    }

    // -------------------- Shared Action Handlers (Primary & Dynamic) --------------------
    // These methods can be invoked directly by primary buttons OR via dynamic action metadata

    handleStartQuoting() {
        this.ratingMasterPolicyIds = this.recordId ? [this.recordId] : [];
        this.isRatingMasterFlowOpen = true;
    }

    handleQuoteAssist() {
        if (this.isDropdownOpen) this.isDropdownOpen = false;
        this.isQuoteAssistModalOpen = true;
    }

    handleCloseQuoteAssistModal() {
        this.isQuoteAssistModalOpen = false;
    }

    handleSendProposal() {
        this.isSendProposalModalOpen = true;
    }

    handleAcordApplication() {
        this.isDropdownOpen = false;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: `/apex/VRNA__Veruna_AcordApplication?id=${this.recordId}` }
        });
    }

    handleAcordCancellation() {
        this.isDropdownOpen = false;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: `/apex/VRNA__VerunaAcordCancellationPage?id=${this.recordId}` }
        });
    }

    handleInsertBilling() {
        this.isDropdownOpen = false;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: `/apex/VRAS__InsertBilling?id=${this.recordId}` }
        });
    }

    handleRequestDocument() {
        this.isRequestDocumentModalOpen = true;
    }

    handleSetXDate() {
        this.isDropdownOpen = false;
        this.nextXDateValue = getFieldValue(this.policyRecord, NEXT_X_DATE_FIELD);
        this.isSetXDateModalOpen = true;
    }

    // -------------------- Prospective Button Handlers --------------------
    handleSendIntakeForm() {
        this.isSendOutreachModalOpen = true;
    }

    handleCloseSendOutreachModal() {
        this.isSendOutreachModalOpen = false;
        if (this._wiredOutreachesResult) {
            refreshApex(this._wiredOutreachesResult);
        }
    }

    handleWon() {
        this.isSubmitPolicyModalOpen = true;
    }

    handleLost() {
        this.isMarkAsLostModalOpen = true;
    }

    handleCloseSetXDateModal() {
        if (this.isSetXDateLoading) return;
        this.isSetXDateModalOpen = false;
    }

    async handleSaveXDate(event) {
        const { nextXDate, winback } = event.detail;

        this.isSetXDateLoading = true;
        try {
            await updateXDate({
                policyId: this.recordId,
                nextXDate: nextXDate,
                winback: winback
            });
            this.isSetXDateModalOpen = false;
            this.dispatchEvent(
                new ShowToastEvent({ title: 'Success', message: 'Next X-Date updated successfully', variant: 'success' })
            );
            await this.notifyPolicyChanged();
        } catch (error) {
            this.isSetXDateModalOpen = false;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error.body?.message || 'Failed to update Next X-Date',
                    variant: 'error',
                    mode: 'sticky'
                })
            );
        } finally {
            this.isSetXDateLoading = false;
        }
    }

    // -------------------- Remarket Button Handlers --------------------
    handleRenewalPrepForm() {
        this.isReviewRenewalMode = false;
        this.isRenewalPrepFormModalOpen = true;
    }

    handleReviewRenewal() {
        this.isReviewRenewalMode = true;
        this.isRenewalPrepFormModalOpen = true;
    }

    handleCarrierLogin() {
        const formattedUrl = this.formattedCarrierPortalUrl;
        if (formattedUrl) {
            window.open(formattedUrl, '_blank', 'noopener,noreferrer');
        }
    }

    handleAddQuote() {
        this.ratingMasterPolicyIds = this.recordId ? [this.recordId] : [];
        this.isRatingMasterFlowOpen = true;
    }

    handleCloseRequestDocumentModal() {
        this.isRequestDocumentModalOpen = false;
    }

    async handleRequestDocumentCreated() {
        await this.notifyPolicyChanged();
        this.isRequestDocumentModalOpen = false;
    }

    handleMarkAsRenewed() {
        this.isRenewPolicyModalOpen = true;
    }

    // -------------------- Written Button Handlers --------------------
    handleRenewPolicy() {
        checkPolicyAndRedirect({ policyId: this.recordId })
            .then((result) => {
                const actionUrl = result
                    ? `/lightning/action/quick/VRNA__Policy__c.RI_Renew?objectApiName=VRNA__Policy__c&context=RECORD_DETAIL&recordId=${this.recordId}`
                    : `/lightning/action/quick/VRNA__Policy__c.VRNA__Renew?objectApiName=VRNA__Policy__c&context=RECORD_DETAIL&recordId=${this.recordId}`;
                this[NavigationMixin.Navigate]({
                    type: 'standard__webPage',
                    attributes: { url: actionUrl }
                });
            })
            .catch((error) => {
                console.error('Error checking for renewal policy:', error);
            });
    }

    handleRemarket() {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/lightning/action/quick/VRNA__Policy__c.Remarket?objectApiName=VRNA__Policy__c&context=RECORD_DETAIL&recordId=${this.recordId}`
            }
        });
    }

    handlePolicyChange() {
        const department = getFieldValue(this.policyRecord, DEPARTMENT_FIELD);
        const recordTypeId = department === 'Personal'
            ? this.changeRequestRecordTypeIds.pl
            : this.changeRequestRecordTypeIds.cl;

        if (!recordTypeId) {
            console.error('Unable to determine record type for Policy Change');
            return;
        }

        const defaultValues = encodeDefaultFieldValues({ VRNA__Policy__c: this.recordId });
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'VRNA__Change_Request_Endorsement__c',
                actionName: 'new'
            },
            state: { defaultFieldValues: defaultValues, recordTypeId }
        });
    }

    handleCancel() {
        const department = getFieldValue(this.policyRecord, DEPARTMENT_FIELD);
        const recordTypeId = department === 'Personal'
            ? this.changeRequestRecordTypeIds.pl
            : this.changeRequestRecordTypeIds.cl;

        if (!recordTypeId) {
            console.error('Unable to determine record type for Cancel');
            return;
        }

        const defaultValues = encodeDefaultFieldValues({
            VRNA__Policy__c: this.recordId,
            VRNA__Type__c: 'Cancellation',
            VRNA__Status__c: 'Finished'
        });

        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'VRNA__Change_Request_Endorsement__c',
                actionName: 'new'
            },
            state: { defaultFieldValues: defaultValues, recordTypeId }
        });
    }

    handleReinstate() {
        const department = getFieldValue(this.policyRecord, DEPARTMENT_FIELD);
        const recordTypeId = department === 'Personal'
            ? this.changeRequestRecordTypeIds.pl
            : this.changeRequestRecordTypeIds.cl;

        if (!recordTypeId) {
            console.error('Unable to determine record type for Reinstate');
            return;
        }

        const defaultValues = encodeDefaultFieldValues({
            VRNA__Policy__c: this.recordId,
            VRNA__Type__c: 'Reinstatement',
            VRNA__Status__c: 'Finished'
        });

        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'VRNA__Change_Request_Endorsement__c',
                actionName: 'new'
            },
            state: { defaultFieldValues: defaultValues, recordTypeId }
        });
    }

    // -------------------- More Actions Only Handlers --------------------
    // These handlers are only called from the More Actions dropdown menu

    handleAddOpportunity() {
        this.isDropdownOpen = false;
        if (!this.accountId) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: 'Unable to access Account information. Please ensure you have the necessary permissions.',
                variant: 'error'
            }));
            return;
        }
        this.addOpportunityFlowInputVariables = [
            { name: 'varAccountID', type: 'String', value: this.accountId },
            { name: 'varAccountRecord', type: 'SObject', value: this.accountId },
            { name: 'trigger_source', type: 'String', value: 'PolicyQuickAdd' }
        ];
        this.isAddOpportunityModalOpen = true;
    }

    handleAddOpportunityFlowStatusChange(event) {
        if (event.detail.status === 'FINISHED' || event.detail.status === 'FINISHED_SCREEN') {
            this.isAddOpportunityModalOpen = false;
            this.refreshData();
            this.dispatchEvent(new ShowToastEvent({
                title: 'Policy Added',
                message: 'The policy has been added successfully.',
                variant: 'success'
            }));
        }
    }

    handleCloseAddOpportunityModal() {
        this.isAddOpportunityModalOpen = false;
    }

    /**
     * Builds follow-up policy data from the wired policy record.
     * Mirrors the mapping in ri_FollowUpActionWrapper.
     */
    get followUpPolicyData() {
        const data = this.policyRecord;
        if (!data) return [];
        return [{
            Id: this.recordId,
            Name: data.fields.Name?.value,
            VRNA__Status__c: data.fields.VRNA__Status__c?.value,
            Policy_Follow_Up_Date__c: data.fields.Policy_Follow_Up_Date__c?.value,
            Policy_Follow_Up_Reason__c: data.fields.Policy_Follow_Up_Reason__c?.value,
            Policy_Follow_Up_Notes__c: data.fields.Policy_Follow_Up_Notes__c?.value,
            VRNA__Effective_Date__c: data.fields.VRNA__Effective_Date__c?.value,
            VRNA__Expiration_Date__c: data.fields.VRNA__Expiration_Date__c?.value,
            VRNA__Superseded_By__c: data.fields.VRNA__Superseded_By__c?.value,
            VRNA__Superseded_By__r: data.fields.VRNA__Superseded_By__r?.value ? {
                Policy_Follow_Up_Date__c: data.fields.VRNA__Superseded_By__r.value.fields?.Policy_Follow_Up_Date__c?.value,
                Policy_Follow_Up_Reason__c: data.fields.VRNA__Superseded_By__r.value.fields?.Policy_Follow_Up_Reason__c?.value,
                VRNA__Effective_Date__c: data.fields.VRNA__Superseded_By__r.value.fields?.VRNA__Effective_Date__c?.value
            } : null,
            VRNA__Prior_Expired_Policy__c: data.fields.VRNA__Prior_Expired_Policy__c?.value,
            VRNA__Prior_Expired_Policy__r: data.fields.VRNA__Prior_Expired_Policy__r?.value ? {
                VRNA__Status__c: data.fields.VRNA__Prior_Expired_Policy__r.value.fields?.VRNA__Status__c?.value,
                VRNA__Expiration_Date__c: data.fields.VRNA__Prior_Expired_Policy__r.value.fields?.VRNA__Expiration_Date__c?.value
            } : null
        }];
    }

    handleUpdateFollowUp() {
        this.isDropdownOpen = false;
        if (!this.policyRecord) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: 'Failed to load policy data. Please try again later.',
                variant: 'error'
            }));
            return;
        }
        this.isUpdateFollowUpModalOpen = true;
    }

    async handleFollowUpSave(event) {
        this.followUpLoading = true;
        const updateFollowUpData = event.detail.updateFollowUpData;
        try {
            await updateFollowUp({ requestDto: updateFollowUpData });
            this.dispatchEvent(new ShowToastEvent({
                title: 'Success',
                message: 'Follow up updated successfully.',
                variant: 'success'
            }));
            this.isUpdateFollowUpModalOpen = false;
            this.refreshData();
        } catch (error) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: 'Error updating follow up: ' + (error?.body?.message || error?.message || 'Unknown error'),
                variant: 'error'
            }));
        } finally {
            this.followUpLoading = false;
        }
    }

    handleCloseUpdateFollowUpModal() {
        this.isUpdateFollowUpModalOpen = false;
    }

    handleRequestEsign() {
        this.isDropdownOpen = false;
        this.isEsignModalOpen = true;
    }

    handleEsignCompleted(event) {
        const { success, error } = event.detail || {};

        // Close inner modal if available
        const eSignComponent = this.template.querySelector('c-ri-_-docu-seal-template-builder');
        if (eSignComponent && typeof eSignComponent.closeModal === 'function') {
            eSignComponent.closeModal();
        }

        this.isEsignModalOpen = false;

        if (success) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Success',
                message: 'E-sign request sent successfully.',
                variant: 'success'
            }));
            this.refreshData();
        } else if (error) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: `E-sign request failed: ${error}`,
                variant: 'error'
            }));
        }
    }

    handleCloseEsignModal() {
        this.isEsignModalOpen = false;
    }

    handleRequestWaiver() {
        this.isDropdownOpen = false;
        this.isWaiverModalOpen = true;
    }

    handleWaiverCompleted(event) {
        const { success, error } = event.detail || {};

        // Stop inner component loading
        const waiverComponent = this.template.querySelector('c-ri-_-docu-seal-submission-handler');
        if (waiverComponent && typeof waiverComponent.stopLoading === 'function') {
            waiverComponent.stopLoading();
        }

        this.isWaiverModalOpen = false;

        if (success) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Success',
                message: 'Waiver request sent successfully.',
                variant: 'success'
            }));
            this.refreshData();
        } else if (error) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: `Waiver request failed: ${error}`,
                variant: 'error'
            }));
        }
    }

    handleCloseWaiverModal() {
        this.isWaiverModalOpen = false;
    }

    handleSendDecPageAndInvoiceToMortgagee() {
        this.isDropdownOpen = false;
        this.isMortgageEmailModalOpen = true;
    }

    handleCloseMortgageEmailModal() {
        this.isMortgageEmailModalOpen = false;
    }

    handlePolicySubmissionRequest() {
        this.isDropdownOpen = false;
        this.invokeQuickAction('Policy_Submission_Request');
    }

    handleSendAgentFeeConsent() {
        this.isDropdownOpen = false;
        this.invokeQuickAction('Send_Agent_Fee_Consent_Form');
    }

    handleCreateComplianceTask() {
        this.isDropdownOpen = false;
        this.invokeQuickAction('Create_Compliance_Task');
    }

    handleClaimPolicy() {
        this.isDropdownOpen = false;
        this.invokeQuickAction('Claim_this_Policy');
    }

    handleQuoteViaQuoteRush() {
        this.isDropdownOpen = false;
        this.invokeQuickAction('Quote_via_QuoteRush');
    }

    handleSyncQuoteRush() {
        this.isDropdownOpen = false;
        // Call the embedded ri_SyncQuoteRushLead component's invoke method
        const syncComponent = this.template.querySelector('c-ri_-sync-quote-rush-lead');
        if (syncComponent) {
            syncComponent.invoke();
        }
    }

    handleChangeRecordType() {
        this.isDropdownOpen = false;
        this.selectedRecordTypeId = null;
        this.isChangeRecordTypeModalOpen = true;
    }

    handleCloseChangeRecordTypeModal() {
        if (this.isChangeRecordTypeLoading) return;
        this.isChangeRecordTypeModalOpen = false;
        this.selectedRecordTypeId = null;
    }

    handleRecordTypeChange(event) {
        this.selectedRecordTypeId = event.detail.value;
    }

    async handleSaveRecordType() {
        if (!this.selectedRecordTypeId) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: 'Please select a record type.',
                variant: 'error'
            }));
            return;
        }

        this.isChangeRecordTypeLoading = true;
        try {
            await updateRecord({
                fields: {
                    Id: this.recordId,
                    [POLICY_RECORD_TYPE_ID_FIELD.fieldApiName]: this.selectedRecordTypeId
                }
            });
            this.isChangeRecordTypeModalOpen = false;
            this.dispatchEvent(new ShowToastEvent({
                title: 'Success',
                message: 'Record type changed successfully.',
                variant: 'success'
            }));
            // Refresh the page to load the correct layout for the new record type
            window.location.reload();
        } catch (error) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: error.body?.message || 'Failed to change record type.',
                variant: 'error'
            }));
        } finally {
            this.isChangeRecordTypeLoading = false;
        }
    }

    handleDelete() {
        this.isDropdownOpen = false;
        if (confirm('Are you sure you want to delete this policy? This action cannot be undone.')) {
            deleteRecord(this.recordId)
                .then(() => {
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Success',
                        message: 'Policy deleted successfully',
                        variant: 'success'
                    }));
                    window.location.reload();
                })
                .catch(error => {
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Error deleting policy',
                        message: error.body ? error.body.message : error.message,
                        variant: 'error'
                    }));
                });
        }
    }

    invokeQuickAction(actionName) {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/lightning/action/quick/VRNA__Policy__c.${actionName}?objectApiName=VRNA__Policy__c&context=RECORD_DETAIL&recordId=${this.recordId}`
            }
        });
    }

    // ==================== MODAL HANDLERS ====================
    handleCallClick() {
        this.isCallModalOpen = true;
    }

    handleCloseCallModal() {
        this.isCallModalOpen = false;
    }

    handleEmailClick() {
        this.isEmailModalOpen = true;
    }

    handleCloseEmailModal() {
        this.isEmailModalOpen = false;
    }

    handleCloseExploreMarketsModal() {
        this.isExploreMarketsModalOpen = false;
    }

    handleCloseRatingMasterFlow() {
        this.isRatingMasterFlowOpen = false;
        this.ratingMasterPolicyIds = [];
    }

    handleRatingMasterComplete() {
        this.isRatingMasterFlowOpen = false;
        this.ratingMasterPolicyIds = [];
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => window.location.reload(), 2000);
    }

    handleCloseSendProposalModal() {
        this.isSendProposalModalOpen = false;
    }

    handleSendProposalSaveAndExit() {
        this.isSendProposalModalOpen = false;
        // Reload so any newly created/edited quotes and proposal artifacts show on the policy page
        try {
            // eslint-disable-next-line no-eval
            eval("$A.get('e.force:refreshView').fire()");
        } catch (e) {
            window.location.reload();
        }
    }

    handleCloseMarkAsLostModal() {
        this.isMarkAsLostModalOpen = false;
    }

    handleCancelMarkAsLost() {
        this.template.querySelector('[data-id="markAsLostModal"]').handleClose();
    }

    async handleMarkAsLost(event) {
        const lostPoliciesData = event.detail?.lostPoliciesData;

        if (!lostPoliciesData || lostPoliciesData.length === 0) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: 'No policy data provided',
                variant: 'error'
            }));
            this.isMarkAsLostModalOpen = false;
            return;
        }

        this.isMarkAsLostLoading = true;
        try {
            await markAsLost({ requestDto: lostPoliciesData });
            this.isMarkAsLostModalOpen = false;
            this.dispatchEvent(new ShowToastEvent({
                title: 'Success',
                message: 'Policy marked as lost successfully',
                variant: 'success'
            }));
            await this.notifyPolicyChanged();
        } catch (error) {
            this.isMarkAsLostModalOpen = false;
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: error?.body?.message || error?.message || 'Unknown error',
                variant: 'error',
                mode: 'sticky'
            }));
            console.error('Error marking policy as lost:', error);
        } finally {
            this.isMarkAsLostLoading = false;
        }
    }

    handleCloseSubmitPolicyModal() {
        this.isSubmitPolicyModalOpen = false;
    }

    handleSubmitPolicy() {
        this.isSubmitPolicyModalOpen = false;
        setTimeout(() => window.location.reload(), 2000);
    }

    handleSubmissionBack() {
        this.isSubmitPolicyModalOpen = false;
    }

    handleSubmissionSaveAndExit() {
        this.isSubmitPolicyModalOpen = false;
        setTimeout(() => window.location.reload(), 2000);
    }

    handleCloseRenewPolicyModal() {
        this.isRenewPolicyModalOpen = false;
    }

    handlePolicyRenewed(event) {
        this.isRenewPolicyModalOpen = false;
        setTimeout(() => window.location.reload(), 2000);
    }

    handleCloseRenewalPrepFormModal() {
        this.isRenewalPrepFormModalOpen = false;
        this.isReviewRenewalMode = false;
    }

    // ==================== DYNAMIC ACTIONS CONFIGURATION ====================
    /**
     * Loads all action configurations (primary, secondary, more) from Custom Metadata.
     * Called when policy record data is loaded.
     * Filters actions by edge conditions that can't be configured in metadata.
     * Splits results into primary, secondary, and more action arrays.
     */
    async loadMoreActions() {
        const recordTypeDev = this.recordTypeDeveloperName;
        const stat = this.status;
        const policyTypeName = this.basePolicyType;

        // Skip if required data is not yet available
        if (!recordTypeDev || !stat) {
            return;
        }

        this.actionsLoading = true;
        this.moreActionsLoading = true;
        this.moreActionsError = null;

        try {
            // DEBUG: Log request params
            // console.log('[loadMoreActions] Request:', { recordType: recordTypeDev, status: stat, policyType: policyTypeName });

            const actions = await getActionsForPolicy({
                request: {
                    recordType: recordTypeDev,
                    status: stat,
                    policyType: policyTypeName
                }
            });
            
            // DEBUG: Log raw response from Apex
            // console.log('[loadMoreActions] Raw actions from Apex:', actions);

            // Filter all actions by edge conditions (field-based checks not in metadata)
            const allActions = (actions || []).filter(action => 
                this.passesEdgeConditions(action.handlerMethod)
            );

            // DEBUG: Log after edge condition filtering
            // console.log('[loadMoreActions] After edge conditions filter:', allActions);

            // Split into primary, secondary, and more actions based on metadata flags
            const primary = [];
            const secondary = [];
            const more = [];

            for (const action of allActions) {
                if (action.isPrimary) {
                    primary.push({
                        ...action,
                        buttonClass: primary.length === 0 ? 'btn-primary-dark' : 'btn-primary'
                    });
                } else if (action.isSecondary) {
                    secondary.push({
                        ...action,
                        buttonClass: secondary.length === 0 ? 'btn-secondary-left' : 'btn-secondary-right'
                    });
                } else {
                    more.push(action);
                }
            }

            // DEBUG: Log final split
            // console.log('[loadMoreActions] Split results - Primary:', primary.length, 'Secondary:', secondary.length, 'More:', more.length);
            // console.log('[loadMoreActions] More actions:', more);

            this.dynamicPrimaryActions = primary;
            this.dynamicSecondaryActions = secondary;
            this.moreActions = more;
        } catch (error) {
            console.error('Error loading actions:', error);
            this.moreActionsError = error?.body?.message || error?.message || 'Failed to load actions';
            this.dynamicPrimaryActions = [];
            this.dynamicSecondaryActions = [];
            this.moreActions = [];
        } finally {
            this.actionsLoading = false;
            this.moreActionsLoading = false;
        }
    }

    /**
     * Checks if an action passes its edge conditions (field-based checks).
     * Returns true if no edge conditions exist or all conditions are met.
     * @param {string} handlerMethod - The handler method name
     * @returns {boolean} - Whether the action should be shown
     */
    passesEdgeConditions(handlerMethod) {
        // Map of handlers to their edge condition getters
        // Only handlers with field-based edge conditions are listed here
        switch (handlerMethod) {
            case 'handleSendIntakeForm':
                return this.isEligibleForIntakeForm;
            case 'handleCarrierLogin':
                return this.showCarrierLogin;
            case 'handleInsertBilling':
                return this.meetsBillingConditions;
            case 'handleClaimPolicy':
                return this.showClaimPolicy;
            case 'handleSyncQuoteRush':
                return this.showSyncQuoteRush;
            case 'handleRenewPolicy':
                return !this.hasSupersededPolicy;
            case 'handleRemarket':
                return !this.hasSupersededPolicy;
            // case 'handleCreateComplianceTask':
            //     return this.showCreateComplianceTask;
            case 'handleSendDecPageAndInvoiceToMortgagee':
                return this.showSendDecPageAndInvoiceToMortgagee;
            case 'handleLost':
                return !(this.hasWinBackProspect && (this.isWritten || this.status === STATUS.CANCELLED));
            case 'handleSetXDate':
                return this.isProspective || !this.hasWinBackProspect;
            default:
                // No edge conditions - action passes
                return true;
        }
    }

    // ==================== DYNAMIC ACTION VISIBILITY GETTERS ====================

    get hasWinBackProspect() {
        return getFieldValue(this.policyRecord, 'VRNA__Policy__c.Has_Winback_Prospect__c') === true;
    }

    /**
     * True when the policy has a latest outreach that is NOT in error (disable Send Intake Form only then).
     * If the latest outreach has status Error/ERROR, keep the button enabled so the user can retry.
     */
    get shouldDisableSendIntakeForm() {
        const list = this._outreachesForPolicy;
        if (!Array.isArray(list) || list.length === 0) return false;
        const latest = list[0];
        const status = (latest.status || '').toUpperCase();
        const isError = status === 'ERROR';
        return isError ? false : true;
    }

    /**
     * Primary actions with disabled state: Send Intake Form disabled when latest outreach exists and is not in error.
     */
    get primaryActionsWithDisabled() {
        const actions = this.dynamicPrimaryActions || [];
        return actions.map((a) => ({
            ...a,
            disabled: a.handlerMethod === 'handleSendIntakeForm' && this.shouldDisableSendIntakeForm
        }));
    }

    /**
     * Secondary actions with disabled state: Send Intake Form disabled when latest outreach exists and is not in error.
     */
    get secondaryActionsWithDisabled() {
        const actions = this.dynamicSecondaryActions || [];
        return actions.map((a) => ({
            ...a,
            disabled: a.handlerMethod === 'handleSendIntakeForm' && this.shouldDisableSendIntakeForm
        }));
    }

    /**
     * Getter to check if dynamic primary actions are available.
     */
    get hasDynamicPrimaryActions() {
        return this.dynamicPrimaryActions && this.dynamicPrimaryActions.length > 0;
    }

    /**
     * Getter to check if dynamic secondary actions are available.
     */
    get hasDynamicSecondaryActions() {
        return this.dynamicSecondaryActions && this.dynamicSecondaryActions.length > 0;
    }

    /**
     * Getter to determine if the More Actions button should be visible.
     * Shows button while loading or when actions are available.
     * Hides button completely if no actions configured for this policy context.
     */
    get showMoreActionsButton() {
        return this.moreActionsLoading || this.hasMoreActions;
    }

    /**
     * Getter to check if there are any More Actions available.
     */
    get hasMoreActions() {
        return this.moreActions && this.moreActions.length > 0;
    }
}