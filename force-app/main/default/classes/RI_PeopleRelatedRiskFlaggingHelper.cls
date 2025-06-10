/**
 * @description Helper class for people-related risk flagging
 */
public with sharing class RI_PeopleRelatedRiskFlaggingHelper {
    /**
     * @description Updates people-related risk flags on policies
     * @param currentPolicies List of policies to evaluate
     */
    public static void updatePeopleRelatedRiskFlags(List<VRNA__Policy__c> currentPolicies) {
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            return;
        }

        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        Map<Id, Boolean> producerIsActiveMap = getProducerIsActiveMap(currentPolicies);

        for (VRNA__Policy__c policy : currentPolicies) {
            List<String> newRiskFlags = new List<String>(evaluatePeopleRelatedRiskFlags(policy, producerIsActiveMap));
            newRiskFlags.sort();
            String newSortedRiskFlags = String.join(newRiskFlags, ';');

            List<String> existingRiskFlags = policy.People_Related_Risk__c != null
                ? policy.People_Related_Risk__c.split(';')
                : new List<String>();
            existingRiskFlags.sort();
            String existingSortedRiskFlags = String.join(existingRiskFlags, ';');

            if (newSortedRiskFlags != existingSortedRiskFlags) {
                VRNA__Policy__c updatedPolicy = new VRNA__Policy__c(
                    Id = policy.Id,
                    People_Related_Risk__c = newSortedRiskFlags
                );
                policiesToUpdate.add(updatedPolicy);
            }
        }

        if (!policiesToUpdate.isEmpty()) {
            update policiesToUpdate;
        }
    }

    /**
     * @description Evaluates people-related risk flags for a policy
     * @param policy Policy to evaluate
     * @param producerIsActiveMap Map of producer IDs to their active status
     * @return Set of risk flags
     */
    private static Set<String> evaluatePeopleRelatedRiskFlags(
        VRNA__Policy__c policy,
        Map<Id, Boolean> producerIsActiveMap
    ) {
        if (policy == null) {
            return new Set<String>();
        }

        Set<String> riskFlags = new Set<String>();

        // Maintain existing risk flags
        if (!String.isBlank(policy.People_Related_Risk__c)) {
            riskFlags.addAll(policy.People_Related_Risk__c.split(';'));
        }

        // Flag or unflag 'Inactive_Producer'
        if (
            producerIsActiveMap.containsKey(policy.VRNA__Primary_Producer__c) &&
            producerIsActiveMap.get(policy.VRNA__Primary_Producer__c) == false
        ) {
            riskFlags.add('Inactive_Producer');
        } else {
            riskFlags.remove('Inactive_Producer');
        }

        return riskFlags;
    }

    /**
     * @description Gets a map of producer IDs to their active status
     * @param currentPolicies List of policies to evaluate
     * @return Map of producer IDs to their active status
     */
    private static Map<Id, Boolean> getProducerIsActiveMap(List<VRNA__Policy__c> currentPolicies) {
        Map<Id, Boolean> producerIsActiveMap = new Map<Id, Boolean>();

        Set<Id> producerIds = new Set<Id>();
        for (VRNA__Policy__c policy : currentPolicies) {
            if (policy.VRNA__Primary_Producer__c != null) {
                producerIds.add(policy.VRNA__Primary_Producer__c);
            }
        }

        if (producerIds.isEmpty()) {
            return producerIsActiveMap;
        }

        @SuppressWarnings('PMD.ApexCRUDViolation')
        List<User> producers = [
            SELECT Id, IsActive
            FROM User
            WHERE Id IN :producerIds
        ];

        for (User producer : producers) {
            producerIsActiveMap.put(producer.Id, producer.IsActive);
        }

        return producerIsActiveMap;
    }
}
