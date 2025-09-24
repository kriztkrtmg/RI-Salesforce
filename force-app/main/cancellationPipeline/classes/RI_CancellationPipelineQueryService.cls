/**
 * @description       : Service class for cancellation pipeline query operations
 * @author            : Sankalpa KC
 * @group             : Cancellation Pipeline
 * @last modified on  : 08-07-2025
 * @last modified by  : Sumee
 **/
public with sharing class RI_CancellationPipelineQueryService {
    private static final Id USER_ID = UserInfo.getUserId();
    private static final String USER_PROFILE_NAME = RI_Utils.getUserProfileName();

    /**
     * @description Builds and executes a query for cancellation pipeline data
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering and pagination
     * @return List<VRNA__Policy__c> List of filtered and ordered policies
     */
    public static List<VRNA__Policy__c> queryPolicies(RI_CancellationPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();

        // Build base query
        queryBuilder.selectFields(RI_CancellationPipelineConstants.POLICY_QUERY_FIELDS)
            .fromObject('VRNA__Policy__c')
            .addBaseConditions()
            .addSearchFilter(params.searchTerm);

        // Add quick filters if present
        if (params.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        queryBuilder.addUserAccessFilter()
            .addOrderBy(
                RI_PipelineSortingUtils.buildOrderByClause(
                    params.sortBy,
                    params.sortDirection,
                    RI_PipelineSortingUtils.PipelineType.CANCELLATION
                )
            )
            .addPagination(params.limitSize, params.offsetSize);

        // Execute query and return results
        String query = queryBuilder.build();
        List<VRNA__Policy__c> rawPolicies = Database.query(query);
        return rawPolicies;
    }

    /**
     * @description Counts policies matching filter criteria
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
     * @return Integer Count of matching policies
     */
    public static Integer countPolicies(RI_CancellationPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();

        // Build count query
        queryBuilder.selectCount().fromObject('VRNA__Policy__c').addBaseConditions().addSearchFilter(params.searchTerm);

        // Add quick filters if present
        if (params.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        queryBuilder.addUserAccessFilter();

        String query = queryBuilder.build();
        return Database.countQuery(query);
    }

    /**
     * @description Retrieves cancellation pipeline counter data including saved percentage, policy counts, and premium totals
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering (optional)
     * @return Map<String, Object> Contains counter data for the cancellation pipeline
     */
    public static Map<String, Object> getCancellationPipelineCounterData(RI_CancellationPipelineExtractorDto params) {
        Map<String, Object> counterData = new Map<String, Object>();

        try {
            // Get basic counts
            Integer savedPolicies = getSavedPoliciesCount(params);
            Integer pendingCancellationPolicies = getPendingCancellationPoliciesCount(params);
            Integer lostPolicies = getLostPoliciesCount(params);
            Integer totalPoliciesInPipeline = getTotalPoliciesInPipelineCount(params);

            // Calculate saved percentage using total policies in pipeline
            Decimal savedPercentage = totalPoliciesInPipeline > 0
                ? (savedPolicies * 100.0 / totalPoliciesInPipeline).setScale(1)
                : 0;

            // Get premium totals
            Map<String, Object> premiumData = getPremiumData(params);

            // Build final counter data
            counterData.put('savedPercentage', savedPercentage);
            counterData.put('savedPolicyCount', savedPolicies);
            counterData.put('savedPremiumTotal', premiumData.get('savedPremiumTotal'));
            counterData.put('pendingCancellationPolicyCount', pendingCancellationPolicies);
            counterData.put('pendingCancellationPremiumTotal', premiumData.get('pendingCancellationPremiumTotal'));
            counterData.put('lostPolicyCount', lostPolicies);
            counterData.put('lostPremiumTotal', premiumData.get('lostPremiumTotal'));
        } catch (Exception e) {
            // Return default values on error
            counterData = getDefaultCounterData();
        }

        return counterData;
    }

    /**
     * @description Gets saved policies count
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
     * @return Integer Saved policies count
     */
    private static Integer getSavedPoliciesCount(RI_CancellationPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();

        // Build count query for saved policies
        queryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions()
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        queryBuilder.addUserAccessFilter();

        // Add saved tag filter
        queryBuilder.conditions.add('Cancellation_Tag__c = \'Saved\'');

        String query = queryBuilder.build();
        return Database.countQuery(query);
    }

    /**
     * @description Gets pending cancellation policies count
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
     * @return Integer Pending cancellation policies count
     */
    private static Integer getPendingCancellationPoliciesCount(RI_CancellationPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();

        // Build count query for pending cancellation policies
        queryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions()
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        queryBuilder.addUserAccessFilter();

        // Add pending cancellation status filter
        queryBuilder.conditions.add('VRNA__Status__c = \'Pending Cancellation\'');

        String query = queryBuilder.build();
        return Database.countQuery(query);
    }

    /**
     * @description Gets lost policies count
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
     * @return Integer Lost policies count
     */
    private static Integer getLostPoliciesCount(RI_CancellationPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();

        // Build count query for lost policies
        queryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions()
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        queryBuilder.addUserAccessFilter();

        // Add lost tag filter
        queryBuilder.conditions.add('Cancellation_Tag__c = \'Lost\'');

        String query = queryBuilder.build();
        return Database.countQuery(query);
    }

    /**
     * @description Gets total policies count in the cancellation pipeline (all policies that meet base conditions)
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
     * @return Integer Total policies count in pipeline
     */
    private static Integer getTotalPoliciesInPipelineCount(RI_CancellationPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();

        // Build count query for all policies in pipeline
        queryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions()
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);
        queryBuilder.addUserAccessFilter();
        queryBuilder.conditions.add('Cancellation_Tag__c IN (\'Not Started\', \'In Progress\', \'Saved\', \'Lost\')');

        String query = queryBuilder.build();
        return Database.countQuery(query);
    }

    /**
     * @description Gets premium data for saved and lost policies
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
     * @return Map<String, Object> Premium data including saved and lost premium totals
     */
    private static Map<String, Object> getPremiumData(RI_CancellationPipelineExtractorDto params) {
        Map<String, Object> premiumData = new Map<String, Object>();

        // Get premium totals for each category
        Decimal savedPremiumTotal = getSavedPremiumTotal(params);
        Decimal lostPremiumTotal = getLostPremiumTotal(params);
        Decimal pendingPremiumTotal = getPendingCancellationPremiumTotal(params);

        premiumData.put('savedPremiumTotal', savedPremiumTotal);
        premiumData.put('lostPremiumTotal', lostPremiumTotal);
        premiumData.put('pendingCancellationPremiumTotal', pendingPremiumTotal);

        return premiumData;
    }

    /**
     * @description Gets saved premium total
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
     * @return Decimal Saved premium total
     */
    private static Decimal getSavedPremiumTotal(RI_CancellationPipelineExtractorDto params) {
        Decimal totalSavedPremium = 0;

        // Query 1: Sum premiums for policies with superseding policies (New/Renewal status)
        QueryBuilder supersedingQueryBuilder = new QueryBuilder();
        supersedingQueryBuilder.selectFields('SUM(VRNA__Superseded_By__r.VRNA__Initial_Premium_Amount__c) totalPremium')
            .fromObject('VRNA__Policy__c')
            .addBaseConditions()
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            supersedingQueryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        supersedingQueryBuilder.addAllFilters(params);

        supersedingQueryBuilder.addUserAccessFilter();

        // Add saved tag filter and superseding policy conditions
        supersedingQueryBuilder.conditions.add('Cancellation_Tag__c = \'Saved\'');
        supersedingQueryBuilder.conditions.add('VRNA__Superseded_By__c != null');
        supersedingQueryBuilder.conditions.add(
            '(VRNA__Superseded_By__r.VRNA__Status__c = \'New\' OR VRNA__Superseded_By__r.VRNA__Status__c = \'Renewal\')'
        );
        supersedingQueryBuilder.conditions.add('VRNA__Superseded_By__r.VRNA__Initial_Premium_Amount__c != null');

        String supersedingQuery = supersedingQueryBuilder.build();
        AggregateResult supersedingResult = Database.query(supersedingQuery);
        Decimal supersedingPremium = (Decimal) supersedingResult.get('totalPremium') ?? 0;

        // Query 2: Sum premiums for policies without superseding policies (Reinstatement)
        QueryBuilder reinstatementQueryBuilder = new QueryBuilder();
        reinstatementQueryBuilder.selectFields('SUM(VRNA__Initial_Premium_Amount__c) totalPremium')
            .fromObject('VRNA__Policy__c')
            .addBaseConditions()
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            reinstatementQueryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        reinstatementQueryBuilder.addAllFilters(params);

        reinstatementQueryBuilder.addUserAccessFilter();

        // Add saved tag filter and reinstatement conditions
        reinstatementQueryBuilder.conditions.add('Cancellation_Tag__c = \'Saved\'');
        reinstatementQueryBuilder.conditions.add(
            '(VRNA__Superseded_By__c = null OR VRNA__Superseded_By__r.VRNA__Status__c NOT IN (\'New\', \'Renewal\'))'
        );
        reinstatementQueryBuilder.conditions.add('VRNA__Initial_Premium_Amount__c != null');

        String reinstatementQuery = reinstatementQueryBuilder.build();
        AggregateResult reinstatementResult = Database.query(reinstatementQuery);
        Decimal reinstatementPremium = (Decimal) reinstatementResult.get('totalPremium') ?? 0;

        // Combine both premiums
        totalSavedPremium = supersedingPremium + reinstatementPremium;

        return totalSavedPremium;
    }

    /**
     * @description Gets lost premium total
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
     * @return Decimal Lost premium total
     */
    private static Decimal getLostPremiumTotal(RI_CancellationPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();
        queryBuilder.selectFields('SUM(VRNA__Initial_Premium_Amount__c) totalPremium')
            .fromObject('VRNA__Policy__c')
            .addBaseConditions()
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        queryBuilder.addUserAccessFilter();

        // Add lost tag and non-null premium filters
        queryBuilder.conditions.add('Cancellation_Tag__c = \'Lost\'');
        queryBuilder.conditions.add('VRNA__Initial_Premium_Amount__c != null');

        String query = queryBuilder.build();
        AggregateResult result = Database.query(query);
        return (Decimal) result.get('totalPremium') != null ? (Decimal) result.get('totalPremium') : 0;
    }

    /**
     * @description Gets pending cancellation premium total
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
     * @return Decimal Pending cancellation premium total
     */
    private static Decimal getPendingCancellationPremiumTotal(RI_CancellationPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();
        queryBuilder.selectFields('SUM(VRNA__Initial_Premium_Amount__c) totalPremium')
            .fromObject('VRNA__Policy__c')
            .addBaseConditions()
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        queryBuilder.addUserAccessFilter();

        // Add pending cancellation status and non-null premium filters
        queryBuilder.conditions.add('VRNA__Status__c = \'Pending Cancellation\'');
        queryBuilder.conditions.add('VRNA__Initial_Premium_Amount__c != null');

        String query = queryBuilder.build();
        AggregateResult result = Database.query(query);
        return (Decimal) result.get('totalPremium') != null ? (Decimal) result.get('totalPremium') : 0;
    }

    /**
     * @description Returns default counter data when errors occur
     * @return Map<String, Object> Default counter data
     */
    private static Map<String, Object> getDefaultCounterData() {
        Map<String, Object> defaultData = new Map<String, Object>();
        defaultData.put('savedPercentage', 0);
        defaultData.put('savedPolicyCount', 0);
        defaultData.put('savedPremiumTotal', 0);
        defaultData.put('pendingCancellationPolicyCount', 0);
        defaultData.put('pendingCancellationPremiumTotal', 0);
        defaultData.put('lostPolicyCount', 0);
        defaultData.put('lostPremiumTotal', 0);
        return defaultData;
    }

    /**
     * @description Inner QueryBuilder class to construct SOQL queries
     */
    private class QueryBuilder {
        private String selectClause = '';
        private String fromClause = '';
        private List<String> conditions = new List<String>();
        private String orderByClause = '';
        private String limitClause = '';

        /**
         * @description Sets the SELECT clause for the query
         * @param fields String of comma-separated field names to select
         * @return QueryBuilder This instance for method chaining
         */
        public QueryBuilder selectFields(String fields) {
            this.selectClause = 'SELECT ' + fields;
            return this;
        }

        /**
         * @description Sets the SELECT clause to COUNT() for counting records
         * @return QueryBuilder This instance for method chaining
         */
        public QueryBuilder selectCount() {
            this.selectClause = 'SELECT COUNT()';
            return this;
        }

        /**
         * @description Sets the FROM clause for the query
         * @param objectName String name of the Salesforce object to query
         * @return QueryBuilder This instance for method chaining
         */
        public QueryBuilder fromObject(String objectName) {
            this.fromClause = 'FROM ' + objectName;
            return this;
        }

        /**
         * @description Adds base filter conditions for cancellation pipeline policies
         * @return QueryBuilder This instance for method chaining
         */
        public QueryBuilder addBaseConditions() {
            List<String> recordTypes = RI_CancellationPipelineConstants.VALID_RECORD_TYPES;
            conditions.add('RecordType.DeveloperName IN (\'' + String.join(recordTypes, '\',\'') + '\')');
            conditions.add('CCV_Policy__c = false');
            conditions.add('Cancellation_Tag__c != null');
            return this;
        }

        /**
         * @description Adds search filter conditions based on the provided search term
         * @param searchTerm String search term to filter policies
         * @return QueryBuilder This instance for method chaining
         */
        public QueryBuilder addSearchFilter(String searchTerm) {
            if (String.isNotBlank(searchTerm)) {
                String searchCondition = RI_CancellationPipelineUtils.buildSearchConditions(searchTerm);
                if (String.isNotBlank(searchCondition)) {
                    conditions.add(searchCondition.removeStart(' AND '));
                }
            }
            return this;
        }

        /**
         * @description Adds quick filter conditions based on the provided filter map
         * @param quickFilters Map of filter type to list of filter values
         * @return QueryBuilder This instance for method chaining
         */
        public QueryBuilder addQuickFilters(Map<String, List<String>> quickFilters) {
            for (String filterType : quickFilters.keySet()) {
                List<String> filterValues = quickFilters.get(filterType);
                if (filterValues != null && !filterValues.isEmpty()) {
                    switch on filterType.toLowerCase() {
                        when 'type' {
                            RI_CancellationPipelineQueryFilters.addTypeFilters(filterValues, conditions);
                        }
                        when 'tag' {
                            RI_CancellationPipelineQueryFilters.addTagFilters(filterValues, conditions);
                        }
                        when 'client tier' {
                            if (
                                filterValues.contains('Direct') ||
                                filterValues.contains('Agency Billed') ||
                                filterValues.contains('Broker')
                            ) {
                                RI_CancellationPipelineQueryFilters.addBillingTypeFilters(filterValues, conditions);
                            } else {
                                RI_CancellationPipelineQueryFilters.addClientTierFilters(filterValues, conditions);
                            }
                        }
                        when 'billing type' {
                            RI_CancellationPipelineQueryFilters.addBillingTypeFilters(filterValues, conditions);
                        }
                        when 'cancellation date' {
                            RI_CancellationPipelineQueryFilters.addCancellationDateFilters(filterValues, conditions);
                        }
                        when 'term' {
                            RI_CancellationPipelineQueryFilters.addTermFilters(filterValues, conditions);
                        }
                        when 'paymode' {
                            RI_CancellationPipelineQueryFilters.addPaymodeFilters(filterValues, conditions);
                        }
                    }
                }
            }
            return this;
        }

        /**
         * @description Adds all filter conditions from the provided parameters using FilterBuilder
         * @param params RI_CancellationPipelineExtractorDto containing filter parameters
         * @return QueryBuilder This instance for method chaining
         */
        public QueryBuilder addAllFilters(RI_CancellationPipelineExtractorDto params) {
            // Add filter conditions from FilterBuilder
            List<String> filterConditions = RI_CancellationPipelineFilterBuilder.buildFilterConditions(params);
            conditions.addAll(filterConditions);

            return this;
        }

        /**
         * @description Adds user access filter to restrict data based on user permissions
         * @return QueryBuilder This instance for method chaining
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
         * @description Sets the ORDER BY clause for the query
         * @param orderBy String containing the order by clause
         * @return QueryBuilder This instance for method chaining
         */
        public QueryBuilder addOrderBy(String orderBy) {
            this.orderByClause = 'ORDER BY ' + orderBy;
            return this;
        }

        /**
         * @description Sets the LIMIT and OFFSET clauses for pagination
         * @param limitSize Integer maximum number of records to return
         * @param offsetSize Integer number of records to skip
         * @return QueryBuilder This instance for method chaining
         */
        public QueryBuilder addPagination(Integer limitSize, Integer offsetSize) {
            Integer limitValue = limitSize != null ? limitSize : 25;
            Integer offsetValue = offsetSize != null ? offsetSize : 0;
            this.limitClause = 'LIMIT ' + limitValue + ' OFFSET ' + offsetValue;
            return this;
        }

        /**
         * @description Builds and returns the complete SOQL query string
         * @return String Complete SOQL query with all clauses
         */
        public String build() {
            String query = selectClause + ' ' + fromClause;

            if (!conditions.isEmpty()) {
                // Use intelligent filter combination instead of simple AND joining
                String whereClause = RI_CancellationPipelineFilterCombiner.combineConditions(conditions);
                if (String.isNotBlank(whereClause)) {
                    query += ' WHERE ' + whereClause;
                }
            }

            if (String.isNotBlank(orderByClause)) {
                query += ' ' + orderByClause;
            }

            if (String.isNotBlank(limitClause)) {
                query += ' ' + limitClause;
            }

            return query;
        }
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
