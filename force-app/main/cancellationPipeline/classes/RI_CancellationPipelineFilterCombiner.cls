/**
 * @description       : Utility class for intelligently combining filter conditions
 * @author            : Ranjan
 * @group             : Cancellation Pipeline
 * @last modified on  : 09-17-2025
 * @last modified by  : Ranjan Koirala
 **/
public class RI_CancellationPipelineFilterCombiner {
    // Field name constants for fields that should use OR combination when multiple filters target the same field
    private static final Set<String> OR_COMBINATION_FIELDS = new Set<String>{};
        // VRNA__Cancellation_Date__c removed - date ranges need AND logic, not OR
        // Add other fields here in the future if they need OR combination

    // Field mapping for extracting field names from conditions
    private static final Map<String, String> FIELD_MAPPING = new Map<String, String>{
        'VRNA__Cancellation_Date__c' => 'VRNA__Cancellation_Date__c',
        'RecordType.DeveloperName' => 'RecordType.DeveloperName',
        'VRNA__Status__c' => 'VRNA__Status__c',
        'Cancellation_Tag__c' => 'Cancellation_Tag__c',
        'VRNA__Billing_Company__c' => 'VRNA__Billing_Company__c',
        'VRNA__Primary_Producer__c' => 'VRNA__Primary_Producer__c',
        'VRNA__Account_Manager__c' => 'VRNA__Account_Manager__c',
        'VRNA__House__c' => 'VRNA__House__c',
        'VRNA__Policy_Type__c' => 'VRNA__Policy_Type__c',
        'VRNA__Branch__c' => 'VRNA__Branch__c',
        'VRNA__Department__c' => 'VRNA__Department__c',
        'Customer_Service_Representative__c' => 'Customer_Service_Representative__c',
        'Days_Between_Effective_and_Cancellation__c' => 'Days_Between_Effective_and_Cancellation__c',
        'VRNA__Agency_Business_Type__c' => 'VRNA__Agency_Business_Type__c',
        'VRNA__Account__r.Customer_Tier__c' => 'VRNA__Account__r.Customer_Tier__c',
        'VRNA__Billing_Type__c' => 'VRNA__Billing_Type__c',
        'Latest_Cancellation_Reason__c' => 'Latest_Cancellation_Reason__c',
        'OwnerId' => 'OwnerId'
    };

    /**
     * @description Combines filter conditions
     * @param conditions List of filter conditions
     * @return String Combined conditions
     */
    public static String combineConditions(List<String> conditions) {
        if (conditions == null || conditions.isEmpty()) {
            return '';
        }
        if (conditions.size() == 1) {
            return conditions[0];
        }

        // Group conditions by field
        Map<String, List<String>> fieldGroups = groupConditionsByField(conditions);

        // Build combined conditions
        List<String> combinedConditions = new List<String>();

        for (String field : fieldGroups.keySet()) {
            List<String> fieldConditions = fieldGroups.get(field);

            // Process date range conditions
            List<String> processedFieldConditions = processDateRangeConditions(fieldConditions);

            combinedConditions.add(buildFieldCondition(field, processedFieldConditions));
        }

        // Join all field groups with AND
        return String.join(combinedConditions, ' AND ');
    }

    /**
     * @description Builds a field condition
     * @param field String field name
     * @param processedFieldConditions List of processed field conditions
     * @return String Field condition
     */
    private static String buildFieldCondition(String field, List<String> processedFieldConditions) {
        if (processedFieldConditions.size() == 1) {
            return processedFieldConditions[0];
        }
        if (OR_COMBINATION_FIELDS.contains(field)) {
            return buildOrCondition(processedFieldConditions);
        }
        return buildAndCondition(processedFieldConditions);
    }

    /**
     * @description Builds an OR condition
     * @param conditions List of conditions
     * @return String OR condition
     */
    private static String buildOrCondition(List<String> conditions) {
        List<String> wrappedConditions = new List<String>();
        for (String condition : conditions) {
            wrappedConditions.add(wrapCondition(condition));
        }
        return '(' + String.join(wrappedConditions, ' OR ') + ')';
    }

    /**
     * @description Builds an AND condition
     * @param conditions List of conditions
     * @return String AND condition
     */
    private static String buildAndCondition(List<String> conditions) {
        return '(' + String.join(conditions, ' AND ') + ')';
    }

    /**
     * @description Wraps a condition
     * @param condition String condition
     * @return String Wrapped condition
     */
    private static String wrapCondition(String condition) {
        if (!condition.startsWith('(') || !condition.endsWith(')')) {
            return '(' + condition + ')';
        }
        return condition;
    }

    /**
     * @description Groups conditions by the field they target
     * @param conditions List of filter conditions
     * @return Map<String, List<String>> Map of field name to list of conditions for that field
     */
    private static Map<String, List<String>> groupConditionsByField(List<String> conditions) {
        Map<String, List<String>> fieldGroups = new Map<String, List<String>>();

        for (String condition : conditions) {
            String field = extractFieldFromCondition(condition);

            if (!fieldGroups.containsKey(field)) {
                fieldGroups.put(field, new List<String>());
            }

            fieldGroups.get(field).add(condition);
        }

        return fieldGroups;
    }

    /**
     * @description Extracts the field name from a SOQL condition
     * @param condition SOQL condition string
     * @return String Field name (or 'other' for non-field conditions)
     */
    private static String extractFieldFromCondition(String condition) {
        if (String.isBlank(condition)) {
            return 'other';
        }

        // Check each field mapping to find a match
        for (String fieldPattern : FIELD_MAPPING.keySet()) {
            if (condition.contains(fieldPattern)) {
                return FIELD_MAPPING.get(fieldPattern);
            }
        }

        // For search conditions and other complex conditions, group them separately
        return 'other';
    }

    /**
     * @description Processes date range conditions
     * @param fieldConditions List of field conditions
     * @return List<String> List of processed conditions
     */
    private static List<String> processDateRangeConditions(List<String> fieldConditions) {
        List<String> greaterThanConditions = new List<String>();
        List<String> lessThanConditions = new List<String>();
        List<String> otherConditions = new List<String>();

        // Separate conditions
        for (String condition : fieldConditions) {
            categorizeCondition(condition, greaterThanConditions, lessThanConditions, otherConditions);
        }

        List<String> processedConditions = new List<String>();
        processedConditions.addAll(otherConditions);

        // Handle range conditions
        if (!greaterThanConditions.isEmpty() && !lessThanConditions.isEmpty()) {
            processedConditions.addAll(combineRanges(greaterThanConditions, lessThanConditions));
        } else {
            processedConditions.addAll(greaterThanConditions);
            processedConditions.addAll(lessThanConditions);
        }

        return processedConditions;
    }

    /**
     * @description Categorizes a condition into greater than, less than, or other conditions
     * @param condition String condition
     * @param greaterThanConditions List to add greater than conditions to
     * @param lessThanConditions List to add less than conditions to
     * @param otherConditions List to add other conditions to
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void categorizeCondition(
        String condition,
        List<String> greaterThanConditions,
        List<String> lessThanConditions,
        List<String> otherConditions
    ) {
        if (condition.contains(' >= ') && condition.contains(' <= ')) {
            otherConditions.add(condition);
        } else if (condition.contains(' >= ')) {
            greaterThanConditions.add(condition);
        } else if (condition.contains(' <= ')) {
            lessThanConditions.add(condition);
        } else {
            otherConditions.add(condition);
        }
    }

    /**
     * @description Combines date range conditions
     * @param greaterThanConditions List of greater than conditions
     * @param lessThanConditions List of less than conditions
     * @return List<String> List of combined conditions
     */
    private static List<String> combineRanges(List<String> greaterThanConditions, List<String> lessThanConditions) {
        List<String> combined = new List<String>();
        for (String greaterCondition : greaterThanConditions) {
            for (String lessCondition : lessThanConditions) {
                combined.add('(' + greaterCondition + ' AND ' + lessCondition + ')');
            }
        }
        return combined;
    }

    /**
     * @description Adds a field to the OR combination fields set (for future extensibility)
     * @param fieldName Field name to add to OR combination
     */
    public static void addOrCombinationField(String fieldName) {
        if (String.isNotBlank(fieldName)) {
            OR_COMBINATION_FIELDS.add(fieldName);
        }
    }

    /**
     * @description Removes a field from the OR combination fields set
     * @param fieldName Field name to remove from OR combination
     */
    public static void removeOrCombinationField(String fieldName) {
        if (String.isNotBlank(fieldName)) {
            OR_COMBINATION_FIELDS.remove(fieldName);
        }
    }

    /**
     * @description Gets the current set of OR combination fields
     * @return Set<String> Current OR combination fields
     */
    public static Set<String> getOrCombinationFields() {
        return new Set<String>(OR_COMBINATION_FIELDS);
    }
}
