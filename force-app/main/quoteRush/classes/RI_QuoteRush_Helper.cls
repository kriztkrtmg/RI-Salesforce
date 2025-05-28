public with sharing class RI_QuoteRush_Helper {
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

    public static RI_QuoteRush_DTO.ClientDTO createClientDTO(Account account, User currentUser) {
        RI_QuoteRush_DTO.ClientDTO client = new RI_QuoteRush_DTO.ClientDTO();
        client.NameFirst = account.VRNA__First_Name__c;
        client.NameLast = account.VRNA__Last_Name__c;
        client.EmailAddress = account.VRNA__Email__c;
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
}
