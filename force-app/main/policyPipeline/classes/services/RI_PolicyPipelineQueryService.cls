/**
 * @description       : Service class for policy pipeline query operations
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 10-06-2025
 * @last modified by  : Ranjan Koirala
 **/
@SuppressWarnings(
    'PMD.ApexSOQLInjection, PMD.ApexCRUDViolation, PMD.StdCyclomaticComplexity, PMD.NcssMethodCount, PMD.CyclomaticComplexity'
)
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

    private static String buildRecordTypeCondition(List<String> filteredStatuses) {
        Boolean hasNew = filteredStatuses.contains('New');
        Boolean hasOtherStatuses = false;

        // Get other statuses by removing 'New' from VALID_STATUSES
        List<String> otherStatuses = new List<String>(VALID_STATUSES);
        otherStatuses.remove(otherStatuses.indexOf('New'));

        // Check if there are other statuses besides 'New' in the filtered list
        for (String status : filteredStatuses) {
            if (status != 'New' && otherStatuses.contains(status)) {
                hasOtherStatuses = true;
                break;
            }
        }
        // Build quoted record types for bind variables (we'll inline them)
        List<String> validRecordTypes = RI_PolicyPipelineConstants.VALID_RECORD_TYPES;

        List<String> quotedValidTypes = new List<String>();
        for (String rt : validRecordTypes) {
            quotedValidTypes.add('\'' + String.escapeSingleQuotes(rt) + '\'');
        }
        String validTypesClause = '(' + String.join(quotedValidTypes, ', ') + ')';

        if (hasNew && hasOtherStatuses) {
            return ' AND (' +
                'RecordType.DeveloperName IN ' +
                validTypesClause +
                ' OR ' +
                '(' +
                buildRecentlySoldConditions() +
                ')' +
                ')';
        } else if (hasNew) {
            return ' AND (' + buildRecentlySoldConditions() + ')';
        } else {
            return ' AND RecordType.DeveloperName IN ' + validTypesClause;
        }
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
        // List<String> recordsTypeToQuery = getRecordTypesForStatuses(filteredStatusesSet);

        String queryStr =
            'SELECT ' +
            RI_PolicyPipelineConstants.POLICY_QUERY_FIELDS +
            ' ' +
            'FROM VRNA__Policy__c ' +
            'WHERE VRNA__Status__c IN :filteredStatuses ' +
            'AND VRNA__Package_Type__c IN (\'Monoline\', \'Package Parent\') ' +
            'AND CCV_Policy__c = false ' +
            'AND CreatedBy.Is_Test_User__c = false ' +
            'AND VRNA__Primary_Producer__r.Is_Test_User__c = false ' +
            'AND VRNA__Account_Manager__r.Is_Test_User__c = false ' +
            'AND Customer_Service_Representative__r.Is_Test_User__c = false ';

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

        queryStr += buildRecordTypeCondition(filteredStatuses);

        // Use the shared sorting utility for consistent secondary sorting
        queryStr +=
            ' ORDER BY ' +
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
        // List<String> recordsTypeToQuery = getRecordTypesForStatuses(filteredStatusesSet);

        String queryStr =
            'SELECT COUNT() ' +
            'FROM VRNA__Policy__c ' +
            'WHERE VRNA__Status__c IN :filteredStatuses ' +
            'AND VRNA__Package_Type__c IN (\'Monoline\', \'Package Parent\') ' +
            'AND CCV_Policy__c = false ' +
            'AND CreatedBy.Is_Test_User__c = false ' +
            'AND VRNA__Primary_Producer__r.Is_Test_User__c = false ' +
            'AND VRNA__Account_Manager__r.Is_Test_User__c = false ' +
            'AND Customer_Service_Representative__r.Is_Test_User__c = false ';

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

        queryStr += buildRecordTypeCondition(filteredStatuses);

        // Execute the query with 50k fallback
        Integer count;
        try {
            count = Database.countQuery(queryStr);
        } catch (QueryException e) {
            // Only handle case where count exceeds 50,000 records
            // Re-throw other query exceptions (e.g., invalid SOQL syntax)
            if (e.getMessage().contains('Too many query rows')) {
                count = 50000;
            } else {
                throw e;
            }
        }

        return count;
    }

    /**
     * @description Builds conditions for recently sold policies
     * Shows all Active NB/Rewrite policies that are truly new (not renewals of expired policies)
     * @return String Conditions for recently sold policies
     */
    private static String buildRecentlySoldConditions() {
        List<String> writtenRecordTypes = RI_PolicyPipelineConstants.VALID_WRITTEN_RECORD_TYPES;
        List<String> quotedRecordTypes = new List<String>();
        for (String rt : writtenRecordTypes) {
            quotedRecordTypes.add('\'' + String.escapeSingleQuotes(rt) + '\'');
        }
        String recordTypesInClause = '(' + String.join(quotedRecordTypes, ', ') + ')';

        return 'RecordType.DeveloperName IN ' +
            recordTypesInClause +
            ' AND VRNA__Agency_Business_Type__c IN (\'New Business\', \'Rewrite\')' +
            ' AND VRNA__Status__c = \'New\'' +
            ' AND (VRNA__Prior_Expired_Policy__r.VRNA__Status__c != \'Expired\' OR VRNA__Prior_Expired_Policy__c = null)' +
            ' AND VRNA__Prior_Expired_Policy__r.VRNA__Prior_Expired_Policy__c = null';
    }

    /**
     * @description Builds a quoted IN clause for record types
     * @param recordTypes List of record type developer names
     * @return String Quoted IN clause e.g. ('Type1', 'Type2')
     */
    private static String buildRecordTypeInClause(List<String> recordTypes) {
        List<String> quotedTypes = new List<String>();
        for (String rt : recordTypes) {
            quotedTypes.add('\'' + String.escapeSingleQuotes(rt) + '\'');
        }
        return '(' + String.join(quotedTypes, ', ') + ')';
    }

    /**
     * @description Builds common filter conditions from params
     * @param params Filter parameters
     * @return String Common filter conditions
     */
    private static String buildCommonFilterConditions(RI_PolicyPipelineExtractorDto params) {
        String commonFilters = '';
        commonFilters += RI_PolicyPipelineUtils.buildDateFilterConditions(params);
        commonFilters += RI_PolicyPipelineUtils.buildPremiumFilterConditions(
            params.initialPremiumMinimumFilter,
            params.initialPremiumMaximumFilter
        );
        commonFilters += RI_PolicyPipelineUtils.buildSearchConditions(params.searchTerm);

        List<String> additionalConditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        if (!additionalConditions.isEmpty()) {
            commonFilters += ' AND ' + String.join(additionalConditions, ' AND ');
        }
        return commonFilters;
    }

    /**
     * @description Returns the base WHERE clause for policy queries
     * @return String Base WHERE clause
     */
    private static String getBaseWhereClause() {
        return 'VRNA__Package_Type__c IN (\'Monoline\', \'Package Parent\') ' +
            'AND CCV_Policy__c = false ' +
            'AND CreatedBy.Is_Test_User__c = false ' +
            'AND VRNA__Primary_Producer__r.Is_Test_User__c = false ' +
            'AND VRNA__Account_Manager__r.Is_Test_User__c = false ' +
            'AND Customer_Service_Representative__r.Is_Test_User__c = false ';
    }

    /**
     * @description Gets opportunity count excluding 'New' status (written policies)
     * @param filteredStatuses List of filtered statuses
     * @param baseWhereClause Base WHERE clause
     * @param commonFilters Common filter conditions
     * @return Map<String, Object> Contains count and exceeded flag
     */
    private static Map<String, Object> getOpportunityCount(
        List<String> filteredStatuses,
        String baseWhereClause,
        String commonFilters
    ) {
        Integer totalOpportunities = 0;
        Boolean exceeded = false;

        // Filter out 'New' status for opportunities count
        List<String> opportunityStatuses = new List<String>();
        for (String status : filteredStatuses) {
            if (status != 'New') {
                opportunityStatuses.add(status);
            }
        }

        if (!opportunityStatuses.isEmpty()) {
            String validTypesClause = buildRecordTypeInClause(RI_PolicyPipelineConstants.VALID_RECORD_TYPES);
            String query =
                'SELECT Count(Id) totalOpportunities FROM VRNA__Policy__c WHERE ' +
                'VRNA__Status__c IN :opportunityStatuses AND ' +
                baseWhereClause +
                commonFilters +
                ' AND RecordType.DeveloperName IN ' +
                validTypesClause;

            try {
                AggregateResult result = Database.query(query);
                totalOpportunities = (Integer) result.get('totalOpportunities');
                totalOpportunities = totalOpportunities != null ? totalOpportunities : 0;
            } catch (QueryException e) {
                if (e.getMessage().contains('Too many query rows')) {
                    totalOpportunities = 50000;
                    exceeded = true;
                } else {
                    throw e;
                }
            }
        }

        return new Map<String, Object>{ 'count' => totalOpportunities, 'exceeded' => exceeded };
    }

    /**
     * @description Gets written policies count and premium
     * @param baseWhereClause Base WHERE clause
     * @param commonFilters Common filter conditions
     * @return Map<String, Object> Contains writtenCount, writtenExceeded, and totalPremium
     */
    private static Map<String, Object> getWrittenPoliciesData(String baseWhereClause, String commonFilters) {
        String writtenTypesClause = buildRecordTypeInClause(RI_PolicyPipelineConstants.VALID_WRITTEN_RECORD_TYPES);
        String condition =
            '(' +
            'RecordType.DeveloperName IN ' +
            writtenTypesClause +
            ' AND VRNA__Agency_Business_Type__c IN (\'New Business\', \'Rewrite\')' +
            ' AND VRNA__Status__c = \'New\'' +
            ' AND (VRNA__Prior_Expired_Policy__r.VRNA__Status__c != \'Expired\' OR VRNA__Prior_Expired_Policy__c = null)' +
            ' AND VRNA__Prior_Expired_Policy__r.VRNA__Prior_Expired_Policy__c = null)';

        // Get premium
        String premiumQuery =
            'SELECT SUM(VRNA__Initial_Premium_Amount__c) totalPremium FROM VRNA__Policy__c WHERE ' +
            baseWhereClause +
            commonFilters +
            ' AND ' +
            condition;
        AggregateResult premiumResult = Database.query(premiumQuery);
        Decimal totalPremium = (Decimal) premiumResult.get('totalPremium');

        // Get count
        Integer writtenCount = 0;
        Boolean exceeded = false;
        String countQuery =
            'SELECT Count(Id) writtenCount FROM VRNA__Policy__c WHERE ' +
            baseWhereClause +
            commonFilters +
            ' AND ' +
            condition;

        try {
            AggregateResult countResult = Database.query(countQuery);
            writtenCount = (Integer) countResult.get('writtenCount');
            writtenCount = writtenCount != null ? writtenCount : 0;
        } catch (QueryException e) {
            if (e.getMessage().contains('Too many query rows')) {
                writtenCount = 50000;
                exceeded = true;
            } else {
                throw e;
            }
        }

        return new Map<String, Object>{ 'count' => writtenCount, 'exceeded' => exceeded, 'premium' => totalPremium };
    }

    /**
     * @description Gets lost policies count
     * @param baseWhereClause Base WHERE clause
     * @param commonFilters Common filter conditions
     * @return Map<String, Object> Contains count and exceeded flag
     */
    private static Map<String, Object> getLostCount(String baseWhereClause, String commonFilters) {
        Integer lostCount = 0;
        Boolean exceeded = false;

        String validTypesClause = buildRecordTypeInClause(RI_PolicyPipelineConstants.VALID_RECORD_TYPES);
        String query =
            'SELECT Count(Id) lostCount FROM VRNA__Policy__c WHERE ' +
            'VRNA__Status__c = \'Not Written (Not Sold)\' AND ' +
            baseWhereClause +
            commonFilters +
            ' AND RecordType.DeveloperName IN ' +
            validTypesClause;

        try {
            AggregateResult result = Database.query(query);
            lostCount = (Integer) result.get('lostCount');
            lostCount = lostCount != null ? lostCount : 0;
        } catch (QueryException e) {
            if (e.getMessage().contains('Too many query rows')) {
                lostCount = 50000;
                exceeded = true;
            } else {
                throw e;
            }
        }

        return new Map<String, Object>{ 'count' => lostCount, 'exceeded' => exceeded };
    }

    /**
     * @description Retrieves total opportunity data including initial premium sum, count, and tag distribution
     * @param params RI_PolicyPipelineExtractorDto DTO containing all filtering parameters
     * @return Map<String, Object> Contains totalPremium, totalOpportunities, and tagCounts
     */
    public static Map<String, Object> getTotalOpportunityData(RI_PolicyPipelineExtractorDto params) {
        Set<String> filteredStatusesSet = RI_PolicyPipelineUtils.getFilteredValues(params.statusFilter, VALID_STATUSES);
        List<String> filteredStatuses = new List<String>(filteredStatusesSet);

        String commonFilters = buildCommonFilterConditions(params);
        String baseWhereClause = getBaseWhereClause();

        // Get opportunity count (excludes 'New' status)
        Map<String, Object> oppData = getOpportunityCount(filteredStatuses, baseWhereClause, commonFilters);

        // Get written policies data (only if 'New' status is selected)
        Decimal totalPremiumAmount = 0;
        Integer writtenCount = 0;
        Boolean writtenCountExceeded = false;

        if (filteredStatusesSet.contains('New')) {
            Map<String, Object> writtenData = getWrittenPoliciesData(baseWhereClause, commonFilters);
            writtenCount = (Integer) writtenData.get('count');
            writtenCountExceeded = (Boolean) writtenData.get('exceeded');
            totalPremiumAmount = (Decimal) writtenData.get('premium');
        }

        // Get lost count (only if 'Not Written (Not Sold)' status is selected)
        Integer lostCount = 0;
        Boolean lostCountExceeded = false;

        if (filteredStatusesSet.contains('Not Written (Not Sold)')) {
            Map<String, Object> lostData = getLostCount(baseWhereClause, commonFilters);
            lostCount = (Integer) lostData.get('count');
            lostCountExceeded = (Boolean) lostData.get('exceeded');
        }

        // Build response
        Map<String, Object> tagCounts = new Map<String, Object>{
            'written' => writtenCount,
            'writtenExceeded' => writtenCountExceeded,
            'lost' => lostCount,
            'lostExceeded' => lostCountExceeded
        };

        return new Map<String, Object>{
            'totalPremium' => totalPremiumAmount != null ? totalPremiumAmount.setScale(2) : 0,
            'totalOpportunities' => (Integer) oppData.get('count'),
            'totalOpportunitiesExceeded' => (Boolean) oppData.get('exceeded'),
            'tagCounts' => tagCounts
        };
    }
}
