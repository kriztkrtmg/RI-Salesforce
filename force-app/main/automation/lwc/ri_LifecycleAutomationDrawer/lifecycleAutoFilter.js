/**
 * Lifecycle/period → auto where-clause map for VRNA__Policy__c automations.
 *
 * Each entry returns the Salesforce-record-type + status filter that should
 * automatically be ANDed into the user's where clause when the automation
 * targets VRNA__Policy__c. The drawer uses this to:
 *  - render a read-only banner showing the auto filter
 *  - prepend the filter to the persisted Where_Clause__c at save time
 *  - strip the prefix when loading so the user only edits their own conditions
 *
 * Keyed by `${Lifecycle_Stage__c}|${Period__c}` so Service's three period
 * variants (Cancellation / Pending Cancellation / Carrier Non-Renewals) can
 * each carry their own status filter.
 */
const POLICY_TARGET = 'VRNA__Policy__c';

const LIFECYCLE_FILTERS = {
    'Sales|Prospecting': {
        label: 'Sales — Prospecting',
        whereClause: "RecordType.DeveloperName IN ('VRNA__Prospective_PL','VRNA__Prospective_P_C')",
        anchorDateField: 'CreatedDate',
        anchorDateLabel: 'Added Date'
    },
    'New Business|Onboarding': {
        label: 'New Business — Onboarding',
        whereClause: "RecordType.DeveloperName = 'VRNA__Written_PL' AND VRNA__Status__c = 'New'",
        anchorDateField: 'VRNA__Effective_Date__c',
        anchorDateLabel: 'Effective Date'
    },
    'Retention|Expiring': {
        label: 'Retention — Expiring',
        whereClause: "RecordType.DeveloperName = 'VRNA__Written_PL' AND VRNA__Status__c IN ('New','Renewal','Rewritten')",
        anchorDateField: 'VRNA__Expiration_Date__c',
        anchorDateLabel: 'Expiration Date'
    },
    'Renewed|Renewal Onboarding': {
        label: 'Renewed — Renewal Onboarding',
        whereClause: "RecordType.DeveloperName = 'VRNA__Written_PL' AND VRNA__Status__c = 'Renewal'",
        anchorDateField: 'VRNA__Effective_Date__c',
        anchorDateLabel: 'Effective Date'
    },
    'Service|Cancellation': {
        label: 'Service — Cancellation',
        whereClause: "RecordType.DeveloperName = 'VRNA__Written_PL' AND VRNA__Status__c = 'Cancelled'",
        anchorDateField: 'VRNA__Cancellation_Notice_Date__c',
        anchorDateLabel: 'Cancellation Notice Date'
    },
    'Service|Pending Cancellation': {
        label: 'Service — Pending Cancellation',
        whereClause: "RecordType.DeveloperName = 'VRNA__Written_PL' AND VRNA__Status__c = 'Pending Cancellation'",
        anchorDateField: 'VRNA__Cancellation_Notice_Date__c',
        anchorDateLabel: 'Cancellation Notice Date'
    },
    'Service|Carrier Non-Renewals': {
        label: 'Service — Carrier Non-Renewals',
        whereClause: "RecordType.DeveloperName = 'VRNA__Written_PL' AND VRNA__Status__c = 'Non-Renewed'",
        anchorDateField: 'VRNA__Non_Renewal_Notice_Date__c',
        anchorDateLabel: 'Non-Renewal Notice Date'
    }
};

/**
 * Returns the auto-filter descriptor for a given lifecycle stage + period + target object.
 * Returns null when not applicable (non-Policy target, missing inputs, or unmapped combo).
 *
 * @param {string} lifecycleStage Communication_Automation__c.Lifecycle_Stage__c
 * @param {string} period Communication_Automation__c.Period__c
 * @param {string} targetObject Communication_Automation__c.Target_Object__c
 * @returns {{label:string, whereClause:string, anchorDateField:string, anchorDateLabel:string} | null}
 */
export function getLifecycleAutoFilter(lifecycleStage, period, targetObject) {
    if (!lifecycleStage || !period || targetObject !== POLICY_TARGET) {
        return null;
    }
    return LIFECYCLE_FILTERS[`${lifecycleStage}|${period}`] || null;
}

/**
 * Combines the auto-filter (if any) with the user's where clause.
 *  - both present → "(autoFilter) AND (userClause)"
 *  - auto only    → autoFilter
 *  - user only    → userClause
 */
export function mergeAutoFilter(userClause, lifecycleStage, period, targetObject) {
    const autoFilter = getLifecycleAutoFilter(lifecycleStage, period, targetObject);
    const userPart = (userClause || '').trim();
    if (!autoFilter) {
        return userPart;
    }
    if (!userPart) {
        return autoFilter.whereClause;
    }
    return `(${autoFilter.whereClause}) AND (${userPart})`;
}

/**
 * Removes the auto-filter prefix from a stored where clause so the user only
 * sees their own conditions in the UI. Idempotent — returns the input clause
 * untouched when no matching prefix is detected.
 */
export function stripAutoFilter(storedClause, lifecycleStage, period, targetObject) {
    const stored = (storedClause || '').trim();
    if (!stored) {
        return '';
    }
    const autoFilter = getLifecycleAutoFilter(lifecycleStage, period, targetObject);
    if (!autoFilter) {
        return stored;
    }
    const wrappedPrefix = `(${autoFilter.whereClause}) AND (`;
    if (stored.startsWith(wrappedPrefix) && stored.endsWith(')')) {
        return stored.substring(wrappedPrefix.length, stored.length - 1).trim();
    }
    if (stored === autoFilter.whereClause) {
        return '';
    }
    return stored;
}
