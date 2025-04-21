public with sharing class RI_PolicyPipelineExtractor {
    @AuraEnabled(cacheable=true)
    public static List<VRNA__Policy__c> getPolicyPipelineData() {
        return [
            SELECT
                Id,
                CreatedDate,
                VRNA__First_Named_Insured__c,
                Name,
                VRNA__Account__c,
                VRNA__Status__c,
                VRNA__Effective_Date__c,
                VRNA__Initial_Premium_Amount__c,
                VRNA__Account__r.VRNA__Email__c,
                VRNA__Account__r.Phone
            FROM VRNA__Policy__c
            ORDER BY CreatedDate DESC
            LIMIT 100
        ];
    }
}
