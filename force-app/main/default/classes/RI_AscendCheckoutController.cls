public without sharing class RI_AscendCheckoutController {
    @AuraEnabled(cacheable=true)
    public static String getLatestBillingIdByPolicy(Id policyId) {
        if (String.isBlank(policyId)) {
            return null;
        }
        try {
            List<AcctSeed__Billing__c> billings = [
                SELECT Id
                FROM AcctSeed__Billing__c
                WHERE VRAS__Policy__c = :policyId
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];
            return billings.isEmpty() ? null : billings[0].Id;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}
