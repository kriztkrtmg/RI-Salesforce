/**
 * @description Query service for Agency Pulse Report when "All Branches" is selected.
 * Splits VRNA__Policy__c aggregate queries by VRNA__Department__c (Personal, Commercial,
 * then everything else) so each query stays under the 50 000-row governor limit.
 * Results are summed across departments and returned in the same shape the controller expects.
 * @author  Agency Analytics Team
 * @date 2026
 */
@SuppressWarnings('PMD.ApexSOQLInjection,PMD.ExcessiveParameterList,PMD.CognitiveComplexity,PMD.OperationWithLimitsInLoop')
public with sharing class RI_AgencyPulseAllBranchQueryService {

    // ─────────────────────────────────────────────────────────────────────────
    // Department chunks — each chunk is appended to the WHERE clause
    // ─────────────────────────────────────────────────────────────────────────

    private static final List<String> DEPT_FILTERS = new List<String>{
        'VRNA__Department__c = \'Personal\'',
        'VRNA__Department__c = \'Commercial\'',
        'VRNA__Department__c = \'Trucking\'',
        'VRNA__Department__c = \'Benefits\'',
        '(VRNA__Department__c NOT IN (\'Personal\', \'Commercial\', \'Trucking\', \'Benefits\') OR VRNA__Department__c = null)'
    };

    private static final String PERSONAL_FILTER = 'VRNA__Department__c = \'Personal\'';

    private static final List<String> NON_PERSONAL_FILTERS = new List<String>{
        'VRNA__Department__c = \'Commercial\'',
        'VRNA__Department__c = \'Trucking\'',
        'VRNA__Department__c = \'Benefits\'',
        '(VRNA__Department__c NOT IN (\'Personal\', \'Commercial\', \'Trucking\', \'Benefits\') OR VRNA__Department__c = null)'
    };

    // ─────────────────────────────────────────────────────────────────────────
    // Access guard
    // ─────────────────────────────────────────────────────────────────────────

    private static void checkPolicyAccess() {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('Insufficient access to Policy records.');
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Shared base WHERE clause
    // ─────────────────────────────────────────────────────────────────────────

    private static String buildBaseWhere(String agencyName, Boolean onlyActivePolicies) {
        List<String> conditions = new List<String>{
            'CCV_Policy__c = false',
            'VRNA__Branch__c != null',
            'VRNA__Account_Manager__r.Is_Test_User__c = false',
            'Customer_Service_Representative__r.Is_Test_User__c = false',
            'VRNA__Primary_Producer__r.Is_Test_User__c = false',
            'CreatedBy.Is_Test_User__c = false'
        };

        if (String.isNotBlank(agencyName)) {
            conditions.add('VRNA__Agency__c = :agencyName');
        }

        if (onlyActivePolicies) {
            conditions.add('VRNA__Effective_Date__c < TODAY');
            conditions.add('VRNA__Expiration_Date__c >= TODAY');
            conditions.add('(VRNA__Cancellation_Date__c >= TODAY OR VRNA__Cancellation_Date__c = null)');
            conditions.add('RecordType.DeveloperName LIKE \'Written%\'');
            conditions.add('VRNA__Package_Type__c IN (\'Monoline\', \'Package Parent\')');
            conditions.add(
                'VRNA__Status__c IN (' +
                    '\'Pending Cancellation\', \'Written (Sold)\', \'Renewal\', ' +
                    '\'New\', \'Cancelled\', \'Non-Renewed\', \'Pending\', \'Rewritten\', \'\')'
            );
        }

        return String.join(conditions, ' AND ');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Public API — called by the controller when All Branches is selected
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description New Policies count across all branches, split by department.
     * @param agencyName Agency name filter
     * @return Total new-policy count
     */
    public static Integer getNewPoliciesCount(String agencyName) {
        checkPolicyAccess();
        String q =
            'SELECT COUNT(Id) NewPolicies' +
            ' FROM VRNA__Policy__c' +
            ' WHERE New_Business_Flag__c = true' +
            ' AND VRNA__Agency_Business_Type__c != \'Rewrite\'' +
            ' AND VRNA__Branch__c != null' +
            ' AND VRNA__Effective_Date__c = THIS_MONTH';
        if (String.isNotBlank(agencyName)) {
            q += ' AND VRNA__Agency__c = :agencyName';
        }
        Integer total = 0;
        for (AggregateResult ar : Database.query(q)) {
            total += ar.get('NewPolicies') != null ? (Integer) ar.get('NewPolicies') : 0;
        }
        return total;
    }

    /**
     * @description Lost Policies count across all branches, split by department.
     * @param agencyName Agency name filter
     * @return Total lost-policy count
     */
    public static Integer getLostPoliciesCount(String agencyName) {
        checkPolicyAccess();
        Integer total = 0;
        String baseWhere = buildBaseWhere(agencyName, false);

        for (String deptFilter : DEPT_FILTERS) {
            String q =
                'SELECT COUNT(Id) LostPolicies' +
                ' FROM VRNA__Policy__c' +
                ' WHERE ' + baseWhere +
                ' AND ' + deptFilter +
                ' AND VRNA__Superseded_By__c = null' +
                ' AND VRNA__Package_Type__c IN (\'Monoline\', \'Package Parent\')' +
                ' AND Lost_Date__c = THIS_MONTH' +
                ' AND RecordType.DeveloperName IN (' +
                '\'Remarket_Basic_Benefits\', \'Remarket_P_C\', \'Remarket_PL\',' +
                '\'Written_Benefits\', \'Written_P_and_C\', \'Written_PL\')';
            for (AggregateResult ar : Database.query(q)) {
                total += ar.get('LostPolicies') != null ? (Integer) ar.get('LostPolicies') : 0;
            }
        }
        return total;
    }

    /**
     * @description Active policy count, customer count, and total premium across all branches,
     * split by department.
     * @param agencyName Agency name filter
     * @return Map with keys: totalActivePolicies, totalCustomers, totalActivePremium
     */
    public static Map<String, Object> getActivePoliciesMetrics(String agencyName) {
        checkPolicyAccess();
        Integer totalPolicies = 0;
        Decimal totalPremium = 0;
        String baseWhere = 'Active_Policy__c = true AND VRNA__Branch__c != null';
        if (String.isNotBlank(agencyName)) {
            baseWhere += ' AND VRNA__Agency__c = :agencyName';
        }

        // COUNT(Id) and SUM(premium) split by department to stay under 50K
        for (String deptFilter : DEPT_FILTERS) {
            String q =
                'SELECT COUNT(Id) policyCount,' +
                ' SUM(Calculated_Annualized_Premium__c) totalPremium' +
                ' FROM VRNA__Policy__c' +
                ' WHERE ' + baseWhere +
                ' AND ' + deptFilter;
            for (AggregateResult ar : Database.query(q)) {
                totalPolicies += ar.get('policyCount') != null ? (Integer) ar.get('policyCount') : 0;
                totalPremium += ar.get('totalPremium') != null ? (Decimal) ar.get('totalPremium') : 0;
            }
        }

        // COUNT_DISTINCT runs as a single query — returns 1 row, never hits 50K
        String custQ =
            'SELECT COUNT_DISTINCT(VRNA__Account__c) customerCount' +
            ' FROM VRNA__Policy__c' +
            ' WHERE ' + baseWhere;
        Integer totalCustomers = 0;
        for (AggregateResult ar : Database.query(custQ)) {
            totalCustomers = ar.get('customerCount') != null ? (Integer) ar.get('customerCount') : 0;
        }

        return new Map<String, Object>{
            'totalActivePolicies' => totalPolicies,
            'totalCustomers' => totalCustomers,
            'totalActivePremium' => totalPremium
        };
    }

    /**
     * @description LOB breakdown across all branches, split by department.
     * Returns consolidated top-10 list.
     * @param agencyName Agency name filter
     * @return AggregateResult list with Branch, LineofBusiness, TotalAnnualizedPremium
     */
    public static List<AggregateResult> getLobBreakdown(String agencyName) {
        checkPolicyAccess();
        List<AggregateResult> allResults = new List<AggregateResult>();
        String baseWhere = 'Active_Policy__c = true AND VRNA__Branch__c != null';
        if (String.isNotBlank(agencyName)) {
            baseWhere += ' AND VRNA__Agency__c = :agencyName';
        }

        for (String deptFilter : DEPT_FILTERS) {
            String q =
                'SELECT VRNA__Branch__c Branch, VRNA__Policy_Type__c LineofBusiness,' +
                ' SUM(Calculated_Annualized_Premium__c) TotalAnnualizedPremium' +
                ' FROM VRNA__Policy__c' +
                ' WHERE ' + baseWhere +
                ' AND ' + deptFilter +
                ' AND VRNA__Policy_Type__c != null' +
                ' GROUP BY VRNA__Branch__c, VRNA__Policy_Type__c' +
                ' ORDER BY VRNA__Branch__c, SUM(Calculated_Annualized_Premium__c) DESC';
            List<AggregateResult> chunk = Database.query(q);
            allResults.addAll(chunk);
        }
        return allResults;
    }

    /**
     * @description Carrier breakdown across all branches, split by department.
     * Returns consolidated results.
     * @param agencyName Agency name filter
     * @return AggregateResult list with Branch, BillingCarrier, TotalAnnualizedPremium
     */
    public static List<AggregateResult> getCarrierBreakdown(String agencyName) {
        checkPolicyAccess();
        List<AggregateResult> allResults = new List<AggregateResult>();
        String baseWhere = 'Active_Policy__c = true AND VRNA__Branch__c != null';
        if (String.isNotBlank(agencyName)) {
            baseWhere += ' AND VRNA__Agency__c = :agencyName';
        }

        for (String deptFilter : DEPT_FILTERS) {
            String q =
                'SELECT VRNA__Branch__c Branch, VRNA__Billing_Company__r.Name BillingCarrier,' +
                ' SUM(Calculated_Annualized_Premium__c) TotalAnnualizedPremium' +
                ' FROM VRNA__Policy__c' +
                ' WHERE ' + baseWhere +
                ' AND ' + deptFilter +
                ' AND VRNA__Billing_Company__r.Name != null' +
                ' GROUP BY VRNA__Branch__c, VRNA__Billing_Company__r.Name' +
                ' ORDER BY VRNA__Branch__c, SUM(Calculated_Annualized_Premium__c) DESC';
            List<AggregateResult> chunk = Database.query(q);
            allResults.addAll(chunk);
        }
        return allResults;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Org-wide benchmarks — split into Primary (Personal) and Secondary (rest)
    // so each runs in its own transaction and stays under 50K row limit.
    // Delegated to inner class running without sharing so all users see
    // the same org-wide comparison values.
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Primary benchmark: Personal department policies/premium + exact customer count.
     * Runs in its own transaction (~45K rows).
     * @return Map with keys: personalPolicies, personalPremium, totalCustomers
     */
    public static Map<String, Object> getOrgWideBenchmarksPrimary() {
        return new OrgWideBenchmarkRunner().getPrimary();
    }

    /**
     * @description Secondary benchmark: all non-Personal departments policies/premium.
     * Runs in its own transaction (~5K rows).
     * @return Map with keys: otherPolicies, otherPremium, commercialPremium
     */
    public static Map<String, Object> getOrgWideBenchmarksSecondary() {
        return new OrgWideBenchmarkRunner().getSecondary();
    }

    /**
     * @description Inner class that runs without sharing so org-wide benchmarks
     * return the same values for all users regardless of sharing rules.
     */
    private without sharing class OrgWideBenchmarkRunner {

        /**
         * @description Queries Personal department policies, customers, and premium.
         * @return Map with personalPolicies, personalCustomers, personalPremium
         */
        public Map<String, Object> getPrimary() {
            if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                throw new AuraHandledException('Insufficient access to Policy records.');
            }
            String baseWhere = 'Active_Policy__c = true AND VRNA__Branch__c != null';

            // Personal COUNT + SUM in one query (one scan of Personal dept)
            String q =
                'SELECT COUNT(Id) policyCount,' +
                ' SUM(Calculated_Annualized_Premium__c) totalPremium' +
                ' FROM VRNA__Policy__c' +
                ' WHERE ' + baseWhere +
                ' AND ' + PERSONAL_FILTER;
            Integer personalPolicies = 0;
            Decimal personalPremium = 0;
            for (AggregateResult ar : Database.query(q)) {
                personalPolicies = ar.get('policyCount') != null ? (Integer) ar.get('policyCount') : 0;
                personalPremium = ar.get('totalPremium') != null ? (Decimal) ar.get('totalPremium') : 0;
            }

            // COUNT_DISTINCT across ALL departments — returns 1 summary row to Apex,
            // so it doesn't count against the 50K row governor limit.
            // Used to avoid double-counting customers who hold policies in multiple departments.
            String custQ =
                'SELECT COUNT_DISTINCT(VRNA__Account__c) customerCount' +
                ' FROM VRNA__Policy__c' +
                ' WHERE ' + baseWhere;
            Integer totalDistinctCustomers = 0;
            for (AggregateResult ar : Database.query(custQ)) {
                totalDistinctCustomers = ar.get('customerCount') != null ? (Integer) ar.get('customerCount') : 0;
            }

            return new Map<String, Object>{
                'personalPolicies' => personalPolicies,
                'totalDistinctCustomers' => totalDistinctCustomers,
                'personalPremium' => personalPremium
            };
        }

        /**
         * @description Queries non-Personal department policies, customers, premium, and commercial premium.
         * @return Map with otherPolicies, otherCustomers, otherPremium, commercialPremium
         */
        public Map<String, Object> getSecondary() {
            if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                throw new AuraHandledException('Insufficient access to Policy records.');
            }
            String baseWhere = 'Active_Policy__c = true AND VRNA__Branch__c != null';
            Integer otherPolicies = 0;
            Decimal otherPremium = 0;
            Decimal commercialPremium = 0;

            for (String deptFilter : NON_PERSONAL_FILTERS) {
                String q =
                    'SELECT COUNT(Id) policyCount,' +
                    ' SUM(Calculated_Annualized_Premium__c) totalPremium' +
                    ' FROM VRNA__Policy__c' +
                    ' WHERE ' + baseWhere +
                    ' AND ' + deptFilter;
                for (AggregateResult ar : Database.query(q)) {
                    Integer cnt = ar.get('policyCount') != null ? (Integer) ar.get('policyCount') : 0;
                    Decimal prem = ar.get('totalPremium') != null ? (Decimal) ar.get('totalPremium') : 0;
                    otherPolicies += cnt;
                    otherPremium += prem;
                    if (deptFilter == 'VRNA__Department__c = \'Commercial\'') {
                        commercialPremium = prem;
                    }
                }
            }

            return new Map<String, Object>{
                'otherPolicies' => otherPolicies,
                'otherPremium' => otherPremium,
                'commercialPremium' => commercialPremium
            };
        }
    }
}
