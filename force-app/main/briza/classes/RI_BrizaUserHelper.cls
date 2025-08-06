/**
 * @description Helper class for Briza user operations.
 * Provides utility methods for retrieving and updating user records
 * for Briza integration.
 *
 * @author Christopher Thokar
 */
public with sharing class RI_BrizaUserHelper {
    // private static final Id EMPLOYEE_ACCOUNT_RT_ID = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
    //     .get('Employee')
    //     .getRecordTypeId();
    /**
     * @description Retrieves the current user's information for Briza integration.
     *
     * @param userId The Salesforce ID of the user to retrieve
     * @return User The current user's information
     * @throws SecurityException If insufficient permissions to access User records
     */
    public static User getUserDetails(String userId) {
        if (!Schema.sObjectType.User.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access User records');
        }
        return [SELECT Id, Name, Email, FirstName, LastName, Briza_BrokerageId__c FROM User WHERE Id = :userId LIMIT 1];
    }

    /**
     * @description Updates a user record with the provided field values.
     *
     * @param userId The Salesforce ID of the user record to update
     * @param fieldsToUpdate Map containing field API names as keys and new values to update
     * @throws SecurityException If insufficient permissions to access or update User records
     */
    // public static void updateUser(String userId, Map<String, Object> fieldsToUpdate) {
    //     if (!Schema.sObjectType.User.isAccessible()) {
    //         throw new SecurityException('Insufficient permissions to access User records');
    //     }
    //     if (!Schema.sObjectType.User.isUpdateable()) {
    //         throw new SecurityException('Insufficient permissions to update User records');
    //     }
    //     User userToUpdate = new User(Id = userId);
    //     for (String fieldName : fieldsToUpdate.keySet()) {
    //         Object fieldValue = fieldsToUpdate.get(fieldName);
    //         userToUpdate.put(fieldName, fieldValue);
    //     }
    //     update userToUpdate;
    // }

    /**
     * @description Retrieves the national producer number for a user.
     *
     * @param user The user to retrieve the national producer number for
     * @return String The national producer number for the user
     * @throws SecurityException If insufficient permissions to access Account records
     */
    // public static String getNationalProducerNumber(User user) {
    //     if (!Schema.sObjectType.Account.isAccessible()) {
    //         throw new SecurityException('Insufficient permissions to access Account records');
    //     }
    //     List<Account> employeeAccounts = [
    //         SELECT
    //             Id,
    //             VRNA__Producers_User_Record__c,
    //             National_Producer_Number__c
    //         FROM Account
    //         WHERE VRNA__Producers_User_Record__c = :user.Id AND RecordTypeId = :EMPLOYEE_ACCOUNT_RT_ID LIMIT 1];
    //     if (employeeAccounts.isEmpty()) {
    //         throw RI_BrizaCalloutUtility.throwException('Employee account not found to register brokerage for user: ' + user.Name);
    //     }
    //     String nationalProducerNumber = employeeAccounts[0].National_Producer_Number__c;
    //     if (nationalProducerNumber == null) {
    //         throw RI_BrizaCalloutUtility.throwException('National producer number not found for user: ' + user.Name);
    //     } else {
    //         if (nationalProducerNumber.length() < 8) {
    //             nationalProducerNumber = '0'.repeat(8 - nationalProducerNumber.length()) + nationalProducerNumber;
    //         }
    //         return nationalProducerNumber;
    //     }
    // }
}
