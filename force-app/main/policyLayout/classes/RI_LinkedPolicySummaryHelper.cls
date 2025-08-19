/**
 * @description : Helper class for RI_LinkedPolicySummaryController
 */
public with sharing class RI_LinkedPolicySummaryHelper {
    /**
     * @description : Get the document request counts by status for the given policy ids
     * @param policyIds The set of policy ids
     * @return Map<Id, Map<String, Integer>> The map of policy id to the map of status to the count
     */
    public static Map<Id, Map<String, Integer>> getDocumentRequestCountsByStatus(Set<Id> policyIds) {
        Map<Id, Map<String, Integer>> result = new Map<Id, Map<String, Integer>>();
        if (policyIds.isEmpty() || !Schema.sObjectType.Document_Request__c.isAccessible()) {
            return result;
        }
        for (AggregateResult ar : [
            SELECT Policy__c, Status__c, COUNT(Id) cnt
            FROM Document_Request__c
            WHERE Policy__c IN :policyIds
            GROUP BY Policy__c, Status__c
        ]) {
            Id policyId = (Id) ar.get('Policy__c');
            String status = (String) ar.get('Status__c');
            Integer count = (Integer) ar.get('cnt');
            if (!result.containsKey(policyId)) {
                result.put(policyId, new Map<String, Integer>());
            }
            result.get(policyId).put(status, count);
        }
        return result;
    }

    /**
     * @description : Get the proposal counts for the given policy ids
     * @param policyIds The set of policy ids
     * @param statusList The set of status of the proposal
     * @return Map<Id, Integer> The map of policy id to the count
     */
    public static Map<Id, Integer> getProposalCounts(Set<Id> policyIds, Set<String> statusList) {
        Map<Id, Integer> result = new Map<Id, Integer>();
        if (policyIds.isEmpty() || !Schema.sObjectType.Proposed_Carrier__c.isAccessible()) {
            return result;
        }
        if (statusList.isEmpty()) {
            for (AggregateResult ar : [
                SELECT Policy__c, COUNT(Id) cnt
                FROM Proposed_Carrier__c
                WHERE Policy__c IN :policyIds
                GROUP BY Policy__c
            ]) {
                result.put((Id) ar.get('Policy__c'), (Integer) ar.get('cnt'));
            }
        } else {
            for (AggregateResult ar : [
                SELECT Policy__c, COUNT(Id) cnt
                FROM Proposed_Carrier__c
                WHERE Policy__c IN :policyIds AND Status__c IN :statusList
                GROUP BY Policy__c
            ]) {
                result.put((Id) ar.get('Policy__c'), (Integer) ar.get('cnt'));
            }
        }
        return result;
    }
}
