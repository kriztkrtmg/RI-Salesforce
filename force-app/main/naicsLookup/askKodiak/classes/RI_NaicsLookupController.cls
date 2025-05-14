/**
 * @description       : Controller for handling NAICS code lookup and update for Account records.
 *                      Ensures CRUD permissions before performing SOQL/DML operations.
 * @author            : Arijeet
 * @last modified on  : 05-14-2025
 */
public with sharing class RI_NaicsLookupController {
    /**
     * Updates the NAICS code lookup field on an Account.
     * @param accountId         The Id of the Account to update
     * @param naicsCode         The NAICS code (Name field on VRNA__SIC_NAICS_Code__c)
     * @throws AuraHandledException if the running user lacks access or code is not found
     */
    @AuraEnabled
    public static void updateAccountNaics(Id accountId, String naicsCode) {
        try {
            // Check CRUD permissions
            if (!Schema.sObjectType.Account.isAccessible() || !Schema.sObjectType.Account.isUpdateable()) {
                throw new AuraHandledException('Insufficient access to Account object.');
            }
            if (!Schema.sObjectType.VRNA__SIC_NAICS_Code__c.isAccessible()) {
                throw new AuraHandledException('Insufficient access to NAICS Code Lookup object.');
            }
            // Find the NAICS code record
            List<VRNA__SIC_NAICS_Code__c> codeRecs = [SELECT Id FROM VRNA__SIC_NAICS_Code__c WHERE Name = :naicsCode LIMIT 1];
            if (codeRecs.isEmpty()) {
                throw new AuraHandledException('NAICS code not available in Salesforce: ' + naicsCode);
            }

            List<Account> accounts = [SELECT Id, VRNA__NAICS_Code__c FROM Account WHERE Id = :accountId LIMIT 1];
            if (accounts.isEmpty()) {
                throw new AuraHandledException('Account not found');
            }
            Account acc = accounts[0];
            acc.VRNA__NAICS_Code__c = codeRecs[0].Id;
            update acc;
        } catch (AuraHandledException ex) {
            Logger.debug('Error in updateAccountNaics: for accountId: ' 
                + accountId + ' and naicsCode: ' + naicsCode + ' ' + ex.getMessage());
            throw ex;
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * Retrieves AskKodiak API credentials from the custom setting.
     * @return Map<String, String> with keys 'apiKey' and 'apiSecret'.
     * @throws AuraHandledException if user lacks access or keys are missing.
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, String> getAskKodiakCreds() {
        try {
            if (!Schema.sObjectType.RI_AskKodiak_Creds__c.isAccessible()) {
                throw new AuraHandledException('Insufficient access to AskKodiak credentials');
            }
            RI_AskKodiak_Creds__c creds = [SELECT API_Key__c, API_Secret__c FROM RI_AskKodiak_Creds__c LIMIT 1];
            if (creds != null && String.isNotBlank(creds.API_Key__c) && String.isNotBlank(creds.API_Secret__c)) {
                Map<String, String> result = new Map<String, String>();
                result.put('apiKey', creds.API_Key__c);
                result.put('apiSecret', creds.API_Secret__c);
                return result;
            } else {
                throw new AuraHandledException('AskKodiak API Key/Secret not found in Custom Setting');
            }
        } catch (AuraHandledException ex) {
            Logger.debug('Error in getAskKodiakCreds: ' + ex.getMessage());
            throw ex;
        } finally {
            Logger.saveLog();
        }
    }
} 