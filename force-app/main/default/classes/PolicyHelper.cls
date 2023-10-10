public with sharing class PolicyHelper {
    public PolicyHelper() {

    }
    
    public static VRNA__Policy__c getPolicyById(String policyId){
        return [SELECT Id, VRNA__Effective_Date__c FROM VRNA__Policy__c WHERE Id=:policyId];
    }
}