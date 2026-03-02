/**
 * Policy Sorting Utilities
 * Handles sorting logic for policies based on status and dates
 * 
 * Active Tab: Shows policies that are currently effective using real-time logic:
 *   - Effective Date <= today AND Expiration Date >= today
 *   - Original Status is one of: 'New', 'Renewal', 'Pending Cancellation', 'Non-Renewed'
 *   - Note: Uses originalStatus for filtering since status may be transformed for display (e.g., 'New' → 'Active')
 * Cancelled Tab: Shows policies with status Cancelled, Flat Cancelled, or Non-Renewed (after expiration date)
 * 
 * Active Tab Sorting Priority:
 * 1. Pending Cancellation (sorted by nearest cancellation date at top)
 * 2. Expiring (sorted by nearest expiration date at top)
 * 3. Non-Renewed (sorted by nearest expiration date at top)
 * 
 * Cancelled policies are sorted by nearest cancellation date at top (or expiration date for Non-Renewed)
 */

import { compareDatesAsc } from './dateFormattingUtils';
import { 
    STATUS_PENDING_CANCELLATION, 
    STATUS_CANCELLED, 
    STATUS_FLAT_CANCELLED,
    STATUS_NON_RENEWED,
    STATUS_EXPIRING
} from './policyStatusUtils';

/**
 * Gets status priority for sorting (lower number = higher priority)
 * Based on requirements:
 * 1. Pending Cancellation - 1st Priority
 * 2. Expiring Soon (by expiration date) - 2nd Priority
 * 3. Non-Renewed - 3rd Priority
 * 4. Cancelled (including Flat Cancelled)
 * 5. Other statuses
 */
export function getStatusPriority(status) {
    // 1. Pending Cancellation (highest priority)
    if (status === STATUS_PENDING_CANCELLATION) {
        return 1;
    }
    
    // 2. Expiring Soon (by expiration date)
    if (status === STATUS_EXPIRING) {
        return 2;
    }
    
    // 3. Non-Renewed Policy
    if (status === STATUS_NON_RENEWED) {
        return 3;
    }
    
    // 4. Cancelled (Status = Cancelled and Flat Cancelled)
    if (status === STATUS_CANCELLED || status === STATUS_FLAT_CANCELLED) {
        return 4;
    }
    
    // 5. Other statuses (Active, New, Remarket, Renew, etc.)
    return 5;
}

/**
 * Comparator to sort policies by status priority, then by relevant date
 * 
 * Sorting Logic:
 * - Pending Cancellation: Sort by nearest cancellation date (ASC)
 * - Expiring: Sort by nearest expiration date (ASC)
 * - Non-Renewed: Sort by expiration date (ASC)
 * - Cancelled: Sort by nearest cancellation date (ASC)
 * - Others: Sort by expiration date (ASC)
 */
export function sortPolicies(p1, p2) {
    // First, compare by status priority
    const priority1 = getStatusPriority(p1.status);
    const priority2 = getStatusPriority(p2.status);
    
    if (priority1 !== priority2) {
        return priority1 < priority2 ? -1 : 1;
    }
    
    // Same status priority - sort by appropriate date
    
    // Priority 1: Pending Cancellation - sort by cancellation date ASC (nearest first)
    if (priority1 === 1) {
        return compareDatesAsc(p1.cancellationDate, p2.cancellationDate);
    }
    
    // Priority 2: Expiring - sort by expiration date ASC (nearest first)
    if (priority1 === 2) {
        return compareDatesAsc(p1.expirationDate, p2.expirationDate);
    }
    
    // Priority 3: Non-Renewed - sort by expiration date ASC (nearest first)
    if (priority1 === 3) {
        return compareDatesAsc(p1.expirationDate, p2.expirationDate);
    }
    
    // Priority 4: Cancelled - sort by cancellation date ASC (nearest first)
    if (priority1 === 4) {
        return compareDatesAsc(p1.cancellationDate || p1.expirationDate, p2.cancellationDate || p2.expirationDate);
    }
    
    // Priority 5: Others - sort by expiration date ASC
    return compareDatesAsc(p1.expirationDate, p2.expirationDate);
}

/**
 * Valid statuses for active policies
 */
const VALID_ACTIVE_STATUSES = new Set(['New', 'Renewal', 'Rewritten', 'Pending Cancellation', 'Non-Renewed']);

/**
 * Checks if a policy is currently effective or will be effective (real-time logic matching scheduler)
 * A policy is effective when: Expiration Date >= today (includes future effective dates)
 * Both effective date and expiration date are required
 * @param {Object} policy - Policy object
 * @param {Date} today - Current date (normalized to midnight)
 * @returns {boolean} True if policy is effective or will be effective
 */
function isPolicyEffective(policy, today) {
    if (!policy.effectiveDate || !policy.expirationDate) {
        return false;
    }
    const expDate = new Date(policy.expirationDate);
    expDate.setHours(0, 0, 0, 0);
    // Include policies that haven't expired yet (includes future effective dates)
    return expDate >= today;
}

/**
 * Filters and sorts active policies using real-time logic (matching scheduler criteria)
 * Active tab shows policies that are effective or will be effective:
 *   - Expiration Date >= today (includes future effective dates)
 *   - Both effective date and expiration date are required
 *   - Original Status is one of: 'New', 'Renewal', 'Rewritten', 'Pending Cancellation', 'Non-Renewed'
 * Excludes policies that belong in Cancelled tab
 * @param {Array} policies - Array of policy objects
 * @returns {Array} Filtered and sorted active policies
 */
export function getActivePolicies(policies) {
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    
    return policies
        .filter(policy => {
            // Use originalStatus for filtering (status may be transformed for display purposes)
            const originalStatus = policy.originalStatus || policy.status;
            
            // Exclude policies that belong in Cancelled tab
            // Cancelled and Flat Cancelled always go to Cancelled tab
            if (originalStatus === STATUS_CANCELLED || originalStatus === STATUS_FLAT_CANCELLED) {
                return false;
            }
            
            // For Non-Renewed, only include if NOT expired (expired Non-Renewed goes to Cancelled tab)
            if (originalStatus === STATUS_NON_RENEWED) {
                if (!policy.expirationDate) {
                    return false; // No expiration date, exclude
                }
                const expDate = new Date(policy.expirationDate);
                expDate.setHours(0, 0, 0, 0);
                if (expDate < today) {
                    return false; // Expired Non-Renewed goes to Cancelled tab
                }
            }
            
            // Check if policy is currently effective (real-time check matching scheduler logic)
            if (!isPolicyEffective(policy, today)) {
                return false;
            }
            
            // Check if original status is one of the valid active statuses
            if (!VALID_ACTIVE_STATUSES.has(originalStatus)) {
                return false;
            }
            
            return true;
        })
        .sort(sortPolicies);
}

/**
 * Filters and sorts cancelled policies
 * Cancelled tab shows: Cancelled, Flat Cancelled, or Non-Renewed (after expiration date)
 * @param {Array} policies - Array of policy objects
 * @returns {Array} Filtered and sorted cancelled policies
 */
export function getCancelledPolicies(policies) {
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    
    return policies
        .filter(policy => {
            // Use originalStatus for filtering (status may be transformed for display purposes)
            const originalStatus = policy.originalStatus || policy.status;
            const isCancelled = originalStatus === STATUS_CANCELLED || originalStatus === STATUS_FLAT_CANCELLED;
            const isNonRenewed = originalStatus === STATUS_NON_RENEWED;
            
            // For Non-Renewed, only include if policy has expired (after expiration date)
            if (isNonRenewed) {
                if (!policy.expirationDate) {
                    return false; // No expiration date, exclude
                }
                const expDate = new Date(policy.expirationDate);
                expDate.setHours(0, 0, 0, 0);
                return expDate < today; // Only include if expired
            }
            
            // Include Cancelled and Flat Cancelled regardless of date
            return isCancelled;
        })
        .sort((p1, p2) => {
            // Sort by nearest cancellation date at top (ASC), or expiration date for Non-Renewed
            const date1 = p1.cancellationDate || p1.expirationDate;
            const date2 = p2.cancellationDate || p2.expirationDate;
            return compareDatesAsc(date1, date2);
        });
}

/**
 * Counts policies by status category
 * Uses the same logic as getActivePolicies and getCancelledPolicies
 * @param {Array} policies - Array of policy objects
 * @returns {object} Object with activeCount and cancelledCount
 */
export function getPolicyCounts(policies) {
    const activePolicies = getActivePolicies(policies);
    const cancelledPolicies = getCancelledPolicies(policies);
    
    return {
        activeCount: activePolicies.length,
        cancelledCount: cancelledPolicies.length
    };
}

