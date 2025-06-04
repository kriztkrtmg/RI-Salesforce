/**
 * @description Helper class for QuoteRush integration, providing utility methods for user, account, and settings retrieval.
 * @author Christopher Thokar
 * @last modified on 06-04-2025
 */
public with sharing class RI_QuoteRushHelper {
    // Cache the settings to avoid repeated calls to getOrgDefaults()
    private static RI_QuoteRush__c cachedCustomSetting;

    /**
     * @description Retrieves the current user with Id and Email fields.
     * @return User The current user record.
     */
    public static User getCurrentUser() {
        Id currentUserId = UserInfo.getUserId();
        return [SELECT Id, Email FROM User WHERE Id = :currentUserId LIMIT 1];
    }

    /**
     * @description Retrieves an Account record with key fields for QuoteRush integration.
     * @param accountId The Id of the Account to retrieve.
     * @return Account The Account record with relevant fields.
     */
    public static Account getAccount(Id accountId) {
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
     * @description Creates a ClientDTO from an Account and User for QuoteRush API requests.
     * @param account The Account to convert.
     * @param currentUser The current User (for assignment).
     * @return RI_QuoteRushDTO.ClientDTO The populated client DTO.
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
     * @description Gets the QuoteRush settings, using a cached version if available.
     * @return RI_QuoteRush__c The settings.
     */
    public static RI_QuoteRush__c getCustomSetting() {
        if (cachedCustomSetting != null) {
            return cachedCustomSetting;
        }
        RI_QuoteRush__c settings = RI_QuoteRush__c.getOrgDefaults();
        cachedCustomSetting = settings;
        return settings;
    }
}
