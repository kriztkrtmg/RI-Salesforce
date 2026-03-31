/**
 * Shared utility functions for SMS and Email template builders.
 * Pure functions — no LWC lifecycle dependency.
 */

/**
 * Category display metadata — title, icon, sort order
 */
const CATEGORY_TITLES = {
    Account: 'Account Fields',
    Policy: 'Policy Fields',
    Contact: 'Contact Fields',
    User: 'User Fields',
    Agent: 'Agent Fields'
};

const CATEGORY_ICONS = {
    Account: 'standard:account',
    Policy: 'standard:contract',
    Contact: 'standard:contact',
    User: 'standard:user',
    Agent: 'standard:people'
};

const CATEGORY_ORDER = {
    Account: 1,
    Policy: 2,
    Contact: 3,
    User: 4,
    Agent: 5
};

/**
 * Returns the display title for a merge field category.
 * @param {string} category - The category key (e.g. 'Account', 'Policy')
 * @returns {string}
 */
export function getCategoryTitle(category) {
    return CATEGORY_TITLES[category] || category + ' Fields';
}

/**
 * Returns the SLDS icon name for a merge field category.
 * @param {string} category - The category key
 * @returns {string}
 */
export function getCategoryIcon(category) {
    return CATEGORY_ICONS[category] || 'standard:default';
}

/**
 * Returns the sort order for a merge field category.
 * @param {string} category - The category key
 * @returns {number}
 */
export function getCategoryOrder(category) {
    return CATEGORY_ORDER[category] || 99;
}

/**
 * Groups, filters, and sorts merge fields into categorized sections.
 * @param {Array} mergeFields - Array of merge field objects with {label, value, type}
 * @param {string} searchTerm - Current search filter (empty string for no filter)
 * @param {Set} collapsedCategories - Set of category keys that are collapsed
 * @param {Set} allowedCategories - Set of category keys to include
 * @returns {Array} Array of category objects with {category, title, icon, fields, isCollapsed, chevronIcon}
 */
export function categorizeMergeFields(mergeFields, searchTerm, collapsedCategories, allowedCategories) {
    const filtered = mergeFields.filter(field => {
        if (!allowedCategories.has(field.type)) return false;
        if (searchTerm) {
            const term = searchTerm.toLowerCase();
            return field.label.toLowerCase().includes(term) ||
                   field.value.toLowerCase().includes(term);
        }
        return true;
    });

    const grouped = {};
    filtered.forEach(field => {
        if (!grouped[field.type]) {
            grouped[field.type] = [];
        }
        grouped[field.type].push(field);
    });

    return Object.keys(grouped)
        .sort((a, b) => getCategoryOrder(a) - getCategoryOrder(b))
        .map(category => {
            const isCollapsed = collapsedCategories.has(category);
            return {
                category,
                title: getCategoryTitle(category),
                icon: getCategoryIcon(category),
                fields: grouped[category],
                isCollapsed,
                chevronIcon: isCollapsed ? 'utility:chevronright' : 'utility:chevrondown'
            };
        });
}

/**
 * Initializes all categories as collapsed.
 * @param {Array} mergeFields - Array of merge field objects
 * @returns {Set} Set of all category keys
 */
export function initializeCollapsedCategories(mergeFields) {
    const allCategories = new Set();
    mergeFields.forEach(field => {
        allCategories.add(field.type);
    });
    return allCategories;
}

/**
 * Shows a toast notification.
 * Callers must pass the ShowToastEvent constructor since it cannot be imported
 * in a service module (only in LWC component files).
 *
 * Usage from an LWC:
 *   import { ShowToastEvent } from 'lightning/platformShowToastEvent';
 *   showToast(this, 'Title', 'Message', 'success', ShowToastEvent);
 *
 * @param {LightningElement} component - The LWC component instance
 * @param {string} title - Toast title
 * @param {string} message - Toast message
 * @param {string} variant - Toast variant (success, error, warning, info)
 * @param {Function} ToastEventClass - The ShowToastEvent constructor
 */
export function showToast(component, title, message, variant, ToastEventClass) {
    if (ToastEventClass) {
        component.dispatchEvent(
            new ToastEventClass({ title, message, variant })
        );
    }
}

/**
 * Sets a field validation error by data-id attribute.
 * @param {ShadowRoot} template - The component's template
 * @param {string} dataId - The data-id attribute value
 * @param {string} message - The error message
 */
export function setFieldErrorByDataId(template, dataId, message) {
    const field = template.querySelector(`[data-id="${dataId}"]`);
    if (field) {
        field.setCustomValidity(message);
        field.reportValidity();
    }
}

/**
 * Clears a field validation error by data-id attribute.
 * @param {ShadowRoot} template - The component's template
 * @param {string} dataId - The data-id attribute value
 */
export function clearFieldErrorByDataId(template, dataId) {
    const field = template.querySelector(`[data-id="${dataId}"]`);
    if (field) {
        field.setCustomValidity('');
        field.reportValidity();
    }
}

/**
 * Extracts plain text from HTML content by stripping merge field pills
 * and replacing them with their merge field syntax.
 * @param {string} html - The HTML content from a contenteditable
 * @returns {string} Plain text with merge field tokens like {!Account.Name}
 */
export function buildPlainTextFromHtml(html) {
    const tempDiv = document.createElement('div');
    tempDiv.innerHTML = html;
    const pills = tempDiv.querySelectorAll('.merge-field-pill');
    pills.forEach(pill => {
        const fieldValue = pill.getAttribute('data-field');
        if (fieldValue) {
            pill.replaceWith(fieldValue);
        }
    });
    return tempDiv.textContent || '';
}

/**
 * Truncates text to a maximum length, appending ellipsis if truncated.
 * @param {string} text - The text to truncate
 * @param {number} maxLength - Maximum character count
 * @returns {string}
 */
export function truncateText(text, maxLength) {
    if (!text || text.length <= maxLength) return text || '';
    return text.substring(0, maxLength) + '...';
}
