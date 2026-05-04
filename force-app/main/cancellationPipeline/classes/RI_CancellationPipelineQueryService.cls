/**
 * @description       : Service class for cancellation pipeline query operations
 * @author            : Sankalpa KC
 * @group             : Cancellation Pipeline
 * @last modified on  : 02-24-2026
 * @last modified by  : Ranjan Koirala
 **/
@SuppressWarnings('PMD.CognitiveComplexity, PMD.CyclomaticComplexity')
public with sharing class RI_CancellationPipelineQueryService {
    private static final Id USER_ID = UserInfo.getUserId();
    private static final String USER_PROFILE_NAME = RI_Utils.getUserProfileName();

    /**
     * @description Builds and executes a query for cancellation pipeline data
     *
     * Query Process:
     * 1. Applies base conditions (record type, status, package type, test user exclusion, date range)
     * 2. Adds search filters (if provided)
     * 3. Adds quick filters (if provided)
     * 4. Adds advanced filters (if provided)
     * 5. Applies custom sorting by status priority (Pending → Cancelled → Flat Cancelled) + cancellation date
     * 6. Applies pagination (limit/offset)
     *
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering and pagination
     * @return List<VRNA__Policy__c> List of filtered and ordered policies
     */
    public static List<VRNA__Policy__c> queryPolicies(RI_CancellationPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();

        // Build base query
        queryBuilder.selectFields(RI_CancellationPipelineConstants.POLICY_QUERY_FIELDS)
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(params)
            .addSearchFilter(params.searchTerm);

        // Add quick filters if present
        if (params.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        // Custom Sorting Logic
        // Default (no sort field): Sort by status priority + cancellation date
        // User Override: When user clicks any column header (including cancellation date), sort purely by that field
        String orderByClause;
        if (params.sortBy == null) {
            // Default sorting (initial load / no column selected):
            // Group by status priority, then by cancellation date within each group
            // Status Priority Order:
            //   1. Pending Cancellation (priority 1)
            //   2. Cancelled (priority 2)
            //   3. Flat Cancelled (priority 3)
            //   4. Other statuses (priority 4)
            // Uses Cancellation_Status_Priority__c formula field (CASE statement on Status)
            // Secondary sort: Cancellation Date ASC
            // NULLS LAST pushes null values to the end of results
            orderByClause = 'Cancellation_Notice_Received_Date__c ASC NULLS LAST';
        } else {
            // User explicitly clicked a column header (including cancellation date) - sort purely by that field
            // Falls back to cancellation date as secondary sort field via utility
            orderByClause = RI_PipelineSortingUtils.buildOrderByClause(
                params.sortBy,
                params.sortDirection,
                RI_PipelineSortingUtils.PipelineType.CANCELLATION
            );
        }

        queryBuilder.addOrderBy(orderByClause).addPagination(params.limitSize, params.offsetSize);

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
        queryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(params)
            .addSearchFilter(params.searchTerm);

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
     * @description Retrieves cancellation pipeline counter data including saved percentage, policy counts, and premium totals
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering (optional)
     * @return Map<String, Object> Contains counter data for the cancellation pipeline
     */
    public static Map<String, Object> getCancellationPipelineCounterData(RI_CancellationPipelineExtractorDto params) {
        Map<String, Object> counterData = new Map<String, Object>();

        try {
            // Get status-specific counts
            Integer pendingCancellationPolicies = getPendingCancellationPoliciesCount(params);
            Integer flatCancelledPolicies = getFlatCancelledPoliciesCount(params);
            Integer cancelledPolicies = getCancelledPoliciesCount(params);

            // Get premium totals
            Map<String, Object> premiumData = getPremiumData(params);

            // Calculate total premium (sum of all three status premiums)
            Decimal totalPremium =
                (Decimal) premiumData.get('pendingCancellationPremiumTotal') +
                (Decimal) premiumData.get('flatCancelledPremiumTotal') +
                (Decimal) premiumData.get('cancelledPremiumTotal');

            // Build final counter data
            counterData.put('pendingCancellationPolicyCount', pendingCancellationPolicies);
            counterData.put('pendingCancellationPremiumTotal', premiumData.get('pendingCancellationPremiumTotal'));
            counterData.put('flatCancelledPolicyCount', flatCancelledPolicies);
            counterData.put('flatCancelledPremiumTotal', premiumData.get('flatCancelledPremiumTotal'));
            counterData.put('cancelledPolicyCount', cancelledPolicies);
            counterData.put('cancelledPremiumTotal', premiumData.get('cancelledPremiumTotal'));
            counterData.put('totalPremium', totalPremium);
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
            .addBaseConditions(params)
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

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
            .addBaseConditions(params)
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        // Add pending cancellation status filter
        queryBuilder.conditions.add('VRNA__Status__c = \'Pending Cancellation\'');

        String query = queryBuilder.build();
        return Database.countQuery(query);
    }

    /**
     * @description Gets flat cancelled policies count
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
     * @return Integer Flat cancelled policies count
     */
    private static Integer getFlatCancelledPoliciesCount(RI_CancellationPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();

        // Build count query for flat cancelled policies
        queryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(params)
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        // Add flat cancelled status filter
        queryBuilder.conditions.add('VRNA__Status__c = \'Flat Cancelled\'');

        String query = queryBuilder.build();
        return Database.countQuery(query);
    }

    /**
     * @description Gets cancelled policies count
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
     * @return Integer Cancelled policies count
     */
    private static Integer getCancelledPoliciesCount(RI_CancellationPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();

        // Build count query for cancelled policies
        queryBuilder.selectCount()
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(params)
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        // Add cancelled status filter
        queryBuilder.conditions.add('VRNA__Status__c = \'Cancelled\'');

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
            .addBaseConditions(params)
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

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
            .addBaseConditions(params)
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);
        queryBuilder.conditions.add(
            'Cancellation_Tag__c IN (\'Not Started\', \'In Progress\', \'Remarket Policy\', \'Saved\', \'Lost\')'
        );

        String query = queryBuilder.build();
        return Database.countQuery(query);
    }

    /**
     * @description Gets premium data for all status categories
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
     * @return Map<String, Object> Premium data for each status
     */
    private static Map<String, Object> getPremiumData(RI_CancellationPipelineExtractorDto params) {
        Map<String, Object> premiumData = new Map<String, Object>();

        // Get premium totals for each status
        Decimal pendingPremiumTotal = getPendingCancellationPremiumTotal(params);
        Decimal flatCancelledPremiumTotal = getFlatCancelledPremiumTotal(params);
        Decimal cancelledPremiumTotal = getCancelledPremiumTotal(params);

        premiumData.put('pendingCancellationPremiumTotal', pendingPremiumTotal);
        premiumData.put('flatCancelledPremiumTotal', flatCancelledPremiumTotal);
        premiumData.put('cancelledPremiumTotal', cancelledPremiumTotal);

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
            .addBaseConditions(params)
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            supersedingQueryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        supersedingQueryBuilder.addAllFilters(params);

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
            .addBaseConditions(params)
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            reinstatementQueryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        reinstatementQueryBuilder.addAllFilters(params);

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
            .addBaseConditions(params)
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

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
            .addBaseConditions(params)
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        // Add pending cancellation status and non-null premium filters
        queryBuilder.conditions.add('VRNA__Status__c = \'Pending Cancellation\'');
        queryBuilder.conditions.add('VRNA__Initial_Premium_Amount__c != null');

        String query = queryBuilder.build();
        AggregateResult result = Database.query(query);
        return (Decimal) result.get('totalPremium') != null ? (Decimal) result.get('totalPremium') : 0;
    }

    /**
     * @description Gets flat cancelled premium total
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
     * @return Decimal Flat cancelled premium total
     */
    private static Decimal getFlatCancelledPremiumTotal(RI_CancellationPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();
        queryBuilder.selectFields('SUM(VRNA__Initial_Premium_Amount__c) totalPremium')
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(params)
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        // Add flat cancelled status and non-null premium filters
        queryBuilder.conditions.add('VRNA__Status__c = \'Flat Cancelled\'');
        queryBuilder.conditions.add('VRNA__Initial_Premium_Amount__c != null');

        String query = queryBuilder.build();
        AggregateResult result = Database.query(query);
        return (Decimal) result.get('totalPremium') != null ? (Decimal) result.get('totalPremium') : 0;
    }

    /**
     * @description Gets cancelled premium total
     * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
     * @return Decimal Cancelled premium total
     */
    private static Decimal getCancelledPremiumTotal(RI_CancellationPipelineExtractorDto params) {
        QueryBuilder queryBuilder = new QueryBuilder();
        queryBuilder.selectFields('SUM(VRNA__Initial_Premium_Amount__c) totalPremium')
            .fromObject('VRNA__Policy__c')
            .addBaseConditions(params)
            .addSearchFilter(params?.searchTerm);

        // Add quick filters if present
        if (params?.quickFilters != null && !params.quickFilters.isEmpty()) {
            queryBuilder.addQuickFilters(params.quickFilters);
        }

        // Add all other filters
        queryBuilder.addAllFilters(params);

        // Add cancelled status and non-null premium filters
        queryBuilder.conditions.add('VRNA__Status__c = \'Cancelled\'');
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
        defaultData.put('pendingCancellationPolicyCount', 0);
        defaultData.put('pendingCancellationPremiumTotal', 0);
        defaultData.put('flatCancelledPolicyCount', 0);
        defaultData.put('flatCancelledPremiumTotal', 0);
        defaultData.put('cancelledPolicyCount', 0);
        defaultData.put('cancelledPremiumTotal', 0);
        defaultData.put('totalPremium', 0);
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
         *
         * Inclusion Criteria (ALL must be true):
         * 1. Record Type: Written_PL, Written_P_and_C, or Written_Benefits
         * 2. CCV Policy: false (excludes shell/placeholder policies)
         * 3. Package Type: Monoline or Package Parent (excludes child policies)
         * 4. Status: Cancelled, Flat Cancelled, or Pending Cancellation (unless user overrides via filters)
         * 5. Cancellation Date:
         *    - Default: LAST_N_DAYS:60 + TODAY + NEXT_N_DAYS:90 (151 days total, all inclusive)
         *    - User Override: If user applies explicit date filters, those are used instead
         * 6. Test User Exclusion: Excludes policies where ANY of these users are test users:
         *    - CreatedBy, Primary Producer, Account Manager, Customer Service Rep
         * 7. Exit Criteria: Applies additional filtering based on superseding policy (see addExitCriteria)
         *    - If superseding policy is CCV'ed, cancelling policy remains visible
         *    - Otherwise, applies standard exit criteria based on record type and test users
         *
         * @param params RI_CancellationPipelineExtractorDto Parameters to check for user-applied filters
         * @return QueryBuilder This instance for method chaining
         */
        public QueryBuilder addBaseConditions(RI_CancellationPipelineExtractorDto params) {
            List<String> recordTypes = RI_CancellationPipelineConstants.VALID_RECORD_TYPES;
            List<String> statuses = RI_CancellationPipelineConstants.VALID_STATUSES;
            List<String> packageTypes = RI_CancellationPipelineConstants.VALID_PACKAGE_TYPES;

            // 1. Record Type Filter: Only Written policies (Written_PL, Written_P_and_C, Written_Benefits)
            conditions.add('RecordType.DeveloperName IN (\'' + String.join(recordTypes, '\',\'') + '\')');

            // 2. CCV Filter: Exclude shell/placeholder policies
            conditions.add('CCV_Policy__c = false');

            // 3. Status Filter: Cancelled, Flat Cancelled, Pending Cancellation
            // Only apply default if user hasn't overridden via quick filters
            if (!hasUserStatusFilters(params)) {
                conditions.add('VRNA__Status__c IN (\'' + String.join(statuses, '\',\'') + '\')');
            }

            // 4. Package Type Filter: Only parent-level policies (Monoline or Package Parent)
            conditions.add('VRNA__Package_Type__c IN (\'' + String.join(packageTypes, '\',\'') + '\')');

            // 5. Test User Exclusion: Exclude policies with test users in key roles
            // Note: Owner is intentionally not checked (matches renewal pipeline pattern)
            conditions.add('CreatedBy.Is_Test_User__c = FALSE');
            conditions.add('VRNA__Primary_Producer__r.Is_Test_User__c = FALSE');
            conditions.add('VRNA__Account_Manager__r.Is_Test_User__c = FALSE');
            conditions.add('Customer_Service_Representative__r.Is_Test_User__c = FALSE');

            // Cancellation Date Filtering Logic
            // Two scenarios: default range vs user-specified range
            if (!hasUserCancellationDateFilters(params)) {
                // Default Range: Use SOQL date literals for 151-day window (all inclusive)
                // - LAST_N_DAYS:60 = past 60 days (60 days ago through yesterday)
                // - TODAY = today
                // - NEXT_N_DAYS:90 = next 90 days (tomorrow through 90 days from now)
                // Combined with OR logic to include any date within this range
                conditions.add(
                    '(VRNA__Cancellation_Date__c != null AND ' +
                        '(VRNA__Cancellation_Date__c = LAST_N_DAYS:60 OR ' +
                        'VRNA__Cancellation_Date__c = TODAY OR ' +
                        'VRNA__Cancellation_Date__c = NEXT_N_DAYS:90))'
                );
            } else {
                // User-Specified Range: User applied explicit date filters via UI
                // Only ensure date is not null; actual date range applied by filter builder
                conditions.add('VRNA__Cancellation_Date__c != null');
            }

            // 7. Exit Criteria: Filter based on superseding policy characteristics
            // Applies additional filtering to determine if policy should remain in pipeline
            // based on the superseding policy's record type, CCV status, and test user associations
            addExitCriteria(conditions);

            return this;
        }

        /**
         * @description Checks if user has explicitly set cancellation date filters via UI
         *
         * If either cancellationDateFromFilter or cancellationDateToFilter has a value,
         * we consider the user to have overridden the default 151-day window.
         *
         * @param params RI_CancellationPipelineExtractorDto Parameters containing filter values
         * @return Boolean True if user has set date filters, false to use default range
         */
        private Boolean hasUserCancellationDateFilters(RI_CancellationPipelineExtractorDto params) {
            if (params == null) {
                return false;
            }
            // Spotlight filters bring their own date windows; the default 151-day
            // window (LAST_N_DAYS:60 / TODAY / NEXT_N_DAYS:90) would otherwise
            // truncate Spotlight windows that look further back (e.g. 90 days).
            return String.isNotBlank(params.cancellationDateFromFilter) ||
                String.isNotBlank(params.cancellationDateToFilter) ||
                String.isNotBlank(params.spotlightFilterKey);
        }

        /**
         * @description Checks if user has explicitly set status filters via quick filters UI
         *
         * Searches through quickFilters map for a 'Status' key (case-insensitive).
         * If found and has values, user has overridden default status filters.
         * Default statuses: Cancelled, Flat Cancelled, Pending Cancellation
         *
         * @param params RI_CancellationPipelineExtractorDto Parameters containing quick filters
         * @return Boolean True if user selected status filters, false to use defaults
         */
        private Boolean hasUserStatusFilters(RI_CancellationPipelineExtractorDto params) {
            if (params == null || params.quickFilters == null || params.quickFilters.isEmpty()) {
                return false;
            }
            String statusKey = 'Status';
            for (String key : params.quickFilters.keySet()) {
                if (key != null && key.equalsIgnoreCase(statusKey)) {
                    List<String> statusFilters = params.quickFilters.get(key);
                    if (statusFilters != null && !statusFilters.isEmpty()) {
                        return true;
                    }
                }
            }
            return false;
        }

        /**
         * @description Adds exit criteria filter for superseding policy evaluation
         *
         * This filter ensures policies remain in the pipeline based on superseding policy characteristics.
         *
         * A policy STAYS in the pipeline when:
         * - No superseding policy (VRNA__Superseded_By__c = null) OR
         * - Superseding policy is CCV'ed (CCV_Policy__c = true) OR
         * - ALL of these conditions are true:
         *   1. Superseding policy Record Type is NOT Written (NOT IN Written_PL, Written_P_and_C, Written_Benefits)
         *   2. AND superseding policy is not a CCV (CCV_Policy__c = false)
         *   3. AND no test users on superseding policy:
         *      - CreatedBy.Is_Test_User__c = false
         *      - Primary Producer.Is_Test_User__c = false
         *      - Account Manager.Is_Test_User__c = false
         *      - CSR.Is_Test_User__c = false
         *
         * Note: If superseding policy is CCV'ed, the cancelling policy remains visible regardless of other conditions.
         * Policies without superseding policies (VRNA__Superseded_By__c = null) also remain visible.
         *
         * @param conditions List of SOQL conditions to add to
         */
        private void addExitCriteria(List<String> conditions) {
            List<String> exitRecordTypes = RI_CancellationPipelineConstants.EXIT_TRIGGER_RECORD_TYPES;

            // Build exit criteria condition
            // Policy remains in pipeline when:
            // - No superseding policy (VRNA__Superseded_By__c = null) OR
            // - Superseding policy is CCV'ed (CCV_Policy__c = true) OR
            // - (Superseding policy RecordType is NOT Written AND superseding policy is not CCV AND all users are not test users)
            String exitCondition =
                '(' +
                'VRNA__Superseded_By__c = null ' +
                'OR VRNA__Superseded_By__r.CCV_Policy__c = true ' +
                'OR (' +
                'VRNA__Superseded_By__r.RecordType.DeveloperName NOT IN (\'' +
                String.join(exitRecordTypes, '\',\'') +
                '\') ' +
                'AND VRNA__Superseded_By__r.CCV_Policy__c = false ' +
                'AND VRNA__Superseded_By__r.CreatedBy.Is_Test_User__c = false ' +
                'AND VRNA__Superseded_By__r.VRNA__Primary_Producer__r.Is_Test_User__c = false ' +
                'AND VRNA__Superseded_By__r.VRNA__Account_Manager__r.Is_Test_User__c = false ' +
                'AND VRNA__Superseded_By__r.Customer_Service_Representative__r.Is_Test_User__c = false' +
                ')' +
                ')';

            conditions.add(exitCondition);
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
                        when 'status' {
                            RI_CancellationPipelineQueryFilters.addStatusFilters(filterValues, conditions);
                        }
                        when 'cancellation reason' {
                            RI_CancellationPipelineQueryFilters.addCancellationReasonFilters(filterValues, conditions);
                        }
                        when 'customer tier', 'client tier' {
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
                        when 'pay mode', 'paymode' {
                            RI_CancellationPipelineQueryFilters.addPaymodeFilters(filterValues, conditions);
                        }
                        when 'house' {
                            RI_CancellationPipelineQueryFilters.addHouseFilters(filterValues, conditions);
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

            // Add Spotlight Smart Filter predicate if a filter key was provided
            if (params != null && String.isNotBlank(params.spotlightFilterKey)) {
                String spotlightClause = RI_CancellationPipelineSpotlightPred.buildPredicate(params.spotlightFilterKey);
                if (String.isNotBlank(spotlightClause)) {
                    conditions.add(spotlightClause);
                }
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
}
