/**
 * @description       : Utility class for intelligently combining filter conditions
 * @author            : Ranjan
 * @group             : Cancellation Pipeline
 * @last modified on  : 09-16-2025
 * @last modified by  : Ranjan Koirala
 **/
public class RI_CancellationPipelineFilterCombiner {
    // Field name constants for fields that should use OR combination when multiple filters target the same field
    private static final Set<String> OR_COMBINATION_FIELDS = new Set<String>{
        'VRNA__Cancellation_Date__c'
        // Add other fields here in the future if they need OR combination
    };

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
     * @description Intelligently combines filter conditions, using OR for same-field filters and AND for different fields
     * @param conditions List of filter conditions to combine
     * @return String Combined WHERE clause with appropriate AND/OR logic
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

            // Process date range conditions to properly pair >= and <= conditions
            List<String> processedFieldConditions = processDateRangeConditions(fieldConditions);

            if (processedFieldConditions.size() == 1) {
                // Single condition for this field
                combinedConditions.add(processedFieldConditions[0]);
            } else if (OR_COMBINATION_FIELDS.contains(field)) {
                // Use OR for fields that should be combined with OR
                String orCondition = '(' + String.join(processedFieldConditions, ' OR ') + ')';
                combinedConditions.add(orCondition);
            } else {
                // Use AND for other fields (default behavior)
                String andCondition = '(' + String.join(processedFieldConditions, ' AND ') + ')';
                combinedConditions.add(andCondition);
            }
        }

        // Join all field groups with AND
        return String.join(combinedConditions, ' AND ');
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
     * @description Processes date range conditions to properly pair >= and <= conditions
     * @param fieldConditions List of conditions for a specific field
     * @return List<String> Processed conditions ready for OR combination
     */
    private static List<String> processDateRangeConditions(List<String> fieldConditions) {
        List<String> processedConditions = new List<String>();
        List<String> greaterThanConditions = new List<String>();
        List<String> lessThanConditions = new List<String>();
        List<String> otherConditions = new List<String>();

        // Separate conditions by type
        for (String condition : fieldConditions) {
            if (condition.contains(' >= ')) {
                greaterThanConditions.add(condition);
            } else if (condition.contains(' <= ')) {
                lessThanConditions.add(condition);
            } else {
                otherConditions.add(condition);
            }
        }

        // Add other conditions as-is (these are complete conditions like quick filters)
        processedConditions.addAll(otherConditions);

        // Pair up >= and <= conditions for the same field (drawer filter range)
        if (!greaterThanConditions.isEmpty() && !lessThanConditions.isEmpty()) {
            // Combine drawer filter range conditions with AND
            for (String greaterCondition : greaterThanConditions) {
                for (String lessCondition : lessThanConditions) {
                    String combinedRange = '(' + greaterCondition + ' AND ' + lessCondition + ')';
                    processedConditions.add(combinedRange);
                }
            }
        } else {
            // If we only have one type, add them as-is
            processedConditions.addAll(greaterThanConditions);
            processedConditions.addAll(lessThanConditions);
        }

        return processedConditions;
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
