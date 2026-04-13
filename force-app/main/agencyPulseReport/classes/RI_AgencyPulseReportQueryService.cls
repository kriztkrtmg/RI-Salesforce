/**
 * @description Query service for live VRNA__Policy__c metrics used in the Agency Pulse Report.
 * Common filters are centralised in buildBaseWhereClause; each public method appends only its
 * own unique predicates. All user-controlled inputs are bound via bind variables.
 * @author System
 * @date 2026
 */
@SuppressWarnings('PMD.ApexSOQLInjection,PMD.ExcessiveParameterList')
public with sharing class RI_AgencyPulseReportQueryService {
    // ─────────────────────────────────────────────────────────────────────────
    // Access guard
    // ─────────────────────────────────────────────────────────────────────────

    private static void checkPolicyAccess() {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('Insufficient access to Policy records.');
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Shared base WHERE clause — single source of truth for common conditions
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Builds the shared policy WHERE clause.
     * Always includes test-user exclusions and the CCV/branch guards.
     * Filters by branchName OR agencyName (agency takes precedence when branch is blank).
     * When onlyActivePolicies is true, adds effective/expiration/status/package filters.
     * @param branchName Optional branch filter (bound as :branchName)
     * @param agencyName Optional agency filter (bound as :agencyName)
     * @param onlyActivePolicies True to restrict to currently active policies
     * @return Assembled WHERE clause string (no leading "WHERE")
     */
    private static String buildBaseWhereClause(String branchName, String agencyName, Boolean onlyActivePolicies) {
        List<String> conditions = new List<String>{
            'CCV_Policy__c = false',
            'VRNA__Branch__c != null',
            'VRNA__Account_Manager__r.Is_Test_User__c = false',
            'Customer_Service_Representative__r.Is_Test_User__c = false',
            'VRNA__Primary_Producer__r.Is_Test_User__c = false',
            'CreatedBy.Is_Test_User__c = false'
        };

        if (String.isNotBlank(branchName)) {
            conditions.add('VRNA__Branch__c = :branchName');
        } else if (String.isNotBlank(agencyName)) {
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

    /**
     * @description Backward-compatible overload for existing callers.
     * @param branchName Optional branch filter
     * @param onlyActivePolicies True to restrict to currently active policies
     * @return Assembled WHERE clause string
     */
    private static String buildBaseWhereClause(String branchName, Boolean onlyActivePolicies) {
        return buildBaseWhereClause(branchName, null, onlyActivePolicies);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Metric-specific public methods
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description New Policies — new business policies effective this month, grouped by branch.
     * Alias keys: NewPolicies, Branch
     * @param branchName Optional branch filter
     * @param agencyName Optional agency filter (used when branchName is blank)
     * @return AggregateResult list grouped by branch
     */
    public static List<AggregateResult> getNewPolicies(String branchName, String agencyName) {
        checkPolicyAccess();
        String q =
            'SELECT COUNT(Id) NewPolicies, VRNA__Branch__c Branch' +
            ' FROM VRNA__Policy__c' +
            ' WHERE New_Business_Flag__c = true' +
            ' AND VRNA__Agency_Business_Type__c != \'Rewrite\'' +
            ' AND VRNA__Branch__c != null' +
            ' AND VRNA__Effective_Date__c = THIS_MONTH';
        if (String.isNotBlank(branchName)) {
            q += ' AND VRNA__Branch__c = :branchName';
        } else if (String.isNotBlank(agencyName)) {
            q += ' AND VRNA__Agency__c = :agencyName';
        }
        q += ' GROUP BY VRNA__Branch__c' +
            ' ORDER BY VRNA__Branch__c';
        return Database.query(q);
    }

    /**
     * @description Lost Policies — policies with Lost_Date__c this month, grouped by branch.
     * Alias keys: LostPolicies, Branch
     * @param branchName Optional branch filter
     * @param agencyName Optional agency filter (used when branchName is blank)
     * @return AggregateResult list grouped by branch
     */
    public static List<AggregateResult> getLostPolicies(String branchName, String agencyName) {
        checkPolicyAccess();
        String q =
            'SELECT COUNT(Id) LostPolicies, VRNA__Branch__c Branch' +
            ' FROM VRNA__Policy__c' +
            ' WHERE ' +
            buildBaseWhereClause(branchName, agencyName, false) +
            ' AND VRNA__Superseded_By__c = null' +
            ' AND VRNA__Package_Type__c IN (\'Monoline\', \'Package Parent\')' +
            ' AND Lost_Date__c = THIS_MONTH' +
            ' AND RecordType.DeveloperName IN (' +
            '\'Remarket_Basic_Benefits\', \'Remarket_P_C\', \'Remarket_PL\',' +
            '\'Written_Benefits\', \'Written_P_and_C\', \'Written_PL\')' +
            ' GROUP BY VRNA__Branch__c';
        return Database.query(q);
    }

    /**
     * @description Active Policies — policy count, distinct customer count, and total annualized
     * premium grouped by branch.
     * Alias keys: branchKey, policyCount, customerCount, totalPremium
     * @param branchName Optional branch filter
     * @param agencyName Optional agency filter (used when branchName is blank)
     * @return AggregateResult list grouped by branch
     */
    public static List<AggregateResult> getActivePoliciesMetrics(String branchName, String agencyName) {
        checkPolicyAccess();
        String q =
            'SELECT VRNA__Branch__c branchKey, COUNT(Id) policyCount,' +
            ' COUNT_DISTINCT(VRNA__Account__c) customerCount,' +
            ' SUM(Calculated_Annualized_Premium__c) totalPremium' +
            ' FROM VRNA__Policy__c' +
            ' WHERE Active_Policy__c = true' +
            ' AND VRNA__Branch__c != null';
        if (String.isNotBlank(branchName)) {
            q += ' AND VRNA__Branch__c = :branchName';
        } else if (String.isNotBlank(agencyName)) {
            q += ' AND VRNA__Agency__c = :agencyName';
        }
        q += ' GROUP BY VRNA__Branch__c';
        return Database.query(q);
    }

    /**
     * @description LOB Breakdown — annualized premium by line of business on active policies,
     * ordered by branch ASC then premium DESC. Caller caps at top 10 per branch.
     * Alias keys: Branch, LineofBusiness, TotalAnnualizedPremium
     * @param branchName Optional branch filter
     * @param agencyName Optional agency filter (used when branchName is blank)
     * @return AggregateResult list grouped by branch and LOB
     */
    public static List<AggregateResult> getLobBreakdown(String branchName, String agencyName) {
        checkPolicyAccess();
        String q =
            'SELECT VRNA__Branch__c Branch, VRNA__Policy_Type__c LineofBusiness,' +
            ' SUM(Calculated_Annualized_Premium__c) TotalAnnualizedPremium' +
            ' FROM VRNA__Policy__c' +
            ' WHERE Active_Policy__c = true' +
            ' AND VRNA__Branch__c != null' +
            ' AND VRNA__Policy_Type__c != null';
        if (String.isNotBlank(branchName)) {
            q += ' AND VRNA__Branch__c = :branchName';
        } else if (String.isNotBlank(agencyName)) {
            q += ' AND VRNA__Agency__c = :agencyName';
        }
        q += ' GROUP BY VRNA__Branch__c, VRNA__Policy_Type__c' +
            ' ORDER BY VRNA__Branch__c, SUM(Calculated_Annualized_Premium__c) DESC';
        return Database.query(q);
    }

    /**
     * @description Carrier Breakdown — annualized premium by billing carrier on active policies,
     * ordered by branch ASC then premium DESC. Caller caps at top 10 per branch.
     * Alias keys: Branch, BillingCarrier, TotalAnnualizedPremium
     * @param branchName Optional branch filter
     * @param agencyName Optional agency filter (used when branchName is blank)
     * @return AggregateResult list grouped by branch and carrier
     */
    public static List<AggregateResult> getCarrierBreakdown(String branchName, String agencyName) {
        checkPolicyAccess();
        String q =
            'SELECT VRNA__Branch__c Branch, VRNA__Billing_Company__r.Name BillingCarrier,' +
            ' SUM(Calculated_Annualized_Premium__c) TotalAnnualizedPremium' +
            ' FROM VRNA__Policy__c' +
            ' WHERE Active_Policy__c = true' +
            ' AND VRNA__Branch__c != null' +
            ' AND VRNA__Billing_Company__r.Name != null';
        if (String.isNotBlank(branchName)) {
            q += ' AND VRNA__Branch__c = :branchName';
        } else if (String.isNotBlank(agencyName)) {
            q += ' AND VRNA__Agency__c = :agencyName';
        }
        q += ' GROUP BY VRNA__Branch__c, VRNA__Billing_Company__r.Name' +
            ' ORDER BY VRNA__Branch__c, SUM(Calculated_Annualized_Premium__c) DESC';
        return Database.query(q);
    }
}
