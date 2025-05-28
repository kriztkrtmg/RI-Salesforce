/**
 * @description       : Controller for handling NAICS code lookup and update for Account records.
 *                      Ensures CRUD permissions before performing SOQL/DML operations.
 * @author            : Arijeet
 * @last modified on  : 05-29-2025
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
            validatePermissions();
            Id accountId = getAccountIdFromRecord(request.recordId);
            Account acc = getAccount(accountId);
            Business_NAICS_Code__c naicsCode = getOrCreateNaicsCode(request);
            updateAccountWithNaics(acc, naicsCode.Id, request);
        } catch (AuraHandledException ex) {
           Logger.debug('Error in updateAccountNaics: for recordId: ' 
                 + request.recordId + ' and naicsCode: ' + request.naicsCode + ' ' + ex.getMessage());
           throw ex;
        } catch (Exception ex) {
            Logger.error('Unexpected error in updateAccountNaics', ex);
            throw new AuraHandledException('Unexpected error while updating NAICS');
         } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Determines the Account ID based on the provided record ID
     * @param recordId The ID of either an Account or Policy record
     * @return The Account ID
     * @throws AuraHandledException if record is invalid or Account cannot be found
     */
    private static Id getAccountIdFromRecord(Id recordId) {
        if (recordId == null) {
            throw new AuraHandledException('Record ID cannot be null');
        }
        String objectType = String.valueOf(recordId.getSObjectType());
        
        if (objectType == 'Account') {
            return recordId;
        } else if (objectType == 'vrna__Policy__c') {
            // Query the Policy to get the Account ID
            List<vrna__Policy__c> policies = [
                SELECT vrna__Account__c 
                FROM vrna__Policy__c 
                WHERE Id = :recordId 
                WITH SECURITY_ENFORCED 
                LIMIT 1
            ];            
            if (policies.isEmpty() || policies[0].vrna__Account__c == null) {
                throw new AuraHandledException('No Account found for the given Policy');
            }            
            return policies[0].vrna__Account__c;
        }        
        throw new AuraHandledException('Invalid record type. Only Account and Policy records are supported');
    }

    /**
     * @description Validates CRUD permissions for Account and Business_NAICS_Code__c objects.
     * @throws AuraHandledException if the running user lacks required permissions
     */
    private static void validatePermissions() {
        if (!Schema.sObjectType.Account.isAccessible() || !Schema.sObjectType.Account.isUpdateable()) {
            throw new AuraHandledException('Insufficient access to Account object.');
        }
        if (!Schema.sObjectType.Business_NAICS_Code__c.isAccessible() || !Schema.sObjectType.Business_NAICS_Code__c.isCreateable()) {
            throw new AuraHandledException('Insufficient access to NAICS Code Lookup object.');
        }
    }

    /**
     * @description Retrieves an Account record by its Id.
     * @param accountId The Id of the Account to retrieve
     * @return The Account record
     * @throws AuraHandledException if the Account is not found
     */
    private static Account getAccount(Id accountId) {
        List<Account> accounts = [SELECT Id, Business_NAICS_Code__c FROM Account WHERE Id = :accountId LIMIT 1];
        if (accounts.isEmpty()) {
            throw new AuraHandledException('Account not found');
        }
        return accounts[0];
    }

    /**
     * @description Retrieves an existing NAICS code record or creates a new one if it doesn't exist.
     * @param request The wrapper containing NAICS code details
     * @return The Business_NAICS_Code__c record
     */
    private static Business_NAICS_Code__c getOrCreateNaicsCode(NaicsUpdateRequest request) {
        List<Business_NAICS_Code__c> codeRecs = [
            SELECT Id 
            FROM Business_NAICS_Code__c 
            WHERE NAICS_Code__c = :request.naicsCode
            AND NAICS_Description__c = :request.naicsDescription 
            AND NAICS_SIC__c = :request.sicCode
            AND Is_Active__c = true
            LIMIT 1
        ];

        if (!codeRecs.isEmpty()) {
            return codeRecs[0];
        }

        return createNewNaicsCode(request);
    }

    /**
     * @description Creates a new Business_NAICS_Code__c record with the provided details.
     * @param request The wrapper containing NAICS code details
     * @return The newly created Business_NAICS_Code__c record
     */
    private static Business_NAICS_Code__c createNewNaicsCode(NaicsUpdateRequest request) {
        Business_NAICS_Code__c newCode = new Business_NAICS_Code__c(
            NAICS_Code__c = request.naicsCode,
            NAICS_Description__c = request.naicsDescription,
            NAICS_SIC__c = request.sicCode,
            Is_Active__c = true
        );
        insert newCode;
        return newCode;
    }

    /**
     * @description Updates an Account record with the specified NAICS code.
     * @param acc The Account record to update
     * @param naicsCodeId The Id of the Business_NAICS_Code__c record to associate
     * @param request The wrapper containing NAICS update parameters
     */
    private static void updateAccountWithNaics(Account acc, Id naicsCodeId, NaicsUpdateRequest request) {
        acc.Business_NAICS_Code__c = naicsCodeId;
        acc.Business_NAICS_Text__c = request.naicsCode + ' - '+ request.naicsDescription;
        update acc;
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