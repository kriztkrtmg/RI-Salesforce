public with sharing class RI_Policy_Check_Duplicate_Renewal {
    @AuraEnabled
    public static String checkPolicyAndRedirect(Id policyId) {
        List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(policyId);
        if (!policies.isEmpty() && policies[0].VRNA__Superseded_By__c != null) {
            return policies[0].Superseded_By_Deep_Link__c;
        }

        return null;
    }

    @AuraEnabled
    public static String getSupersededPolicyId(Id policyId) {
        List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(policyId);
        if (!policies.isEmpty() && policies[0].VRNA__Superseded_By__c != null) {
            return policies[0].VRNA__Superseded_By__c;
        }

        return null;
    }
}
