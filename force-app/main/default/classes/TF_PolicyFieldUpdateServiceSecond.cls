/**
 * @description       : Service class for Policy field updates.
 * @author            : Christopher
 * @group             : Trigger Framework
 * @last modified on  : 11-17-2025
 * @last modified by  : Christopher
 **/
public with sharing class TF_PolicyFieldUpdateServiceSecond {
    /**
     * @description Updates Follow Up Count when Follow Up Date is updated
     * @param current List of Policy records
     * @param historyMap Map of old Policy records by ID (optional - null for before insert)
     */
    public static void updateFollowUpCount(List<SObject> current, Map<Id, SObject> historyMap) {
        List<VRNA__Policy__c> scope = (List<VRNA__Policy__c>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'Policy_Follow_Up_Date__c' },
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );

        processFollowUpCountUpdates(scope);
    }

    /**
     * @description Processes Follow Up Count updates
     * @param policies List of Policy records
     */
    private static void processFollowUpCountUpdates(List<VRNA__Policy__c> policies) {
        for (VRNA__Policy__c policy : policies) {
            policy.Policy_Follow_Up_Count__c =
                (policy.Policy_Follow_Up_Count__c == null ? 0 : policy.Policy_Follow_Up_Count__c) + 1;
        }
    }
}
