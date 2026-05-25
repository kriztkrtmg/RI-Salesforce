/**
 * @description Read API for Spotlight Smart Filter configuration. Backed by the
 * Spotlight_Filter__mdt custom metadata type. Cacheable so the LWC sidebar can wire it.
 */
public with sharing class RI_SpotlightController {
    // Test seam: when set, getFiltersForPipeline returns from this list instead of querying CMT.
    // Spotlight_Filter__mdt records cannot be inserted via DML in tests, so an in-memory
    // override is the only way to exercise the controller without org-resident metadata.
    @TestVisible
    private static List<Spotlight_Filter__mdt> mockFilters;

    /**
     * @description Returns active Spotlight_Filter__mdt records for one pipeline,
     * ordered by Priority_Order__c ascending.
     * @param pipeline 'Prospect' | 'Cancellation' | 'Renewal'
     * @return List of CMT records to render as chips.
     */
    @AuraEnabled(cacheable=true)
    public static List<Spotlight_Filter__mdt> getFiltersForPipeline(String pipeline) {
        if (String.isBlank(pipeline)) {
            return new List<Spotlight_Filter__mdt>();
        }
        if (Test.isRunningTest() && mockFilters != null) {
            List<Spotlight_Filter__mdt> filtered = new List<Spotlight_Filter__mdt>();
            for (Spotlight_Filter__mdt f : mockFilters) {
                if (pipeline.equals(f.Pipeline__c) && f.Is_Active__c == true) {
                    filtered.add(f);
                }
            }
            return filtered;
        }
        return [
            SELECT
                Id,
                DeveloperName,
                Pipeline__c,
                Filter_Key__c,
                Filter_Label__c,
                Banner_Content__c,
                Urgency__c,
                Priority_Order__c,
                Learn_More_URL__c,
                Is_Active__c
            FROM Spotlight_Filter__mdt
            WHERE Pipeline__c = :pipeline AND Is_Active__c = TRUE
            ORDER BY Priority_Order__c ASC
        ];
    }
}
