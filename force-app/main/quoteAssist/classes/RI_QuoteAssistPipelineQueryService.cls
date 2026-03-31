/**
 * @description       : Service class for quote assist pipeline query operations
 * @author            : Claude
 * @group             : Quote Assist Pipeline
 * @last modified on  : 03-18-2026
 * @last modified by  : Claude
 **/
@SuppressWarnings('PMD.CognitiveComplexity, PMD.CyclomaticComplexity')
public with sharing class RI_QuoteAssistPipelineQueryService {
    /**
     * @description Builds and executes a query for quote assist pipeline data
     *
     * Query Process:
     * 1. Applies base conditions (status not in completed)
     * 2. Adds search filters (if provided)
     * 3. Adds quick filters (if provided)
     * 4. Adds advanced filters (if provided)
     * 5. Applies sorting (default: Turnaround_Date__c ASC)
     * 6. Applies pagination (limit/offset)
     *
     * @param params RI_QuoteAssistPipelineExtractorDto Parameters for filtering and pagination
     * @return List<Quote_Assist__c> List of filtered and ordered quote assist records
     */
    public static List<Quote_Assist__c> queryQuoteAssists(RI_QuoteAssistPipelineExtractorDto params) {
        validateReadAccess();
        QueryBuilder queryBuilder = new QueryBuilder();

        // Build base query
        queryBuilder.selectFields(RI_QuoteAssistPipelineConstants.QUERY_FIELDS)
            .fromObject('Quote_Assist__c')
            .addSearchFilter(params.searchTerm);

        // Add quick filters if present
        if (params.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        // Sorting Logic
        // Default (no sort field): Unclaimed first (OwnerId = Queue), then Claimed (OwnerId != Queue),
        // then by CreatedDate DESC (newest first)
        // User Override: When user clicks any column header, sort by that field
        Boolean useDefaultClaimSort = (params.sortBy == null);
        String orderByClause;

        if (useDefaultClaimSort) {
            // Default sort: CreatedDate DESC, then re-order in Apex to put unclaimed first
            orderByClause = 'CreatedDate DESC';
        } else {
            String validatedField = validateSortField(params.sortBy);
            String validatedDirection = validateSortDirection(params.sortDirection);
            orderByClause = validatedField + ' ' + validatedDirection + ' NULLS LAST';

            // Add secondary sort by CreatedDate if not already sorting by it
            if (validatedField != 'CreatedDate') {
                orderByClause += ', CreatedDate DESC';
            }
        }

        queryBuilder.addOrderBy(orderByClause).addPagination(params.limitSize, params.offsetSize);

        // Execute query with FLS enforcement
        String query = queryBuilder.build();
        List<Quote_Assist__c> rawRecords = Security.stripInaccessible(AccessType.READABLE, Database.query(query))
            .getRecords();

        // Apply default claim-status sort in Apex (unclaimed first, then claimed)
        if (useDefaultClaimSort) {
            rawRecords = sortUnclaimedFirst(rawRecords);
        }

        return rawRecords;
    }

    /**
     * @description Counts quote assist records matching filter criteria
     * @param params RI_QuoteAssistPipelineExtractorDto Parameters for filtering
     * @return Integer Count of matching records
     */
    public static Integer countQuoteAssists(RI_QuoteAssistPipelineExtractorDto params) {
        validateReadAccess();
        QueryBuilder queryBuilder = new QueryBuilder();

        // Build count query
        queryBuilder.selectCount().fromObject('Quote_Assist__c').addSearchFilter(params.searchTerm);

        // Add quick filters if present
        if (params.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        String query = queryBuilder.build();
        return Database.countQuery(query);
    }

    /**
     * @description Retrieves quote assist pipeline counter data including totals, past due, unclaimed, and bound premium
     * @param params RI_QuoteAssistPipelineExtractorDto Parameters for filtering (optional)
     * @return Map<String, Object> Contains counter data for the quote assist pipeline
     */
    public static Map<String, Object> getCounterData(RI_QuoteAssistPipelineExtractorDto params) {
        validateReadAccess();
        Map<String, Object> counterData = new Map<String, Object>();

        try {
            // Get total quote requests count
            Integer totalQuoteRequests = getTotalQuoteRequestsCount(params);

            // Get past due date count
            Integer pastDueDateCount = getPastDueDateCount(params);

            // Get unclaimed count
            Integer unclaimedCount = getUnclaimedCount(params);

            // Get bound premium total
            Decimal boundPremium = getBoundPremiumTotal(params);

            // Build final counter data
            counterData.put('totalQuoteRequests', totalQuoteRequests);
            counterData.put('pastDueDateCount', pastDueDateCount);
            counterData.put('unclaimedCount', unclaimedCount);
            counterData.put('boundPremium', boundPremium);
        } catch (Exception e) {
            Logger.error('Error loading pipeline counter data: ' + e.getMessage(), e);
            Logger.saveLog();
            counterData = getDefaultCounterData();
        }

        return counterData;
    }

    /**
     * @description Gets total count of quote requests not in completed statuses
     * @param params RI_QuoteAssistPipelineExtractorDto Parameters for filtering
     * @return Integer Total quote requests count
     */
    private static Integer getTotalQuoteRequestsCount(RI_QuoteAssistPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();

        queryBuilder.selectCount().fromObject('Quote_Assist__c').addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        String query = queryBuilder.build();
        return Database.countQuery(query);
    }

    /**
     * @description Gets count of quote assists past their due date
     * @param params RI_QuoteAssistPipelineExtractorDto Parameters for filtering
     * @return Integer Past due date count
     */
    private static Integer getPastDueDateCount(RI_QuoteAssistPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();

        queryBuilder.selectCount().fromObject('Quote_Assist__c').addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        // Add past due date condition
        queryBuilder.conditions.add('Turnaround_Date__c < TODAY');

        String query = queryBuilder.build();
        return Database.countQuery(query);
    }

    /**
     * @description Gets count of unclaimed quote assists (owned by the Queue)
     * @param params RI_QuoteAssistPipelineExtractorDto Parameters for filtering
     * @return Integer Unclaimed count
     */
    private static Integer getUnclaimedCount(RI_QuoteAssistPipelineExtractorDto params) {
        Id queueId = RI_QuoteAssistPipelineConstants.getQuoteAssistQueueId();
        if (queueId == null) {
            return 0;
        }

        QueryBuilder queryBuilder = new QueryBuilder();

        queryBuilder.selectCount().fromObject('Quote_Assist__c').addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        // Add unclaimed condition (owned by queue)
        queryBuilder.conditions.add('OwnerId = \'' + String.escapeSingleQuotes(String.valueOf(queueId)) + '\'');

        String query = queryBuilder.build();
        return Database.countQuery(query);
    }

    /**
     * @description Gets sum of bound premium (Policy__r.VRNA__Target_Premium__c) for matching records
     * @param params RI_QuoteAssistPipelineExtractorDto Parameters for filtering
     * @return Decimal Bound premium total
     */
    private static Decimal getBoundPremiumTotal(RI_QuoteAssistPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();
        queryBuilder.selectFields('SUM(Policy__r.VRNA__Initial_Premium_Amount__c) totalPremium')
            .fromObject('Quote_Assist__c')
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        // Only consider Written (Sold) policies with status 'New'
        queryBuilder.conditions.add('Policy__r.VRNA__Status__c = \'New\'');
        queryBuilder.conditions.add('Policy__r.VRNA__Initial_Premium_Amount__c != null');

        String query = queryBuilder.build();
        List<AggregateResult> results = Database.query(query);
        Object val = results.isEmpty() ? null : results[0].get('totalPremium');
        return val != null ? (Decimal) val : 0;
    }

    /**
     * @description Validates that the current user has read access to Quote_Assist__c
     * @throws AuraHandledException if the user lacks CRUD access
     */
    private static void validateReadAccess() {
        if (!Schema.sObjectType.Quote_Assist__c.isAccessible()) {
            RI_ExceptionUtils.throwAuraHandledException(RI_QuoteAssistPipelineConstants.ERROR_QUOTE_ASSIST_ACCESS);
        }
    }

    /**
     * @description Sorts records so unclaimed (queue-owned) appear first, preserving CreatedDate DESC within each group
     * @param records List of Quote_Assist__c records pre-sorted by CreatedDate DESC
     * @return List<Quote_Assist__c> Re-ordered list with unclaimed records first
     */
    private static List<Quote_Assist__c> sortUnclaimedFirst(List<Quote_Assist__c> records) {
        Id queueId = RI_QuoteAssistPipelineConstants.getQuoteAssistQueueId();
        if (queueId == null) {
            return records;
        }

        List<Quote_Assist__c> unclaimed = new List<Quote_Assist__c>();
        List<Quote_Assist__c> claimed = new List<Quote_Assist__c>();

        for (Quote_Assist__c record : records) {
            if (record.OwnerId == queueId) {
                unclaimed.add(record);
            } else {
                claimed.add(record);
            }
        }

        unclaimed.addAll(claimed);
        return unclaimed;
    }

    /**
     * @description Returns default counter data when errors occur
     * @return Map<String, Object> Default counter data
     */
    private static Map<String, Object> getDefaultCounterData() {
        Map<String, Object> defaultData = new Map<String, Object>();
        defaultData.put('totalQuoteRequests', 0);
        defaultData.put('pastDueDateCount', 0);
        defaultData.put('unclaimedCount', 0);
        defaultData.put('boundPremium', 0);
        return defaultData;
    }

    /**
     * @description Allowed sort fields for quote assist pipeline to prevent SOQL injection
     */
    private static final Set<String> ALLOWED_SORT_FIELDS = new Set<String>{
        'Name',
        'Quote_Assist_Type__c',
        'Turnaround_Date__c',
        'CreatedDate',
        'Owner.Name',
        'Quote_Assist_Requested_By__r.Name',
        'Policy__r.Name',
        'Policy__r.VRNA__Policy_Type__c',
        'Policy__r.VRNA__Status__c',
        'Policy__r.VRNA__Account__r.Name',
        'Policy__r.VRNA__Department__c',
        'Policy__r.VRNA__Target_Premium__c'
    };

    /**
     * @description Validates and sanitizes the sort field to prevent SOQL injection
     * @param sortField String containing the field to validate
     * @return String Validated and sanitized field name
     */
    private static String validateSortField(String sortField) {
        if (String.isBlank(sortField) || !ALLOWED_SORT_FIELDS.contains(sortField)) {
            return 'Turnaround_Date__c';
        }
        return sortField;
    }

    /**
     * @description Validates and sanitizes the sort direction
     * @param sortDirection String containing the sort direction
     * @return String Validated sort direction ('ASC' or 'DESC')
     */
    private static String validateSortDirection(String sortDirection) {
        if (String.isBlank(sortDirection)) {
            return 'ASC';
        }
        return (sortDirection.toUpperCase() == 'DESC') ? 'DESC' : 'ASC';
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
         * @description Initializes QueryBuilder with base condition to only include active QA records
         */
        public QueryBuilder() {
            conditions.add('Policy__r.On_Quote_Assist__c = TRUE');
        }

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
         * @description Adds search filter conditions based on the provided search term
         * @param searchTerm String search term to filter records
         * @return QueryBuilder This instance for method chaining
         */
        public QueryBuilder addSearchFilter(String searchTerm) {
            if (String.isNotBlank(searchTerm)) {
                String searchCondition = RI_QuoteAssistPipelineUtils.buildSearchConditions(searchTerm);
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
            Id queueId = RI_QuoteAssistPipelineConstants.getQuoteAssistQueueId();

            for (String filterType : quickFilters.keySet()) {
                List<String> filterValues = quickFilters.get(filterType);
                if (filterValues != null && !filterValues.isEmpty()) {
                    switch on filterType.toLowerCase() {
                        when 'claim status' {
                            addClaimStatusFilter(filterValues, queueId);
                        }
                        when 'due bucket' {
                            addDueBucketFilter(filterValues);
                        }
                        when 'policy status' {
                            addPolicyStatusFilter(filterValues);
                        }
                        when 'support types' {
                            addSupportTypesFilter(filterValues);
                        }
                        when 'department' {
                            addDepartmentFilter(filterValues);
                        }
                        when 'risk state' {
                            addRiskStateFilter(filterValues);
                        }
                    }
                }
            }
            return this;
        }

        /**
         * @description Adds claim status quick filter condition
         * @param filterValues List of claim status filter values (Unclaimed, Claimed)
         * @param queueId Id of the Quote Assist Queue
         */
        private void addClaimStatusFilter(List<String> filterValues, Id queueId) {
            if (queueId == null) {
                return;
            }

            List<String> claimConditions = new List<String>();
            for (String value : filterValues) {
                if (value == 'Unclaimed') {
                    claimConditions.add('OwnerId = \'' + String.escapeSingleQuotes(String.valueOf(queueId)) + '\'');
                } else if (value == 'Claimed') {
                    claimConditions.add('OwnerId != \'' + String.escapeSingleQuotes(String.valueOf(queueId)) + '\'');
                }
            }

            if (!claimConditions.isEmpty()) {
                if (claimConditions.size() > 1) {
                    // Both Claimed and Unclaimed selected - no filtering needed
                    return;
                }
                conditions.add(claimConditions[0]);
            }
        }

        /**
         * @description Adds due bucket quick filter condition
         * @param filterValues List of due bucket filter values (Due Today, Overdue, Future Due)
         */
        private void addDueBucketFilter(List<String> filterValues) {
            List<String> dueBucketConditions = new List<String>();
            for (String value : filterValues) {
                if (value == 'Due Today') {
                    dueBucketConditions.add('Turnaround_Date__c = TODAY');
                } else if (value == 'Overdue') {
                    dueBucketConditions.add('Turnaround_Date__c < TODAY');
                } else if (value == 'Future Due') {
                    dueBucketConditions.add('Turnaround_Date__c > TODAY');
                }
            }

            if (!dueBucketConditions.isEmpty()) {
                if (dueBucketConditions.size() == 1) {
                    conditions.add(dueBucketConditions[0]);
                } else {
                    conditions.add('(' + String.join(dueBucketConditions, ' OR ') + ')');
                }
            }
        }

        /**
         * @description Adds policy status quick filter condition
         * @param filterValues List of policy status filter values
         */
        private void addPolicyStatusFilter(List<String> filterValues) {
            List<String> escapedValues = new List<String>();
            for (String value : filterValues) {
                escapedValues.add(String.escapeSingleQuotes(value));
            }
            conditions.add('Policy__r.VRNA__Status__c IN (\'' + String.join(escapedValues, '\',\'') + '\')');
        }

        /**
         * @description Adds support types quick filter condition
         * @param filterValues List of support type filter values
         */
        private void addSupportTypesFilter(List<String> filterValues) {
            List<String> escapedValues = new List<String>();
            for (String value : filterValues) {
                escapedValues.add(String.escapeSingleQuotes(value));
            }
            conditions.add('Quote_Assist_Type__c IN (\'' + String.join(escapedValues, '\',\'') + '\')');
        }

        /**
         * @description Adds risk state quick filter condition
         * @param filterValues List of state code filter values (e.g. 'GA', 'FL')
         */
        private void addRiskStateFilter(List<String> filterValues) {
            List<String> escapedValues = new List<String>();
            for (String value : filterValues) {
                escapedValues.add(String.escapeSingleQuotes(value));
            }
            conditions.add(
                'Policy__r.VRNA__Policy_Issuing_State_picklist__c IN (\'' + String.join(escapedValues, '\',\'') + '\')'
            );
        }

        /**
         * @description Adds department quick filter condition
         * @param filterValues List of department filter values
         */
        private void addDepartmentFilter(List<String> filterValues) {
            List<String> escapedValues = new List<String>();
            for (String value : filterValues) {
                escapedValues.add(String.escapeSingleQuotes(value));
            }
            conditions.add('Policy__r.VRNA__Department__c IN (\'' + String.join(escapedValues, '\',\'') + '\')');
        }

        /**
         * @description Adds all filter conditions from the provided parameters using FilterBuilder
         * @param params RI_QuoteAssistPipelineExtractorDto containing filter parameters
         * @return QueryBuilder This instance for method chaining
         */
        public QueryBuilder addAllFilters(RI_QuoteAssistPipelineExtractorDto params) {
            // Add filter conditions from FilterBuilder
            List<String> filterConditions = RI_QuoteAssistPipelineFilterBuilder.buildFilterConditions(params);
            conditions.addAll(filterConditions);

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
                query += ' WHERE ' + String.join(conditions, ' AND ');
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
}
