/**
 * @description       : Controller for handling NAICS code lookup and update for Account records.
 *                      Ensures CRUD permissions before performing SOQL/DML operations.
 * @author            : Arijeet
 * @last modified on  : 05-22-2025
 */
public with sharing class RI_NaicsLookupController {
    public class NaicsUpdateRequest {
        @AuraEnabled public Id accountId {get; set;}
        @AuraEnabled public String naicsCode {get; set;}
        @AuraEnabled public String naicsDescription {get; set;}
        @AuraEnabled public String sicCode {get; set;}
    }

    /**
     * Updates the NAICS code lookup field on an Account.
     * @param request The wrapper containing NAICS update parameters
     * @throws AuraHandledException if the running user lacks access or code is not found
     */
    @AuraEnabled
    public static void updateAccountNaics(NaicsUpdateRequest request) {
        try {
            // Check CRUD permissions
            if (!Schema.sObjectType.Account.isAccessible() || !Schema.sObjectType.Account.isUpdateable()) {
                throw new AuraHandledException('Insufficient access to Account object.');
            }
            if (!Schema.sObjectType.Business_NAICS_Code__c.isAccessible() || !Schema.sObjectType.Business_NAICS_Code__c.isCreateable()) {
                throw new AuraHandledException('Insufficient access to NAICS Code Lookup object.');
            }

            List<Account> accounts = [SELECT Id, Business_NAICS_Code__c FROM Account WHERE Id = :request.accountId LIMIT 1];
            if (accounts.isEmpty()) {
                throw new AuraHandledException('Account not found');
            }

            // Find the NAICS code record
            List<Business_NAICS_Code__c> codeRecs = [
                SELECT Id 
                FROM Business_NAICS_Code__c 
                WHERE NAICS_Code__c = :Decimal.valueOf(request.naicsCode)
                AND NAICS_Description__c = :request.naicsDescription 
                AND NAICS_SIC__c = :Decimal.valueOf(request.sicCode)
                AND Is_Active__c = true
                LIMIT 1
            ];
            if (codeRecs.isEmpty()) {
                Business_NAICS_Code__c newCode = new Business_NAICS_Code__c();
                newCode.NAICS_Code__c = Decimal.valueOf(request.naicsCode);
                newCode.NAICS_Description__c = request.naicsDescription;
                newCode.NAICS_SIC__c = Decimal.valueOf(request.sicCode);
                newCode.Is_Active__c = true;
                insert newCode;
                codeRecs.add(newCode);
            }

            Account acc = accounts[0];
            acc.Business_NAICS_Code__c = codeRecs[0].Id;
            update acc;
        } catch (AuraHandledException ex) {
            Logger.debug('Error in updateAccountNaics: for accountId: ' 
                + request.accountId + ' and naicsCode: ' + request.naicsCode + ' ' + ex.getMessage());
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