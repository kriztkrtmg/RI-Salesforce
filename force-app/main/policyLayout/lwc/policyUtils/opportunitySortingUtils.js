/**
 * Opportunity Sorting Utilities
 * Handles sorting logic for opportunities based on type and effective date
 * 
 * Opportunity Categories:
 * 1. Prospective Opportunities - sorted by effective date
 * 2. Remarket Opportunities - sorted by effective date
 */

import { compareDatesAsc } from './dateFormattingUtils';
import { STATUS_REMARKET } from './policyStatusUtils';

/**
 * Determines if an opportunity is a Remarket opportunity
 * Primary check: recordTypeDevName (for all remarket record types regardless of status)
 * Fallback: status check for legacy compatibility
 * @param {object} opportunity - Opportunity object
 * @returns {boolean} True if Remarket
 */
export function isRemarketOpportunity(opportunity) {
    // Primary check: recordTypeDevName (catches all remarket policies including "Not Written (Not Sold)")
    if (opportunity.recordTypeDevName && opportunity.recordTypeDevName.startsWith('Remarket')) {
        return true;
    }
    // Fallback: status check for legacy compatibility
    return opportunity.status === STATUS_REMARKET;
}

/**
 * Determines if an opportunity is a Prospective opportunity
 * @param {object} opportunity - Opportunity object
 * @returns {boolean} True if Prospective
 */
export function isProspectiveOpportunity(opportunity) {
    return opportunity.recordTypeDevName && opportunity.recordTypeDevName.startsWith('Prospective');
}

/**
 * Sorts opportunities by effective date (ascending - nearest first)
 * @param {object} o1 - First opportunity
 * @param {object} o2 - Second opportunity
 * @returns {number} Comparison result
 */
export function sortByEffectiveDate(o1, o2) {
    return compareDatesAsc(o1.effectiveDate, o2.effectiveDate);
}

/**
 * Filters and sorts Prospective opportunities
 * @param {Array} opportunities - Array of opportunity objects
 * @returns {Array} Filtered and sorted Prospective opportunities
 */
export function getProspectiveOpportunities(opportunities) {
    return opportunities
        .filter(isProspectiveOpportunity)
        .sort(sortByEffectiveDate);
}

/**
 * Filters and sorts Remarket opportunities
 * @param {Array} opportunities - Array of opportunity objects
 * @returns {Array} Filtered and sorted Remarket opportunities
 */
export function getRemarketOpportunities(opportunities) {
    return opportunities
        .filter(isRemarketOpportunity)
        .sort(sortByEffectiveDate);
}

/**
 * Counts opportunities by type
 * @param {Array} opportunities - Array of opportunity objects
 * @returns {object} Object with prospectiveCount and remarketCount
 */
export function getOpportunityCounts(opportunities) {
    let prospectiveCount = 0;
    let remarketCount = 0;
    
    opportunities.forEach(opportunity => {
        if (isRemarketOpportunity(opportunity)) {
            remarketCount++;
        } else if (isProspectiveOpportunity(opportunity)) {
            prospectiveCount++;
        }
    });
    
    return { prospectiveCount, remarketCount };
}

