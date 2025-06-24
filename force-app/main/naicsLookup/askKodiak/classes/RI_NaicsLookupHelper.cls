/**
 * @description       : Helper class for NAICS lookup and update logic.
 * @author            : Arijeet
 * @last modified on  : 05-30-2025
 */
public with sharing class RI_NaicsLookupHelper {
    /**
     * @description Validates CRUD permissions for Account and Business_NAICS_Code__c objects.
     * @throws AuraHandledException if the running user lacks required permissions
     */
    public static void validatePermissions() {
        if (!Schema.sObjectType.Account.isAccessible() || !Schema.sObjectType.Account.isUpdateable()) {
            throw new AuraHandledException('Insufficient access to Account object.');
        }
        if (
            !Schema.sObjectType.Business_NAICS_Code__c.isAccessible() ||
            !Schema.sObjectType.Business_NAICS_Code__c.isCreateable()
        ) {
            throw new AuraHandledException('Insufficient access to NAICS Code Lookup object.');
        }
    }

    /**
     * @description Determines the Account ID based on the provided record ID
     * @param recordId The ID of either an Account or Policy record
     * @return The Account ID
     * @throws AuraHandledException if record is invalid or Account cannot be found
     */
    public static Id getAccountIdFromRecord(Id recordId) {
        if (recordId == null) {
            throw new AuraHandledException('Record ID cannot be null');
        }
        String objectType = String.valueOf(recordId.getSObjectType());
        if (objectType == 'Account') {
            return recordId;
        } else if (objectType == 'vrna__Policy__c') {
            validatePermissions();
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
     * @description Retrieves an Account record by its Id.
     * @param accountId The Id of the Account to retrieve
     * @return The Account record
     * @throws AuraHandledException if the Account is not found
     */
    public static Account getAccount(Id accountId) {
        validatePermissions();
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
    public static Business_NAICS_Code__c getOrCreateNaicsCode(RI_NaicsLookupController.NaicsUpdateRequest request) {
        validatePermissions();
        List<Business_NAICS_Code__c> codeRecs = [
            SELECT Id
            FROM Business_NAICS_Code__c
            WHERE
                NAICS_Code__c = :request.naicsCode
                AND NAICS_Description__c = :request.naicsDescription
                AND NAICS_SIC__c = :request.sicCode
                AND Industry_Title__c = :request.nationalIndustryTitle
                AND Is_Active__c = TRUE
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
    public static Business_NAICS_Code__c createNewNaicsCode(RI_NaicsLookupController.NaicsUpdateRequest request) {
        validatePermissions();
        Business_NAICS_Code__c newCode = new Business_NAICS_Code__c(
            NAICS_Code__c = request.naicsCode,
            NAICS_Description__c = request.naicsDescription,
            NAICS_SIC__c = request.sicCode,
            Industry_Title__c = request.nationalIndustryTitle,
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
    public static void updateAccountWithNaics(
        Account acc,
        Id naicsCodeId,
        RI_NaicsLookupController.NaicsUpdateRequest request
    ) {
        String naicsText = request.naicsCode;
        if (String.isNotBlank(request.naicsDescription)) {
            naicsText += ' - ' + request.naicsDescription;
        }
        if (String.isNotBlank(request.nationalIndustryTitle)) {
            naicsText += ' - ' + request.nationalIndustryTitle;
        }
        acc.Business_NAICS_Code__c = naicsCodeId;
        acc.Business_NAICS_Text__c = naicsText.left(255);
        update acc;
    }
}
