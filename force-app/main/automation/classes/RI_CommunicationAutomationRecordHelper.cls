/**
 * @description Helper class for Communication Automation record operations
 * @author Binod Mishra
 * @date 2025
 */
@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_CommunicationAutomationRecordHelper {
    /**
     * @description Gets the name of a record by its ID
     * @param recordId The ID of the record
     * @param targetObject The target object type
     * @return String The name of the record
     */
    public static String getRecordName(String recordId, String targetObject) {
        try {
            if (String.isBlank(recordId) || String.isBlank(targetObject)) {
                Logger.info('getRecordName: recordId or targetObject is blank');
                return '';
            }

            Logger.info('getRecordName: Getting name for recordId: ' + recordId + ', targetObject: ' + targetObject);

            // Validate that the target object exists
            if (!Schema.getGlobalDescribe().containsKey(targetObject)) {
                Logger.warn('getRecordName: Invalid target object: ' + targetObject);
                return '';
            }

            // Special handling for User object
            if (targetObject == 'User') {
                return getUserRecordName(recordId);
            } else {
                return getGenericRecordName(recordId, targetObject);
            }
        } catch (Exception e) {
            Logger.error('Error getting record name: ' + e.getMessage(), e);
            return '';
        }
    }

    /**
     * @description Gets the name of a User record
     * @param recordId The User record ID
     * @return String The user name
     */
    private static String getUserRecordName(String recordId) {
        try {
            String query = 'SELECT Id, Name, FirstName, LastName, Username FROM User WHERE Id = :recordId LIMIT 1';
            List<User> users = Database.query(query);

            if (!users.isEmpty()) {
                User user = users[0];
                String userName = '';

                // Try to get the full name
                if (String.isNotBlank(user.Name)) {
                    userName = user.Name;
                } else if (String.isNotBlank(user.FirstName) || String.isNotBlank(user.LastName)) {
                    // Construct name from first and last name
                    userName =
                        (user.FirstName != null ? user.FirstName : '') +
                        ' ' +
                        (user.LastName != null ? user.LastName : '');
                    userName = userName.trim();
                } else if (String.isNotBlank(user.Username)) {
                    // Fallback to username
                    userName = user.Username;
                }

                Logger.info('getRecordName: User name resolved to: ' + userName);
                return userName;
            }

            Logger.info('getRecordName: No user record found for ID: ' + recordId);
            return '';
        } catch (Exception e) {
            Logger.warn(
                'getRecordName: Error getting user record name for ID: ' + recordId + ', error: ' + e.getMessage()
            );
            return '';
        }
    }

    /**
     * @description Gets the name of a generic record
     * @param recordId The record ID
     * @param targetObject The target object type
     * @return String The record name
     */
    private static String getGenericRecordName(String recordId, String targetObject) {
        try {
            // Generic handling for other objects
            String query = 'SELECT Name FROM ' + targetObject + ' WHERE Id = :recordId LIMIT 1';
            List<SObject> records = Database.query(query);

            if (!records.isEmpty()) {
                String name = (String) records[0].get('Name');
                Logger.info('getRecordName: Generic name resolved to: ' + name);
                return name;
            }

            Logger.info('getRecordName: No record found for ID: ' + recordId);
            return '';
        } catch (Exception e) {
            Logger.warn(
                'getRecordName: Error getting generic record name for ID: ' +
                    recordId +
                    ', targetObject: ' +
                    targetObject +
                    ', error: ' +
                    e.getMessage()
            );
            return '';
        }
    }
}
