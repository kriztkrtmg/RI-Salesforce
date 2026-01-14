import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue, updateRecord } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import { NavigationMixin } from 'lightning/navigation';
import { encodeDefaultFieldValues } from 'lightning/pageReferenceUtils';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { deleteRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import CHANGE_REQUEST_OBJECT from '@salesforce/schema/VRNA__Change_Request_Endorsement__c';
import getRawPolicies from '@salesforce/apex/RI_LinkedPolicySummaryController.getRawPolicies';
import checkPolicyAndRedirect from '@salesforce/apex/RI_Policy_Check_Duplicate_Renewal.checkPolicyAndRedirect';
import markAsLost from '@salesforce/apex/RI_PolicyPipelineExtractor.markAsLost';
import hasQuoterushVisibility from '@salesforce/customPermission/RNG_Quoterush_Visibility';
import hasChangeRecordTypePermission from '@salesforce/customPermission/RNG_Change_Record_Type';
import hasDeleteButtonPermission from '@salesforce/customPermission/RNG_Delete_Button_Visibility';
import hasInsertBillingPermission from '@salesforce/customPermission/RNG_Insert_Billing_Permission';
import hasEditComplianceTaskPermission from '@salesforce/customPermission/RNG_Edit_Compliance_Task_Permission_Set';
import hasBypassObjectValidationRules from '@salesforce/customPermission/Bypass_Object_Validation_Rules';
import { getCancellationText } from 'c/policyUtils';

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

// Account fields
import ACCOUNT_NAME_FIELD from '@salesforce/schema/Account.Name';
import ACCOUNT_OWNER_FIELD from '@salesforce/schema/Account.Owner.Name';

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
    'VRNA__Policy__c.VRNA__Account__r.RecordType.Name',
    'VRNA__Policy__c.VRNA__Account__r.CreatedDate',
    'VRNA__Policy__c.RecordType.Name',
    'VRNA__Policy__c.Risk_Address__Street__s',
    BILLING_TYPE_FIELD,
    BILLING_FREQUENCY_FIELD,
    'VRNA__Policy__c.Active_Policy__c',
    'VRNA__Policy__c.Is_Claimable__c',
    'VRNA__Policy__c.Is_Policy_Claimed__c',
    'VRNA__Policy__c.VRNA__Superseded_By__c',
    'VRNA__Policy__c.VRNA__Billing_Company__c',
    'VRNA__Policy__c.VRNA__Billing_Company__r.Name',
    'VRNA__Policy__c.VRNA__Billing_Company__r.Carrier_Portal_URL__c',
    NEXT_X_DATE_FIELD,
    TARGET_PREMIUM_FIELD,
    CANCELLATION_DATE_FIELD,
    'VRNA__Policy__c.Policy_Follow_Up_Date__c',
    'VRNA__Policy__c.VRNA__Annualized_Premium__c',
    'VRNA__Policy__c.VRNA__Prior_Expired_Policy__c',
    'VRNA__Policy__c.VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c'
];

export default class RiPolicyHeader extends NavigationMixin(LightningElement) {
    @api recordId;
    @api isDashboardView = false; // Flag to indicate if rendered in dashboard/drawer

    policyRecord;
    error;
    accountPolicies = [];
    categorizedPolicies = [];
    categorizedOpportunities = [];
    isDropdownOpen = false;
    isPolicyDropdownOpen = false;
    isCallModalOpen = false;
    isEmailModalOpen = false;
    isExploreMarketsModalOpen = false;
    isSendProposalModalOpen = false;
    // isIssueDocumentsModalOpen = false; // Commented out - Issue Documents button disabled
    isMarkAsLostModalOpen = false;
    isMarkAsLostLoading = false; // Loading state for Mark as Lost modal
    isSubmitPolicyModalOpen = false;
    isRenewPolicyModalOpen = false;
    isRenewalPrepFormModalOpen = false;
    isReviewRenewalMode = false; // Track if Review Renewal mode
    isRequestDocumentModalOpen = false;
    isSetXDateModalOpen = false;
    isSetXDateLoading = false; // Loading state for Set X-Date modal
    nextXDateValue = null;
    accountId;
    changeRequestRecordTypeIds = {
        pl: null,
        cl: null
    };

    wiredPolicyResult; // Store for refreshApex

    @wire(getRecord, { recordId: '$recordId', fields: POLICY_FIELDS })
    wiredPolicy(result) {
        this.wiredPolicyResult = result; // Store the result for refreshApex
        const { error, data } = result;
        if (data) {
            this.policyRecord = data;
            this.error = undefined;
            this.accountId = getFieldValue(this.policyRecord, ACCOUNT_FIELD);
        } else if (error) {
            this.error = error;
            this.policyRecord = undefined;
            this.accountId = undefined;
        }
    }

    @wire(getRawPolicies, { accountId: '$accountId' })
    wiredPolicies({ error, data }) {
        if (data) {
            // Use same categorization logic as sidebar
            const categorized = this.categorizePolicies(data || []);
            this.accountPolicies = data; // Keep raw data for dropdown
            this.categorizedPolicies = categorized.policies || [];
            this.categorizedOpportunities = categorized.opportunities || [];
        } else if (error) {
            console.error('Error fetching policies', error);
            this.accountPolicies = [];
            this.categorizedPolicies = [];
            this.categorizedOpportunities = [];
        }
    }

    // Categorize policies using same logic as sidebar
    categorizePolicies(allPolicies) {
        const policies = [];
        const opportunities = [];

        for (const policy of allPolicies) {
            const recordTypeDevName = policy.RecordType?.DeveloperName || '';
            const originalStatus = policy.VRNA__Status__c || '';

            // Filter out AOR Prospect status
            if (originalStatus === 'AOR Prospect') {
                continue;
            }

            // Process as policy if it's Written or Remarket with Written status
            if (this.isWrittenPolicy(policy, recordTypeDevName)) {
                policies.push(policy);
            }
            // Process as opportunity if it's Prospective
            else if (this.isProspectiveOpportunity(recordTypeDevName)) {
                opportunities.push(policy);
            }
        }

        return { policies, opportunities };
    }

    isWrittenPolicy(policy, recordTypeDevName) {
        if (!recordTypeDevName) {
            return false;
        }

        // Check if it's a Written record type
        if (recordTypeDevName.startsWith('Written')) {
            return true;
        }

        // Check if it's Remarket record type with Written (Sold) status
        if (recordTypeDevName.startsWith('Remarket')) {
            return this.hasWrittenSoldStatus(policy);
        }

        return false;
    }

    hasWrittenSoldStatus(policy) {
        if (!policy.VRNA__Status__c) {
            return false;
        }
        const status = policy.VRNA__Status__c;
        return status === 'New' || status.includes('Written');
    }

    isProspectiveOpportunity(recordTypeDevName) {
        return recordTypeDevName && recordTypeDevName.startsWith('Prospective');
    }

    /**
     * Checks if a policy is currently active using real-time logic
     * A policy is active when:
     *   - Effective Date <= today AND Expiration Date >= today
     *   - Status is one of: 'New', 'Renewal', 'Pending Cancellation', 'Non-Renewed'
     *   - (CCV policies are already filtered out in controller query)
     * @param {Object} policy - Raw policy record
     * @returns {boolean} True if policy is currently active
     */
    isPolicyActiveRealTime(policy) {
        const VALID_ACTIVE_STATUSES = new Set(['New', 'Renewal', 'Pending Cancellation', 'Non-Renewed']);
        
        const status = policy.VRNA__Status__c;
        const effectiveDate = policy.VRNA__Effective_Date__c;
        const expirationDate = policy.VRNA__Expiration_Date__c;
        
        // Check if status is valid for active policies
        if (!VALID_ACTIVE_STATUSES.has(status)) {
            return false;
        }
        
        // Check if policy is currently effective
        if (!effectiveDate || !expirationDate) {
            return false;
        }
        
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        
        const effDate = new Date(effectiveDate);
        const expDate = new Date(expirationDate);
        effDate.setHours(0, 0, 0, 0);
        expDate.setHours(0, 0, 0, 0);
        
        return effDate <= today && expDate >= today;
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

    // Getters for policy fields
    get policyType() {
        const basePolicyType = getFieldValue(this.policyRecord, POLICY_TYPE_FIELD) || 'Homeowners';
        const riskAddressStreet = getFieldValue(this.policyRecord, 'VRNA__Policy__c.Risk_Address__Street__s');

        // Format: "PolicyType-Street Address" if street address exists
        if (riskAddressStreet && riskAddressStreet.trim()) {
            return `${basePolicyType} - ${riskAddressStreet.trim()}`;
        }

        return basePolicyType;
    }

    get department() {
        return getFieldValue(this.policyRecord, DEPARTMENT_FIELD);
    }

    get policyIconName() {
        const dept = this.department;

        if (dept === 'Personal') {
            return 'standard:person_account';
        } else if (dept === 'Commercial') {
            return 'standard:account';
        } else if (dept === 'Trucking') {
            return 'custom:custom98';
        }

        // Default/General Policy
        return 'standard:custom';
    }

    get status() {
        return getFieldValue(this.policyRecord, STATUS_FIELD) || 'Pre-Qualification';
    }

    get statusTag() {
        // Use same status tag colors as sidebar
        const status = this.status;
        const statusMap = {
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
        return statusMap[status] || { label: status, bgColor: '#F5F7FC', textColor: '#191919' };
    }

    get statusBadgeStyle() {
        return `background-color: ${this.statusTag.bgColor}; color: ${this.statusTag.textColor};`;
    }

    get effectiveDate() {
        const date = getFieldValue(this.policyRecord, EFFECTIVE_DATE_FIELD);
        if (date) {
            const d = new Date(date);
            const month = d.toLocaleString('en-US', { month: 'short' });
            const day = d.getDate();
            const year = d.getFullYear();
            return `${month} ${day}, ${year}`;
        }
        return '';
    }

    get expirationDate() {
        const date = getFieldValue(this.policyRecord, EXPIRATION_DATE_FIELD);
        if (date) {
            const d = new Date(date);
            const month = d.toLocaleString('en-US', { month: 'short' });
            const day = d.getDate();
            const year = d.getFullYear();
            return `${month} ${day}, ${year}`;
        }
        return '';
    }

    get isPolicyExpired() {
        if (!this.isWritten) {
            return false;
        }
        const expirationDate = getFieldValue(this.policyRecord, EXPIRATION_DATE_FIELD);
        if (!expirationDate) {
            return false;
        }
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        const expDate = new Date(expirationDate);
        expDate.setHours(0, 0, 0, 0);
        return expDate < today;
    }

    get cancellationDate() {
        const date = getFieldValue(this.policyRecord, CANCELLATION_DATE_FIELD);
        if (date) {
            const d = new Date(date);
            const month = d.toLocaleString('en-US', { month: 'short' });
            const day = d.getDate();
            const year = d.getFullYear();
            return `${month} ${day}, ${year}`;
        }
        return '';
    }

    get dateLabel() {
        const status = this.status;
        const cancellationStatuses = ['Cancelled', 'Flat Cancelled', 'Pending Cancellation'];
        
        // For cancelled policies, show cancellation date instead of expiration date
        if (this.isWritten && cancellationStatuses.includes(status)) {
            const cancellationDateValue = getFieldValue(this.policyRecord, CANCELLATION_DATE_FIELD);
            if (cancellationDateValue) {
                // Use utility function to get proper cancellation text (handles past/future dates)
                return getCancellationText(cancellationDateValue);
            }
            // If no cancellation date, return empty (no fallback to expiration date)
            return '';
        }
        
        // For Remarket: show "Expires {date}"
        // For others: show "Effective from {date}"
        if (this.isWritten) {
            if (this.expirationDate) {
                // Check if policy is expired
                if (this.isPolicyExpired) {
                    return `Expired on ${this.expirationDate}`;
                }
                return `Expires on ${this.expirationDate}`;
            }
            return '';
        }
        if (this.effectiveDate) {
            return `Effective from ${this.effectiveDate}`;
        }
        return '';
    }

    get accountName() {
        return this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.Name?.value || 'Andrew Gilbert';
    }

    get accountOwner() {
        return this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.Owner?.value?.fields?.Name?.value || 'Mark Tawin';
    }

    get ownerInitials() {
        const owner = this.accountOwner;
        const names = owner.split(' ');
        return names.map(n => n[0]).join('');
    }

    get tier() {
        const customerTier = this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.Customer_Tier__c?.value;
        return customerTier || 'Silver';
    }

    get recordType() {
        return this.policyRecord?.fields?.RecordType?.value?.fields?.Name?.value || 'Prospective PL';
    }

    get leadSource() {
        const referralSource = this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.VRNA__Referral_Source__c?.value;
        return referralSource || 'Manual';
    }

    get isReferralPartner() {
        return this.leadSource === 'Referral Partner';
    }

    get partnerName() {
        return this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.Partner__r?.value?.fields?.Name?.value || 'Referral Partner';
    }

    get partnerId() {
        return this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.Partner__c?.value;
    }

    get partnerUrl() {
        return this.partnerId ? `/${this.partnerId}` : '#';
    }

    get customerSince() {
        // Only show for Written record type
        if (!this.isWritten) {
            return '';
        }

        // Check if account is in Suspect/Prospect status
        // These record types should have blank "Customer Since" field:
        // - Individual Account - Suspect / Prospect
        // - Business Account - Suspect / Prospect
        const accountRecordTypeName = this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.RecordType?.value?.fields?.Name?.value || '';
        const isSuspectOrProspect = accountRecordTypeName && (
            accountRecordTypeName === 'Individual Account - Suspect / Prospect' ||
            accountRecordTypeName === 'Business Account - Suspect / Prospect'
        );

        // If account is Suspect/Prospect, return empty string
        if (isSuspectOrProspect) {
            return '';
        }

        // Only use VRNA__Date_First_Policy_Written__c (effective date from first written policy)
        const firstPolicyDate = this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.VRNA__Date_First_Policy_Written__c?.value;

        if (firstPolicyDate) {
            const date = new Date(firstPolicyDate);
            const month = date.toLocaleString('en-US', { month: 'short' });
            const day = date.getDate();
            const year = date.getFullYear();
            return `${month} ${day}, ${year}`;
        }
        return '';
    }

    get customerSinceProspective() {
        // Only show for Prospective record type
        if (!this.isProspective) {
            return '';
        }

        // Only use VRNA__Date_First_Policy_Written__c (effective date from first written policy)
        // This indicates the account has at least one written policy
        const firstPolicyDate = this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.VRNA__Date_First_Policy_Written__c?.value;

        if (firstPolicyDate) {
            const date = new Date(firstPolicyDate);
            const month = date.toLocaleString('en-US', { month: 'short' });
            const day = date.getDate();
            const year = date.getFullYear();
            return `${month} ${day}, ${year}`;
        }
        return '';
    }

    get showCustomerSinceProspective() {
        return this.isProspective && !!this.customerSinceProspective;
    }

    // Helper method to calculate days between two dates
    calculateDaysBetween(date1, date2) {
        if (!date1 || !date2) {
            return null;
        }
        const d1 = new Date(date1);
        const d2 = new Date(date2);
        // Set time to midnight for accurate day calculation
        d1.setHours(0, 0, 0, 0);
        d2.setHours(0, 0, 0, 0);
        const diffTime = d2 - d1;
        const diffDays = Math.floor(diffTime / (1000 * 60 * 60 * 24));
        return diffDays;
    }

    // Helper method to format days with "Overdue" suffix if negative
    formatDaysWithOverdue(days) {
        if (days === null || days === undefined) {
            return '';
        }
        const absDays = Math.abs(days);
        if (days < 0) {
            return `${absDays} Days Overdue`;
        }
        return `${absDays} Days`;
    }

    // Helper method to calculate account value (total written premium)
    getAccountValue() {
        if (!this.accountPolicies?.length) {
            return 0;
        }

        let totalPremium = 0;
        for (const policy of this.accountPolicies) {
            // Only count active policies using real-time logic
            if (this.isPolicyActiveRealTime(policy)) {
                const initialPremium = policy.VRNA__Initial_Premium_Amount__c || 0;
                totalPremium += initialPremium;
            }
        }
        return totalPremium;
    }

    get annualizedPremium() {
        const initialPremium = getFieldValue(this.policyRecord, INITIAL_PREMIUM_FIELD);
        return initialPremium ? `$${initialPremium.toLocaleString()}` : '$0';
    }

    // ==================== PROSPECTIVE RECORD TYPE GETTERS ====================
    get accountCreationDate() {
        if (!this.isProspective) {
            return '';
        }
        const createdDate = this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.CreatedDate?.value;
        if (createdDate) {
            const date = new Date(createdDate);
            const month = date.toLocaleString('en-US', { month: 'short' });
            const day = date.getDate();
            const year = date.getFullYear();
            return `${month} ${day}, ${year}`;
        }
        return '';
    }

    get daysToEffective() {
        if (!this.isProspective) {
            return null;
        }
        const effectiveDate = getFieldValue(this.policyRecord, EFFECTIVE_DATE_FIELD);
        if (effectiveDate) {
            const today = new Date();
            today.setHours(0, 0, 0, 0);
            return this.calculateDaysBetween(today, effectiveDate);
        }
        return null;
    }

    get showAccountCreationDate() {
        return this.isProspective && !getFieldValue(this.policyRecord, EFFECTIVE_DATE_FIELD);
    }

    get showDaysToEffective() {
        return this.isProspective && !!getFieldValue(this.policyRecord, EFFECTIVE_DATE_FIELD);
    }

    get targetPremium() {
        if (!this.isProspective && !this.isRemarket) {
            return null;
        }
        return getFieldValue(this.policyRecord, TARGET_PREMIUM_FIELD);
    }

    get accountValue() {
        const totalPremium = this.getAccountValue();
        return totalPremium;
    }

    get targetPremiumDisplay() {
        if (!this.isProspective && !this.isRemarket) {
            return '';
        }
        const target = this.targetPremium || 0;
        const accountVal = this.accountValue || 0;
        
        // Format each value individually: show "-" if 0, otherwise show formatted value
        const targetDisplay = target === 0 ? '-' : `$${target.toLocaleString()}`;
        const accountDisplay = accountVal === 0 ? '-' : `$${accountVal.toLocaleString()}`;
        
        return `${targetDisplay} | ${accountDisplay}`;
    }

    get daysToNextFollowUp() {
        if (!this.isProspective || this.status !== 'Not Written (Not Sold)') {
            return null;
        }
        const followUpDate = getFieldValue(this.policyRecord, 'VRNA__Policy__c.Policy_Follow_Up_Date__c');
        if (followUpDate) {
            const today = new Date();
            today.setHours(0, 0, 0, 0);
            return this.calculateDaysBetween(today, followUpDate);
        }
        return null;
    }

    get showDaysToNextFollowUp() {
        return this.isProspective && this.status === 'Not Written (Not Sold)' && 
               !!getFieldValue(this.policyRecord, 'VRNA__Policy__c.Policy_Follow_Up_Date__c');
    }

    get formattedDaysToEffective() {
        const days = this.daysToEffective;
        return days !== null && days !== undefined ? this.formatDaysWithOverdue(days) : '';
    }

    get formattedDaysToNextFollowUp() {
        const days = this.daysToNextFollowUp;
        return days !== null && days !== undefined ? this.formatDaysWithOverdue(days) : '';
    }

    // ==================== REMARKET RECORD TYPE GETTERS ====================
    get customerSinceRemarket() {
        if (!this.isRemarket) {
            return '';
        }
        // Use account's first policy written date (same as Written record type)
        const accountRecordTypeName = this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.RecordType?.value?.fields?.Name?.value || '';
        const isSuspectOrProspect = accountRecordTypeName && (
            accountRecordTypeName === 'Individual Account - Suspect / Prospect' ||
            accountRecordTypeName === 'Business Account - Suspect / Prospect'
        );

        if (isSuspectOrProspect) {
            return '';
        }

        const firstPolicyDate = this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.VRNA__Date_First_Policy_Written__c?.value;
        if (firstPolicyDate) {
            const date = new Date(firstPolicyDate);
            const month = date.toLocaleString('en-US', { month: 'short' });
            const day = date.getDate();
            const year = date.getFullYear();
            return `${month} ${day}, ${year}`;
        }
        return '';
    }

    get showCustomerSinceRemarket() {
        return this.isRemarket && !!this.customerSinceRemarket;
    }

    get daysToExpireRemarket() {
        if (!this.isRemarket) {
            return null;
        }
        // Use prior expired policy's expiration date
        const priorExpiredPolicyExpirationDate = this.policyRecord?.fields?.VRNA__Prior_Expired_Policy__r?.value?.fields?.VRNA__Expiration_Date__c?.value;
        if (priorExpiredPolicyExpirationDate) {
            const today = new Date();
            today.setHours(0, 0, 0, 0);
            return this.calculateDaysBetween(today, priorExpiredPolicyExpirationDate);
        }
        return null;
    }

    get showDaysToExpireRemarket() {
        return this.isRemarket && !!this.policyRecord?.fields?.VRNA__Prior_Expired_Policy__r?.value?.fields?.VRNA__Expiration_Date__c?.value;
    }

    get formattedDaysToExpireRemarket() {
        const days = this.daysToExpireRemarket;
        return days !== null && days !== undefined ? this.formatDaysWithOverdue(days) : '';
    }

    // ==================== WRITTEN RECORD TYPE GETTERS ====================
    get daysToExpireWritten() {
        if (!this.isWritten) {
            return null;
        }
        const expirationDate = getFieldValue(this.policyRecord, EXPIRATION_DATE_FIELD);
        if (expirationDate) {
            const today = new Date();
            today.setHours(0, 0, 0, 0);
            return this.calculateDaysBetween(today, expirationDate);
        }
        return null;
    }

    get showDaysToExpireWritten() {
        if (!this.isWritten) {
            return false;
        }
        const status = this.status;
        const cancellationStatuses = ['Pending Cancellation', 'Flat Cancelled', 'Cancelled'];
        return !cancellationStatuses.includes(status) && !!getFieldValue(this.policyRecord, EXPIRATION_DATE_FIELD);
    }

    get daysToCancel() {
        if (!this.isWritten || this.status !== 'Pending Cancellation') {
            return null;
        }
        const cancellationDate = getFieldValue(this.policyRecord, CANCELLATION_DATE_FIELD);
        if (cancellationDate) {
            const today = new Date();
            today.setHours(0, 0, 0, 0);
            return this.calculateDaysBetween(today, cancellationDate);
        }
        return null;
    }

    get showDaysToCancel() {
        return this.isWritten && this.status === 'Pending Cancellation' && 
               !!getFieldValue(this.policyRecord, CANCELLATION_DATE_FIELD);
    }

    get daysSinceCancellation() {
        if (!this.isWritten) {
            return null;
        }
        const status = this.status;
        if (status !== 'Cancelled' && status !== 'Flat Cancelled') {
            return null;
        }
        const cancellationDate = getFieldValue(this.policyRecord, CANCELLATION_DATE_FIELD);
        if (cancellationDate) {
            const today = new Date();
            today.setHours(0, 0, 0, 0);
            return this.calculateDaysBetween(cancellationDate, today);
        }
        return null;
    }

    get showDaysSinceCancellation() {
        if (!this.isWritten) {
            return false;
        }
        const status = this.status;
        return (status === 'Cancelled' || status === 'Flat Cancelled') && 
               !!getFieldValue(this.policyRecord, CANCELLATION_DATE_FIELD);
    }

    get initialPremiumAmount() {
        return getFieldValue(this.policyRecord, INITIAL_PREMIUM_FIELD);
    }

    get initialPremiumDisplay() {
        if (!this.isWritten) {
            return this.annualizedPremium;
        }
        const initialPremium = this.initialPremiumAmount || 0;
        const accountVal = this.accountValue || 0;
        
        // Format each value individually: show "-" if 0, otherwise show formatted value
        const initialDisplay = initialPremium === 0 ? '-' : `$${initialPremium.toLocaleString()}`;
        const accountDisplay = accountVal === 0 ? '-' : `$${accountVal.toLocaleString()}`;
        return `${initialDisplay} | ${accountDisplay}`;
    }

    get formattedDaysToExpireWritten() {
        const days = this.daysToExpireWritten;
        if (days === null || days === undefined) {
            return '';
        }
        // If policy is expired, show "Expired" instead of "X Days Overdue"
        if (this.isPolicyExpired) {
            return 'Expired';
        }
        return this.formatDaysWithOverdue(days);
    }

    get expiredTextClass() {
        return this.isPolicyExpired ? 'detail-value expired-text' : 'detail-value';
    }

    get formattedDaysToCancel() {
        const days = this.daysToCancel;
        return days !== null && days !== undefined ? this.formatDaysWithOverdue(days) : '';
    }

    get formattedDaysSinceCancellation() {
        const days = this.daysSinceCancellation;
        return days !== null && days !== undefined ? this.formatDaysWithOverdue(days) : '';
    }

    get policiesCount() {
        // Count only Written (active) policies - exclude Remarket policies
        // Uses real-time logic
        if (!this.accountPolicies?.length) {
            return 0;
        }

        return this.accountPolicies.filter(policy =>
            policy.RecordType?.DeveloperName?.startsWith('Written') && this.isPolicyActiveRealTime(policy)
        ).length;
    }

    // Dashboard View Getters
    get issuingCarrier() {
        return this.policyRecord?.fields?.VRNA__Billing_Company__r?.value?.fields?.Name?.value || '';
    }

    get riskState() {
        return getFieldValue(this.policyRecord, POLICY_ISSUING_STATE_FIELD) || '';
    }

    get formattedEffectiveFrom() {
        const effectiveDate = getFieldValue(this.policyRecord, EFFECTIVE_DATE_FIELD);
        if (!effectiveDate) {
            return '';
        }
        const date = new Date(effectiveDate);
        const month = date.toLocaleString('en-US', { month: 'short' });
        const day = date.getDate();
        const year = date.getFullYear();
        return `${month} ${day}, ${year}`;
    }

    get opportunitiesCount() {
        // Count Remarket policies + Prospective policies
        if (!this.accountPolicies?.length) {
            return 0;
        }

        return this.accountPolicies.filter(({ RecordType }) =>
            RecordType?.DeveloperName?.startsWith('Prospective') ||
            RecordType?.DeveloperName?.startsWith('Remarket')
        ).length;
    }

    get policiesLabel() {
        // Removed from CAO Top Banner per requirements
        return '';
    }

    get policiesDisplayValue() {
        // Removed from CAO Top Banner per requirements
        return '';
    }

    get accountUrl() {
        const accountId = getFieldValue(this.policyRecord, ACCOUNT_FIELD);
        return accountId ? `/${accountId}` : '#';
    }

    get policyUrl() {
        return this.recordId ? `/${this.recordId}` : '#';
    }

    // Written policies for dropdown
    get writtenPolicies() {
        return this.accountPolicies
            .filter(policy => {
                const recordTypeName = policy.RecordType?.Name;
                return recordTypeName && recordTypeName.toLowerCase().includes('written');
            })
            .map(policy => ({
                ...policy,
                url: `/${policy.Id}`
            }));
    }

    get hasWrittenPolicies() {
        return this.writtenPolicies.length > 0;
    }

    // Helper to check if record type contains text
    get isProspective() {
        const recordTypeName = this.recordType;
        return recordTypeName && recordTypeName.toLowerCase().includes('prospective');
    }

    get isWritten() {
        const recordTypeName = this.recordType;
        return recordTypeName && recordTypeName.toLowerCase().includes('written');
    }

    get isRemarket() {
        const recordTypeName = this.recordType;
        return recordTypeName && recordTypeName.toLowerCase().includes('remarket');
    }

    // ==================== PROSPECTIVE BUTTONS ====================
    // Helper to check if policy type is Auto, Home, or Trucking
    get isEligibleForIntakeForm() {
        const policyType = getFieldValue(this.policyRecord, POLICY_TYPE_FIELD) || '';
        const department = getFieldValue(this.policyRecord, DEPARTMENT_FIELD) || '';

        // Check for Auto (Personal Auto), Home (Homeowners), or Trucking (department = Trucking)
        return policyType === 'Personal Auto' ||
            policyType === 'Homeowners' ||
            department === 'Trucking';
    }

    get showSendIntakeForm() {
        // Show only for Pre-Qualification status and eligible policy types (Auto, Home, Trucking)
        return this.isProspective &&
            this.status === 'Pre-Qualification' &&
            this.isEligibleForIntakeForm;
    }

    get showStartQuoting() {
        if (this.isProspective) {
            // Show for: Pre-Qualification, Quoting, Submission to Carrier(s), Proposal
            return ['Pre-Qualification', 'Quoting', 'Submission to Carrier(s)', 'Proposal'].includes(this.status);
        }
        return false;
    }

    get showSendProposal() {
        if (this.isProspective) {
            // Show for: Quoting, Submission to Carrier(s), Proposal
            return ['Quoting', 'Submission to Carrier(s)', 'Proposal'].includes(this.status);
        }
        return false;
    }

    get isProposalStage() {
        // Check if we're in Proposal stage for conditional button ordering
        return this.isProspective && this.status === 'Proposal';
    }

    get showInsertBillingPrimary() {
        // Visibility Rule: (Status = Pending OR Status = Written (Sold))
        // AND Billing Type = Agency
        // AND Has Insert Billing Permission
        // AND Billing Frequency = Annual
        if (!this.isProspective) {
            return false;
        }

        const statusMatch = this.status === 'Pending' || this.status === 'Written (Sold)';
        const billingType = getFieldValue(this.policyRecord, BILLING_TYPE_FIELD);
        const billingFrequency = getFieldValue(this.policyRecord, BILLING_FREQUENCY_FIELD);

        return statusMatch &&
            billingType === 'Agency' &&
            hasInsertBillingPermission &&
            billingFrequency === 'Annual';
    }

    get showSetXDate() {
        // Show for Not Written (Not Sold) status
        return this.isProspective && this.status === 'Not Written (Not Sold)';
    }

    get showWon() {
        if (this.isProspective) {
            // Show for: Pre-Qualification, Quoting, Submission to Carrier(s), Proposal, Pending
            return ['Pre-Qualification', 'Quoting', 'Submission to Carrier(s)', 'Proposal', 'Pending'].includes(this.status);
        }
        return false;
    }

    get showLost() {
        if (this.isProspective) {
            // Show for: Pre-Qualification, Quoting, Submission to Carrier(s), Proposal, Pending
            return ['Pre-Qualification', 'Quoting', 'Submission to Carrier(s)', 'Proposal', 'Pending'].includes(this.status);
        }
        if (this.isRemarket) {
            return ['Renewal Prep', 'Policy Review', 'Quoting', 'Submission to Carrier(s)', 'Proposal', 'Pending'].includes(this.status);
        }
        return false;
    }

    // Show Won/Lost group for Prospective (specific statuses)
    get showWonLostGroup() {
        if (this.isProspective) {
            return ['Pre-Qualification', 'Quoting', 'Submission to Carrier(s)', 'Proposal', 'Pending'].includes(this.status);
        }
        return false;
    }

    // Dynamic button classes based on status and primary action
    get startQuotingClass() {
        return this.primaryButton === 'Start Quoting' ? 'btn-primary-dark' : 'btn-primary';
    }

    get sendProposalClass() {
        return this.primaryButton === 'Send Proposal' ? 'btn-primary-dark' : 'btn-primary';
    }

    get quoteAssistClass() {
        return this.primaryButton === 'Quote Assist' ? 'btn-primary-dark' : 'btn-primary';
    }

    get renewalPrepFormClass() {
        return this.primaryButton === 'Renewal Prep Form' ? 'btn-primary-dark' : 'btn-primary';
    }

    get carrierLoginClass() {
        return 'btn-primary';
    }

    get reviewRenewalClass() {
        return 'btn-primary';
    }

    get wonButtonClass() {
        return 'btn-secondary-left';
    }

    get lostButtonClass() {
        return 'btn-secondary-right';
    }

    get markAsRenewedButtonClass() {
        return 'btn-secondary-left';
    }

    get wonButtonLabel() {
        return 'Won';
    }

    // ==================== MORE ACTIONS DROPDOWN VISIBILITY ====================

    // Prospective More Actions
    get showQuoteAssistDropdown() {
        if (!this.isProspective) {
            return false;
        }
        // Quote Assist (Till proposal) - show until Proposal status
        const allowedStatuses = ['Pre-Qualification', 'Quoting', 'Submission to Carrier(s)', 'Proposal'];
        return allowedStatuses.includes(this.status);
    }

    get showSendProposalDropdown() {
        // Send Proposal (Only on Pre-Qualification) for the More Actions
        return this.isProspective && this.status === 'Pre-Qualification';
    }

    // Written More Actions
    get showInsertBillingDropdown() {
        // Same visibility rule for Written policies in dropdown
        if (!this.isWritten) {
            return false;
        }

        const billingType = getFieldValue(this.policyRecord, BILLING_TYPE_FIELD);
        const billingFrequency = getFieldValue(this.policyRecord, BILLING_FREQUENCY_FIELD);

        return billingType === 'Agency' &&
            hasInsertBillingPermission &&
            billingFrequency === 'Annual';
    }

    get showCreateComplianceTask() {
        // Visibility Rule: Written policies AND
        // (RNG_Edit_Compliance_Task_Permission_Set = true OR Bypass_Object_Validation_Rules = true)
        if (!this.isWritten) {
            return false;
        }

        return hasEditComplianceTaskPermission || hasBypassObjectValidationRules;
    }

    get showClaimPolicy() {
        // Visibility Rule: RecordType.DeveloperName CONTAINS "Written"
        // AND Is_Claimable__c = true
        // AND Is_Policy_Claimed__c = false
        if (!this.isWritten) {
            return false;
        }

        const isClaimable = getFieldValue(this.policyRecord, 'VRNA__Policy__c.Is_Claimable__c');
        const isPolicyClaimed = getFieldValue(this.policyRecord, 'VRNA__Policy__c.Is_Policy_Claimed__c');

        return isClaimable === true && isPolicyClaimed === false;
    }

    // Remarket Primary Buttons
    get showSendProposalRemarketPrimary() {
        // Send Proposal as primary button only for Quoting, Submission to Carrier(s), Proposal
        // NOT in More Actions, and NOT for Renewal Prep or Policy Review
        if (!this.isRemarket) {
            return false;
        }
        const allowedStatuses = ['Quoting', 'Submission to Carrier(s)', 'Proposal'];
        return allowedStatuses.includes(this.status);
    }

    get showStartQuotingRemarketDropdown() {
        if (!this.isRemarket) {
            return false;
        }
        // Only show for specific statuses: Renewal Prep, Policy Review, Quoting, Submission to Carrier(s), Proposal
        const allowedStatuses = ['Renewal Prep', 'Policy Review', 'Quoting', 'Submission to Carrier(s)', 'Proposal'];
        return allowedStatuses.includes(this.status);
    }


    // Common Actions
    get showAcordApplication() {
        return true; // Always show for all record types
    }

    get showAcordCancellation() {
        return true; // Always show for all record types
    }

    // ==================== WRITTEN BUTTONS ====================
    get showRenewPolicy() {
        return this.isWritten && ['New', 'Renewal', 'Expired'].includes(this.status) && !this.hasSupersededPolicy;
    }

    get showRemarket() {
        return this.isWritten && ['Cancelled', 'Non-Renewed', 'Pending Cancellation', 'Flat Cancelled'].includes(this.status) && !this.hasSupersededPolicy;
    }

    get showCancel() {
        return this.isWritten && ['New', 'Renewal'].includes(this.status);
    }

    get showReinstate() {
        return this.isWritten && ['Cancelled', 'Pending Cancellation', 'Flat Cancelled'].includes(this.status);
    }

    get showPolicyChange() {
        return this.isWritten;
    }

    get hasSupersededPolicy() {
        if (!this.policyRecord) {
            return false;
        }
        const supersededBy = getFieldValue(this.policyRecord, 'VRNA__Policy__c.VRNA__Superseded_By__c');
        return supersededBy !== null && supersededBy !== undefined;
    }

    // ==================== WRITTEN BUTTON PRIMARY/SECONDARY LOGIC ====================
    // Get primary button for Written policies based on status
    get writtenPrimaryButton() {
        if (!this.isWritten) {
            return null;
        }

        const status = this.status;

        // New: Renew Policy (primary)
        if (status === 'New') {
            return this.showRenewPolicy ? 'Renew Policy' : null;
        }

        // Renewal: Renew Policy (primary)
        if (status === 'Renewal') {
            return this.showRenewPolicy ? 'Renew Policy' : null;
        }

        // Cancelled: Reinstate (primary)
        if (status === 'Cancelled') {
            return this.showReinstate ? 'Reinstate' : null;
        }

        // Non-Renewed: Remarket (primary)
        if (status === 'Non-Renewed') {
            return this.showRemarket ? 'Remarket' : null;
        }

        // Expired: Renew Policy (primary)
        if (status === 'Expired') {
            return this.showRenewPolicy ? 'Renew Policy' : null;
        }

        // Pending Cancellation: Reinstate (primary)
        if (status === 'Pending Cancellation') {
            return this.showReinstate ? 'Reinstate' : null;
        }

        // Flat Cancelled: Reinstate (primary)
        if (status === 'Flat Cancelled') {
            return this.showReinstate ? 'Reinstate' : null;
        }

        return null;
    }

    // Get secondary buttons for Written policies based on status
    get writtenSecondaryButtons() {
        if (!this.isWritten) {
            return [];
        }

        const status = this.status;
        const primaryBtn = this.writtenPrimaryButton;
        const secondaryButtons = [];

        // New: Cancel, Policy Change (Renew Policy is primary)
        if (status === 'New') {
            if (this.showCancel && primaryBtn !== 'Cancel') {
                secondaryButtons.push('Cancel');
            }
            if (this.showPolicyChange && primaryBtn !== 'Policy Change') {
                secondaryButtons.push('Policy Change');
            }
        }

        // Renewal: Cancel, Policy Change (Renew Policy is primary)
        else if (status === 'Renewal') {
            if (this.showCancel && primaryBtn !== 'Cancel') {
                secondaryButtons.push('Cancel');
            }
            if (this.showPolicyChange && primaryBtn !== 'Policy Change') {
                secondaryButtons.push('Policy Change');
            }
        }

        // Cancelled: Remarket, Policy Change (Reinstate is primary)
        else if (status === 'Cancelled') {
            if (this.showRemarket && primaryBtn !== 'Remarket') {
                secondaryButtons.push('Remarket');
            }
            if (this.showPolicyChange && primaryBtn !== 'Policy Change') {
                secondaryButtons.push('Policy Change');
            }
        }

        // Non-Renewed: Policy Change (Remarket is primary)
        else if (status === 'Non-Renewed') {
            if (this.showPolicyChange && primaryBtn !== 'Policy Change') {
                secondaryButtons.push('Policy Change');
            }
        }

        // Expired: Policy Change (Renew Policy is primary)
        else if (status === 'Expired') {
            if (this.showPolicyChange && primaryBtn !== 'Policy Change') {
                secondaryButtons.push('Policy Change');
            }
        }

        // Pending Cancellation: Remarket, Policy Change (Reinstate is primary)
        else if (status === 'Pending Cancellation') {
            if (this.showRemarket && primaryBtn !== 'Remarket') {
                secondaryButtons.push('Remarket');
            }
            if (this.showPolicyChange && primaryBtn !== 'Policy Change') {
                secondaryButtons.push('Policy Change');
            }
        }

        // Flat Cancelled: Policy Change (Remarket is primary)
        else if (status === 'Flat Cancelled') {
            if (this.showRemarket && primaryBtn !== 'Remarket') {
                secondaryButtons.push('Remarket');
            }
            if (this.showPolicyChange && primaryBtn !== 'Policy Change') {
                secondaryButtons.push('Policy Change');
            }
        }

        return secondaryButtons;
    }

    // Check if we should show primary button (even if it might be hidden by conditions)
    get shouldShowWrittenPrimaryButton() {
        return this.writtenPrimaryButton !== null;
    }

    // Check if we have multiple secondary buttons (for grouping)
    get hasMultipleSecondaryButtons() {
        return this.writtenSecondaryButtons.length > 1;
    }

    // Getters to check if specific buttons are in secondary buttons array
    get showCancelAsSecondary() {
        return this.writtenSecondaryButtons.includes('Cancel');
    }

    get showRemarketAsSecondary() {
        return this.writtenSecondaryButtons.includes('Remarket');
    }

    get showPolicyChangeAsSecondary() {
        return this.writtenSecondaryButtons.includes('Policy Change');
    }

    // Getters to check if specific buttons are primary
    get isRenewPolicyPrimary() {
        return this.primaryButton === 'Renew Policy';
    }

    get isReinstatePrimary() {
        return this.primaryButton === 'Reinstate';
    }

    get isRemarketPrimary() {
        return this.primaryButton === 'Remarket';
    }

    // Button class getters for Written buttons
    get reinstateButtonClass() {
        return this.writtenPrimaryButton === 'Reinstate' ? 'btn-primary-dark' : 'btn-primary';
    }

    // ==================== REMARKET BUTTONS ====================
    get showQuoteAssistPrimary() {
        // Quote Assist is available until Proposal status, not in Pending
        return this.isRemarket && ['Renewal Prep', 'Policy Review', 'Quoting', 'Submission to Carrier(s)', 'Proposal'].includes(this.status);
    }

    get showCarrierLogin() {
        // Show Carrier Login for Renewal Prep status only
        // Only show if Billing Company exists and carrier portal URL is available
        if (!this.isRemarket || this.status !== 'Renewal Prep') {
            return false;
        }

        const billingCompany = getFieldValue(this.policyRecord, 'VRNA__Policy__c.VRNA__Billing_Company__c');
        const billingCompanyPortalUrl = this.policyRecord?.fields?.VRNA__Billing_Company__r?.value?.fields?.Carrier_Portal_URL__c?.value;

        return billingCompany && billingCompanyPortalUrl;
    }

    get carrierPortalUrl() {
        // Get carrier portal URL from Billing Company only
        const billingCompanyPortalUrl = this.policyRecord?.fields?.VRNA__Billing_Company__r?.value?.fields?.Carrier_Portal_URL__c?.value;

        return billingCompanyPortalUrl || '';
    }

    get formattedCarrierPortalUrl() {
        // Format carrier portal URL - append https:// if missing http/https
        const portalUrl = this.carrierPortalUrl;
        if (!portalUrl) return '';
        const trimmedUrl = portalUrl.trim();
        if (!trimmedUrl) return '';
        return trimmedUrl.startsWith('http') ? trimmedUrl : `https://${trimmedUrl}`;
    }

    get showReviewRenewal() {
        // Show Review Renewal for Policy Review status
        return this.isRemarket && this.status === 'Policy Review';
    }

    get showAddQuote() {
        // Show Add Quote for Quoting, Submission to Carrier(s), and Proposal statuses
        return this.isRemarket && ['Quoting', 'Submission to Carrier(s)', 'Proposal'].includes(this.status);
    }

    get showRenewalPrepForm() {
        // Renewal Prep Form moved to More Actions, so not shown as primary button
        return false;
    }

    get showRenewalPrepFormDropdown() {
        // Show Renewal Prep Form in More Actions for Renewal Prep status
        return this.isRemarket && this.status === 'Renewal Prep';
    }

    get showMarkAsRenewed() {
        return this.isRemarket && ['Renewal Prep', 'Policy Review', 'Quoting', 'Submission to Carrier(s)', 'Proposal', 'Pending'].includes(this.status);
    }

    get showRequestDocument() {
        // Show Request Document for both Prospective and Remarket policies in Pending status
        return (this.isProspective || this.isRemarket) && this.status === 'Pending';
    }

    get showInsertBillingRemarket() {
        // Same visibility rule for Remarket policies
        if (!this.isRemarket) {
            return false;
        }

        const statusMatch = this.status === 'Pending' || this.status === 'Written (Sold)';
        const billingType = getFieldValue(this.policyRecord, BILLING_TYPE_FIELD);
        const billingFrequency = getFieldValue(this.policyRecord, BILLING_FREQUENCY_FIELD);

        return statusMatch &&
            billingType === 'Agency' &&
            hasInsertBillingPermission &&
            billingFrequency === 'Annual';
    }

    // Show Won/Lost group for Remarket (specific statuses)
    get showRemarketWonLostGroup() {
        return this.isRemarket && ['Renewal Prep', 'Policy Review', 'Quoting', 'Submission to Carrier(s)', 'Proposal', 'Pending'].includes(this.status);
    }

    // Primary button logic - the dark blue highlighted button
    // Based on requirements: Primary button is the first action button in the list
    get primaryButton() {
        if (this.isProspective) {
            if (this.status === 'Pre-Qualification') {
                // Primary: Send Intake Form (if eligible), otherwise Start Quoting
                if (this.showSendIntakeForm) {
                    return 'Send Intake Form';
                }
                return 'Start Quoting';
            } else if (this.status === 'Quoting') {
                return 'Start Quoting';
            } else if (this.status === 'Submission to Carrier(s)') {
                return 'Start Quoting';
            } else if (this.status === 'Proposal') {
                return 'Send Proposal';
            } else if (this.status === 'Pending') {
                // Primary: Request Document (first), then Insert Billing (if available), otherwise Won
                if (this.showRequestDocument) {
                    return 'Request Document';
                } else if (this.showInsertBillingPrimary) {
                    return 'Insert Billing';
                }
                return 'Won';
            } else if (this.status === 'Not Written (Not Sold)') {
                return 'Set X-Date';
            }
        } else if (this.isWritten) {
            // Use the writtenPrimaryButton getter for Written policies
            return this.writtenPrimaryButton;
        } else if (this.isRemarket) {
            // For Remarket, Quote Assist is primary until Proposal status (not in Pending)
            if (['Renewal Prep', 'Policy Review', 'Quoting', 'Submission to Carrier(s)', 'Proposal'].includes(this.status)) {
                return 'Quote Assist';
            } else if (this.status === 'Pending') {
                // Primary: Request Document (first), then Insert Billing (if available), otherwise Mark as Renewed
                if (this.showRequestDocument) {
                    return 'Request Document';
                } else if (this.showInsertBillingRemarket) {
                    return 'Insert Billing';
                }
                return 'Mark as Renewed';
            }
        }
        return null;
    }

    // Button class getters
    get sendIntakeFormClass() {
        return this.primaryButton === 'Send Intake Form' ? 'btn-primary-dark' : 'btn-primary';
    }

    get sendProposalClass() {
        return this.primaryButton === 'Send Proposal' ? 'btn-primary-dark' : 'btn-primary';
    }

    get insertBillingClass() {
        return this.primaryButton === 'Insert Billing' ? 'btn-primary-dark' : 'btn-primary';
    }

    get requestDocumentClass() {
        return this.primaryButton === 'Request Document' ? 'btn-primary-dark' : 'btn-primary';
    }

    get setXDateClass() {
        return this.primaryButton === 'Set X-Date' ? 'btn-primary-dark' : 'btn-primary';
    }

    get renewPolicyClass() {
        return this.primaryButton === 'Renew Policy' ? 'btn-primary-dark' : 'btn-primary';
    }

    get remarketClass() {
        return this.primaryButton === 'Remarket' ? 'btn-primary-dark' : 'btn-primary';
    }

    get issueDocumentsClass() {
        return this.showPolicyChange ? 'btn-secondary-right' : 'btn-secondary-left';
    }

    get showQuoteViaQuoteRush() {
        return false; // Removed from new requirements
    }

    get showSyncQuoteRush() {
        return false; // Removed from new requirements
    }

    get showChangeRecordType() {
        return false;
    }

    get showDelete() {
        return hasDeleteButtonPermission;
    }

    // Dropdown toggle
    toggleDropdown(event) {
        event.stopPropagation();
        this.isDropdownOpen = !this.isDropdownOpen;
    }

    // Policy dropdown toggle
    togglePolicyDropdown(event) {
        event.stopPropagation();
        this.isPolicyDropdownOpen = !this.isPolicyDropdownOpen;
    }

    // Close dropdown when clicking outside or scrolling
    connectedCallback() {
        // Bind handlers once and store references
        this._boundHandleOutsideClick = this.handleOutsideClick.bind(this);
        this._boundHandleScroll = this.handleScroll.bind(this);

        document.addEventListener('click', this._boundHandleOutsideClick);
        window.addEventListener('scroll', this._boundHandleScroll, true);
    }

    disconnectedCallback() {
        // Remove the stored references
        if (this._boundHandleOutsideClick) {
            document.removeEventListener('click', this._boundHandleOutsideClick);
        }
        if (this._boundHandleScroll) {
            window.removeEventListener('scroll', this._boundHandleScroll, true);
        }
    }

    handleScroll() {
        // Close both dropdowns when scrolling
        if (this.isDropdownOpen) {
            this.isDropdownOpen = false;
        }
        if (this.isPolicyDropdownOpen) {
            this.isPolicyDropdownOpen = false;
        }
    }

    handleOutsideClick(event) {
        // Check if click is outside more-actions dropdown
        const moreActionsDropdown = this.template.querySelector('.more-actions');
        if (moreActionsDropdown && !moreActionsDropdown.contains(event.target) && this.isDropdownOpen) {
            this.isDropdownOpen = false;
        }

        // Check if click is outside policy dropdown
        const policyDropdown = this.template.querySelector('.policy-dropdown');
        if (policyDropdown && !policyDropdown.contains(event.target) && this.isPolicyDropdownOpen) {
            this.isPolicyDropdownOpen = false;
        }
    }

    // Button handlers - PROSPECTIVE
    handleSendIntakeForm() {
        // Navigate to Account's Send Outreach Quick Action
        if (this.accountId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__webPage',
                attributes: {
                    url: `/lightning/action/quick/Account.Send_Outreach?objectApiName=Account&context=RECORD_DETAIL&recordId=${this.accountId}`
                }
            });
        }
    }

    handleSendProposal() {
        // Open Send Proposal modal
        this.isSendProposalModalOpen = true;
    }

    handleStartQuoting() {
        // Open Explore Markets modal with Market Access Table
        this.isExploreMarketsModalOpen = true;
    }

    handleWon() {
        // For Remarket record types, open Renew Policy modal
        // For other record types, open Submit Policy modal
        const recordTypeName = this.recordType || '';
        if (recordTypeName.toLowerCase().includes('remarket')) {
            this.isRenewPolicyModalOpen = true;
        } else {
            this.isSubmitPolicyModalOpen = true;
        }
    }

    handleLost() {
        // Open Mark as Lost modal
        this.isMarkAsLostModalOpen = true;
    }

    handleSetXDate() {
        this.isDropdownOpen = false;
        this.nextXDateValue = getFieldValue(this.policyRecord, NEXT_X_DATE_FIELD);
        this.isSetXDateModalOpen = true;
    }

    handleCloseSetXDateModal() {
        // Prevent closing modal while saving
        if (this.isSetXDateLoading) {
            return;
        }
        this.isSetXDateModalOpen = false;
    }

    handleXDateChange(event) {
        this.nextXDateValue = event.target.value;
    }

    async handleSaveXDate() {
        // Show loading overlay
        this.isSetXDateLoading = true;

        try {
            await updateRecord({
                fields: {
                    Id: this.recordId,
                    [NEXT_X_DATE_FIELD.fieldApiName]: this.nextXDateValue
                }
            });

            this.isSetXDateModalOpen = false;
            this.dispatchEvent(new ShowToastEvent({ title: 'Success', message: 'Next X-Date updated successfully', variant: 'success' }));
            refreshApex(this.wiredPolicyResult);
        } catch (error) {
            this.dispatchEvent(new ShowToastEvent({ title: 'Error', message: error.body?.message || 'Failed to update Next X-Date', variant: 'error' }));
        } finally {
            // Hide loading overlay
            this.isSetXDateLoading = false;
        }
    }

    handleRenewalPrepForm() {
        // Open Renewal Prep Form modal for Remarket policies
        this.isReviewRenewalMode = false;
        this.isRenewalPrepFormModalOpen = true;
    }

    handleReviewRenewal() {
        // Review Renewal opens the same Renewal Prep Form but with review summary
        // The modal title will be "Review Renewal" instead of "Renewal Preparation"
        this.isReviewRenewalMode = true;
        this.isRenewalPrepFormModalOpen = true;
    }

    handleCarrierLogin() {
        // Navigate to carrier portal URL using formatted URL (same logic as ri_carrierLink)
        const formattedUrl = this.formattedCarrierPortalUrl;
        if (formattedUrl) {
            window.open(formattedUrl, '_blank', 'noopener,noreferrer');
        }
    }

    handleAddQuote() {
        // Add Quote functionality - open Explore Markets modal
        this.isExploreMarketsModalOpen = true;
    }

    handleRequestDocument() {
        // Open Request Document modal for Remarket policies in Pending status
        this.isRequestDocumentModalOpen = true;
    }

    handleCloseRequestDocumentModal() {
        this.isRequestDocumentModalOpen = false;
    }

    handleRequestDocumentCreated() {
        // Refresh the policy record after document request is created
        if (this.wiredPolicyResult) {
            refreshApex(this.wiredPolicyResult);
        }
        this.isRequestDocumentModalOpen = false;
    }

    handleMarkAsRenewed() {
        // For Remarket record types, open Renew Policy modal
        this.isRenewPolicyModalOpen = true;
    }

    handleQuoteAssist() {
        // Close dropdown if it's open (in case called from More Actions)
        if (this.isDropdownOpen) {
            this.isDropdownOpen = false;
        }
        this.invokeQuickAction('Quote_Assist');
    }

    // Button handlers - WRITTEN
    handleRenewPolicy() {
        // Check if renewal policy exists first
        checkPolicyAndRedirect({ policyId: this.recordId })
            .then((result) => {
                // If renewal policy exists, show modal to navigate to existing renewal
                if (result) {
                    // Open RI_Renew modal (rI_RenewRewriteModalLWC) to handle navigation to existing renewal
                    this[NavigationMixin.Navigate]({
                        type: 'standard__webPage',
                        attributes: {
                            url: `/lightning/action/quick/VRNA__Policy__c.RI_Renew?objectApiName=VRNA__Policy__c&context=RECORD_DETAIL&recordId=${this.recordId}`
                        }
                    });
                } else {
                    // No renewal exists, navigate directly to standard Renew action
                    this[NavigationMixin.Navigate]({
                        type: 'standard__webPage',
                        attributes: {
                            url: `/lightning/action/quick/VRNA__Policy__c.VRNA__Renew?objectApiName=VRNA__Policy__c&context=RECORD_DETAIL&recordId=${this.recordId}`
                        }
                    });
                }
            })
            .catch((error) => {
                // Log error and do not navigate
                console.error('Error checking for renewal policy:', error);
            });
    }

    handleRemarket() {
        // Remarket Quick Action (opens ri_RemarketAction)
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/lightning/action/quick/VRNA__Policy__c.Remarket?objectApiName=VRNA__Policy__c&context=RECORD_DETAIL&recordId=${this.recordId}`
            }
        });
    }

    handlePolicyChange() {
        // Determine record type based on department
        const department = getFieldValue(this.policyRecord, DEPARTMENT_FIELD);
        const recordTypeId = department === 'Personal'
            ? this.changeRequestRecordTypeIds.pl
            : this.changeRequestRecordTypeIds.cl;

        if (!recordTypeId) {
            console.error('Unable to determine record type for Policy Change');
            return;
        }

        const defaultValues = encodeDefaultFieldValues({
            VRNA__Policy__c: this.recordId
        });

        // Navigate to new Change Request Endorsement page
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'VRNA__Change_Request_Endorsement__c',
                actionName: 'new'
            },
            state: {
                defaultFieldValues: defaultValues,
                recordTypeId: recordTypeId
            }
        });
    }

    handleCancel() {
        // Determine record type based on department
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

        // Navigate to new Change Request Endorsement page
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'VRNA__Change_Request_Endorsement__c',
                actionName: 'new'
            },
            state: {
                defaultFieldValues: defaultValues,
                recordTypeId: recordTypeId
            }
        });
    }

    handleReinstate() {
        // Determine record type based on department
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

        // Navigate to new Change Request Endorsement page
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'VRNA__Change_Request_Endorsement__c',
                actionName: 'new'
            },
            state: {
                defaultFieldValues: defaultValues,
                recordTypeId: recordTypeId
            }
        });
    }

    // Commented out - Issue Documents button disabled
    // handleIssueDocuments() {
    //     console.log('Issue Documents clicked - recordId:', this.recordId);
    //     this.isIssueDocumentsModalOpen = true;
    // }

    // handleCloseIssueDocumentsModal() {
    //     this.isIssueDocumentsModalOpen = false;
    // }

    // MORE ACTIONS HANDLERS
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

    handleAcordApplication() {
        this.isDropdownOpen = false;
        // Custom Button - navigate to Visualforce page (Veruna_AcordApplication)
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/apex/VRNA__Veruna_AcordApplication?id=${this.recordId}`
            }
        });
    }

    handleAcordCancellation() {
        this.isDropdownOpen = false;
        // Custom Button - navigate to Visualforce page (VerunaAcordCancellationPage)
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/apex/VRNA__VerunaAcordCancellationPage?id=${this.recordId}`
            }
        });
    }

    handleInsertBilling() {
        this.isDropdownOpen = false;
        // Custom Button - navigate to Visualforce page
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/apex/VRAS__InsertBilling?id=${this.recordId}`
            }
        });
    }

    handleQuoteViaQuoteRush() {
        this.isDropdownOpen = false;
        this.invokeQuickAction('Quote_via_QuoteRush');
    }

    handleSyncQuoteRush() {
        this.isDropdownOpen = false;
        this.invokeQuickAction('Sync_with_QuoteRush');
    }

    handleChangeRecordType() {
        this.isDropdownOpen = false;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                objectApiName: 'VRNA__Policy__c',
                actionName: 'view'
            }
        });
    }

    handleDelete() {
        this.isDropdownOpen = false;
        if (confirm('Are you sure you want to delete this policy? This action cannot be undone.')) {
            deleteRecord(this.recordId)
                .then(() => {
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Success',
                            message: 'Policy deleted successfully',
                            variant: 'success'
                        })
                    );
                    // Refresh the page
                    window.location.reload();
                })
                .catch(error => {
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Error deleting policy',
                            message: error.body ? error.body.message : error.message,
                            variant: 'error'
                        })
                    );
                });
        }
    }

    // Helper method to invoke Quick Actions using NavigationMixin
    invokeQuickAction(actionName) {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/lightning/action/quick/VRNA__Policy__c.${actionName}?objectApiName=VRNA__Policy__c&context=RECORD_DETAIL&recordId=${this.recordId}`
            }
        });
    }

    // Modal handlers for Call and Email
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

    // Modal handler for Explore Markets
    handleCloseExploreMarketsModal() {
        this.isExploreMarketsModalOpen = false;
    }

    // Modal handler for Send Proposal
    handleCloseSendProposalModal() {
        this.isSendProposalModalOpen = false;
    }

    // Modal handler for Mark as Lost
    handleCloseMarkAsLostModal() {
        this.isMarkAsLostModalOpen = false;
    }

    async handleMarkAsLost(event) {
        // Get the lost policies data from the event dispatched by the modal
        const lostPoliciesData = event.detail?.lostPoliciesData;

        if (!lostPoliciesData || lostPoliciesData.length === 0) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'No policy data provided',
                    variant: 'error'
                })
            );
            this.isMarkAsLostModalOpen = false;
            return;
        }

        // Show loading overlay
        this.isMarkAsLostLoading = true;

        try {
            // Call the Apex method to update the policy status
            await markAsLost({ requestDto: lostPoliciesData });

            // Close the modal
            this.isMarkAsLostModalOpen = false;

            // Show success toast
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: 'Policy marked as lost successfully',
                    variant: 'success'
                })
            );

            // Refresh the policy record to show updated status
            if (this.wiredPolicyResult) {
                await refreshApex(this.wiredPolicyResult);
            }
        } catch (error) {
            // Show error toast
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Error marking policy as lost: ' + (error?.body?.message || error?.message || 'Unknown error'),
                    variant: 'error'
                })
            );
            console.error('Error marking policy as lost:', error);
        } finally {
            // Hide loading overlay
            this.isMarkAsLostLoading = false;
        }
    }

    // Modal handler for Submit Policy
    handleCloseSubmitPolicyModal() {
        this.isSubmitPolicyModalOpen = false;
    }

    handleSubmitPolicy() {
        // Handle the submit policy event and reload the page
        this.isSubmitPolicyModalOpen = false;
        setTimeout(() => {
            window.location.reload();
        }, 2000);
    }

    // Modal handler for Renew Policy
    handleCloseRenewPolicyModal() {
        this.isRenewPolicyModalOpen = false;
    }

    handlePolicyRenewed(event) {
        // Handle the policy renewed event and reload the page
        const message = event.detail?.message || 'Policy renewed successfully. Reloading page...';
        this.isRenewPolicyModalOpen = false;
        // In a real implementation, you would show a toast here
        setTimeout(() => {
            window.location.reload();
        }, 2000);
    }

    // Modal handler for Renewal Prep Form
    handleCloseRenewalPrepFormModal() {
        this.isRenewalPrepFormModalOpen = false;
        this.isReviewRenewalMode = false;
    }

    // Get selected policies for Mark as Lost component
    get selectedPolicies() {
        const policyData = {
            Id: this.recordId,
            Name: getFieldValue(this.policyRecord, NAME_FIELD),
            VRNA__Expiration_Date__c: getFieldValue(this.policyRecord, EXPIRATION_DATE_FIELD)
        };
        return [policyData];
    }

    // Get action row data for PolicyPipelineMarketAccess component
    get policyActionRow() {
        if (!this.policyRecord) {
            return null;
        }
        return {
            Id: this.recordId,
            VRNA__Department__c: getFieldValue(this.policyRecord, DEPARTMENT_FIELD),
            VRNA__Policy_Type__c: getFieldValue(this.policyRecord, POLICY_TYPE_FIELD),
            VRNA__Policy_Issuing_State_picklist__c: getFieldValue(this.policyRecord, POLICY_ISSUING_STATE_FIELD)
        };
    }

    // Get pipeline type for Mark as Lost modal - set to 'renewal_pipeline' for Remarket policies
    get markAsLostPipelineType() {
        return this.isRemarket ? 'renewal_pipeline' : null;
    }
}
