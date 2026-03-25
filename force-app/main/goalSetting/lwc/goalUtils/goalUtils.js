/**
 * Shared utility functions for Goal Setting components.
 */

const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

const GREEN_GRADIENT = 'linear-gradient(90deg, #91db8b, #45c65a)';
const RED_GRADIENT = 'linear-gradient(90deg, #f87171, #ef4444)';
const AMBER_GRADIENT = 'linear-gradient(90deg, #fbbf24, #f59e0b)';

/**
 * Formats a numeric value into a compact currency string.
 * e.g. 422000 → "$422K", 288400 → "$288.4K", 1000000 → "$1M"
 */
const formatPremium = (val) => {
    if (val >= 1000000) {
        const num = val / 1000000;
        return `$${num % 1 === 0 ? num.toFixed(0) : num.toFixed(1)}M`;
    }
    if (val >= 1000) {
        const num = val / 1000;
        return `$${num % 1 === 0 ? num.toFixed(0) : num.toFixed(1)}K`;
    }
    return `$${Math.floor(val)}`;
};

/**
 * Returns the abbreviated month label for the current month.
 */
const getMonthLabel = () => {
    return MONTHS[new Date().getMonth()];
};

/**
 * Calculates bar width percentage (capped at 100).
 */
const calcBarWidthPct = (actual, target) => {
    if (!target || target === 0) return 0;
    return Math.min(100, Math.max(0, (actual / target) * 100));
};

/**
 * Calculates the raw achieved percentage (uncapped, can exceed 100).
 */
const calcAchievedPct = (actual, target) => {
    if (!target || target === 0) return 0;
    return Math.max(0, (actual / target) * 100);
};

/**
 * Returns the bar gradient for premium indicators (green/red based on status).
 */
const getBarGradient = (isOnTrack) => {
    return isOnTrack ? GREEN_GRADIENT : RED_GRADIENT;
};

/**
 * Builds an inline style string for a premium progress bar fill.
 */
const buildBarStyle = (pct, isOnTrack) => {
    return `width: ${pct.toFixed(1)}%; background: ${getBarGradient(isOnTrack)};`;
};

/**
 * Builds an inline style string for a renewal rate progress bar fill (always amber).
 */
const buildAmberBarStyle = (pct) => {
    return `width: ${pct.toFixed(1)}%; background: ${AMBER_GRADIENT};`;
};

/**
 * Builds an achieved percentage label string.
 */
const getAchievedLabel = (pct) => {
    return `${Math.floor(pct)}% of total goal achieved`;
};

/**
 * Builds an inline style for a target marker position.
 */
const buildMarkerStyle = (pct) => {
    return `left: ${Math.min(100, pct).toFixed(1)}%;`;
};

/**
 * Returns 'On Track' or 'Behind'.
 */
const getStatusLabel = (isOnTrack) => {
    return isOnTrack ? 'On Track' : 'Behind';
};

/**
 * Returns the CSS class string for the goal indicator badge.
 */
const getStatusBadgeClass = (isOnTrack) => {
    return isOnTrack ? 'gi-badge gi-badge--on-track' : 'gi-badge gi-badge--behind';
};

export {
    formatPremium,
    getMonthLabel,
    calcBarWidthPct,
    calcAchievedPct,
    getBarGradient,
    buildBarStyle,
    buildAmberBarStyle,
    getAchievedLabel,
    buildMarkerStyle,
    getStatusLabel,
    getStatusBadgeClass
};
