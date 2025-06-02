public with sharing class RI_QuoteRushHelper {
    // Cache the settings to avoid repeated calls to getOrgDefaults()
    private static RI_QuoteRush__c cachedCustomSetting;

    public static User getCurrentUser() {
        Id currentUserId = UserInfo.getUserId();
        return [SELECT Id, Email FROM User WHERE Id = :currentUserId LIMIT 1];
    }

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
}
