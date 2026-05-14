/**
 * Shared service module that resolves lifecycle auto-filter rows for the drawer
 * and the layout. Backed by Lifecycle_Stage_Mapping__c rows fetched once via
 * RI_LifecycleStageMappingController.getLifecycleMappings.
 *
 * Public API (signatures intentionally close to the previous JS-only version):
 *   hydrateLifecycleFilters() → Promise<void>      Must be awaited at least once
 *                                                  before any sync getter is called.
 *   getLifecycleAutoFilter(stage, period, subMenu, targetObject)
 *                                  → { label, whereClause, anchorDateField,
 *                                      anchorDateLabel, direction, directionLabel } | null
 *                                  Returns null pre-hydrate and for unmapped combos.
 *   mergeAutoFilter(userClause, stage, period, subMenu, targetObject) → string
 *   stripAutoFilter(stored, stage, period, subMenu, targetObject) → string
 *
 * The cache lives for the lifetime of the LWC session (page load). Admin edits
 * to mapping rows require a page reload to surface — acceptable for an
 * admin-config object that changes rarely.
 *
 * NOTE: All helpers now take `subMenu` as the third argument. The previous
 * 3-arg signature (stage, period, targetObject) has been removed; consumers
 * must pass an explicit subMenu (empty string is fine for "no sub-menu match").
 */
import getLifecycleMappings from '@salesforce/apex/RI_LifecycleStageMappingController.getLifecycleMappings';

let _cache = null; // Map<mappingKey, mapping>
let _hydratePromise = null;

const buildKey = (stage, period, subMenu, targetObject) =>
    `${stage || ''}|${period || ''}|${subMenu || ''}|${targetObject || ''}`;

export function hydrateLifecycleFilters() {
    if (_cache) {
        return Promise.resolve();
    }
    if (!_hydratePromise) {
        _hydratePromise = getLifecycleMappings()
            .then(rows => {
                const m = new Map();
                for (const r of rows || []) {
                    m.set(
                        buildKey(r.lifecycleStage, r.period, r.subMenu, r.targetObject),
                        // Adapter: surface the same field names the previous JS map exported
                        // (label, whereClause, anchorDateField, anchorDateLabel) plus the new
                        // direction fields. Consumers that already read those names keep
                        // working without changes.
                        {
                            label: `${r.lifecycleStage} — ${r.period}${r.subMenu ? ' — ' + r.subMenu : ''}`,
                            whereClause: r.whereClause || '',
                            anchorDateField: r.anchorDateField,
                            anchorDateLabel: r.anchorDateLabel,
                            direction: r.direction,
                            directionLabel: r.directionLabel
                        }
                    );
                }
                _cache = m;
            })
            .catch(error => {
                // Reset on failure so callers can retry by hydrating again.
                _hydratePromise = null;
                throw error;
            });
    }
    return _hydratePromise;
}

/**
 * Synchronous filter lookup. Returns null until hydrateLifecycleFilters resolves.
 * Falls back to a sub-menu-blank match when no exact-match row exists, mirroring
 * the seed-data shape (e.g. Birthdays has no sub-menu).
 */
export function getLifecycleAutoFilter(stage, period, subMenu, targetObject) {
    if (!_cache) {
        return null;
    }
    return (
        _cache.get(buildKey(stage, period, subMenu, targetObject)) ||
        _cache.get(buildKey(stage, period, '', targetObject)) ||
        null
    );
}

/**
 * Combines the auto-filter (if any) with the user's where clause.
 *  - both present → "(autoFilter) AND (userClause)"
 *  - auto only    → autoFilter
 *  - user only    → userClause
 */
export function mergeAutoFilter(userClause, stage, period, subMenu, targetObject) {
    const filter = getLifecycleAutoFilter(stage, period, subMenu, targetObject);
    const userPart = (userClause || '').trim();
    if (!filter || !filter.whereClause) {
        return userPart;
    }
    if (!userPart) {
        return filter.whereClause;
    }
    return `(${filter.whereClause}) AND (${userPart})`;
}

/**
 * Removes the auto-filter prefix from a stored where clause so the user only
 * sees their own conditions in the UI. Idempotent — returns the input unchanged
 * when no matching prefix is detected (which can happen if the mapping was
 * edited between save and edit; the legacy prefix shows up as part of the
 * user's editable clause and a console warning is emitted).
 */
export function stripAutoFilter(storedClause, stage, period, subMenu, targetObject) {
    const stored = (storedClause || '').trim();
    if (!stored) {
        return '';
    }
    const filter = getLifecycleAutoFilter(stage, period, subMenu, targetObject);
    if (!filter || !filter.whereClause) {
        return stored;
    }
    const wrappedPrefix = `(${filter.whereClause}) AND (`;
    if (stored.startsWith(wrappedPrefix) && stored.endsWith(')')) {
        return stored.substring(wrappedPrefix.length, stored.length - 1).trim();
    }
    if (stored === filter.whereClause) {
        return '';
    }
    // Legacy or drifted prefix — return as-is and warn so the developer notices.
    // eslint-disable-next-line no-console
    console.warn(
        '[lifecycleAutoFilter] Could not strip auto-filter prefix for stage=%s period=%s subMenu=%s. Mapping may have changed since this record was saved.',
        stage,
        period,
        subMenu
    );
    return stored;
}

// Test-only: clears the cache so tests can re-hydrate with mocked Apex responses.
export function __resetCache() {
    _cache = null;
    _hydratePromise = null;
}
