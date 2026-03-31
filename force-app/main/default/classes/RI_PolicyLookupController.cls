/**
 * @description       : Thin wrapper controller for policy lookup operations.
 *                      Separates @AuraEnabled methods from selector layer.
 * @author            : Renegade Engineering
 * @group             : Policy
 * @last modified on  : 03-04-2026
 * @last modified by  : Renegade Engineering
 **/

public with sharing class RI_PolicyLookupController {
    /**
     * @description Get policies by account ID. Delegates to RI_PolicySelector.
     * @param accountId The ID of the account
     * @return List of policies for the account
     */
    @AuraEnabled(cacheable=true)
    public static List<VRNA__Policy__c> getPoliciesByAccountId(Id accountId) {
        try {
            if (accountId == null) {
                throw new AuraHandledException('Account ID is required.');
            }
            return RI_PolicySelector.getPoliciesByAccountId(accountId);
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving policies: ' + e.getMessage());
        }
    }
}
