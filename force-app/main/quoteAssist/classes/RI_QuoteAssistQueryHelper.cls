/**
 * @description Utility class for Quote Assist queries that require elevated sharing context.
 *              Uses "without sharing" because Quote_Assist__c org-wide defaults restrict
 *              visibility, but the controller needs to check for duplicates regardless of
 *              ownership. Callers must perform their own CRUD/FLS checks before invoking.
 * @author Ranjan Koirala
 * @date 2025-03-18
 */
public without sharing class RI_QuoteAssistQueryHelper {
    /**
     * @description Queries for any incomplete quote assist on a policy.
     *              Searches for records where Policy.On_Quote_Assist__c = TRUE.
     *              Caller is responsible for CRUD/FLS validation (see RI_QuoteAssistController.validateQuoteAssistAccess).
     * @param policyId The policy ID to search for
     * @return Quote_Assist__c The first incomplete record found, or null
     */
    public static Quote_Assist__c queryIncompleteQuoteAssist(String policyId) {
        if (String.isBlank(policyId)) {
            return null;
        }

        if (!Schema.sObjectType.Quote_Assist__c.isAccessible()) {
            return null;
        }

        List<Quote_Assist__c> existingQuoteAssists = [
            SELECT Id, Name, Quote_Assist_Type__c, OwnerId, Owner.Name
            FROM Quote_Assist__c
            WHERE Policy__c = :policyId AND Policy__r.On_Quote_Assist__c = TRUE
            LIMIT 1
        ];
        return existingQuoteAssists.isEmpty() ? null : existingQuoteAssists[0];
    }

    /**
     * @description Queries issuing carrier accounts ordered by name.
     *              Caller is responsible for CRUD/FLS validation.
     * @return List of Account records with Id and Name
     */
    public static List<Account> queryIssuingCarriers() {
        return [
            SELECT Id, Name
            FROM Account
            WHERE VRNA__Issuing_Carrier__c = TRUE AND RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
            WITH SYSTEM_MODE
            ORDER BY Name ASC
        ];
    }
}
