/**
 * @description       : Shared utility class for pipeline sorting functionality
 * @author            : Kishan
 * @last modified on  : 02-24-2026
 * @last modified by  : Ranjan Koirala
 **/
public class RI_PipelineSortingUtils {
    /**
     * @description Enum for pipeline types
     */
    public enum PipelineType {
        CANCELLATION,
        RENEWAL,
        POLICY,
        QUOTE_ASSIST
    }

    /**
     * @description Gets the default sort configuration for each pipeline type
     * @param pipelineType The type of pipeline
     * @return Map<String, String> Map containing default sortBy and sortDirection
     */
    public static Map<String, String> getDefaultSortConfig(PipelineType pipelineType) {
        Map<String, String> defaultConfig = new Map<String, String>();

        switch on pipelineType {
            when CANCELLATION {
                defaultConfig.put('sortBy', 'Cancellation_Notice_Received_Date__c');
                defaultConfig.put('sortDirection', 'ASC');
            }
            when RENEWAL {
                defaultConfig.put('sortBy', 'VRNA__Expiration_Date__c');
                defaultConfig.put('sortDirection', 'ASC');
            }
            when POLICY {
                defaultConfig.put('sortBy', 'Tag_Priority__c');
                defaultConfig.put('sortDirection', 'ASC');
            }
            when QUOTE_ASSIST {
                defaultConfig.put('sortBy', 'Turnaround_Date__c');
                defaultConfig.put('sortDirection', 'ASC');
            }
        }

        return defaultConfig;
    }

    /**
     * @description Gets the allowed sort fields for each pipeline type
     * @param pipelineType The type of pipeline
     * @return Set<String> Set of allowed sort field names
     */
    public static Set<String> getAllowedSortFields(PipelineType pipelineType) {
        Set<String> commonFields = new Set<String>{
            'Name',
            'VRNA__Status__c',
            'VRNA__Effective_Date__c',
            'VRNA__Expiration_Date__c',
            'VRNA__Initial_Premium_Amount__c',
            'VRNA__Billing_Company__r.Name',
            'VRNA__Account__r.Name',
            'CreatedDate'
        };

        Set<String> pipelineSpecificFields = new Set<String>();

        switch on pipelineType {
            when CANCELLATION {
                pipelineSpecificFields.addAll(
                    new Set<String>{
                        'VRNA__Cancellation_Date__c',
                        'Cancellation_Notice_Received_Date__c',
                        'Cancellation_Tag__c',
                        'Cancellation_Tag_Priority__c',
                        'Latest_Cancellation_Reason__c',
                        'VRNA__Policy_Type__c',
                        'VRNA__Primary_Producer__r.Name',
                        'VRNA__Account_Manager__r.Name',
                        'VRNA__Superseded_By__r.VRNA__Status__c',
                        'Cancellation_Policy_Follow_Up_Date__c'
                    }
                );
            }
            when RENEWAL {
                pipelineSpecificFields.addAll(
                    new Set<String>{
                        'VRNA__Expiration_Date__c',
                        'VRNA__Superseded_By__r.VRNA__Effective_Date__c',
                        'VRNA__Superseded_By__r.VRNA__Status__c',
                        'VRNA__Superseded_By__r.VRNA__Initial_Premium_Amount__c',
                        'VRNA__Superseded_By__r.Policy_Follow_Up_Date__c',
                        'VRNA__Superseded_By__r.Policy_Follow_Up_Reason__c',
                        'Renewal_Stage__c',
                        'Renewal_Tag_Priority__c',
                        'Policy_Follow_Up_Date__c',
                        'Policy_Follow_Up_Reason__c',
                        'Renewal_Follow_Up_Date__c',
                        'Renewal_Follow_Up_Reason__c',
                        'VRNA__Policy_Type__c',
                        'VRNA__Target_Premium__c',
                        'VRNA__Primary_Producer__r.Name',
                        'VRNA__Account_Manager__r.Name',
                        'Pay_Mode__c'
                    }
                );
            }
            when POLICY {
                pipelineSpecificFields.addAll(
                    new Set<String>{
                        'Tag__c',
                        'Tag_Priority__c',
                        'VRNA__Policy_Type__c',
                        'VRNA__Target_Premium__c',
                        'VRNA__Primary_Producer__r.Name',
                        'VRNA__Account_Manager__r.Name',
                        'NB_Policy_Follow_Up_Date__c'
                    }
                );
            }
            when QUOTE_ASSIST {
                pipelineSpecificFields.addAll(
                    new Set<String>{
                        'Turnaround_Date__c',
                        'Quote_Assist_Type__c',
                        'Policy__r.VRNA__Policy_Type__c',
                        'Policy__r.VRNA__Target_Premium__c',
                        'Policy__r.VRNA__Account__r.Name',
                        'Quote_Assist_Requested_By__r.Name',
                        'Owner.Name'
                    }
                );
            }
        }

        commonFields.addAll(pipelineSpecificFields);
        return commonFields;
    }

    /**
     * @description Validates and sanitizes the sort field to prevent SOQL injection
     * @param sortField String containing the field to validate
     * @param pipelineType The type of pipeline
     * @return String Validated and sanitized field name
     */
    public static String validateSortField(String sortField, PipelineType pipelineType) {
        if (String.isBlank(sortField)) {
            return getDefaultSortConfig(pipelineType).get('sortBy');
        }

        Set<String> allowedFields = getAllowedSortFields(pipelineType);
        if (!allowedFields.contains(sortField)) {
            return getDefaultSortConfig(pipelineType).get('sortBy');
        }

        return sortField;
    }

    /**
     * @description Validates and sanitizes the sort direction
     * @param sortDirection String containing the sort direction
     * @return String Validated sort direction ('ASC' or 'DESC')
     */
    public static String validateSortDirection(String sortDirection) {
        if (String.isBlank(sortDirection)) {
            return 'ASC';
        }

        return (sortDirection.toUpperCase() == 'DESC') ? 'DESC' : 'ASC';
    }

    /**
     * @description Builds the ORDER BY clause for SOQL queries with secondary sorting
     * @param sortBy String containing the field to sort by
     * @param sortDirection String containing the sort direction
     * @param pipelineType The type of pipeline
     * @return String Complete ORDER BY clause with secondary sorting and NULLS LAST
     */
    public static String buildOrderByClause(String sortBy, String sortDirection, PipelineType pipelineType) {
        String validatedField = validateSortField(sortBy, pipelineType);
        String validatedDirection = validateSortDirection(sortDirection);

        // Get secondary sort field for the pipeline
        String secondarySortField = getSecondarySortField(pipelineType);

        // Build the complete ORDER BY clause with NULLS LAST to push null values to the end
        String orderByClause = validatedField + ' ' + validatedDirection + ' NULLS LAST';

        // Add secondary sort if it's different from the primary sort field
        if (String.isNotBlank(secondarySortField)) {
            // Parse secondary sort string into individual field+direction pairs
            List<String> secondarySorts = secondarySortField.split(',');

            for (String secondarySort : secondarySorts) {
                String trimmedSort = secondarySort.trim();
                // Extract field name from "FieldName DIRECTION" format
                String secondaryFieldName = trimmedSort.split(' ')[0].trim();

                // Only add this secondary sort if it's different from primary sort field
                if (!secondaryFieldName.equals(validatedField)) {
                    orderByClause += ', ' + trimmedSort + ' NULLS LAST';
                }
            }
        }

        return orderByClause;
    }

    /**
     * @description Gets the secondary sort field for each pipeline type
     * @param pipelineType The type of pipeline
     * @return String Secondary sort field name
     */
    private static String getSecondarySortField(PipelineType pipelineType) {
        switch on pipelineType {
            when CANCELLATION {
                return 'Cancellation_Notice_Received_Date__c ASC';
            }
            when RENEWAL {
                return 'VRNA__Expiration_Date__c ASC';
            }
            when else {
                return '';
            }
        }
    }
}
