/**
 * @description Selector for Lifecycle_Stage_Mapping__c — admin-configurable mapping
 *              that drives the lifecycle automation drawer's auto-filter prefix and
 *              the dashboard's anchor-date display. See ARCHITECTURE.md §Two surfaces
 *              and the SOW Section 3 — Lifecycle Structure & Trigger Mapping.
 * @author      Kishan
 * @date        2026-05-05
 */
public with sharing class RI_LifecycleStageMappingSelector {
    private static final Set<String> FIELD_LIST = new Set<String>{
        'Id',
        'Name',
        'Mapping_Key__c',
        'Lifecycle_Stage__c',
        'Period__c',
        'Sub_Menu__c',
        'Target_Object__c',
        'Record_Type_Filter__c',
        'Status_Filter__c',
        'Anchor_Date_Field__c',
        'Anchor_Date_Label__c',
        'Direction__c',
        'Is_Active__c'
    };

    /**
     * @description Returns every active mapping row. Caller is expected to filter
     *              client-side by Lifecycle/Period/Sub-Menu/Target_Object — the row
     *              count is bounded (~21 today, max a few dozen) so a single round-trip
     *              with client-side narrowing is preferable to per-combo queries.
     * @return List<Lifecycle_Stage_Mapping__c>
     */
    public static List<Lifecycle_Stage_Mapping__c> getActiveMappings() {
        String soql =
            'SELECT ' +
            String.join(new List<String>(FIELD_LIST), ', ') +
            ' FROM Lifecycle_Stage_Mapping__c WHERE Is_Active__c = TRUE ORDER BY Lifecycle_Stage__c, Period__c, Sub_Menu__c NULLS FIRST';
        return Database.query(soql);
    }
}
