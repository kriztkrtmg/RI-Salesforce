/**
 * Helper class for QuoteRush functionality
 * @description Provides utility methods for user operations, account data retrieval, and permission checks
 */
public with sharing class RI_QuoteRushHelper {
    // Cache the settings to avoid repeated calls to getOrgDefaults()
    private static RI_QuoteRush__c cachedCustomSetting;

    /**
     * Gets the current user information
     * @description Retrieves the current user record with Id and Email fields
     * @return User Current user record with Id and Email
     */
    public static User getCurrentUser() {
        Id currentUserId = UserInfo.getUserId();

        // Check if User object is accessible
        if (!Schema.sObjectType.User.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access User records');
        }

        // Check field-level security for User fields
        List<String> userFields = new List<String>{ 'Id', 'Email' };
        for (String fieldName : userFields) {
            if (!Schema.sObjectType.User.fields.getMap().get(fieldName).getDescribe().isAccessible()) {
                throw new SecurityException('Insufficient permissions to access User field: ' + fieldName);
            }
        }

        return [SELECT Id, Email FROM User WHERE Id = :currentUserId LIMIT 1];
    }

    /**
     * Retrieves account information for QuoteRush processing
     * @description Fetches account record with all necessary fields for QuoteRush functionality
     * @param accountId The ID of the account to retrieve
     * @return Account Account record with relevant fields for QuoteRush
     */
    public static Account getAccount(Id accountId) {
        // Check if Account object is accessible
        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Account records');
        }

        // Check field-level security for Account fields
        List<String> accountFields = new List<String>{
            'Id',
            'VRNA__First_Name__c',
            'VRNA__Last_Name__c',
            'VRNA__Email__c',
            'Normalized_Phone_Number__c',
            'VRNA__Gender__c',
            'ShippingStreet',
            'ShippingCity',
            'ShippingStateCode',
            'ShippingPostalCode',
            'ShippingCountryCode'
        };

        for (String fieldName : accountFields) {
            if (!Schema.sObjectType.Account.fields.getMap().get(fieldName).getDescribe().isAccessible()) {
                throw new SecurityException('Insufficient permissions to access Account field: ' + fieldName);
            }
        }

        return [
            SELECT
                Id,
                VRNA__First_Name__c,
                VRNA__Last_Name__c,
                VRNA__Email__c,
                Normalized_Phone_Number__c,
                VRNA__Gender__c,
                ShippingStreet,
                ShippingCity,
                ShippingStateCode,
                ShippingPostalCode,
                ShippingCountryCode
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];
    }

    /**
     * Creates a ClientDTO from Account and User data
     * @description Transforms Account and User records into a ClientDTO for QuoteRush processing
     * @param account The account record to convert
     * @param currentUser The current user record
     * @return RI_QuoteRushDTO.ClientDTO The populated client DTO
     */
    public static RI_QuoteRushDTO.ClientDTO createClientDTO(Account account, User currentUser) {
        RI_QuoteRushDTO.ClientDTO client = new RI_QuoteRushDTO.ClientDTO();
        client.NameFirst = account.VRNA__First_Name__c;
        client.NameLast = account.VRNA__Last_Name__c;
        client.EmailAddress = account.VRNA__Email__c;
        client.PhoneNumber = account.Normalized_Phone_Number__c;
        client.Gender = account.VRNA__Gender__c;
        client.Address = account.ShippingStreet;
        client.City = account.ShippingCity;
        client.State = account.ShippingStateCode;
        client.Zip = account.ShippingPostalCode;
        client.Country = account.ShippingCountryCode;
        client.EntityType = 'Individual';
        client.Assigned = currentUser.Email;
        return client;
    }

    /**
     * Gets the QuoteRush settings, using a cached version if available
     * @description Retrieves custom settings for QuoteRush configuration, implements caching to avoid repeated queries
     * @return RI_QuoteRush__c The settings
     */
    public static RI_QuoteRush__c getCustomSetting() {
        if (cachedCustomSetting != null) {
            return cachedCustomSetting;
        }
        RI_QuoteRush__c settings = RI_QuoteRush__c.getOrgDefaults();
        cachedCustomSetting = settings;
        return settings;
    }

    /**
     * Calculates expiration date based on effective date and number of months
     * @description Computes the expiration date by adding specified months to the effective date, adjusting for month-end dates
     * @param effectiveDate The starting date for calculation
     * @param months Number of months to add
     * @return Date The calculated expiration date
     */
    public static Date calculateExpirationDate(Date effectiveDate, Integer months) {
        if (effectiveDate == null) {
            return null;
        }
        Date tempDate = effectiveDate.addMonths(months);
        Date expirationDate;
        if (tempDate.day() != effectiveDate.day()) {
            expirationDate = tempDate;
        } else {
            expirationDate = tempDate.addDays(-1);
        }
        return expirationDate;
    }

    /**
     * Checks if the current user has access (Create, Read, Update) to the specified SObject type
     * @description Validates user permissions for a given SObject, checking accessibility, createability, and updateability
     * @param objectApiName The API name of the SObject to check permissions for
     * @return Boolean true if user has needed access, false otherwise
     */
    public static Boolean hasObjectAccess(String objectApiName) {
        try {
            // Get the SObject type from the global describe
            Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(objectApiName);

            if (sObjectType == null) {
                Logger.info('Object type not found: ' + objectApiName);
                return false;
            }

            // Get the describe result for the SObject - using newInstance() to avoid eager loading
            Schema.DescribeSObjectResult objectDescribe = sObjectType.newSObject().getSObjectType().getDescribe();

            // Check if user has Create, Read, Update permissions
            Boolean hasAccess =
                objectDescribe.isAccessible() &&
                objectDescribe.isCreateable() &&
                objectDescribe.isUpdateable();

            Logger.info('Permission check for ' + objectApiName + ': ' + hasAccess);
            return hasAccess;
        } catch (Exception e) {
            Logger.info('Error checking permissions for ' + objectApiName + ': ' + e.getMessage());
            return false;
        }
    }
}
