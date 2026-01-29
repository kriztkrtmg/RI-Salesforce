/**
 * Date Formatting Utilities
 * Handles all date formatting and date-related text generation
 */

/**
 * Formats a date string to "Mon DD, YYYY" format
 * @param {string} dateString - ISO date string
 * @returns {string} Formatted date
 */
export function formatDate(dateString) {
    if (!dateString) return '';
    const [year, month, day] = dateString.split('-');
    const monthName = new Date(Date.UTC(year, month - 1, day)).toLocaleString('en-US', { month: 'short', timeZone: 'UTC' });
    return `${monthName} ${Number(day)}, ${year}`;
}

/**
 * Gets expiration text with relative days or formatted date
 * @param {string} expirationDate - ISO date string
 * @returns {string} Formatted expiration text
 */
export function getExpirationText(expirationDate) {
    if (!expirationDate) return '';
    const expDate = new Date(expirationDate);
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    expDate.setHours(0, 0, 0, 0);
    const diffTime = expDate - today;
    const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));
    
    if (diffDays < 0) {
        return `Expired ${Math.abs(diffDays)} days ago`;
    } else if (diffDays === 0) {
        return 'Expires today';
    } else if (diffDays <= 30) {
        return `Expires in ${diffDays} days`;
    } else {
        return `Expires ${formatDate(expirationDate)}`;
    }
}

/**
 * Gets effective date text
 * @param {string} effectiveDate - ISO date string
 * @returns {string} Formatted effective text
 */
export function getEffectiveText(effectiveDate) {
    if (!effectiveDate) return '';
    return `Effective ${formatDate(effectiveDate)}`;
}

/**
 * Gets cancellation date text
 * @param {string} cancellationDate - ISO date string
 * @returns {string} Formatted cancellation text
 */
export function getCancellationText(cancellationDate) {
    if (!cancellationDate) return '';
    const cancelDate = new Date(cancellationDate);
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    cancelDate.setHours(0, 0, 0, 0);
    
    if (cancelDate > today) {
        return `Cancels on ${formatDate(cancellationDate)}`;
    } else {
        return `Cancelled on ${formatDate(cancellationDate)}`;
    }
}

/**
 * Gets pending cancellation text
 * @param {string} cancellationDate - ISO date string
 * @returns {string} Formatted pending cancellation text
 */
export function getPendingCancellationText(cancellationDate) {
    if (!cancellationDate) return '';
    const cancelDate = new Date(cancellationDate);
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    cancelDate.setHours(0, 0, 0, 0);
    
    if (cancelDate > today) {
        return `Cancels on ${formatDate(cancellationDate)}`;
    } else {
        return `Cancelled on ${formatDate(cancellationDate)}`;
    }
}

/**
 * Compares two dates for ASC sorting (oldest first)
 * @param {string} date1 - ISO date string
 * @param {string} date2 - ISO date string
 * @returns {number} Comparison result (-1, 0, 1)
 */
export function compareDatesAsc(date1, date2) {
    if (!date1) {
        return date2 ? 1 : 0;
    }
    if (!date2) {
        return -1;
    }
    const d1 = new Date(date1);
    const d2 = new Date(date2);
    return d1 < d2 ? -1 : (d1 > d2 ? 1 : 0);
}

/**
 * Compares two dates for DESC sorting (newest first)
 * @param {string} date1 - ISO date string
 * @param {string} date2 - ISO date string
 * @returns {number} Comparison result (-1, 0, 1)
 */
export function compareDatesDesc(date1, date2) {
    if (!date1) {
        return date2 ? 1 : 0;
    }
    if (!date2) {
        return -1;
    }
    const d1 = new Date(date1);
    const d2 = new Date(date2);
    return d2 > d1 ? -1 : (d2 < d1 ? 1 : 0);
}

