/**
 * @description       : Service class for policy pipeline query operations
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 10-06-2025
 * @last modified by  : Ranjan Koirala
 **/
@SuppressWarnings('PMD.ApexSOQLInjection, PMD.ApexCRUDViolation')
public with sharing class RI_PolicyPipelineQueryService {
    private static final Id USER_ID = UserInfo.getUserId();
    private static final String USER_PROFILE_NAME = RI_Utils.getUserProfileName();
    private static final List<String> RECORD_TYPES = RI_PolicyPipelineConstants.VALID_RECORD_TYPES;
    private static final List<String> VALID_STATUSES = RI_PolicyPipelineConstants.VALID_STATUSES;

    /**
     * @description Determines which record types to include based on filtered statuses
     * @param filteredStatuses Set of statuses being filtered
     * @return List<String> List of record type developer names to include in query
     */
    private static List<String> getRecordTypesForStatuses(Set<String> filteredStatuses) {
        List<String> recordTypes = new List<String>();
        recordTypes.addAll(RI_PolicyPipelineConstants.VALID_RECORD_TYPES);

        // Include written record types if "New" status is in the filtered statuses (for Recently Sold policies)
        if (filteredStatuses != null && filteredStatuses.contains('New')) {
            recordTypes.addAll(RI_PolicyPipelineConstants.VALID_WRITTEN_RECORD_TYPES);
        }

        return recordTypes;
    }

    /**
     * @description Builds and executes a query for policy pipeline data
     * @param params RI_PolicyPipelineExtractorDto Parameters for filtering and pagination
     * @return List<VRNA__Policy__c> List of filtered and ordered policies
     */
    public static List<VRNA__Policy__c> queryPolicies(RI_PolicyPipelineExtractorDto params) {
        // Set up the parameters
        // Filter for statuses only
        Set<String> filteredStatusesSet = RI_PolicyPipelineUtils.getFilteredValues(params.statusFilter, VALID_STATUSES);
        // Convert Set to List for bind variables
        List<String> filteredStatuses = new List<String>(filteredStatusesSet);
        // Get the limit and offset size
        Integer limitSize = params.limitSize;
        Integer offsetSize = params.offsetSize;

        // Dynamically determine which record types to include based on filtered statuses
        List<String> recordsTypeToQuery = getRecordTypesForStatuses(filteredStatusesSet);

        String queryStr =
            'SELECT ' +
            RI_PolicyPipelineConstants.POLICY_QUERY_FIELDS +
            ' ' +
            'FROM VRNA__Policy__c ' +
            'WHERE RecordType.DeveloperName IN :recordsTypeToQuery ' +
            'AND VRNA__Status__c IN :filteredStatuses ' +
            'AND CCV_Policy__c = false';

        queryStr += RI_PolicyPipelineUtils.buildDateFilterConditions(params);
        queryStr += RI_PolicyPipelineUtils.buildPremiumFilterConditions(
            params.initialPremiumMinimumFilter,
            params.initialPremiumMaximumFilter
        );
        queryStr += RI_PolicyPipelineUtils.buildSearchConditions(params.searchTerm);

        // Add new filter conditions
        List<String> additionalConditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        if (!additionalConditions.isEmpty()) {
            queryStr += ' AND ' + String.join(additionalConditions, ' AND ');
        }

        // Use the shared sorting utility for consistent secondary sorting
        queryStr +=
            ' ORDER BY Tag_Priority__c ASC, ' +
            RI_PipelineSortingUtils.buildOrderByClause(
                params.sortBy,
                params.sortDirection,
                RI_PipelineSortingUtils.PipelineType.POLICY
            );

        queryStr += ' LIMIT :limitSize OFFSET :offsetSize';

        // Execute the query
        List<VRNA__Policy__c> rawPolicies = Database.query(queryStr);

        // Return filtered or ordered policies -- If filter is applied, return filtered policies, else filtering is not needed
        return rawPolicies;
    }

    /**
     * @description Counts policies matching filter criteria
     * @param params RI_PolicyPipelineCountDto Parameters for filtering
     * @return Integer Count of matching policies
     */
    public static Integer countPolicies(RI_PolicyPipelineExtractorDto params) {
        // Set up the parameters
        // Filter for statuses only
        Set<String> filteredStatusesSet = RI_PolicyPipelineUtils.getFilteredValues(params.statusFilter, VALID_STATUSES);
        // Convert Set to List for bind variables
        List<String> filteredStatuses = new List<String>(filteredStatusesSet);

        // Dynamically determine which record types to include based on filtered statuses
        List<String> recordsTypeToQuery = getRecordTypesForStatuses(filteredStatusesSet);

        String queryStr =
            'SELECT COUNT() ' +
            'FROM VRNA__Policy__c ' +
            'WHERE RecordType.DeveloperName IN :recordsTypeToQuery ' +
            'AND VRNA__Status__c IN :filteredStatuses ' +
            'AND CCV_Policy__c = false';

        queryStr += RI_PolicyPipelineUtils.buildDateFilterConditions(params);
        queryStr += RI_PolicyPipelineUtils.buildPremiumFilterConditions(
            params.initialPremiumMinimumFilter,
            params.initialPremiumMaximumFilter
        );
        queryStr += RI_PolicyPipelineUtils.buildSearchConditions(params.searchTerm);

        // Add new filter conditions
        List<String> additionalConditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        if (!additionalConditions.isEmpty()) {
            queryStr += ' AND ' + String.join(additionalConditions, ' AND ');
        }

        // Execute the query
        Integer count = Database.countQuery(queryStr);

        return count;
    }

    /**
     * @description Retrieves total opportunity data including initial premium sum, count, and tag distribution
     * @return Map<String, Object> Contains totalPremium, totalOpportunities, and tagCounts
     */
    public static Map<String, Object> getTotalOpportunityData(RI_PolicyPipelineExtractorDto params) {
        Set<String> filteredStatusesSet = RI_PolicyPipelineUtils.getFilteredValues(params.statusFilter, VALID_STATUSES);
        List<String> filteredStatuses = new List<String>(filteredStatusesSet);

        List<String> recordsTypeToQuery = getRecordTypesForStatuses(filteredStatusesSet);

        String whereClause =
            'RecordType.DeveloperName IN :recordsTypeToQuery ' +
            'AND VRNA__Status__c IN :filteredStatuses ' +
            'AND CCV_Policy__c = false ';

        String queryStr =
            'SELECT SUM(VRNA__Initial_Premium_Amount__c) totalPremium, Count(Id) totalOpportunities FROM VRNA__Policy__c WHERE ' +
            whereClause;

        queryStr += RI_PolicyPipelineUtils.buildDateFilterConditions(params);
        queryStr += RI_PolicyPipelineUtils.buildPremiumFilterConditions(
            params.initialPremiumMinimumFilter,
            params.initialPremiumMaximumFilter
        );
        queryStr += RI_PolicyPipelineUtils.buildSearchConditions(params.searchTerm);

        List<String> additionalConditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        if (!additionalConditions.isEmpty()) {
            queryStr += ' AND ' + String.join(additionalConditions, ' AND ');
        }

        AggregateResult totalPremium = Database.query(queryStr);

        Decimal totalPremiumAmount = (Decimal) totalPremium.get('totalPremium');
        if (totalPremiumAmount == null) {
            totalPremiumAmount = 0;
        }
        Integer totalOpportunities = (Integer) totalPremium.get('totalOpportunities');
        if (totalOpportunities == null) {
            totalOpportunities = 0;
        }
        // Tag counts removed - no longer using Tag__c field
        Map<String, Integer> tagCounts = new Map<String, Integer>();

        return new Map<String, Object>{
            'totalPremium' => totalPremiumAmount != null ? totalPremiumAmount.setScale(2) : 0,
            'totalOpportunities' => totalOpportunities,
            'tagCounts' => tagCounts
        };
    }
}
