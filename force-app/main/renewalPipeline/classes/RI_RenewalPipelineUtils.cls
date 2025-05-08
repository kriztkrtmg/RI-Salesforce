/**
 * @description       : Utility class for Renewal Pipeline operations
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 05-08-2025
 * @last modified by  : Sumee
**/
public class RI_RenewalPipelineUtils {

    /**
     * @description Filter values from an input array against a list of valid values
     * @param inputValues String[] Array of input values to filter
     * @param validValues List<String> List of valid values
     * @return Set<String> Set of filtered values or all valid values if no filter applied
     */
    public static Set<String> getFilteredValues(String[] inputValues, List<String> validValues) {
        if (inputValues != null && !inputValues.isEmpty()) {
            // Create a set of valid values for quick lookup
            Set<String> validValuesSet = new Set<String>(validValues);

            // Create a set to store filtered values
            Set<String> filteredValues = new Set<String>();

            // Only keep values that are in the valid values set
            for (String value : inputValues) {
                if (validValuesSet.contains(value)) {
                    filteredValues.add(value);
                }
            }

            // If we filtered out all values, return all valid values
            return !filteredValues.isEmpty() ? filteredValues : new Set<String>(validValues);
        }

        // If no filter provided, return all valid values
        return new Set<String>(validValues);
    }

    /**
     * @description Check if a filter is being applied (has any values)
     * @param filterValues String[] array of filter values
     * @return Boolean True if filter has values, false otherwise
     */
    public static Boolean isFiltered(String[] filterValues) {
        return (filterValues != null && !filterValues.isEmpty());
    }

    /**
     * @description Orders policies by Renewal_Tag__c according to priority
     * @param policies List<VRNA__Policy__c> Unordered list of policies
     * @return List<VRNA__Policy__c> Policies ordered based on the Renewal tag priority
     */
    public static List<VRNA__Policy__c> orderPoliciesByTag(List<VRNA__Policy__c> policies) {
        Map<String, List<VRNA__Policy__c>> grouped = new Map<String, List<VRNA__Policy__c>>();
        List<String> validTagTypes = RI_RenewalPipelineConstants.VALID_TAG_TYPES;

        // Initialize buckets for tags in desired order
        for (String tag : validTagTypes) {
            grouped.put(tag, new List<VRNA__Policy__c>());
        }

        // Group policies by their tag into the pre-initialized buckets
        for (VRNA__Policy__c policy : policies) {
            if (grouped.containsKey(policy.Renewal_Tag__c)) {
                grouped.get(policy.Renewal_Tag__c).add(policy);
            }
        }

        // Flatten grouped lists back into a single list, maintaining order defined by valid tag types
        List<VRNA__Policy__c> ordered = new List<VRNA__Policy__c>();
        for (String tag : validTagTypes) {
            ordered.addAll(grouped.get(tag));
        }

        return ordered;
    }

    /**
     * @description Formats a Date value into a string literal for use in dynamic SOQL queries
     * @param dt Date The date value to format
     * @return String The formatted date literal
     */
    private static String formatDateLiteral(Date dt) {
        return String.valueOf(dt);
    }

    /**
     * @description Builds date range filter conditions for the query
     * @param params RI_RenewalPipelineExtractorDto containing date filter parameters
     * @return String SOQL conditions for date range filters
     */
    public static String buildDateRangeFilterConditions(RI_RenewalPipelineExtractorDto params) {
        String conditions = '';
        
        if (String.isNotBlank(params.addedDateFromFilter)) {
            String addedDateFrom = params.addedDateFromFilter + 'T00:00:00Z';
            conditions += ' AND CreatedDate >= ' + addedDateFrom;
        }
        
        if (String.isNotBlank(params.addedDateToFilter)) {
            String addedDateTo = params.addedDateToFilter + 'T00:00:00Z';
            conditions += ' AND CreatedDate < ' + addedDateTo;
        }
        
        if (String.isNotBlank(params.expirationDateFromFilter)) {
            Date expirationDateFrom = Date.valueOf(params.expirationDateFromFilter);
            conditions += ' AND VRNA__Expiration_Date__c >= ' + formatDateLiteral(expirationDateFrom);
        }
        
        if (String.isNotBlank(params.expirationDateToFilter)) {
            Date expirationDateTo = Date.valueOf(params.expirationDateToFilter);
            conditions += ' AND VRNA__Expiration_Date__c <= ' + formatDateLiteral(expirationDateTo);
        }
        
        if (String.isNotBlank(params.effectiveDateFromFilter)) {
            Date effectiveDateFrom = Date.valueOf(params.effectiveDateFromFilter);
            conditions += ' AND VRNA__Effective_Date__c >= ' + formatDateLiteral(effectiveDateFrom);
        }
        
        if (String.isNotBlank(params.effectiveDateToFilter)) {
            Date effectiveDateTo = Date.valueOf(params.effectiveDateToFilter);
            conditions += ' AND VRNA__Effective_Date__c <= ' + formatDateLiteral(effectiveDateTo);
        }
        
        return conditions;
    }

    /**
     * @description Builds premium range filter conditions for the query
     * @param minPremium String Minimum premium value
     * @param maxPremium String Maximum premium value
     * @return Map<String, Object> Map containing the filter string and bind variables
     */
    public static String buildPremiumFilterConditions(String minPremium, String maxPremium) {
        String conditions = '';
        
        if (String.isNotBlank(minPremium)) {
            Decimal premiumMin = Decimal.valueOf(minPremium);
            conditions += ' AND VRNA__Initial_Premium_Amount__c >= ' + String.valueOf(premiumMin);
        }
        
        if (String.isNotBlank(maxPremium)) {
            Decimal premiumMax = Decimal.valueOf(maxPremium);
            conditions += ' AND VRNA__Initial_Premium_Amount__c <= ' + String.valueOf(premiumMax);
        }
        
        return conditions; 
    }

    /**
     * @description Builds tag filter conditions for the query
     * @param filteredTags Set<String> Set of filtered tag values
     * @return String SOQL conditions for tag filters
     */
    public static String buildTagFilter(Set<String> filteredTags) {
        if (filteredTags == null || filteredTags.isEmpty()) {
            return '';
        }
        return ' AND Renewal_Tag__c IN :filteredTags';
    }

    /**
     * @description Builds status filter conditions for the query
     * @param filteredStatuses Set<String> Set of filtered status values
     * @return String SOQL conditions for status filters
     */
    public static String buildStatusFilter(Set<String> filteredStatuses) {
        if (filteredStatuses == null || filteredStatuses.isEmpty()) {
            return '';
        }
        return ' AND VRNA__Status__c IN :filteredStatuses';
    }

    /**
     * @description Builds LOB (Line of Business) filter conditions for the query
     * @param filteredLobs Set<String> Set of filtered LOB values
     * @return String SOQL conditions for LOB filters
     */
    public static String buildLOBFilter(Set<String> filteredLobs) {
        if (filteredLobs == null || filteredLobs.isEmpty()) {
            return '';
        }
        return ' AND VRNA__Department__c IN :filteredLobs';
    }

    /**
     * @description Builds search conditions for the query
     * @param searchTerm String Search term to filter by
     * @return String SOQL conditions for search filters
     */
    public static String buildSearchConditions(String searchTerm) {
        if (String.isBlank(searchTerm)) {
            return '';
        }
        
        // Escape single quotes and add wildcards
        String escapedSearchTerm = String.escapeSingleQuotes(searchTerm) + '%';
        
        // Check if the search term looks like an ID (15 or 18 characters)
        String idCondition = '';
        if (searchTerm.length() == 15 || searchTerm.length() == 18) {
            idCondition = ' OR Id = \'' + String.escapeSingleQuotes(searchTerm) + '\'';
        }
        
        return ' AND (Name LIKE \'' + escapedSearchTerm + '\' ' +
               'OR VRNA__Policy_Number__c LIKE \'' + escapedSearchTerm + '\' ' +
               'OR VRNA__Account__r.Name LIKE \'' + escapedSearchTerm + '\' ' +
               'OR VRNA__Account__r.Phone LIKE \'' + escapedSearchTerm + '\' ' +
               'OR VRNA__Account__r.VRNA__Email__c LIKE \'' + escapedSearchTerm + '\'' +
               idCondition + ')';
    }
}