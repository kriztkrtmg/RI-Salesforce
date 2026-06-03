/**
 * @description Selector for RI_Submission_Status_Map__mdt. Caches active rows
 *              in a static map keyed by RI_Submission_Status__c so the trigger
 *              path resolves event type with no SOQL per transition.
 */
public with sharing class RI_SubmissionStatusMapSelector {
    @TestVisible
    private static Map<String, RI_Submission_Status_Map__mdt> cache;

    /**
     * @description Returns all active mappings keyed by RI_Submission_Status__c.
     *              First call queries the CMT; subsequent calls reuse the
     *              transaction-scoped cache.
     */
    public static Map<String, RI_Submission_Status_Map__mdt> getAll() {
        if (cache != null) {
            return cache;
        }
        cache = new Map<String, RI_Submission_Status_Map__mdt>();
        for (RI_Submission_Status_Map__mdt row : [
            SELECT
                DeveloperName,
                RI_Submission_Status__c,
                Event_Type__c,
                Policy_Status__c,
                X_Stage__c,
                Active__c,
                Notes__c
            FROM RI_Submission_Status_Map__mdt
            WHERE Active__c = TRUE
        ]) {
            if (String.isNotBlank(row.RI_Submission_Status__c)) {
                cache.put(row.RI_Submission_Status__c, row);
            }
        }
        return cache;
    }

    /**
     * @description Returns the Event_Type__c for a given status picklist
     *              value, or null when the mapping is missing, inactive, or
     *              the row has a blank event type (e.g. Unclaimed initial).
     */
    public static String eventTypeFor(String subStatus) {
        if (String.isBlank(subStatus)) {
            return null;
        }
        RI_Submission_Status_Map__mdt row = getAll().get(subStatus);
        if (row == null) {
            return null;
        }
        return String.isBlank(row.Event_Type__c) ? null : row.Event_Type__c;
    }

    /**
     * @description Test-only hook to invalidate the static cache between
     *              test methods that seed CMT-equivalent fixtures.
     */
    @TestVisible
    private static void clearCache() {
        cache = null;
    }
}
