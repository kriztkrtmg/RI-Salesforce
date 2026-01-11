/**
 * Policy Status Utilities
 * Handles status determination, status tags, and status-related logic
 */

// Status Constants
export const STATUS_EXPIRING = 'Expiring';
export const STATUS_ACTIVE = 'Active';
export const STATUS_EXPIRED = 'Expired';
export const STATUS_CANCELLED = 'Cancelled';
export const STATUS_FLAT_CANCELLED = 'Flat Cancelled';
export const STATUS_PENDING_CANCELLATION = 'Pending Cancellation';
export const STATUS_NON_RENEWED = 'Non-Renewed';
export const STATUS_REMARKET = 'Remarket';

/**
 * Gets the status tag configuration for a given status
 * @param {string} status - Policy status
 * @returns {object} Status tag with label, bgColor, and textColor
 */
export function getStatusTag(status) {
    const statusMap = {
        [STATUS_ACTIVE]: { label: 'Active', bgColor: '#D4FAD4', textColor: '#0A5E0E' },
        [STATUS_EXPIRING]: { label: 'Expiring', bgColor: '#F9E4D2', textColor: '#9A0A0D' },
        [STATUS_REMARKET]: { label: 'Remarket', bgColor: '#FCF2CF', textColor: '#914123' },
        'Renew': { label: 'Renew', bgColor: '#F9E4D2', textColor: '#9A0A0D' },
        [STATUS_EXPIRED]: { label: 'Expired', bgColor: '#E8E8E8', textColor: '#706E6B' },
        [STATUS_CANCELLED]: { label: 'Cancelled', bgColor: '#E8E8E8', textColor: '#706E6B' },
        [STATUS_FLAT_CANCELLED]: { label: 'Flat Cancelled', bgColor: '#E8E8E8', textColor: '#706E6B' },
        [STATUS_PENDING_CANCELLATION]: { label: 'Pending Cancellation', bgColor: '#E8E8E8', textColor: '#706E6B' },
        [STATUS_NON_RENEWED]: { label: 'Non-Renewed', bgColor: '#F8D7DA', textColor: '#721C24' },
        'Pre-Qualification': { label: 'Pre-Qualification', bgColor: '#F9E4D2', textColor: '#9A0A0D' },
        'Quoting': { label: 'Quoting', bgColor: '#FCF2CF', textColor: '#914123' },
        'Proposal': { label: 'Proposal', bgColor: '#FCF2CF', textColor: '#914123' },
        'Pending': { label: 'Pending', bgColor: '#FCF2CF', textColor: '#914123' },
        'Renewal Prep': { label: 'Renewal Prep', bgColor: '#FCF2CF', textColor: '#914123' }
    };
    return statusMap[status] || { label: status, bgColor: '#F5F7FC', textColor: '#191919' };
}

/**
 * Gets the expiring threshold in days based on policy type and department
 * @param {string} policyType - Policy type
 * @param {string} department - Department
 * @returns {number} Number of days for expiring threshold
 */
export function getExpiringThreshold(policyType, department) {
    const basePolicyType = getBasePolicyType(policyType);
    
    // Homeowners: 45 days
    if (basePolicyType === 'Homeowners') {
        return 45;
    }
    
    // Commercial and Trucking: 60 days
    if (department === 'Commercial' || department === 'Trucking') {
        return 60;
    }
    
    // Other Personal: 30 days (default)
    return 30;
}

/**
 * Determines if a policy is expired
 * @param {object} policy - Policy record
 * @param {Date} today - Today's date
 * @returns {boolean} True if expired
 */
export function isPolicyExpired(policy, today) {
    if (!policy.VRNA__Expiration_Date__c) {
        return false;
    }
    const expDate = new Date(policy.VRNA__Expiration_Date__c);
    expDate.setHours(0, 0, 0, 0);
    return expDate < today;
}

/**
 * Determines if a policy is expiring within the threshold
 * @param {object} policy - Policy record
 * @param {Date} today - Today's date
 * @returns {boolean} True if expiring
 */
export function isPolicyExpiring(policy, today) {
    if (!policy.VRNA__Expiration_Date__c) {
        return false;
    }
    const expDate = new Date(policy.VRNA__Expiration_Date__c);
    expDate.setHours(0, 0, 0, 0);
    
    const policyType = policy.VRNA__Policy_Type__c || '';
    const packageType = policy.VRNA__Package_Type__c || '';
    let fullPolicyType = policyType;
    if (packageType && packageType !== 'MonoLine') {
        fullPolicyType = `${packageType} - ${policyType}`;
    }
    const department = policy.VRNA__Department__c || '';
    const threshold = getExpiringThreshold(fullPolicyType, department);
    
    const thresholdDate = new Date(today);
    thresholdDate.setDate(thresholdDate.getDate() + threshold);
    return expDate >= today && expDate <= thresholdDate;
}

/**
 * Determines if a cancelled policy was cancelled within the specified number of days
 * @param {object} policy - Policy record
 * @param {Date} today - Today's date
 * @param {number} days - Number of days
 * @returns {boolean} True if cancelled within days
 */
export function isCancelledWithinDays(policy, today, days) {
    if (!policy.VRNA__Cancellation_Date__c) {
        return false;
    }
    const cancelDate = new Date(policy.VRNA__Cancellation_Date__c);
    cancelDate.setHours(0, 0, 0, 0);
    const cutoffDate = new Date(today);
    cutoffDate.setDate(cutoffDate.getDate() - days);
    cutoffDate.setHours(0, 0, 0, 0);
    return cancelDate >= cutoffDate;
}

/**
 * Sets the status for a policy display
 * @param {object} display - Policy display object
 * @param {object} policy - Policy record
 * @param {Date} today - Today's date
 */
export function setPolicyStatus(display, policy, today) {
    if (isPolicyExpired(policy, today)) {
        display.status = STATUS_EXPIRED;
    } else if (isPolicyExpiring(policy, today)) {
        display.status = STATUS_EXPIRING;
    } else {
        display.status = STATUS_ACTIVE;
    }
}

/**
 * Checks if policy has Written (Sold) status
 * @param {object} policy - Policy record
 * @returns {boolean} True if written/sold status
 */
export function hasWrittenSoldStatus(policy) {
    if (!policy.VRNA__Status__c) {
        return false;
    }
    const status = policy.VRNA__Status__c;
    return status.includes('Written') || 
           status === 'Active' || 
           status === 'In Effect' ||
           status === 'New';
}

/**
 * Extracts the base policy type from a policyType string
 * @param {string} policyType - Full policy type
 * @returns {string} Base policy type
 */
export function getBasePolicyType(policyType) {
    if (!policyType) {
        return '';
    }
    const parts = policyType.split(' - ');
    return parts.length > 1 ? parts[parts.length - 1] : policyType;
}

/**
 * Formats policy type with risk address street if available
 * @param {string} policyType - Policy type
 * @param {string} riskAddressStreet - Risk address street
 * @returns {string} Formatted policy type
 */
export function formatPolicyTypeWithAddress(policyType, riskAddressStreet) {
    const basePolicyType = getBasePolicyType(policyType);
    
    if (riskAddressStreet && riskAddressStreet.trim()) {
        return `${basePolicyType} - ${riskAddressStreet.trim()}`;
    }
    
    return basePolicyType;
}

