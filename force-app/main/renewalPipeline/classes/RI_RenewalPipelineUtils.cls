/**
 * @description       : Utility class for Renewal Pipeline operations
 * @author            : Kishan
 * @group             :
 * @last modified on  : 07-23-2025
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
    // public static String buildDateRangeFilterConditions(RI_RenewalPipelineExtractorDto params) {
    //     String conditions = '';

    //     if (String.isNotBlank(params.addedDateFromFilter)) {
    //         String addedDateFrom = params.addedDateFromFilter + 'T00:00:00Z';
    //         conditions += ' AND CreatedDate >= ' + addedDateFrom;
    //     }

    //     if (String.isNotBlank(params.addedDateToFilter)) {
    //         String addedDateTo = params.addedDateToFilter + 'T00:00:00Z';
    //         conditions += ' AND CreatedDate < ' + addedDateTo;
    //     }

    //     if (String.isNotBlank(params.expirationDateFromFilter)) {
    //         Date expirationDateFrom = Date.valueOf(params.expirationDateFromFilter);
    //         conditions += ' AND VRNA__Expiration_Date__c >= ' + formatDateLiteral(expirationDateFrom);
    //     }

    //     if (String.isNotBlank(params.expirationDateToFilter)) {
    //         Date expirationDateTo = Date.valueOf(params.expirationDateToFilter);
    //         conditions += ' AND VRNA__Expiration_Date__c <= ' + formatDateLiteral(expirationDateTo);
    //     }

    //     if (String.isNotBlank(params.effectiveDateFromFilter)) {
    //         Date effectiveDateFrom = Date.valueOf(params.effectiveDateFromFilter);
    //         conditions += ' AND VRNA__Effective_Date__c >= ' + formatDateLiteral(effectiveDateFrom);
    //     }

    //     if (String.isNotBlank(params.effectiveDateToFilter)) {
    //         Date effectiveDateTo = Date.valueOf(params.effectiveDateToFilter);
    //         conditions += ' AND VRNA__Effective_Date__c <= ' + formatDateLiteral(effectiveDateTo);
    //     }

    //     return conditions;
    // }

    /**
     * @description Builds LOB (Line of Business) filter conditions for the query
     * @param filteredLobs Set<String> Set of filtered LOB values
     * @return String SOQL conditions for LOB filters
     */
    public static String buildLOBFilter(Set<String> filteredLobs) {
        if (filteredLobs == null || filteredLobs.isEmpty()) {
            return '';
        }
        return ' AND VRNA__Department__c IN (\'' + String.join(new List<String>(filteredLobs), '\',\'') + '\')';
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

        String searchPattern = '%' + String.escapeSingleQuotes(searchTerm) + '%';
        String exactSearchPattern = String.escapeSingleQuotes(searchTerm);
        String conditions =
            '(Name LIKE \'' +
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
                'OR VRNA__Account__c = \'' +
                exactSearchPattern +
                '\' ';
        }
        conditions += ') ';
        return conditions;
    }

    /**
     * @description Gets the number of days since the status was last changed for a policy
     * @param policyId Id The policy Id to check
     * @return Integer Number of days since last status change, null if no history found
     */
    @AuraEnabled(cacheable=true)
    public static Integer getDaysSinceStatusChange(Id policyId) {
        if (policyId == null) {
            return null;
        }

        try {
            // Query field history for the Status field
            List<VRNA__Policy__History> historyRecords = [
                SELECT CreatedDate, OldValue, NewValue
                FROM VRNA__Policy__History
                WHERE ParentId = :policyId AND Field = 'VRNA__Status__c'
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];

            DateTime lastChangeDate;

            if (!historyRecords.isEmpty()) {
                // Use the most recent status change date
                lastChangeDate = historyRecords[0].CreatedDate;
            } else {
                // If no history, use the policy's created date as fallback
                List<VRNA__Policy__c> policies = [
                    SELECT CreatedDate
                    FROM VRNA__Policy__c
                    WHERE Id = :policyId
                    LIMIT 1
                ];
                if (!policies.isEmpty()) {
                    lastChangeDate = policies[0].CreatedDate;
                }
            }

            if (lastChangeDate != null) {
                // Calculate days between last change and today
                Long milliseconds = DateTime.now().getTime() - lastChangeDate.getTime();
                Long days = milliseconds / (1000 * 60 * 60 * 24);
                return Integer.valueOf(days);
            }
        } catch (Exception e) {
            System.debug('Error getting days since status change: ' + e.getMessage());
        }

        return null;
    }

    /**
     * @description Gets the number of days since status change for multiple policies in batch
     * @param policyIds List<Id> List of policy Ids to check
     * @return Map<Id, Integer> Map of policy Id to days since last status change
     */
    @AuraEnabled(cacheable=true)
    public static Map<Id, Integer> getDaysSinceStatusChangeBatch(List<Id> policyIds) {
        Map<Id, Integer> daysMap = new Map<Id, Integer>();

        if (policyIds == null || policyIds.isEmpty()) {
            return daysMap;
        }

        try {
            // Query field history for all policies at once
            Map<Id, DateTime> lastChangeDateMap = new Map<Id, DateTime>();

            // Get most recent status change for each policy from history
            List<VRNA__Policy__History> historyRecords = [
                SELECT ParentId, CreatedDate
                FROM VRNA__Policy__History
                WHERE ParentId IN :policyIds AND Field = 'VRNA__Status__c'
                ORDER BY CreatedDate DESC
            ];

            // Process history records - keep only the most recent for each policy
            for (VRNA__Policy__History history : historyRecords) {
                if (!lastChangeDateMap.containsKey(history.ParentId)) {
                    lastChangeDateMap.put(history.ParentId, history.CreatedDate);
                }
            }

            // For policies without history, get their CreatedDate
            Set<Id> policiesWithoutHistory = new Set<Id>(policyIds);
            policiesWithoutHistory.removeAll(lastChangeDateMap.keySet());

            if (!policiesWithoutHistory.isEmpty()) {
                List<VRNA__Policy__c> policies = [
                    SELECT Id, CreatedDate
                    FROM VRNA__Policy__c
                    WHERE Id IN :policiesWithoutHistory
                ];

                for (VRNA__Policy__c policy : policies) {
                    lastChangeDateMap.put(policy.Id, policy.CreatedDate);
                }
            }

            // Calculate days for each policy
            DateTime now = DateTime.now();
            for (Id policyId : policyIds) {
                if (lastChangeDateMap.containsKey(policyId)) {
                    DateTime lastChangeDate = lastChangeDateMap.get(policyId);
                    Long milliseconds = now.getTime() - lastChangeDate.getTime();
                    Long days = milliseconds / (1000 * 60 * 60 * 24);
                    daysMap.put(policyId, Integer.valueOf(days));
                }
            }
        } catch (Exception e) {
            System.debug('Error getting days since status change batch: ' + e.getMessage());
        }

        return daysMap;
    }
}
