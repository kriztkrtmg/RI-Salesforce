/**
 * @description RI_Lookup_Service_Helper
 * @author Sushant Babu Luitel
 * @date 2025-08-22
 */
public with sharing class RI_Lookup_Service_Helper {
    /**
     * @description check if the property has been looked up
     * @param accountId
     * @return boolean
     */
    public static boolean checkIfPropertyLookedUp(String accountId) {
        if (String.isBlank(accountId) || !Schema.sObjectType.Property__c.isAccessible()) {
            return false;
        }

        Integer properties = [
            SELECT COUNT()
            FROM Property__c
            WHERE Account__c = :accountId AND Lookup_Source__c != NULL AND LastModifiedDate >= LAST_N_DAYS:180
        ];
        return properties > 0;
    }

    /**
     * @description check if the auto has been looked up
     * @param accountId
     * @return boolean
     */
    public static boolean checkIfAutoLookedUp(String accountId) {
        if (
            String.isBlank(accountId) ||
            !Schema.sObjectType.Driver__c.isAccessible() ||
            !Schema.sObjectType.Vehicle__c.isAccessible()
        ) {
            return false;
        }

        Integer driverCount = [
            SELECT COUNT()
            FROM Driver__c
            WHERE Account__c = :accountId AND Lookup_Source__c != NULL AND LastModifiedDate >= LAST_N_DAYS:180
        ];
        Integer vehicleCount = [
            SELECT COUNT()
            FROM Vehicle__c
            WHERE Account__c = :accountId AND Lookup_Source__c != NULL AND LastModifiedDate >= LAST_N_DAYS:180
        ];

        return driverCount > 0 || vehicleCount > 0;
    }
}
