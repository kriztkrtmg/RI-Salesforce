/**
 * Policy Utilities
 * Central export file for all policy-related utility functions
 */

// Export date formatting utilities
export {
    formatDate,
    getExpirationText,
    getEffectiveText,
    getCancellationText,
    getPendingCancellationText,
    compareDatesAsc
} from './dateFormattingUtils';

// Export policy status utilities
export {
    STATUS_EXPIRING,
    STATUS_ACTIVE,
    STATUS_EXPIRED,
    STATUS_CANCELLED,
    STATUS_FLAT_CANCELLED,
    STATUS_PENDING_CANCELLATION,
    STATUS_NON_RENEWED,
    STATUS_REMARKET,
    getStatusTag,
    getExpiringThreshold,
    isPolicyExpired,
    isPolicyExpiring,
    isCancelledWithinDays,
    setPolicyStatus,
    hasWrittenSoldStatus,
    getBasePolicyType,
    formatPolicyTypeWithAddress
} from './policyStatusUtils';

// Export policy sorting utilities
export {
    getStatusPriority,
    sortPolicies,
    getActivePolicies,
    getCancelledPolicies,
    getPolicyCounts
} from './policySortingUtils';

// Export opportunity sorting utilities
export {
    isRemarketOpportunity,
    isProspectiveOpportunity,
    sortByEffectiveDate,
    getProspectiveOpportunities,
    getRemarketOpportunities,
    getOpportunityCounts
} from './opportunitySortingUtils';

