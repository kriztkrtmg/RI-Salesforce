/**
 * @description Read API for Spotlight Smart Filter configuration. Backed by the
 * Spotlight_Filter__mdt custom metadata type. Cacheable so the LWC sidebar can wire it.
 */
public with sharing class RI_SpotlightController {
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
