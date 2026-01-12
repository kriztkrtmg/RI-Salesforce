/**
 * Policy Sorting Utilities
 * Handles sorting logic for policies based on status and dates
 * 
 * Active Tab Sorting Priority:
 * 1. Pending Cancellation (sorted by nearest cancellation date at top)
 * 2. Expiring (sorted by nearest expiration date at top)
 * 3. Non-Renewed (sorted by nearest expiration date at top)
 * 
 * Cancelled policies are sorted by nearest cancellation date at top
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
 * Filters and sorts active policies
 * Active tab only shows: Pending Cancellation, Expiring, and Non-Renewed
 * @param {Array} policies - Array of policy objects
 * @returns {Array} Filtered and sorted active policies
 */
export function getActivePolicies(policies) {
    return policies
        .filter(policy => {
            const status = policy.status;
            // Active policies include only: Pending Cancellation, Expiring, Non-Renewed
            return status === STATUS_PENDING_CANCELLATION ||
                   status === STATUS_EXPIRING ||
                   status === STATUS_NON_RENEWED;
        })
        .sort(sortPolicies);
}

/**
 * Filters and sorts cancelled policies
 * @param {Array} policies - Array of policy objects
 * @returns {Array} Filtered and sorted cancelled policies
 */
export function getCancelledPolicies(policies) {
    return policies
        .filter(policy => {
            const status = policy.status;
            return status === STATUS_CANCELLED || status === STATUS_FLAT_CANCELLED;
        })
        .sort((p1, p2) => {
            // Sort by nearest cancellation date at top (ASC)
            return compareDatesAsc(p1.cancellationDate, p2.cancellationDate);
        });
}

/**
 * Counts policies by status category
 * @param {Array} policies - Array of policy objects
 * @returns {object} Object with activeCount and cancelledCount
 */
export function getPolicyCounts(policies) {
    let activeCount = 0;
    let cancelledCount = 0;
    
    policies.forEach(policy => {
        const status = policy.status;
        if (status === STATUS_CANCELLED || status === STATUS_FLAT_CANCELLED) {
            cancelledCount++;
        } else {
            activeCount++;
        }
    });
    
    return { activeCount, cancelledCount };
}

