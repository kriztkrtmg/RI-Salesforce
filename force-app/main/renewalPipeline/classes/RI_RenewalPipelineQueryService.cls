/**
 * @description       : Service class for renewal pipeline query operations
 * @author            : Kishan
 * @group             :
 * @last modified on  : 06-17-2025
 * @last modified by  : Kishan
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
    public static List<VRNA__Policy__c> queryRenewals(RI_RenewalPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();

        // Determine if user has selected custom expiration date filters
        Boolean hasCustomExpirationDateFilter =
            String.isNotBlank(params.expirationDateFromFilter) || String.isNotBlank(params.expirationDateToFilter);

        // Build base query
        queryBuilder.selectFields(RI_RenewalPipelineConstants.POLICY_QUERY_FIELDS)
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(!hasCustomExpirationDateFilter)
            .addSearchFilter(params.searchTerm);

        // Add quick filters if present
        if (params.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add new filters
        queryBuilder.addAllFilters(params);

        queryBuilder.addUserAccessFilter()
            .addOrderBy('VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c ASC')
            .addPagination(params.limitSize, params.offsetSize);

        // Execute query and return results
        String query = queryBuilder.build();
        System.debug('Finalquery: ' + query);
        List<VRNA__Policy__c> rawRenewals = Database.query(query);
        return rawRenewals;
    }

    /**
     * @description Counts renewal policies matching filter criteria
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering
     * @return Integer Count of matching renewal policies
     */
    public static Integer countRenewals(RI_RenewalPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();

        // Determine if user has selected custom expiration date filters
        Boolean hasCustomExpirationDateFilter =
            String.isNotBlank(params.expirationDateFromFilter) || String.isNotBlank(params.expirationDateToFilter);

        // Build count query
        queryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(!hasCustomExpirationDateFilter)
            .addSearchFilter(params.searchTerm);

        // Add quick filters if present
        if (params.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add new filters
        queryBuilder.addAllFilters(params);

        queryBuilder.addUserAccessFilter();

        String query = queryBuilder.build();
        return Database.countQuery(query);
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
         * @param includeExpirationDateConditions Whether to include the default expiration date range conditions
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addBaseConditions(Boolean includeExpirationDateConditions) {
            conditions.add('CCV_Policy__c = false');
            if (includeExpirationDateConditions) {
                conditions.add(
                    '(' +
                        '(VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c >= THIS_MONTH ' +
                        'AND VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c <= THIS_MONTH)' +
                        ' OR ' +
                        '(VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c > TODAY ' +
                        'AND VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c <= NEXT_N_DAYS:120)' +
                        ')'
                );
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
         * @param quickFilters Map of filter categories to selected values
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addQuickFilters(Map<String, List<String>> quickFilters) {
            if (quickFilters == null || quickFilters.isEmpty()) {
                return this;
            }
            RI_RenewalPipelineQueryFilters.addStageFilters(quickFilters.get('Stage'), conditions);
            RI_RenewalPipelineQueryFilters.addTagFilters(quickFilters.get('Tag'), conditions);
            RI_RenewalPipelineQueryFilters.addRiskFlagFilters(quickFilters.get('Risk Flag'), conditions);
            RI_RenewalPipelineQueryFilters.addRiskCategoryFilters(quickFilters.get('Risk Category'), conditions);
            return this;
        }

        /**
         * @description Adds user access filter conditions to the SOQL query
         * @return QueryBuilder for chaining
         */
        public QueryBuilder addUserAccessFilter() {
            if (USER_PROFILE_NAME != 'System Administrator') {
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
