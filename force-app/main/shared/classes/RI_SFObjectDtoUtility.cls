/**
 * @description Utility class for Salesforce Object Data Transfer Object (DTO) operations.
 * Provides methods to check object permissions and perform object-related validations.
 *
 * @author Christopher Thokar
 */
public class RI_SFObjectDtoUtility {
    /**
     * @description Checks if the current user has necessary access permissions (read, create, update)
     * for a specified Salesforce object. This method is useful for validating permissions before
     * performing DML operations or data access.
     *
     * @param objectApiName The API name of the Salesforce object to check permissions for
     * @return Boolean Returns true if the user has accessible, creatable, and updatable permissions;
     *                 false if any permission is missing or if the object doesn't exist
     *
     * @example
     * Boolean hasAccess = RI_SFObjectDtoUtility.hasObjectAccess('Account');
     * if (hasAccess) {
     *     // Proceed with operations on Account object
     * }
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
