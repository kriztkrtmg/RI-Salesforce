/**
 * @description       : Service class for renewal pipeline query operations
 * @author            : Kishan
 * @group             :
 * @last modified on  : 12-30-2025
 * @last modified by  : Ranjan Koirala
 **/
public with sharing class RI_RenewalPipelineQueryService {
    private static final Date TODAY = Date.today();
    private static final Id USER_ID = UserInfo.getUserId();
    private static final String USER_PROFILE_NAME = RI_Utils.getUserProfileName();

    /**
     * @description Builds and executes a query for renewal pipeline data
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering and pagination
     * @param category String category of the renewal pipeline data to fetch
     * @return List<VRNA__Policy__c> List of filtered and ordered renewal policies
     */
    public static List<VRNA__Policy__c> queryRenewals(RI_RenewalPipelineExtractorDto params, String category) {
        QueryBuilder queryBuilder = new QueryBuilder();

        // Determine if user has selected custom expiration date filters OR follow-up date filters
        Boolean hasCustomExpirationDateFilter =
            String.isNotBlank(params?.expirationDateFromFilter) || String.isNotBlank(params?.expirationDateToFilter);

        Boolean hasFollowUpDateFilter =
            String.isNotBlank(params?.followUpDateFromFilter) || String.isNotBlank(params?.followUpDateToFilter);

        // Skip base expiration date range if either custom expiration OR follow-up date is provided
        Boolean hasSpotlightFilter = String.isNotBlank(params?.spotlightFilterKey);
        Boolean skipDefaultExpirationDateRange =
            hasCustomExpirationDateFilter ||
            hasFollowUpDateFilter ||
            hasSpotlightFilter;

        // Build base query - add quick filters immediately after base conditions
        queryBuilder.selectFields(RI_RenewalPipelineConstants.POLICY_QUERY_FIELDS)
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(skipDefaultExpirationDateRange)
            .addQuickFilters(params.quickFilters, category)
            .addSearchFilter(params.searchTerm)
            .addCategoryFilter(category, params.quickFilters);

        // Add new filters (skip expiration date conditions if reset)
        queryBuilder.addAllFilters(params, params.quickFilters);

        // Custom Sorting Logic
        // Default: Sort by expiration date
        // User Override: When user clicks column header, sort by that field instead
        String orderByClause;
        if (params.sortBy == null || params.sortBy == 'VRNA__Expiration_Date__c') {
            // Default sorting: Expiration date with optional status priority, NULLS LAST pushes null values to end
            orderByClause =
                'VRNA__Expiration_Date__c ' +
                (params.sortDirection != null ? params.sortDirection : 'ASC') +
                ' NULLS LAST';
        } else {
            // User clicked a different column header - use standard sorting utility
            orderByClause = RI_PipelineSortingUtils.buildOrderByClause(
                params.sortBy,
                params.sortDirection,
                RI_PipelineSortingUtils.PipelineType.RENEWAL
            );
        }

        queryBuilder.addOrderBy(orderByClause).addPagination(params.limitSize, params.offsetSize);

        // Execute query and return results
        String query = queryBuilder.build();
        List<VRNA__Policy__c> rawRenewals = Database.query(query);
        return rawRenewals;
    }

    /**
     * @description Counts renewal policies matching filter criteria
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering
     * @param category String category of the renewal pipeline data to fetch
     * @return Integer Count of matching renewal policies
     */
    public static Integer countRenewals(RI_RenewalPipelineExtractorDto params, String category) {
        QueryBuilder queryBuilder = new QueryBuilder();

        // Determine if user has selected custom expiration date filters OR follow-up date filters
        Boolean hasCustomExpirationDateFilter =
            String.isNotBlank(params?.expirationDateFromFilter) || String.isNotBlank(params?.expirationDateToFilter);

        Boolean hasFollowUpDateFilter =
            String.isNotBlank(params?.followUpDateFromFilter) || String.isNotBlank(params?.followUpDateToFilter);

        // Skip base expiration date range if either custom expiration OR follow-up date is provided
        Boolean hasSpotlightFilter = String.isNotBlank(params?.spotlightFilterKey);
        Boolean skipDefaultExpirationDateRange =
            hasCustomExpirationDateFilter ||
            hasFollowUpDateFilter ||
            hasSpotlightFilter;

        // Build count query - add quick filters immediately after base conditions
        queryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(skipDefaultExpirationDateRange)
            .addQuickFilters(params.quickFilters, category)
            .addSearchFilter(params.searchTerm)
            .addCategoryFilter(category, params.quickFilters);

        // Add new filters (skip expiration date conditions if reset)
        queryBuilder.addAllFilters(params, params.quickFilters);

        String query = queryBuilder.build();
        return Database.countQuery(query);
    }

    /**
     * @description Retrieves renewal pipeline counter data including saved percentage, expiring data, and stage counts
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering (optional)
     * @return Map<String, Object> Contains counter data for the renewal pipeline
     */
    public static Map<String, Object> getRenewalPipelineCounterData(RI_RenewalPipelineExtractorDto params) {
        Map<String, Object> counterData = new Map<String, Object>();

        try {
            // Determine if user has selected custom expiration date filters OR follow-up date filters
            Boolean hasCustomExpirationDateFilter =
                String.isNotBlank(params?.expirationDateFromFilter) ||
                String.isNotBlank(params?.expirationDateToFilter);

            Boolean hasFollowUpDateFilter =
                String.isNotBlank(params?.followUpDateFromFilter) || String.isNotBlank(params?.followUpDateToFilter);

            // Skip base expiration date range if either custom expiration OR follow-up date is provided
            Boolean hasSpotlightFilter = String.isNotBlank(params?.spotlightFilterKey);
            Boolean skipDefaultExpirationDateRange =
                hasCustomExpirationDateFilter ||
                hasFollowUpDateFilter ||
                hasSpotlightFilter;

            // Get basic counts
            Integer totalPolicies = getTotalPoliciesCount(params, skipDefaultExpirationDateRange);
            Integer renewedPolicies = getRenewedPoliciesCount(params, skipDefaultExpirationDateRange);

            // Calculate saved percentage
            Decimal savedPercentage = totalPolicies > 0 ? (renewedPolicies * 100.0 / totalPolicies).setScale(1) : 0;

            // Get expiring data
            Map<String, Object> expiringData = getExpiringData(params, skipDefaultExpirationDateRange, totalPolicies);

            // Get stage-based counts
            // Map<String, Integer> stageCounts = getStageCounts(params, skipDefaultExpirationDateRange);

            // Get static counts (based on superseding policy status mappings for banner)
            Map<String, Integer> staticCounts = getStaticCounts(params, skipDefaultExpirationDateRange);

            Integer renewedCount = staticCounts.get('renewed') != null ? staticCounts.get('renewed') : 0;
            Integer pendingCount = staticCounts.get('pending') != null ? staticCounts.get('pending') : 0;
            Integer lostCount = staticCounts.get('lost') != null ? staticCounts.get('lost') : 0;

            // Calculate expiring policies count as sum of renewed + pending + lost
            Integer expiringLobs = renewedCount + pendingCount + lostCount;

            // Build final counter data
            counterData.put('savedPercentage', savedPercentage);
            counterData.put('totalPolicies', totalPolicies);
            counterData.put('renewedPolicies', renewedPolicies);
            counterData.put('expiringLobs', expiringLobs); // Sum of renewed + pending + lost
            counterData.put('expiringPremium', expiringData.get('expiringPremium'));
            counterData.put('needsAttention', pendingCount); // Pending count based on status mapping
            counterData.put('renewed', renewedCount); // Renewed count based on status mapping
            counterData.put('lost', lostCount); // Lost count based on status mapping
        } catch (Exception e) {
            // Return default values on error
            counterData = getDefaultCounterData();
        }

        return counterData;
    }

    /**
     * @description Gets total policies count
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering
     * @param hasCustomExpirationDateFilter Boolean Whether custom expiration date filters are applied
     * @return Integer Total policies count
     */
    private static Integer getTotalPoliciesCount(
        RI_RenewalPipelineExtractorDto params,
        Boolean hasCustomExpirationDateFilter
    ) {
        QueryBuilder totalQueryBuilder = new QueryBuilder();
        totalQueryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(hasCustomExpirationDateFilter)
            .addQuickFilters(params != null ? params.quickFilters : null, 'all')
            .addSearchFilter(params != null ? params.searchTerm : null)
            .addCategoryFilter('all', params != null ? params.quickFilters : null);

        if (params != null) {
            totalQueryBuilder.addAllFilters(params);
        }

        String totalQuery = totalQueryBuilder.build();
        return Database.countQuery(totalQuery);
    }

    /**
     * @description Gets renewed policies count
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering
     * @param hasCustomExpirationDateFilter Boolean Whether custom expiration date filters are applied
     * @return Integer Renewed policies count
     */
    private static Integer getRenewedPoliciesCount(
        RI_RenewalPipelineExtractorDto params,
        Boolean hasCustomExpirationDateFilter
    ) {
        QueryBuilder renewedQueryBuilder = new QueryBuilder();
        Map<String, List<String>> renewedStageQuickFilters = new Map<String, List<String>>{
            'Stage' => new List<String>{ 'Renewed' }
        };
        renewedQueryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(hasCustomExpirationDateFilter)
            .addQuickFilters(renewedStageQuickFilters, 'all')
            .addCategoryFilter('all', null); // Ensure superseded condition is added

        if (params != null) {
            renewedQueryBuilder.addAllFilters(params);
        }

        // Use superseding policy status for renewed count
        List<String> renewedStatusList = new List<String>{
            'Renewal',
            'New',
            'Pending Cancellation',
            'Rewritten',
            'Non-Renewed'
        };
        List<String> quotedRenewedCountStatuses = new List<String>();
        for (String status : renewedStatusList) {
            quotedRenewedCountStatuses.add('\'' + String.escapeSingleQuotes(status) + '\'');
        }
        renewedQueryBuilder.addCustomCondition('VRNA__Superseded_By__c != null');
        renewedQueryBuilder.addCustomCondition(
            'VRNA__Superseded_By__r.VRNA__Status__c IN (' + String.join(quotedRenewedCountStatuses, ',') + ')'
        );
        renewedQueryBuilder.addRenewedSupersedingShellQualityFilters();
        String renewedQuery = renewedQueryBuilder.build();
        return Database.countQuery(renewedQuery);
    }

    /**
     * @description Gets expiring data (LOBs and premium)
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering
     * @param hasCustomExpirationDateFilter Boolean Whether custom expiration date filters are applied
     * @param totalPoliciesCount Integer Total policies count
     * @return Map<String, Object> Expiring data
     */
    private static Map<String, Object> getExpiringData(
        RI_RenewalPipelineExtractorDto params,
        Boolean hasCustomExpirationDateFilter,
        Integer totalPoliciesCount
    ) {
        Map<String, Object> expiringData = new Map<String, Object>();

        // Get expiring LOBs count
        // For reset queries: use same reset query logic (query current policy directly)
        // For filtered queries: check status on Prior_Expired_Policy
        Map<String, List<String>> quickFilters = params != null ? params.quickFilters : null;
        Boolean isReset = (quickFilters == null || quickFilters.isEmpty());

        QueryBuilder expiringLobsQueryBuilder = new QueryBuilder();
        expiringLobsQueryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(hasCustomExpirationDateFilter)
            .addQuickFilters(quickFilters, 'all')
            .addSearchFilter(params != null ? params.searchTerm : null)
            .addCategoryFilter('all', quickFilters);

        // Always use current policy - base conditions (expiration date, record types, status) are already applied in addBaseConditions()
        // Quick filters are already added via addQuickFilters above
        // Handle special record types for expiring count if needed
        List<String> stageFilters = quickFilters != null ? quickFilters.get('Stage') : null;
        Boolean stageFiltersApplied = (stageFilters != null && !stageFilters.isEmpty());

        // Add record types only if stage filters were not applied (use expiring count record types)
        if (!stageFiltersApplied) {
            expiringLobsQueryBuilder.addCustomCondition(
                'RecordType.DeveloperName IN (\'' +
                    String.join(RI_RenewalPipelineConstants.VALID_RECORD_TYPES_FOR_EXPIRING_COUNT, '\',\'') +
                    '\')'
            );
        }

        if (params != null) {
            expiringLobsQueryBuilder.addAllFilters(params, quickFilters);
        }
        String expiringLobsQuery = expiringLobsQueryBuilder.build();
        Integer expiringLobs = Database.countQuery(expiringLobsQuery);

        // Get expiring premium
        // For reset queries: use same reset query logic (sum premium from current policy)
        // For filtered queries: sum premium from Prior_Expired_Policy
        QueryBuilder expiringPremiumQueryBuilder = new QueryBuilder();

        // Always use current policy - sum premium from current policy
        expiringPremiumQueryBuilder.selectFields('SUM(VRNA__Initial_Premium_Amount__c) totalPremium')
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(hasCustomExpirationDateFilter)
            .addQuickFilters(quickFilters, 'all')
            .addSearchFilter(params != null ? params.searchTerm : null)
            .addCategoryFilter('all', quickFilters);

        // Base conditions (expiration date, record types, status) are already applied in addBaseConditions()
        // Handle special record types for expiring count if needed
        List<String> premiumStageFilters = quickFilters != null ? quickFilters.get('Stage') : null;
        Boolean premiumStageFiltersApplied = (premiumStageFilters != null && !premiumStageFilters.isEmpty());

        // Add record types only if stage filters were not applied (use expiring count record types)
        if (!premiumStageFiltersApplied) {
            expiringPremiumQueryBuilder.addCustomCondition(
                'RecordType.DeveloperName IN (\'' +
                    String.join(RI_RenewalPipelineConstants.VALID_RECORD_TYPES_FOR_EXPIRING_COUNT, '\',\'') +
                    '\')'
            );
        }

        if (params != null) {
            expiringPremiumQueryBuilder.addAllFilters(params, quickFilters);
        }

        String expiringPremiumQuery = expiringPremiumQueryBuilder.build();
        AggregateResult premiumResult = Database.query(expiringPremiumQuery);
        Decimal expiringPremium = (Decimal) premiumResult.get('totalPremium') ?? 0;

        expiringData.put('expiringLobs', expiringLobs);
        expiringData.put('expiringPremium', expiringPremium.setScale(2));

        return expiringData;
    }

    /**
     * @description Gets stage-based counts (Needs Attention, Late)
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering
     * @param hasCustomExpirationDateFilter Boolean Whether custom expiration date filters are applied
     * @return Map<String, Integer> Stage counts
     */
    // private static Map<String, Integer> getStageCounts(
    //     RI_RenewalPipelineExtractorDto params,
    //     Boolean hasCustomExpirationDateFilter
    // ) {
    //     Map<String, Integer> stageCounts = new Map<String, Integer>();

    //     // Get Needs Attention count
    //     QueryBuilder needsAttentionQueryBuilder = new QueryBuilder();
    //     needsAttentionQueryBuilder.selectCount().fromObject('VRNA__Policy__c').addBaseConditions();

    //     if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
    //         needsAttentionQueryBuilder.addQuickFilters(params.quickFilters);
    //     }

    //     if (params != null) {
    //         needsAttentionQueryBuilder.addAllFilters(params);
    //     }

    //     needsAttentionQueryBuilder.addUserAccessFilter().addCustomCondition('Renewal_Stage__c = \'Needs Attention\'');

    //     String needsAttentionQuery = needsAttentionQueryBuilder.build();
    //     Integer needsAttention = Database.countQuery(needsAttentionQuery);

    //     // Get Late count
    //     QueryBuilder lateQueryBuilder = new QueryBuilder();
    //     lateQueryBuilder.selectCount().fromObject('VRNA__Policy__c').addBaseConditions();

    //     if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
    //         lateQueryBuilder.addQuickFilters(params.quickFilters);
    //     }

    //     if (params != null) {
    //         lateQueryBuilder.addAllFilters(params);
    //     }

    //     lateQueryBuilder.addUserAccessFilter().addCustomCondition('Renewal_Stage__c = \'Late\'');

    //     String lateQuery = lateQueryBuilder.build();
    //     Integer late = Database.countQuery(lateQuery);

    //     stageCounts.put('needsAttention', needsAttention);
    //     stageCounts.put('late', late);

    //     return stageCounts;
    // }

    /**
     * @description Gets expiring policies count - checks current policy status
     * Uses base query only (no additional filters)
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering
     * @param hasCustomExpirationDateFilter Boolean Whether custom expiration date filters are applied
     * @return Integer Expiring policies count
     */
    private static Integer getExpiringPoliciesCount(
        RI_RenewalPipelineExtractorDto params,
        Boolean hasCustomExpirationDateFilter
    ) {
        QueryBuilder expiringQueryBuilder = new QueryBuilder();
        // Use base query only - no quick filters or other filters
        expiringQueryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(hasCustomExpirationDateFilter);

        // Base conditions already include status filter, so no need to add it again
        // The base query already filters by status: 'New', 'Renewal', 'Non-Renewed', 'Rewritten', 'Expired'
        String expiringQuery = expiringQueryBuilder.build();
        return Database.countQuery(expiringQuery);
    }

    /**
     * @description Gets static counts (Renewed, Pending, Lost) - checks superseding policy status
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering
     * @param hasCustomExpirationDateFilter Boolean Whether custom expiration date filters are applied
     * @return Map<String, Integer> Static counts
     */
    private static Map<String, Integer> getStaticCounts(
        RI_RenewalPipelineExtractorDto params,
        Boolean hasCustomExpirationDateFilter
    ) {
        Map<String, Integer> staticCounts = new Map<String, Integer>();

        // Get status lists from banner mapping
        List<String> renewedStatuses = RI_RenewalPipelineConstants.BANNER_STATUS_MAP.get('Renewed');
        List<String> lostStatuses = RI_RenewalPipelineConstants.BANNER_STATUS_MAP.get('Lost');
        List<String> pendingStatuses = RI_RenewalPipelineConstants.BANNER_STATUS_MAP.get('Pending');

        // Get Renewed count - check superseding policy status
        // Base query + quick filters + check superseding policy status
        QueryBuilder staticRenewedQueryBuilder = new QueryBuilder();
        staticRenewedQueryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(hasCustomExpirationDateFilter)
            .addQuickFilters(params != null ? params.quickFilters : null, 'all')
            .addSearchFilter(params != null ? params.searchTerm : null)
            .addCategoryFilter('all', params != null ? params.quickFilters : null);

        if (params != null) {
            staticRenewedQueryBuilder.addAllFilters(params);
        }

        // Only count policies that have a superseding policy
        staticRenewedQueryBuilder.addCustomCondition('VRNA__Superseded_By__c != null');

        // Add status filter for Renewed category - check superseding policy status
        // Use specific statuses: 'Renewal', 'New', 'Pending Cancellation', 'Rewritten', 'Non-Renewed'
        List<String> renewedStatusList = new List<String>{
            'Renewal',
            'New',
            'Pending Cancellation',
            'Rewritten',
            'Non-Renewed'
        };
        List<String> quotedRenewedStatuses = new List<String>();
        for (String status : renewedStatusList) {
            quotedRenewedStatuses.add('\'' + String.escapeSingleQuotes(status) + '\'');
        }
        staticRenewedQueryBuilder.addCustomCondition(
            'VRNA__Superseded_By__r.VRNA__Status__c IN (' + String.join(quotedRenewedStatuses, ',') + ')'
        );
        staticRenewedQueryBuilder.addRenewedSupersedingShellQualityFilters();
        String staticRenewedQuery = staticRenewedQueryBuilder.build();
        Integer staticRenewed = Database.countQuery(staticRenewedQuery);

        // Get Lost count - check superseding policy status
        // Base query + quick filters + check superseding policy status
        QueryBuilder staticLostQueryBuilder = new QueryBuilder();
        staticLostQueryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(hasCustomExpirationDateFilter)
            .addQuickFilters(params != null ? params.quickFilters : null, 'all')
            .addSearchFilter(params != null ? params.searchTerm : null)
            .addCategoryFilter('all', params != null ? params.quickFilters : null);

        if (params != null) {
            staticLostQueryBuilder.addAllFilters(params);
        }

        // Only count policies that have a superseding policy
        staticLostQueryBuilder.addCustomCondition('VRNA__Superseded_By__c != null');

        // Add status filter for Lost category - check superseding policy status
        if (lostStatuses != null && !lostStatuses.isEmpty()) {
            List<String> quotedLostStatuses = new List<String>();
            for (String status : lostStatuses) {
                quotedLostStatuses.add('\'' + String.escapeSingleQuotes(status) + '\'');
            }
            staticLostQueryBuilder.addCustomCondition(
                'VRNA__Superseded_By__r.VRNA__Status__c IN (' + String.join(quotedLostStatuses, ',') + ')'
            );
            staticLostQueryBuilder.addCustomCondition('VRNA__Superseded_By__r.CCV_Policy__c = false');
        }
        String staticLostQuery = staticLostQueryBuilder.build();
        Integer staticLost = Database.countQuery(staticLostQuery);

        // Get Pending count - check superseding policy status OR null
        // Base query + quick filters + check superseding policy status OR VRNA__Superseded_By__c = null
        QueryBuilder staticPendingQueryBuilder = new QueryBuilder();
        staticPendingQueryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(hasCustomExpirationDateFilter)
            .addQuickFilters(params != null ? params.quickFilters : null, 'all')
            .addSearchFilter(params != null ? params.searchTerm : null)
            .addCategoryFilter('all', params != null ? params.quickFilters : null);

        if (params != null) {
            staticPendingQueryBuilder.addAllFilters(params);
        }

        // Build OR condition: (superseded by is null) OR (superseded by is CCV) OR (superseded by status is in pending statuses)
        List<String> pendingConditions = new List<String>();
        pendingConditions.add('VRNA__Superseded_By__c = null');
        pendingConditions.add('VRNA__Superseded_By__r.CCV_Policy__c = true');

        if (pendingStatuses != null && !pendingStatuses.isEmpty()) {
            List<String> quotedPendingStatuses = new List<String>();
            for (String status : pendingStatuses) {
                quotedPendingStatuses.add('\'' + String.escapeSingleQuotes(status) + '\'');
            }
            pendingConditions.add(
                'VRNA__Superseded_By__r.VRNA__Status__c IN (' + String.join(quotedPendingStatuses, ',') + ')'
            );
        }

        // Add OR condition for pending
        if (!pendingConditions.isEmpty()) {
            staticPendingQueryBuilder.addCustomCondition('(' + String.join(pendingConditions, ' OR ') + ')');
        }
        String staticPendingQuery = staticPendingQueryBuilder.build();
        Integer staticPending = Database.countQuery(staticPendingQuery);

        staticCounts.put('renewed', staticRenewed);
        staticCounts.put('lost', staticLost);
        staticCounts.put('pending', staticPending);

        return staticCounts;
    }

    /**
     * @description Returns default counter data when errors occur
     * @return Map<String, Object> Default counter data
     */
    private static Map<String, Object> getDefaultCounterData() {
        Map<String, Object> counterData = new Map<String, Object>();
        counterData.put('savedPercentage', 0);
        counterData.put('totalPolicies', 0);
        counterData.put('renewedPolicies', 0);
        counterData.put('expiringLobs', 0);
        counterData.put('expiringPremium', 0);
        counterData.put('needsAttention', 0);
        counterData.put('late', 0);
        counterData.put('renewed', 0);
        counterData.put('lost', 0);
        return counterData;
    }

    /**
     * @description Inner class for building SOQL queries
     */
    private class QueryBuilder {
        private List<String> selectFields = new List<String>();
        private String fromObject;
        private List<String> conditions = new List<String>();
        private String orderByClause;
        private Integer limitSize;
        private Integer offsetSize;
        private Boolean isCountQuery = false;

        /**
         * @description Adds select fields to the SOQL query
         * @param fields Comma-separated list of fields to select
         * @return QueryBuilder for chaining
         */
        public QueryBuilder selectFields(String fields) {
            this.selectFields.add(fields);
            return this;
        }

        /**
         * @description Sets the query to be a count query
         * @return QueryBuilder for chaining
         */
        public QueryBuilder selectCount() {
            this.isCountQuery = true;
            return this;
        }

        /**
         * @description Sets the object to query from
         * @param objectName The sObject API name
         * @return QueryBuilder for chaining
         */
        public QueryBuilder fromObject(String objectName) {
            this.fromObject = objectName;
            return this;
        }

        /**
         * @description Adds base conditions to the SOQL query
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addBaseConditions() {
            return addBaseConditions(false);
        }

        /**
         * @description Adds base conditions to the SOQL query with option to skip default expiration date range
         * @param skipDefaultExpirationDateRange Boolean Whether to skip the default 60-90 day expiration date range
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addBaseConditions(Boolean skipDefaultExpirationDateRange) {
            // Base query conditions - always applied
            conditions.add('VRNA__Package_Type__c IN (\'Monoline\', \'Package Parent\')');
            conditions.add('CCV_Policy__c = FALSE');
            conditions.add('CreatedBy.Is_Test_User__c = FALSE');
            conditions.add('VRNA__Primary_Producer__r.Is_Test_User__c = FALSE');
            conditions.add('VRNA__Account_Manager__r.Is_Test_User__c = FALSE');
            conditions.add('Customer_Service_Representative__r.Is_Test_User__c = FALSE');

            // Base query expiration date range - only applied if custom dates are not provided
            if (!skipDefaultExpirationDateRange) {
                conditions.add('VRNA__Expiration_Date__c >= LAST_N_DAYS:60');
                conditions.add('VRNA__Expiration_Date__c <= NEXT_N_DAYS:90');
            }

            // Base query record types - always applied
            List<String> quotedRecordTypes = new List<String>();
            for (String rt : RI_RenewalPipelineConstants.RESET_PRIOR_EXPIRED_POLICY_RECORD_TYPES) {
                quotedRecordTypes.add('\'' + String.escapeSingleQuotes(rt) + '\'');
            }
            conditions.add('RecordType.Name IN (' + String.join(quotedRecordTypes, ',') + ')');

            // Base query statuses - always applied
            List<String> quotedStatuses = new List<String>();
            for (String status : RI_RenewalPipelineConstants.RESET_PRIOR_EXPIRED_POLICY_STATUSES) {
                // Map 'Non-renewal' to 'Non-Renewed' to match the query requirement
                String statusValue = (status == 'Non-renewal') ? 'Non-Renewed' : status;
                quotedStatuses.add('\'' + String.escapeSingleQuotes(statusValue) + '\'');
            }
            conditions.add('VRNA__Status__c IN (' + String.join(quotedStatuses, ',') + ')');

            //conditions.add('VRNA__Prior_Expired_Policy__c != null');
            return this;
        }

        /**
         * @description Adds category filter to the SOQL query
         * @param category The category to filter by
         * @param quickFilters Map of quick filters to check for conflicting stage filters
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addCategoryFilter(String category, Map<String, List<String>> quickFilters) {
            // Don't add category filters if quickFilters is empty (reset state)
            if (quickFilters == null || quickFilters.isEmpty()) {
                return this;
            }

            if (category == 'dueToday') {
                conditions.add('Policy_Follow_Up_Date__c = TODAY');
            } else if (category == 'futureDue') {
                conditions.add('Policy_Follow_Up_Date__c > TODAY');
            } else if (category == 'overDue') {
                conditions.add('Policy_Follow_Up_Date__c < TODAY');
            } else if (category == 'renewed') {
                // Check superseding policy status for renewed category
                // Only add if no conflicting stage filter is provided
                List<String> stageFilters = quickFilters != null ? quickFilters.get('Stage') : null;
                if (stageFilters == null || stageFilters.isEmpty() || stageFilters.contains('Renewed')) {
                    // Use specific statuses: 'Renewal', 'New', 'Pending Cancellation', 'Rewritten', 'Non-Renewed'
                    List<String> renewedStatusList = new List<String>{
                        'Renewal',
                        'New',
                        'Pending Cancellation',
                        'Rewritten',
                        'Non-Renewed'
                    };
                    List<String> quotedRenewedCategoryStatuses = new List<String>();
                    for (String status : renewedStatusList) {
                        quotedRenewedCategoryStatuses.add('\'' + String.escapeSingleQuotes(status) + '\'');
                    }
                    conditions.add('VRNA__Superseded_By__c != null');
                    conditions.add(
                        'VRNA__Superseded_By__r.VRNA__Status__c IN (' +
                            String.join(quotedRenewedCategoryStatuses, ',') +
                            ')'
                    );
                    conditions.addAll(RI_RenewalPipelineQueryFilters.getRenewedSupersedingShellQualityConditions());
                }
            }
            return this;
        }

        /**
         * @description Adds all filter conditions to the SOQL query
         * @param params RI_RenewalPipelineExtractorDto Parameters containing all filter values
         * @param quickFilters Map of quick filters to determine if reset (skip expiration date conditions)
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addAllFilters(
            RI_RenewalPipelineExtractorDto params,
            Map<String, List<String>> quickFilters
        ) {
            // Skip expiration date conditions ONLY if reset AND no custom dates provided
            Boolean isReset = (quickFilters == null || quickFilters.isEmpty());
            Boolean hasCustomDates =
                String.isNotBlank(params?.expirationDateFromFilter) ||
                String.isNotBlank(params?.expirationDateToFilter);
            Boolean skipExpirationDate = isReset && !hasCustomDates;

            List<String> filterConditions = RI_RenewalPipelineFilterBuilder.buildFilterConditions(
                params,
                skipExpirationDate
            );
            conditions.addAll(filterConditions);

            if (params != null && String.isNotBlank(params.spotlightFilterKey)) {
                String spotlightClause = RI_RenewalPipelineSpotlightPredicate.buildPredicate(params.spotlightFilterKey);
                if (String.isNotBlank(spotlightClause)) {
                    conditions.add(spotlightClause);
                }
            }
            return this;
        }

        /**
         * @description Adds all filter conditions to the SOQL query (backward compatibility)
         * @param params RI_RenewalPipelineExtractorDto Parameters containing all filter values
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addAllFilters(RI_RenewalPipelineExtractorDto params) {
            return addAllFilters(params, null);
        }

        /**
         * @description Adds quick filter conditions to the SOQL query
         * Always ensures the superseded condition is added (default or based on stage filters)
         * @param quickFilters Map of filter categories to selected values
         * @param category String category of the renewal pipeline data to fetch
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addQuickFilters(Map<String, List<String>> quickFilters, String category) {
            // Always ensure superseded condition is added
            List<String> stageFilters = quickFilters != null ? quickFilters.get('Stage') : null;
            // Only apply default 'Renewed' stage if category is 'renewed' AND quickFilters are provided (not reset)
            // For reset (empty quickFilters), don't add any status filter
            Boolean isRenewedCategory = (category == 'renewed' &&
            (quickFilters != null && !quickFilters.isEmpty()) &&
            (stageFilters == null || stageFilters.isEmpty()));
            if (isRenewedCategory) {
                stageFilters = new List<String>{ 'Renewed' };
            }
            addSupersededCondition(stageFilters);

            Boolean stageFiltersApplied = false;

            // Add other filter conditions if quickFilters are provided
            if (quickFilters != null && !quickFilters.isEmpty()) {
                // Always add stage filters if they are provided (even for 'renewed' category)
                // This ensures user's stage filter selection is respected
                if (stageFilters != null && !stageFilters.isEmpty()) {
                    RI_RenewalPipelineQueryFilters.addStageFilters(stageFilters, conditions);
                    stageFiltersApplied = true;
                }
                RI_RenewalPipelineQueryFilters.addTagFilters(quickFilters.get('Tag'), conditions);
                RI_RenewalPipelineQueryFilters.addTierFilters(quickFilters.get('Customer Tier'), conditions);
                RI_RenewalPipelineQueryFilters.addRiskFlagFilters(quickFilters.get('Risk Flag'), conditions);
                RI_RenewalPipelineQueryFilters.addDueBucketFilters(quickFilters.get('Due Bucket'), conditions);
                RI_RenewalPipelineQueryFilters.addExpirationDateFilters(
                    quickFilters.get('Expiration Date'),
                    conditions
                );
                RI_RenewalPipelineQueryFilters.addPaymodeFilters(quickFilters.get('Pay Mode'), conditions);
                RI_RenewalPipelineQueryFilters.addBillingTypeFilters(quickFilters.get('Billing Type'), conditions);
                RI_RenewalPipelineQueryFilters.addDownloadableCarrierFilters(
                    quickFilters.get('Downloadable Carrier'),
                    conditions
                );
                RI_RenewalPipelineQueryFilters.addRenewalPaymentFilters(
                    quickFilters.get('Renewal Payment'),
                    conditions
                );
            }

            // Base conditions (expiration date, record types, status) are now always in addBaseConditions()
            // No need to add default reset conditions here since they're always applied
            // Quick filters will add additional conditions on top of the base query

            return this;
        }

        /**
         * @description Adds default reset conditions for reset state
         * NOTE: Base conditions (expiration date, record types, status) are now always in addBaseConditions()
         * This method is kept for backward compatibility but is no longer needed
         * @return QueryBuilder for chaining
         */
        private QueryBuilder addDefaultResetConditions() {
            // Base conditions are now always applied in addBaseConditions()
            // This method is kept for places that still call it but does nothing
            return this;
        }

        /**
         * @description Adds the superseded condition based on selected stage filters
         * Removed superseded null check - no longer filtering by VRNA__Superseded_By__c
         * @param stageFilters List of selected stage filter values (can be null)
         * @return QueryBuilder for chaining
         */
        private QueryBuilder addSupersededCondition(List<String> stageFilters) {
            // Superseded null check removed - showing all policies regardless of superseded status
            return this;
        }

        /**
         * @description Adds search filter conditions to the SOQL query
         * @param searchTerm The search term to filter by
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addSearchFilter(String searchTerm) {
            String searchConditions = RI_RenewalPipelineUtils.buildSearchConditions(searchTerm);
            if (String.isNotBlank(searchConditions)) {
                conditions.add(searchConditions);
            }
            return this;
        }

        /**
         * @description Adds ORDER BY clause to the SOQL query
         * @param orderByClause The ORDER BY clause
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addOrderBy(String orderByClause) {
            this.orderByClause = orderByClause;
            return this;
        }

        /**
         * @description Adds LIMIT and OFFSET to the SOQL query
         * @param limitSize The LIMIT value
         * @param offsetSize The OFFSET value
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addPagination(Integer limitSize, Integer offsetSize) {
            this.limitSize = limitSize;
            this.offsetSize = offsetSize;
            return this;
        }

        /**
         * @description Adds custom condition to the SOQL query
         * @param condition The custom condition to add
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addCustomCondition(String condition) {
            conditions.add(condition);
            return this;
        }

        /**
         * @description Aligns renewed queries with Goal Setting: superseding shell is non-CCV and not test-user-driven.
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addRenewedSupersedingShellQualityFilters() {
            conditions.addAll(RI_RenewalPipelineQueryFilters.getRenewedSupersedingShellQualityConditions());
            return this;
        }

        /**
         * @description Builds and returns the final SOQL query string
         * @return String The SOQL query
         */
        public String build() {
            String query = isCountQuery ? 'SELECT COUNT()' : 'SELECT ' + String.join(selectFields, ', ');
            query += ' FROM ' + fromObject;

            if (!conditions.isEmpty()) {
                query += ' WHERE ' + String.join(conditions, ' AND ');
            }

            if (String.isNotBlank(orderByClause)) {
                query += ' ORDER BY ' + orderByClause;
            }

            if (limitSize != null) {
                query += ' LIMIT ' + limitSize;
                if (offsetSize != null) {
                    query += ' OFFSET ' + offsetSize;
                }
            }

            // Log the query
            Logger.info('Renewal Pipeline Query: ' + query);
            Logger.saveLog();

            return query;
        }
    }
}
