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
            // Handle case where count exceeds 50,000 records
            count = 50000;
        }

        return count;
    }

    /**
     * @description Builds conditions for recently sold policies
     * Shows all Active NB policies regardless of creation date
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
            ' AND VRNA__Agency_Business_Type__c = \'New Business\'';
    }

    /**
     * @description Retrieves total opportunity data including initial premium sum, count, and tag distribution
     * @param params RI_PolicyPipelineExtractorDto DTO containing all filtering parameters
     * @return Map<String, Object> Contains totalPremium, totalOpportunities, and tagCounts
     */
    public static Map<String, Object> getTotalOpportunityData(RI_PolicyPipelineExtractorDto params) {
        Set<String> filteredStatusesSet = RI_PolicyPipelineUtils.getFilteredValues(params.statusFilter, VALID_STATUSES);
        List<String> filteredStatuses = new List<String>(filteredStatusesSet);

        // Build common filter conditions (date, premium, search, additional filters)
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

        // Query 1: Total Opportunities (count of all policies with filtered statuses)
        String baseWhereClause =
            'VRNA__Status__c IN :filteredStatuses ' +
            'AND VRNA__Package_Type__c IN (\'Monoline\', \'Package Parent\') ' +
            'AND CCV_Policy__c = false ' +
            'AND CreatedBy.Is_Test_User__c = false ' +
            'AND VRNA__Primary_Producer__r.Is_Test_User__c = false ' +
            'AND VRNA__Account_Manager__r.Is_Test_User__c = false ' +
            'AND Customer_Service_Representative__r.Is_Test_User__c = false ';

        String totalOpportunitiesQuery =
            'SELECT Count(Id) totalOpportunities FROM VRNA__Policy__c WHERE ' +
            baseWhereClause +
            commonFilters +
            buildRecordTypeCondition(filteredStatuses);

        Integer totalOpportunities = 0;
        Boolean totalOpportunitiesExceeded = false;
        try {
            AggregateResult totalOppResult = Database.query(totalOpportunitiesQuery);
            totalOpportunities = (Integer) totalOppResult.get('totalOpportunities');
            if (totalOpportunities == null) {
                totalOpportunities = 0;
            }
        } catch (QueryException e) {
            // Handle case where count exceeds 50,000 records
            totalOpportunities = 50000;
            totalOpportunitiesExceeded = true;
        }

        // Query 2 & 3: Total Premium and Written Count (only if 'New' status is in filtered statuses)
        Decimal totalPremiumAmount = 0;
        Integer writtenCount = 0;

        Boolean writtenCountExceeded = false;
        if (filteredStatusesSet.contains('New')) {
            List<String> writtenRecordTypes = RI_PolicyPipelineConstants.VALID_WRITTEN_RECORD_TYPES;
            List<String> quotedWrittenTypes = new List<String>();
            for (String rt : writtenRecordTypes) {
                quotedWrittenTypes.add('\'' + String.escapeSingleQuotes(rt) + '\'');
            }
            String writtenTypesClause = '(' + String.join(quotedWrittenTypes, ', ') + ')';
            String newStatusRecordTypeCondition =
                '(' +
                'RecordType.DeveloperName IN ' +
                writtenTypesClause +
                ' AND VRNA__Prior_Expired_Policy__c = null' +
                ' AND VRNA__Status__c = \'New\'' +
                ')';
            // Query for total premium (SUM is safe - no 50k limit)
            String totalPremiumQuery =
                'SELECT SUM(VRNA__Initial_Premium_Amount__c) totalPremium FROM VRNA__Policy__c WHERE ' +
                baseWhereClause +
                commonFilters +
                ' AND ' +
                newStatusRecordTypeCondition;

            AggregateResult totalPremiumResult = Database.query(totalPremiumQuery);
            totalPremiumAmount = (Decimal) totalPremiumResult.get('totalPremium');

            // Query for written count with 50k fallback
            String writtenQuery =
                'SELECT Count(Id) writtenCount FROM VRNA__Policy__c WHERE ' +
                baseWhereClause +
                commonFilters +
                ' AND ' +
                newStatusRecordTypeCondition;

            try {
                AggregateResult writtenResult = Database.query(writtenQuery);
                writtenCount = (Integer) writtenResult.get('writtenCount');
                if (writtenCount == null) {
                    writtenCount = 0;
                }
            } catch (QueryException e) {
                // Handle case where count exceeds 50,000 records
                writtenCount = 50000;
                writtenCountExceeded = true;
            }
        }

        // Query 4: Lost Count (only if 'Not Written (Not Sold)' status is in filtered statuses)
        Integer lostCount = 0;
        Boolean lostCountExceeded = false;

        if (filteredStatusesSet.contains('Not Written (Not Sold)')) {
            List<String> validRecordTypes = RI_PolicyPipelineConstants.VALID_RECORD_TYPES;
            List<String> quotedValidTypes = new List<String>();
            for (String rt : validRecordTypes) {
                quotedValidTypes.add('\'' + String.escapeSingleQuotes(rt) + '\'');
            }
            String validTypesClause = '(' + String.join(quotedValidTypes, ', ') + ')';

            String lostQuery =
                'SELECT Count(Id) lostCount FROM VRNA__Policy__c WHERE ' +
                'VRNA__Status__c = \'Not Written (Not Sold)\' AND ' +
                baseWhereClause +
                commonFilters +
                ' AND RecordType.DeveloperName IN ' +
                validTypesClause;

            try {
                AggregateResult lostResult = Database.query(lostQuery);
                lostCount = (Integer) lostResult.get('lostCount');
                if (lostCount == null) {
                    lostCount = 0;
                }
            } catch (QueryException e) {
                // Handle case where count exceeds 50,000 records
                lostCount = 50000;
                lostCountExceeded = true;
            }
        }

        // Build tagCounts map with exceeded flags
        Map<String, Object> tagCounts = new Map<String, Object>{
            'written' => writtenCount,
            'writtenExceeded' => writtenCountExceeded,
            'lost' => lostCount,
            'lostExceeded' => lostCountExceeded
        };

        return new Map<String, Object>{
            'totalPremium' => totalPremiumAmount != null ? totalPremiumAmount.setScale(2) : 0,
            'totalOpportunities' => totalOpportunities,
            'totalOpportunitiesExceeded' => totalOpportunitiesExceeded,
            'tagCounts' => tagCounts
        };
    }
}
