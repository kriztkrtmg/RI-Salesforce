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
    private static final List<String> VALID_TAG_TYPES = RI_PolicyPipelineConstants.VALID_TAG_TYPES;
    private static final List<String> VALID_STATUSES = RI_PolicyPipelineConstants.VALID_STATUSES;

    /**
     * @description Determines which record types to include based on filtered tags
     * @param filteredTags Set of tags being filtered
     * @return List<String> List of record type developer names to include in query
     */
    private static List<String> getRecordTypesForTags(Set<String> filteredTags) {
        List<String> recordTypes = new List<String>();
        recordTypes.addAll(RI_PolicyPipelineConstants.VALID_RECORD_TYPES);

        // If "Recently Sold" is in the filtered tags, also include written record types
        if (filteredTags.contains('Recently Sold')) {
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
        // Filter for tags and statuses
        Set<String> filteredTags = RI_PolicyPipelineUtils.getFilteredValues(params.tagFilter, VALID_TAG_TYPES);
        Set<String> filteredStatuses = RI_PolicyPipelineUtils.getFilteredValues(params.statusFilter, VALID_STATUSES);
        // Get the limit and offset size
        Integer limitSize = params.limitSize;
        Integer offsetSize = params.offsetSize;

        // Dynamically determine which record types to include based on filtered tags
        List<String> recordsTypeToQuery = getRecordTypesForTags(filteredTags);

        String queryStr =
            'SELECT ' +
            RI_PolicyPipelineConstants.POLICY_QUERY_FIELDS +
            ' ' +
            'FROM VRNA__Policy__c ' +
            'WHERE RecordType.DeveloperName IN :recordsTypeToQuery ' +
            'AND VRNA__Status__c IN :filteredStatuses ' +
            'AND CCV_Policy__c = false ' +
            'AND Tag__c IN :filteredTags ';

        if (!hasAllDataAccess()) {
            queryStr += 'AND (OwnerId = :USER_ID OR VRNA__Account_Manager__c = :USER_ID OR Customer_Service_Representative__c = :USER_ID OR VRNA__Primary_Producer__c = :USER_ID) ';
        }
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
        // Filter for tags and statuses
        Set<String> filteredTags = RI_PolicyPipelineUtils.getFilteredValues(params.tagFilter, VALID_TAG_TYPES);
        Set<String> filteredStatuses = RI_PolicyPipelineUtils.getFilteredValues(params.statusFilter, VALID_STATUSES);

        // Dynamically determine which record types to include based on filtered tags
        List<String> recordsTypeToQuery = getRecordTypesForTags(filteredTags);

        String queryStr =
            'SELECT COUNT() ' +
            'FROM VRNA__Policy__c ' +
            'WHERE RecordType.DeveloperName IN :recordsTypeToQuery ' +
            'AND VRNA__Status__c IN :filteredStatuses ' +
            'AND CCV_Policy__c = false ' +
            'AND Tag__c IN :filteredTags ';

        if (!hasAllDataAccess()) {
            queryStr += 'AND (OwnerId = :USER_ID OR VRNA__Account_Manager__c = :USER_ID OR Customer_Service_Representative__c = :USER_ID OR VRNA__Primary_Producer__c = :USER_ID) ';
        }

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
        return Database.countQuery(queryStr);
    }

    /**
     * @description Retrieves total opportunity data including initial premium sum, count, and tag distribution
     * @return Map<String, Object> Contains totalPremium, totalOpportunities, and tagCounts
     */
    public static Map<String, Object> getTotalOpportunityData() {
        // Set up the parameters - include all record types (prospective and written) for total counts
        List<String> allRecordTypes = new List<String>();
        allRecordTypes.addAll(RI_PolicyPipelineConstants.VALID_RECORD_TYPES);
        allRecordTypes.addAll(RI_PolicyPipelineConstants.VALID_WRITTEN_RECORD_TYPES);

        String whereClause =
            'RecordType.DeveloperName IN :allRecordTypes ' +
            'AND VRNA__Status__c IN :VALID_STATUSES ' +
            'AND Tag__c IN :VALID_TAG_TYPES ' +
            'AND CCV_Policy__c = false ';

        if (!hasAllDataAccess()) {
            whereClause += 'AND (OwnerId = :USER_ID OR VRNA__Account_Manager__c = :USER_ID OR Customer_Service_Representative__c = :USER_ID OR VRNA__Primary_Producer__c = :USER_ID) ';
        }

        // Query for total premium
        String totalPremiumQuery =
            'SELECT SUM(VRNA__Initial_Premium_Amount__c) totalPremium, Count(Id) totalOpportunities FROM VRNA__Policy__c WHERE ' +
            whereClause;
        AggregateResult totalPremium = Database.query(totalPremiumQuery);
        Decimal totalPremiumAmount = (Decimal) totalPremium.get('totalPremium');
        if (totalPremiumAmount == null) {
            totalPremiumAmount = 0;
        }
        Integer totalOpportunities = (Integer) totalPremium.get('totalOpportunities');
        if (totalOpportunities == null) {
            totalOpportunities = 0;
        }
        // Query for tag counts
        String tagCountsQuery = 'SELECT Tag__c FROM VRNA__Policy__c WHERE ' + whereClause;
        List<VRNA__Policy__c> tagResults = Database.query(tagCountsQuery);
        Map<String, Integer> tagCounts = RI_PolicyPipelineUtils.getTagCounts(tagResults, VALID_TAG_TYPES);

        return new Map<String, Object>{
            'totalPremium' => totalPremiumAmount != null ? totalPremiumAmount.setScale(2) : 0,
            'totalOpportunities' => totalOpportunities,
            'tagCounts' => tagCounts
        };
    }

    /**
     * @description Checks if the current user has all data access via custom permission
     * @return Boolean true if user has unrestricted access, false otherwise
     */
    private static Boolean hasAllDataAccess() {
        // Check for custom permission
        if (FeatureManagement.checkPermission('RNG_Pipeline_All_Data_Access')) {
            return true;
        }
        return false;
    }
}
