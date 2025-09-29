/**
 * @description Helper class for policy risk flagging
 */
public with sharing class RI_PolicyRiskFlagging {
    /**
     * @description Get or create an updated policy record
     * @param policyId Policy ID
     * @param policiesToUpdate Map of policies to update
     * @return VRNA__Policy__c Updated policy record
     */
    public static VRNA__Policy__c getOrCreateUpdatedPolicy(Id policyId, Map<Id, VRNA__Policy__c> policiesToUpdate) {
        if (!policiesToUpdate.containsKey(policyId)) {
            policiesToUpdate.put(policyId, new VRNA__Policy__c(Id = policyId));
        }
        return policiesToUpdate.get(policyId);
    }

    /**
     * @description Checks if the new flags are different from the existing flags
     * @param newFlags New flags
     * @param existingFlags Existing flags
     * @return Boolean indicating if the flags are different
     */
    public static Boolean isNotEqual(Set<String> newFlags, String existingFlags) {
        List<String> newRiskFlags = new List<String>(newFlags);
        newRiskFlags.sort();
        String newSortedRiskFlags = String.join(newRiskFlags, ';');

        List<String> existingRiskFlags = existingFlags != null ? existingFlags.split(';') : new List<String>();
        existingRiskFlags.sort();
        String existingSortedRiskFlags = String.join(existingRiskFlags, ';');

        return newSortedRiskFlags != existingSortedRiskFlags;
    }
}
