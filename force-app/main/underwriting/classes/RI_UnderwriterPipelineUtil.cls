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
     */
    public static void checkFLS() {
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            throw new AuraHandledException('You do not have access to Underwriting_Submission__c.');
        }
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Underwriting_Submission__c.fields.getMap();
        for (String fieldName : new List<String>{'Id','Name','Policy__c','Status__c','Reason_for_Submitting_to_Underwriter__c','Submitted_By__c'}) {
            Schema.SObjectField field = fieldMap.get(fieldName);
            if (field == null) {
                throw new AuraHandledException('Field not found: ' + fieldName);
            }
            if (!field.getDescribe().isAccessible()) {
                throw new AuraHandledException('You do not have access to field: ' + fieldName);
            }
        }
    }

    /**
     * @description
     *   Checks FLS for the Owner_Name__c field on Underwriting_Submission__c.
     *   Throws an exception if access is not permitted.
     */
    public static void checkOwnerFieldFLS() {
        Schema.DescribeFieldResult ownerDescribe = Schema.SObjectType.Underwriting_Submission__c.fields.getMap().get('OwnerId').getDescribe();
        if (!ownerDescribe.isAccessible()) {
            throw new AuraHandledException('You do not have read access to the Owner field.');
        }
        if (!ownerDescribe.isUpdateable()) {
            throw new AuraHandledException('You do not have update access to the Owner field.');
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
        List<String> quotedStatuses = new List<String>();
        for (String s : statuses) {
            quotedStatuses.add('\'' + String.escapeSingleQuotes(s) + '\'');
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
        List<Map<String,Object>> result = new List<Map<String, Object>>();
        for (Underwriting_Submission__c rec : records) {
            Map<String, Object> row = new Map<String, Object>{
                'Id'                => rec.Id,
                'Name'              => rec.Name,
                'policyName'        => rec.Policy__r  != null ? rec.Policy__r.Name : '',
                'Status__c'         => rec.Status__c,
                'Reason_for_Submitting_to_Underwriter__c'            => rec.Reason_for_Submitting_to_Underwriter__c,
                'estimatedPremium'  => rec.Policy__r  != null ? rec.Policy__r.VRNA__Target_Premium__c : null,
                'Effective_Date__c'     => rec.Policy__r != null ? rec.Policy__r.VRNA__Effective_Date__c : null,
                'expirationDate'    => rec.Policy__r  != null ? rec.Policy__r.VRNA__Expiration_Date__c : null,
                'submitterName'     => rec.Submitted_By__r != null ? rec.Submitted_By__r.Name : '',
                'ownerName'         => rec.Owner != null ? rec.Owner.Name : ''
            };
            result.add(row);
        }
        return result;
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