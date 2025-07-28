/**
 * @description Helper class for people-related risk flagging
 */
public with sharing class RI_PeopleRelatedRiskFlaggingHelper {
    /**
     * @description Processes people-related risk flags for a list of policies
     * @param scope List of policies to evaluate
     * @param policiesToUpdate Map of policies to update
     * @return Map of policies to update
     */
    public static Map<Id, VRNA__Policy__c> processPeopleRelatedRiskFlags(
        List<VRNA__Policy__c> scope,
        Map<Id, VRNA__Policy__c> policiesToUpdate
    ) {
        if (scope == null || scope.isEmpty()) {
            return policiesToUpdate;
        }

        Map<Id, Boolean> producerIsActiveMap = getProducerIsActiveMap(scope);

        for (VRNA__Policy__c policy : scope) {
            Set<String> newFlags = evaluatePeopleRelatedRiskFlags(policy, producerIsActiveMap);
            String existingFlags = policy.People_Related_Risk__c;

            if (RI_PolicyRiskFlagging.isNotEqual(newFlags, existingFlags)) {
                List<String> newRiskFlags = new List<String>(newFlags);
                newRiskFlags.sort();
                String newSortedRiskFlags = String.join(newRiskFlags, ';');

                VRNA__Policy__c updatedPolicy = RI_PolicyRiskFlagging.getOrCreateUpdatedPolicy(
                    policy.Id,
                    policiesToUpdate
                );
                updatedPolicy.People_Related_Risk__c = newSortedRiskFlags;
            }
        }

        return policiesToUpdate;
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
        Set<String> riskFlags = new Set<String>();

        // If policy is null, return empty set
        if (policy == null) {
            return riskFlags;
        }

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
