/**
 * @description       : Controller for handling NAICS code lookup and update for Account records.
 *                      Ensures CRUD permissions before performing SOQL/DML operations.
 * @author            : Arijeet
 * @last modified on  : 09-19-2025
 */
public with sharing class RI_NaicsLookupController {
    /**
     * @description
     * Wrapper class for NAICS update request parameters.
     * Contains the Account Id and NAICS code details needed for updating the Account.
     */
    public class NaicsUpdateRequest {
        /**
         * @description The Id of the Account or Policy record
         */
        @AuraEnabled public Id recordId {get; set;}
        /**
         * @description The NAICS code to assign
         */
        @AuraEnabled public String naicsCode {get; set;}
        /**
         * @description The description of the NAICS code
         */
        @AuraEnabled public String naicsDescription {get; set;}
        /**
         * @description The SIC code associated with the NAICS code
         */
        @AuraEnabled public String sicCode {get; set;}

        /**
         * @description The national industry title associated with the NAICS code
         */
        @AuraEnabled public String nationalIndustryTitle {get; set;}
    }

    /**
     * @description Updates the NAICS code lookup field on an Account.
     * @param request The wrapper containing NAICS update parameters
     * @throws AuraHandledException if the running user lacks access or code is not found
     */
    @AuraEnabled
    public static void updateAccountNaics(NaicsUpdateRequest request) {
        try {
            if(request == null || request.recordId == null || String.isBlank(request.naicsCode)) {
                throw new AuraHandledException('Missing required NAICS update parameters');
            }
            RI_NaicsLookupHelper.validatePermissions();
            Id accountId = RI_NaicsLookupHelper.getAccountIdFromRecord(request.recordId);
            Account acc = RI_NaicsLookupHelper.getAccount(accountId);
            Business_NAICS_Code__c naicsCode = RI_NaicsLookupHelper.getOrCreateNaicsCode(request);
            RI_NaicsLookupHelper.updateAccountWithNaics(acc, naicsCode.Id, request);
        } catch (DmlException dmlEx) {
            Logger.error('DML error in updateAccountNaics', dmlEx);
            String userMessage = RI_ExceptionUtils.extractUserFriendlyMessage(dmlEx);
            throw new AuraHandledException(userMessage);
        } catch (Exception ex) {
            Logger.error('Unexpected error in updateAccountNaics', ex);
            throw new AuraHandledException('Unexpected error while updating NAICS');
         } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Retrieves AskKodiak API credentials from the custom setting.
     * @return Map<String, String> with keys 'apiKey' and 'apiSecret'.
     * @throws AuraHandledException if user lacks access or keys are missing.
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, String> getAskKodiakCreds() {
        try {
            if (!Schema.sObjectType.RI_AskKodiak_Creds__c.isAccessible()) {
                throw new AuraHandledException('Insufficient access to AskKodiak credentials');
            }

            RI_AskKodiak_Creds__c creds = [SELECT API_Key__c, API_Secret__c
                                          FROM RI_AskKodiak_Creds__c
                                          WITH SECURITY_ENFORCED
                                          LIMIT 1];

            if (String.isBlank(creds.API_Key__c) || String.isBlank(creds.API_Secret__c)) {
                throw new AuraHandledException('AskKodiak API Key/Secret not found in Custom Setting');
            }

            return new Map<String, String>{
                'apiKey' => creds.API_Key__c,
                'apiSecret' => creds.API_Secret__c
            };
        } catch (Exception ex) {
            Logger.debug('Error in getAskKodiakCreds: ' + ex.getMessage());
            throw new AuraHandledException(ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }
}