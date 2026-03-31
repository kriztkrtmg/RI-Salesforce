/**
 * @description       : Service class for Policy field updates.
 * @author            : Christopher
 * @group             : Trigger Framework
 * @last modified on  : 03-26-2026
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
     * @description Clears all follow-up date and reason fields when VRNA__Status__c changes
     * @param current List of Policy records
     * @param historyMap Map of old Policy records by ID
     */
    public static void clearFollowUpFieldsOnStatusChange(List<SObject> current, Map<Id, SObject> historyMap) {
        if (historyMap == null) {
            return;
        }

        List<VRNA__Policy__c> scope = (List<VRNA__Policy__c>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'VRNA__Status__c' },
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );

        clearFollowUpFields(scope);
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

    /**
     * @description Clears follow-up date and reason fields on the given policies
     * @param policies List of Policy records where status has changed
     */
    private static void clearFollowUpFields(List<VRNA__Policy__c> policies) {
        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Status__c == 'Pre-Qualification' && policy.Policy_Identifier_Tag__c == 'Winback') {
                continue;
            }
            policy.NB_Policy_Follow_Up_Date__c = null;
            policy.NB_Policy_Follow_Up_Reason__c = null;
            policy.Policy_Follow_Up_Date__c = null;
            policy.Policy_Follow_Up_Reason__c = null;
            if (policy.Cancellation_Notice_Received_Date__c == null) {
                policy.Cancellation_Policy_Follow_Up_Date__c = null;
                policy.Cancellation_Policy_Follow_Up_Reason__c = null;
            }
        }
    }
}
