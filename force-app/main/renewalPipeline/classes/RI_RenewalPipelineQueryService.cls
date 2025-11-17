/**
 * @description       : Service class for renewal pipeline query operations
 * @author            : Kishan
 * @group             :
 * @last modified on  : 07-23-2025
 * @last modified by  : Sumee
 **/
public with sharing class RI_RenewalPipelineQueryService {
    private static final Date TODAY = Date.today();
    private static final Id USER_ID = UserInfo.getUserId();
    private static final String USER_PROFILE_NAME = RI_Utils.getUserProfileName();

    /**
     * @description Builds and executes a query for renewal pipeline data
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering and pagination
     * @return List<VRNA__Policy__c> List of filtered and ordered renewal policies
     */
    public static List<VRNA__Policy__c> queryRenewals(RI_RenewalPipelineExtractorDto params, String category) {
        QueryBuilder queryBuilder = new QueryBuilder();

        // Build base query
        queryBuilder.selectFields(RI_RenewalPipelineConstants.POLICY_QUERY_FIELDS)
            .fromObject('VRNA__Policy__c')
            .addBaseConditions()
            .addSearchFilter(params.searchTerm)
            .addCategoryFilter(category);

        // Add quick filters if present
        if (params.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters, category);
        }

        // Add new filters
        queryBuilder.addAllFilters(params);

        queryBuilder.addUserAccessFilter()
            .addOrderBy(
                RI_PipelineSortingUtils.buildOrderByClause(
                    params.sortBy,
                    params.sortDirection,
                    RI_PipelineSortingUtils.PipelineType.RENEWAL
                )
            )
            .addPagination(params.limitSize, params.offsetSize);

        // Execute query and return results
        String query = queryBuilder.build();
        List<VRNA__Policy__c> rawRenewals = Database.query(query);
        return rawRenewals;
    }

    /**
     * @description Counts renewal policies matching filter criteria
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering
     * @return Integer Count of matching renewal policies
     */
    public static Integer countRenewals(RI_RenewalPipelineExtractorDto params, String category) {
        QueryBuilder queryBuilder = new QueryBuilder();

        // Build count query
        queryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions()
            .addSearchFilter(params.searchTerm)
            .addCategoryFilter(category);

        // Add quick filters if present
        if (params.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters, category);
        }

        // Add new filters
        queryBuilder.addAllFilters(params);

        queryBuilder.addUserAccessFilter();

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
            // Determine if user has selected custom expiration date filters
            Boolean hasCustomExpirationDateFilter =
                String.isNotBlank(params?.expirationDateFromFilter) ||
                String.isNotBlank(params?.expirationDateToFilter);

            // Get basic counts
            Integer totalPolicies = getTotalPoliciesCount(params, hasCustomExpirationDateFilter);
            Integer renewedPolicies = getRenewedPoliciesCount(params, hasCustomExpirationDateFilter);

            // Calculate saved percentage
            Decimal savedPercentage = totalPolicies > 0 ? (renewedPolicies * 100.0 / totalPolicies).setScale(1) : 0;

            // Get expiring data
            Map<String, Object> expiringData = getExpiringData(params, hasCustomExpirationDateFilter, totalPolicies);

            // Get stage-based counts
            // Map<String, Integer> stageCounts = getStageCounts(params, hasCustomExpirationDateFilter);

            // Get static counts (not affected by quick filters)
            Map<String, Integer> staticCounts = getStaticCounts(params, hasCustomExpirationDateFilter);

            // Build final counter data
            counterData.put('savedPercentage', savedPercentage);
            counterData.put('totalPolicies', totalPolicies);
            counterData.put('renewedPolicies', renewedPolicies);
            counterData.put('expiringLobs', expiringData.get('expiringLobs'));
            counterData.put('expiringPremium', expiringData.get('expiringPremium'));
            // counterData.put('needsAttention', stageCounts.get('needsAttention'));
            // counterData.put('late', stageCounts.get('late'));
            counterData.put('renewed', staticCounts.get('renewed'));
            counterData.put('lost', staticCounts.get('lost'));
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
        totalQueryBuilder.selectCount().fromObject('VRNA__Policy__c').addBaseConditions().addCategoryFilter('all');

        // Add stage filter using constants for record type calculations
        Map<String, List<String>> hardcodedQuickFilters = new Map<String, List<String>>();
        hardcodedQuickFilters.put('Stage', RI_RenewalPipelineConstants.VALID_STATUSES);
        totalQueryBuilder.addQuickFilters(hardcodedQuickFilters, 'all');

        if (params != null) {
            totalQueryBuilder.addAllFilters(params);
        }

        totalQueryBuilder.addUserAccessFilter();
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
        renewedQueryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions()
            .addQuickFilters(null, 'all')
            .addCategoryFilter('all'); // Ensure superseded condition is added

        if (params != null) {
            renewedQueryBuilder.addAllFilters(params);
        }

        renewedQueryBuilder.addUserAccessFilter();
        renewedQueryBuilder.addCustomCondition('VRNA__Status__c = \'Renewal\'');
        String renewedQuery = renewedQueryBuilder.build();
        return Database.countQuery(renewedQuery);
    }

    /**
     * @description Gets expiring data (LOBs and premium)
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering
     * @param hasCustomExpirationDateFilter Boolean Whether custom expiration date filters are applied
     * @return Map<String, Object> Expiring data
     */
    private static Map<String, Object> getExpiringData(
        RI_RenewalPipelineExtractorDto params,
        Boolean hasCustomExpirationDateFilter,
        Integer totalPoliciesCount
    ) {
        Map<String, Object> expiringData = new Map<String, Object>();

        // Get expiring LOBs count - same as total policies count
        // Integer expiringLobs = getTotalPoliciesCount(params, hasCustomExpirationDateFilter);
        Integer expiringLobs = totalPoliciesCount;

        // Get expiring premium - sum of premium from total policies
        QueryBuilder expiringPremiumQueryBuilder = new QueryBuilder();
        expiringPremiumQueryBuilder.selectFields(
                'SUM(VRNA__Prior_Expired_Policy__r.VRNA__Initial_Premium_Amount__c) totalPremium'
            )
            .fromObject('VRNA__Policy__c')
            .addBaseConditions()
            .addCategoryFilter('all');

        // Add stage filter using constants for record type calculations
        Map<String, List<String>> hardcodedQuickFilters = new Map<String, List<String>>();
        hardcodedQuickFilters.put('Stage', RI_RenewalPipelineConstants.VALID_STATUSES);
        expiringPremiumQueryBuilder.addQuickFilters(hardcodedQuickFilters, 'all');

        if (params != null) {
            expiringPremiumQueryBuilder.addAllFilters(params);
        }

        expiringPremiumQueryBuilder.addUserAccessFilter();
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
     * @description Gets static counts (Renewed, Lost) - not affected by quick filters
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering
     * @param hasCustomExpirationDateFilter Boolean Whether custom expiration date filters are applied
     * @return Map<String, Integer> Static counts
     */
    private static Map<String, Integer> getStaticCounts(
        RI_RenewalPipelineExtractorDto params,
        Boolean hasCustomExpirationDateFilter
    ) {
        Map<String, Integer> staticCounts = new Map<String, Integer>();

        // Get static Renewed count
        QueryBuilder staticRenewedQueryBuilder = new QueryBuilder();
        staticRenewedQueryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions()
            .addQuickFilters(null, 'all')
            .addCategoryFilter('all'); // Ensure superseded condition is added

        if (params != null) {
            staticRenewedQueryBuilder.addAllFilters(params);
        }

        staticRenewedQueryBuilder.addUserAccessFilter();
        staticRenewedQueryBuilder.addCustomCondition('VRNA__Status__c = \'Renewal\'');
        String staticRenewedQuery = staticRenewedQueryBuilder.build();
        Integer staticRenewed = Database.countQuery(staticRenewedQuery);

        // Get static Lost count
        QueryBuilder staticLostQueryBuilder = new QueryBuilder();
        staticLostQueryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions()
            .addQuickFilters(null, 'all'); // Ensure superseded condition is added

        if (params != null) {
            staticLostQueryBuilder.addAllFilters(params);
        }

        staticLostQueryBuilder.addUserAccessFilter();
        staticLostQueryBuilder.addCustomCondition(
            '(VRNA__Status__c = \'Not Written (Not Sold)\' OR VRNA__Status__c = \'Flat Cancelled\')'
        );
        String staticLostQuery = staticLostQueryBuilder.build();
        Integer staticLost = Database.countQuery(staticLostQuery);

        staticCounts.put('renewed', staticRenewed);
        staticCounts.put('lost', staticLost);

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
            conditions.add('CCV_Policy__c = false');
            conditions.add('Policy_Follow_Up_Date__c != null');
            //conditions.add('VRNA__Prior_Expired_Policy__c != null');
            return this;
        }

        /**
         * @description Adds category filter to the SOQL query
         * @param category The category to filter by
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addCategoryFilter(String category) {
            if (category == null || category == 'all') {
                conditions.add('Policy_Follow_Up_Date__c != null');
            }
            if (category == 'dueToday') {
                conditions.add('Policy_Follow_Up_Date__c = TODAY');
            } else if (category == 'futureDue') {
                conditions.add('Policy_Follow_Up_Date__c > TODAY');
            } else if (category == 'overDue') {
                conditions.add('Policy_Follow_Up_Date__c < TODAY');
            } else if (category == 'renewed') {
                conditions.add('Policy_Follow_Up_Date__c != null');
                conditions.add('VRNA__Status__c = \'Renewal\'');
            }
            return this;
        }

        /**
         * @description Adds all filter conditions to the SOQL query
         * @param params RI_RenewalPipelineExtractorDto Parameters containing all filter values
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addAllFilters(RI_RenewalPipelineExtractorDto params) {
            List<String> filterConditions = RI_RenewalPipelineFilterBuilder.buildFilterConditions(params);
            conditions.addAll(filterConditions);
            return this;
        }

        /**
         * @description Adds quick filter conditions to the SOQL query
         * Always ensures the superseded condition is added (default or based on stage filters)
         * @param quickFilters Map of filter categories to selected values
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addQuickFilters(Map<String, List<String>> quickFilters, String category) {
            // Always ensure superseded condition is added
            List<String> stageFilters = quickFilters != null ? quickFilters.get('Stage') : null;
            // If the category is 'renewed', override stageFilters with only 'Renewed'
            if (category == 'renewed') {
                stageFilters = new List<String>{ 'Renewed' };
            }
            addSupersededCondition(stageFilters);

            // Add other filter conditions if quickFilters are provided
            if (quickFilters != null && !quickFilters.isEmpty()) {
                RI_RenewalPipelineQueryFilters.addStageFilters(stageFilters, conditions);
                RI_RenewalPipelineQueryFilters.addTagFilters(quickFilters.get('Tag'), conditions);
                RI_RenewalPipelineQueryFilters.addTierFilters(quickFilters.get('Tier'), conditions);
                RI_RenewalPipelineQueryFilters.addRiskFlagFilters(quickFilters.get('Risk Flag'), conditions);
                RI_RenewalPipelineQueryFilters.addExpirationDateFilters(
                    quickFilters.get('Expiration Date'),
                    conditions
                );
                RI_RenewalPipelineQueryFilters.addPaymodeFilters(quickFilters.get('Paymode'), conditions);
            }
            return this;
        }

        /**
         * @description Adds the superseded condition based on selected stage filters
         * For Non-Renewed stage, we need to show both superseded and non-superseded policies
         * For other stages, we only show non-superseded policies
         * If no stage filters are provided, defaults to showing only non-superseded policies
         * @param stageFilters List of selected stage filter values (can be null)
         * @return QueryBuilder for chaining
         */
        private QueryBuilder addSupersededCondition(List<String> stageFilters) {
            Boolean hasNonRenewed = stageFilters != null && stageFilters.contains('Non-Renewed');
            if (hasNonRenewed) {
                // For Non-Renewed (alone or with other stages), show both superseded and non-superseded
                conditions.add('(VRNA__Superseded_By__c = null OR VRNA__Status__c = \'Non-Renewed\')');
            } else {
                // For other stages or no stage filters, only show non-superseded policies
                conditions.add('VRNA__Superseded_By__c = null');
            }
            return this;
        }

        /**
         * @description Adds user access filter conditions to the SOQL query
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addUserAccessFilter() {
            if (!hasAllDataAccess()) {
                conditions.add(
                    '(OwnerId = \'' +
                        USER_ID +
                        '\' OR VRNA__Account_Manager__c = \'' +
                        USER_ID +
                        '\' OR Customer_Service_Representative__c = \'' +
                        USER_ID +
                        '\' OR VRNA__Primary_Producer__c = \'' +
                        USER_ID +
                        '\')'
                );
            }
            return this;
        }

        /**
         * @description Checks if the current user has all data access via custom permission or admin profiles
         * @return Boolean true if user has unrestricted access, false otherwise
         */
        private Boolean hasAllDataAccess() {
            // Check for custom permission first (this is safe for all users)
            if (FeatureManagement.checkPermission('RNG_Pipeline_All_Data_Access')) {
                return true;
            }
            return false;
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

            return query;
        }
    }
}
