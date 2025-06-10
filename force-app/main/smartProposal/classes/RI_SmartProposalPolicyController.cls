public with sharing class RI_SmartProposalPolicyController {
    //TODO run code scanner and fix all the issues and PMD issues
    //scripts/pipeline/codeScanner.sh force-app/main/smartProposal/classes/RI_SmartProposalPolicyController.cls
    //Write unit tests for this class
    @AuraEnabled(cacheable=true)
    public static List<VRNA__Policy__c> getPoliciesByAccountId(Id accountId) {
        if (String.isBlank(accountId)) {
            return new List<VRNA__Policy__c>();
        }

        return [
            SELECT
                Id,
                Name,
                VRNA__Address_1__c,
                VRNA__Address_2__c,
                VRNA__City__c,
                VRNA__State_txt__c,
                VRNA__Postal_Code__c,
                CreatedDate
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :accountId
            ORDER BY CreatedDate DESC
        ];
    }
}
