/**
 * @description Helper class for managing Property__c records in the context of lookup operations.
 * This class provides methods to query, create, and update Property__c records with specific
 * lookup-related criteria.
 * @author Renegade Insurance
 */
public with sharing class RI_LookupPropertyHelper {
    /**
     * @description Retrieves Property__c records for a given account and property key within the last 180 days
     * @param accountId The ID of the Account associated with the Property
     * @param propertyKey The unique key identifier for the Property
     * @return List<Property__c> A list containing at most one Property record, ordered by most recent creation date
     */
    public static List<Property__c> getPropertiesWithDuration(String accountId, String propertyKey) {
        if (Schema.sObjectType.Property__c.isAccessible()) {
            return [
                SELECT Id, Account__c, Unique_Key__c, Lookup_Source__c
                FROM Property__c
                WHERE Account__c = :accountId AND Unique_Key__c = :propertyKey AND CreatedDate >= LAST_N_DAYS:180
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];
        }
        return new List<Property__c>();
    }

    /**
     * @description Retrieves Property__c records for a given account and property key without time restriction
     * @param accountId The ID of the Account associated with the Property
     * @param propertyKey The unique key identifier for the Property
     * @return List<Property__c> A list containing at most one Property record, ordered by most recent creation date
     */
    public static List<Property__c> getProperties(String accountId, String propertyKey) {
        return [
            SELECT Id, Account__c, Unique_Key__c, Lookup_Source__c
            FROM Property__c
            WHERE Account__c = :accountId AND Unique_Key__c = :propertyKey
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
    }

    /**
     * @description Populates the Unique_Key__c field for a Property__c record
     * @param property The Property__c record to populate
     * @param accountId The ID of the Account associated with the Property
     */
    public static void populateFieldsForUniqueKey(Property__c property, String accountId) {
        if (Schema.sObjectType.Account.isAccessible()) {
            Account account = [
                SELECT Id, ShippingStreet, ShippingPostalCode, ShippingStateCode
                FROM Account
                WHERE Id = :accountId
                LIMIT 1
            ];
            property.Property_Street__c = account.ShippingStreet;
            property.Property_Postal_Code__c = account.ShippingPostalCode;
            property.Property_State__c = account.ShippingStateCode;
        }
    }

    /**
     * @description Creates a new Property__c record or updates an existing one based on the Account and property key
     * @param property The Property__c record to create or update
     * @param propertyKey The unique key identifier for the Property
     */
    public static void createOrUpdateProperty(Property__c property, String propertyKey) {
        if (property == null || String.isBlank(propertyKey)) {
            return;
        }
        List<Property__c> properties = getProperties(property.Account__c, propertyKey);
        Property__c propertyRecord = properties.isEmpty() ? null : properties[0];
        if (propertyRecord != null) {
            property.Id = propertyRecord.Id;
            if (Schema.sObjectType.Property__c.isUpdateable()) {
                update property;
            }
        } else {
            if (Schema.sObjectType.Property__c.isCreateable()) {
                insert property;
            }
        }
    }
}
