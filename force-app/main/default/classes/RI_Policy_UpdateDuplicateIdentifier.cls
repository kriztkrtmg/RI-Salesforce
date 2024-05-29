public class RI_Policy_UpdateDuplicateIdentifier {
    public static void handleDuplicateIdentifier(
        List<VRNA__Policy__c> newPolicies
    ) {
        for (VRNA__Policy__c policy : newPolicies) {
            String effectiveDateString = policy.VRNA__Effective_Date__c != null ? String.valueOf(policy.VRNA__Effective_Date__c) : null;

            //If any of condition matches, then Duplicate_Identifier__c is blank resulting duplicate rule bypass
            if (effectiveDateString == null || policy.CCV_Policy__c || policy.VRNA__Policy_Number__c == null || policy.VRNA__Policy_Number__c == 'TBA' || policy.VRNA__Policy_Number__c == 'TBD') {
                policy.Duplicate_Identifier__c = null;
            } else {
                // Populate Duplicate_Identifier__c so that it will be used in duplicate rule matching criteria
                policy.Duplicate_Identifier__c = policy.VRNA__Policy_Number__c + '_' + effectiveDateString;
            }
        }
    }
}