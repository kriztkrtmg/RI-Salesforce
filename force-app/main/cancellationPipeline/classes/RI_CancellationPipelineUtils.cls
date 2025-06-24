/**
 * @description       :
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 05-08-2025
 * @last modified by  : Sankalpa KC
 **/
public class RI_CancellationPipelineUtils {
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
     * @description Orders policies by tag according to valid tag types order
     * @param policies List<VRNA__Policy__c> Unordered list of policies
     * @return List<VRNA__Policy__c> Policies ordered based on the tag types priority
     */
    public static List<VRNA__Policy__c> orderPoliciesByTag(List<VRNA__Policy__c> policies) {
        Map<String, List<VRNA__Policy__c>> grouped = new Map<String, List<VRNA__Policy__c>>();
        List<String> validTagTypes = RI_CancellationPipelineConstants.VALID_TAG_TYPES;

        // Initialize buckets for tags in desired order
        for (String tag : validTagTypes) {
            grouped.put(tag, new List<VRNA__Policy__c>());
        }

        // Group policies by their tag into the pre-initialized buckets
        for (VRNA__Policy__c policy : policies) {
            if (grouped.containsKey(policy.Cancellation_Tag__c)) {
                grouped.get(policy.Cancellation_Tag__c).add(policy);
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
     * @return String The formatted date literal, either 'NULL' if date is null or the date wrapped in single quotes
     */
    private static String formatDateLiteral(Date dt) {
        return String.valueOf(dt);
    }

    /**
     * @description Builds date filter conditions for the query
     * @param params RI_CancellationPipelineExtractorDto Parameters containing date filters
     * @return String Date filter conditions
     */
    public static String buildDateFilterConditions(RI_CancellationPipelineExtractorDto params) {
        String conditions = '';
        if (
            String.isNotBlank(params.cancellationDateFromFilter) || String.isNotBlank(params.cancellationDateToFilter)
        ) {
            if (String.isNotBlank(params.cancellationDateFromFilter)) {
                Date cancellationDateFrom = Date.valueOf(params.cancellationDateFromFilter);
                conditions += ' AND VRNA__Cancellation_Date__c >= ' + formatDateLiteral(cancellationDateFrom);
            }
            if (String.isNotBlank(params.cancellationDateToFilter)) {
                Date cancellationDateTo = Date.valueOf(params.cancellationDateToFilter);
                conditions += ' AND VRNA__Cancellation_Date__c <= ' + formatDateLiteral(cancellationDateTo);
            }
        } else {
            conditions += ' AND (Cancellation_Tag__c != \'Notice Received\' OR (VRNA__Cancellation_Date__c >= TODAY AND VRNA__Cancellation_Date__c <= NEXT_N_DAYS:30)) ';
        }
        return conditions;
    }

    /**
     * @description Builds search conditions for the query
     * @param searchTerm String Search term to filter by
     * @return String Search conditions
     */
    public static String buildSearchConditions(String searchTerm) {
        if (String.isBlank(searchTerm)) {
            return '';
        }

        String searchPattern = '%' + String.escapeSingleQuotes(searchTerm) + '%';
        String exactSearchPattern = String.escapeSingleQuotes(searchTerm);
        String conditions =
            ' AND (Name LIKE \'' +
            searchPattern +
            '\' ' +
            'OR VRNA__Policy_Number__c LIKE \'' +
            searchPattern +
            '\' ' +
            'OR VRNA__Account__r.Name LIKE \'' +
            searchPattern +
            '\' ' +
            'OR VRNA__Account__r.VRNA__Email__c LIKE \'' +
            searchPattern +
            '\' ' +
            'OR VRNA__Account__r.Phone LIKE \'' +
            searchPattern +
            '\' ';
        // Inline Salesforce Id validation
        if (
            searchTerm != null &&
            (searchTerm.length() == 15 ||
            searchTerm.length() == 18) &&
            Pattern.matches('^[a-zA-Z0-9]+$', searchTerm)
        ) {
            conditions +=
                'OR Id = \'' +
                exactSearchPattern +
                '\' ' +
                'OR VRNA__Account__r.Id = \'' +
                exactSearchPattern +
                '\' ';
        }
        conditions += ') ';
        return conditions;
    }

    /**
     * @description Builds LOB filter conditions for the query
     * @param filteredLobs Set<String> Filtered LOB values
     * @return String LOB filter conditions
     */
    public static String buildLobFilterConditions(Set<String> filteredLobs) {
        if (filteredLobs.isEmpty() || filteredLobs.size() >= RI_CancellationPipelineConstants.VALID_LOBS.size()) {
            return '';
        }
        return ' AND VRNA__Department__c IN (\'' + String.join(new List<String>(filteredLobs), '\',\'') + '\')';
    }

    /**
     * @description Builds premium range filter conditions for the query
     * @param minPremium String Minimum premium value
     * @param maxPremium String Maximum premium value
     * @return String Premium range filter conditions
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
     * @description Builds additional date filter conditions for the query
     * @param params RI_CancellationPipelineExtractorDto Parameters containing date filters
     * @return String Additional date filter conditions
     */
    public static String buildAdditionalDateFilterConditions(RI_CancellationPipelineExtractorDto params) {
        String conditions = '';

        if (String.isNotBlank(params.addedDateFromFilter)) {
            String addedDateFrom = params.addedDateFromFilter + 'T00:00:00Z';
            // CreatedDate is a DateTime field, so don't use quotes
            conditions += ' AND CreatedDate >= ' + addedDateFrom;
        }

        if (String.isNotBlank(params.addedDateToFilter)) {
            String addedDateTo = params.addedDateToFilter + 'T23:59:59Z';
            // CreatedDate is a DateTime field, so don't use quotes
            conditions += ' AND CreatedDate <= ' + addedDateTo;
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
}
