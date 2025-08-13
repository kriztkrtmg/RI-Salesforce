/**
 * @description
 *   Utility class for Underwriter Pipeline controller. Contains helper methods for FLS checks,
 *   quoting statuses, mapping results, and where clause construction.
 */
public class RI_UnderwriterPipelineUtil {
    /**
     * @description
     *   Checks field-level and object-level security for Underwriting_Submission__c and key fields.
     *   Throws an exception if access is not permitted.
     *   VRNA-7375: Enhanced FLS checks to include related object fields (Policy and User)
     *   to prevent runtime exceptions when users lack access to these fields.
     */
    public static void checkFLS() {
        checkUnderwritingSubmissionFLS();
        checkPolicyFLS();
        checkAccountFLS();
        checkUserFLS();
    }

    /**
     * @description
     *   Checks FLS for Underwriting_Submission__c object and its fields.
     */
    private static void checkUnderwritingSubmissionFLS() {
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            throw new AuraHandledException('You do not have access to Underwriting_Submission__c.');
        }

        List<String> requiredFields = new List<String>{
            'Id',
            'Name',
            'Policy__c',
            'Status__c',
            'Reason_for_Submitting_to_Underwriter__c',
            'Submitted_By__c',
            'OwnerId'
        };

        checkFieldAccess('Underwriting_Submission__c', requiredFields);
    }

    /**
     * @description
     *   Checks FLS for Policy object and its fields.
     */
    private static void checkPolicyFLS() {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('You do not have access to Policy object.');
        }

        List<String> requiredFields = new List<String>{
            'Name',
            'Id',
            'VRNA__Target_Premium__c',
            'VRNA__Effective_Date__c',
            'VRNA__Expiration_Date__c',
            'VRNA__Policy_Type__c',
            'VRNA__Policy_Issuing_State_picklist__c',
            'VRNA__Account__c'
        };

        checkFieldAccess('VRNA__Policy__c', requiredFields);
    }

    /**
     * @description
     *   Checks FLS for Account object and its fields.
     */
    private static void checkAccountFLS() {
        if (!Schema.SObjectType.Account.isAccessible()) {
            throw new AuraHandledException('You do not have access to Account object.');
        }
        if (!Schema.SObjectType.Account.fields.Name.isAccessible()) {
            throw new AuraHandledException('You do not have access to Account.Name field.');
        }
    }

    /**
     * @description
     *   Checks FLS for User object and its fields.
     */
    private static void checkUserFLS() {
        if (!Schema.SObjectType.User.isAccessible()) {
            throw new AuraHandledException('You do not have access to User object.');
        }
        if (!Schema.SObjectType.User.fields.Name.isAccessible()) {
            throw new AuraHandledException('You do not have access to User.Name field.');
        }
    }

    /**
     * @description
     *   Helper method to check field access for a given object.
     *   @param objectName The API name of the object.
     *   @param fieldNames List of field names to check.
     */
    private static void checkFieldAccess(String objectName, List<String> fieldNames) {
        Map<String, Schema.SObjectField> fieldMap = Schema.getGlobalDescribe()
            .get(objectName)
            .getDescribe()
            .fields.getMap();

        for (String fieldName : fieldNames) {
            Schema.SObjectField field = fieldMap.get(fieldName);
            if (field == null || !field.getDescribe().isAccessible()) {
                throw new AuraHandledException('You do not have access to ' + objectName + ' field: ' + fieldName);
            }
        }
    }

    /**
     * @description
     *   Checks field-level and object-level security for Underwriting_Submission__c update operations.
     *   Specifically checks update permissions for fields that can be modified during claim operations.
     *   VRNA-7375: Enhanced FLS checks for update operations to prevent runtime exceptions.
     *   Throws an exception if update access is not permitted.
     */
    public static void checkUpdateFLS() {
        if (!Schema.sObjectType.Underwriting_Submission__c.isUpdateable()) {
            throw new AuraHandledException('You do not have update access to Underwriting_Submission__c.');
        }
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Underwriting_Submission__c.fields.getMap();
        for (String fieldName : new List<String>{ 'OwnerId' }) {
            Schema.SObjectField field = fieldMap.get(fieldName);
            if (field == null || !field.getDescribe().isUpdateable()) {
                throw new AuraHandledException('You do not have update access to field: ' + fieldName);
            }
        }
    }

    /**
     * @description
     *   Escapes and single-quotes each status value for safe use in SOQL/SOSL IN clauses.
     *   This helps prevent SOQL injection and ensures correct query syntax.
     * @param statuses The list of status values to quote and escape.
     * @return A list of single-quoted and escaped status strings.
     */
    public static List<String> quoteStatuses(List<String> statuses) {
        if (statuses == null) {
            return new List<String>();
        }
        List<String> quotedStatuses = new List<String>();
        for (String s : statuses) {
            if (s != null) {
                quotedStatuses.add('\'' + String.escapeSingleQuotes(s) + '\'');
            }
        }
        return quotedStatuses;
    }

    /**
     * @description
     *   Maps a list of Underwriting_Submission__c records to a list of maps for LWC consumption.
     * @param records List of Underwriting_Submission__c records.
     * @return List of maps representing pipeline records.
     */
    public static List<Map<String, Object>> mapResults(List<Underwriting_Submission__c> records) {
        return RI_UnderwriterPipelineMapper.mapResults(records);
    }

    /**
     * @description
     *   Helper class for returning where clause and bind variables for dynamic SOQL construction.
     *   Used internally for query building.
     * @param clauses List of WHERE clause strings.
     * @param bindVars Map of bind variables for dynamic SOQL.
     */
    public class WhereClauseResult {
        public List<String> clauses;
        public Map<String, Object> bindVars;
        /**
         * @description
         *   Constructor for WhereClauseResult.
         *   @param clauses List of WHERE clause strings.
         *   @param bindVars Map of bind variables for dynamic SOQL.
         */
        public WhereClauseResult(List<String> clauses, Map<String, Object> bindVars) {
            this.clauses = clauses;
            this.bindVars = bindVars;
        }
    }
}
