/**
 * @description Query service for Branch_Metric__c, Distribution_Snapshot__c, and
 * Agency_Member__c used by the Agency Pulse Report controller.
 * Common filters are centralised in buildBranchMetricWhere / buildDistSnapshotWhere.
 * All user-controlled inputs are bound via bind variables — suppression is justified.
 * @author System
 * @date 2026
 */
@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_AgencyPulseReportBranchQueryService {
    // ─────────────────────────────────────────────────────────────────────────
    // Field sets — Branch_Metric__c
    // ─────────────────────────────────────────────────────────────────────────

    private static final String BRANCH_METRIC_FIELDS =
        'Id, Name, Agency__c, Branch_Name__c, Snapshot_Date__c, ' +
        'Benefits_Customer__c, Benefits_Policies_Count__c, Benefits_Premium__c, Benefits_Split_Percentage__c, ' +
        'Cancelled_Policies__c, Cancelled_Policies_This_Month__c, Commercial_Customer__c, Commercial_Policies_Count__c, ' +
        'Commercial_Premium__c, Commercial_Split_Percentage__c, Customer_Longevity__c, ' +
        'Current_Month_Retention_Rate__c, Customer_Retention_Rate__c, Customers_With_Email__c, Daily_Cancelled_Policies__c, ' +
        'Daily_Lost_Customers__c, Daily_New_Customers__c, Daily_New_Policies__c, ' +
        'Daily_Renewed_Policies__c, Daily_Rewritten_Policies__c, ' +
        'Lost_Customers_Count__c, New_Customers_Count__c, New_Policies_Count__c, ' +
        'Personal_Commercial_Ratio__c, Personal_Commercial_Trucking_Ratio__c, ' +
        'Personal_Customer__c, Personal_Policies_Count__c, Personal_Premium__c, Personal_Split_Percentage__c, ' +
        'Policies_Per_Customer__c, Premium_Per_Customer__c, Premium_Per_Policy__c, ' +
        'Renew_Policies_Count__c, Retained_Customers_Count__c, Rewritten_Policies_Count__c, ' +
        'Total_Active_Policies__c, Total_Annualized_Premium__c, Total_Customers__c, Total_Premium__c, ' +
        'Trucking_Customer__c, Trucking_Policies_Count__c, Trucking_Premium__c, Trucking_Split_Percentage__c, ' +
        'LostPoliciesLastMonth__c, New_Business_Premium__c';

    // ─────────────────────────────────────────────────────────────────────────
    // Field sets — peer benchmarks / trends
    // ─────────────────────────────────────────────────────────────────────────

    private static final String PEER_BENCHMARK_FIELDS =
        'Id, Branch_Name__c, Snapshot_Date__c, Policies_Per_Customer__c, ' +
        'Premium_Per_Customer__c, Customer_Longevity__c, Personal_Premium__c, ' +
        'Commercial_Premium__c, Total_Premium__c, Total_Annualized_Premium__c';

    private static final String TREND_FIELDS =
        'Id, Snapshot_Date__c, Total_Customers__c, Lost_Customers_Count__c, Daily_Lost_Customers__c, ' +
        'Total_Active_Policies__c, Total_Annualized_Premium__c, New_Customers_Count__c, ' +
        'New_Policies_Count__c, Daily_New_Policies__c, New_Business_Premium__c, ' +
        'Renew_Policies_Count__c, Rewritten_Policies_Count__c, ' +
        'Cancelled_Policies__c, Personal_Policies_Count__c, Commercial_Policies_Count__c, ' +
        'Trucking_Policies_Count__c, Benefits_Policies_Count__c, Personal_Premium__c, ' +
        'Commercial_Premium__c, Trucking_Premium__c, Benefits_Premium__c';

    // ─────────────────────────────────────────────────────────────────────────
    // Object-level access guards
    // ─────────────────────────────────────────────────────────────────────────

    private static void checkBranchMetricAccess() {
        if (!Schema.sObjectType.Branch_Metric__c.isAccessible()) {
            throw new AuraHandledException('Insufficient access to Branch Metric records.');
        }
    }

    private static void checkAgencyMemberAccess() {
        if (!Schema.sObjectType.Agency_Member__c.isAccessible()) {
            throw new AuraHandledException('Insufficient access to Agency Member records.');
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Shared base WHERE clauses — single source of truth per object
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Builds the shared WHERE clause for Branch_Metric__c queries.
     * Always includes Is_TestData__c = false; appends Branch_Name__c filter when provided.
     * @param branchName Optional branch filter (bound as :branchName)
     * @return Assembled WHERE clause string (no leading "WHERE")
     */
    private static String buildBranchMetricWhere(String branchName) {
        List<String> conditions = new List<String>{ 'Is_TestData__c = false' };
        if (String.isNotBlank(branchName)) {
            conditions.add('Branch_Name__c = :branchName');
        }
        return String.join(conditions, ' AND ');
    }

    /**
     * @description Builds the WHERE clause for agency-level Branch_Metric__c queries.
     * Filters by Agency__c text field instead of Branch_Name__c.
     * @param agencyName Agency name to filter by (bound as :agencyName)
     * @return Assembled WHERE clause string (no leading "WHERE")
     */
    private static String buildBranchMetricWhereForAgency(String agencyName) {
        List<String> conditions = new List<String>{ 'Is_TestData__c = false' };
        if (String.isNotBlank(agencyName)) {
            conditions.add('Agency__c = :agencyName');
        }
        return String.join(conditions, ' AND ');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Branch_Metric__c queries
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Get distinct branch names from Branch_Metric__c.
     * @return AggregateResult list with alias Branch_Name__c
     */
    public static List<AggregateResult> getAvailableBranches() {
        checkBranchMetricAccess();
        String q =
            'SELECT Branch_Name__c' +
            ' FROM Branch_Metric__c' +
            ' WHERE ' +
            buildBranchMetricWhere(null) +
            ' AND Branch_Name__c != NULL' +
            ' GROUP BY Branch_Name__c' +
            ' ORDER BY Branch_Name__c';
        return Database.query(q);
    }

    /**
     * @description Get agency names accessible to a user via Agency_Member__c.
     * @param userId User record Id
     * @return List of Agency_Member__c records
     */
    public static List<Agency_Member__c> getAgencyMembersForUser(String userId) {
        checkAgencyMemberAccess();
        return [
            SELECT Agency__c, Agency__r.Name, Agency__r.Agency_Type__c
            FROM Agency_Member__c
            WHERE User__c = :userId AND Active_Status__c = 'Active' AND Agency__r.Agency_Status__c = 'Active'
        ];
    }

    /**
     * @description Get the most recent Branch_Metric__c record for peer benchmarks.
     * @param branchName Optional branch filter
     * @return List with 0 or 1 records
     */
    public static List<Branch_Metric__c> getLatestBranchMetric(String branchName) {
        checkBranchMetricAccess();
        String q =
            'SELECT ' +
            PEER_BENCHMARK_FIELDS +
            ' FROM Branch_Metric__c' +
            ' WHERE ' +
            buildBranchMetricWhere(branchName) +
            ' AND Snapshot_Date__c != null' +
            ' ORDER BY Snapshot_Date__c DESC' +
            ' LIMIT 1';
        return Database.query(q);
    }

    /**
     * @description Get Branch_Metric__c trend data for chart rendering.
     * @param branchName Optional branch filter
     * @param startDate Earliest snapshot date to include
     * @return List ordered by Snapshot_Date__c ASC
     */
    public static List<Branch_Metric__c> getTrendData(String branchName, Date startDate) {
        checkBranchMetricAccess();
        String q =
            'SELECT ' +
            TREND_FIELDS +
            ' FROM Branch_Metric__c' +
            ' WHERE ' +
            buildBranchMetricWhere(branchName) +
            ' AND Snapshot_Date__c >= :startDate' +
            ' AND Snapshot_Date__c != null' +
            ' ORDER BY Snapshot_Date__c ASC';
        return Database.query(q);
    }

    /**
     * @description Get Branch_Metric__c records within a date range ordered by date ASC.
     * @param branchName Optional branch filter
     * @param startDate Start of date range (inclusive)
     * @param endDate End of date range (inclusive)
     * @return List ordered by Snapshot_Date__c ASC
     */
    public static List<Branch_Metric__c> getBranchMetricsByDateRange(String branchName, Date startDate, Date endDate) {
        checkBranchMetricAccess();
        String q =
            'SELECT ' +
            BRANCH_METRIC_FIELDS +
            ' FROM Branch_Metric__c' +
            ' WHERE ' +
            buildBranchMetricWhere(branchName) +
            ' AND Snapshot_Date__c >= :startDate' +
            ' AND Snapshot_Date__c <= :endDate' +
            ' ORDER BY Snapshot_Date__c ASC';
        return Database.query(q);
    }

    /**
     * @description Get Branch_Metric__c records within a date range ordered by date DESC.
     * Used by getComparisonMetrics to retrieve the full window then filter in Apex.
     * @param branchName Optional branch filter
     * @param startDate Start of date range (inclusive)
     * @param endDate End of date range (inclusive)
     * @return List ordered by Snapshot_Date__c DESC
     */
    public static List<Branch_Metric__c> getBranchMetricsByDateRangeDesc(
        String branchName,
        Date startDate,
        Date endDate
    ) {
        checkBranchMetricAccess();
        String q =
            'SELECT ' +
            BRANCH_METRIC_FIELDS +
            ' FROM Branch_Metric__c' +
            ' WHERE ' +
            buildBranchMetricWhere(branchName) +
            ' AND Snapshot_Date__c >= :startDate' +
            ' AND Snapshot_Date__c <= :endDate' +
            ' ORDER BY Snapshot_Date__c DESC';
        return Database.query(q);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Agency-level Branch_Metric__c queries
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Get all Branch_Metric__c records for an agency within a date range.
     * Returns multiple records per date (one per branch) for aggregation.
     * @param agencyName Agency name to filter by
     * @param startDate Start of date range (inclusive)
     * @param endDate End of date range (inclusive)
     * @return List ordered by Snapshot_Date__c ASC
     */
    public static List<Branch_Metric__c> getBranchMetricsByAgencyAndDateRange(
        String agencyName,
        Date startDate,
        Date endDate
    ) {
        checkBranchMetricAccess();
        String q =
            'SELECT ' +
            BRANCH_METRIC_FIELDS +
            ' FROM Branch_Metric__c' +
            ' WHERE ' +
            buildBranchMetricWhereForAgency(agencyName) +
            ' AND Snapshot_Date__c >= :startDate' +
            ' AND Snapshot_Date__c <= :endDate' +
            ' ORDER BY Snapshot_Date__c ASC';
        return Database.query(q);
    }

    /**
     * @description Get all Branch_Metric__c records for an agency within a date range (DESC).
     * Used by getComparisonMetrics to pick the latest record per period window per branch.
     * @param agencyName Agency name to filter by
     * @param startDate Start of date range (inclusive)
     * @param endDate End of date range (inclusive)
     * @return List ordered by Snapshot_Date__c DESC
     */
    public static List<Branch_Metric__c> getBranchMetricsByAgencyAndDateRangeDesc(
        String agencyName,
        Date startDate,
        Date endDate
    ) {
        checkBranchMetricAccess();
        String q =
            'SELECT ' +
            BRANCH_METRIC_FIELDS +
            ' FROM Branch_Metric__c' +
            ' WHERE ' +
            buildBranchMetricWhereForAgency(agencyName) +
            ' AND Snapshot_Date__c >= :startDate' +
            ' AND Snapshot_Date__c <= :endDate' +
            ' ORDER BY Snapshot_Date__c DESC';
        return Database.query(q);
    }

    /**
     * @description Get Branch_Metric__c trend data for an agency for chart rendering.
     * @param agencyName Agency name to filter by
     * @param startDate Earliest snapshot date to include
     * @return List ordered by Snapshot_Date__c ASC
     */
    public static List<Branch_Metric__c> getTrendDataByAgency(String agencyName, Date startDate) {
        checkBranchMetricAccess();
        String q =
            'SELECT ' +
            BRANCH_METRIC_FIELDS +
            ' FROM Branch_Metric__c' +
            ' WHERE ' +
            buildBranchMetricWhereForAgency(agencyName) +
            ' AND Snapshot_Date__c >= :startDate' +
            ' AND Snapshot_Date__c != null' +
            ' ORDER BY Snapshot_Date__c ASC';
        return Database.query(q);
    }

    /**
     * @description Get the most recent Branch_Metric__c records for an agency (peer benchmarks).
     * Returns all branch records for the latest snapshot date so they can be aggregated.
     * @param agencyName Agency name to filter by
     * @return List of records for the latest snapshot date
     */
    public static List<Branch_Metric__c> getLatestBranchMetricsByAgency(String agencyName) {
        checkBranchMetricAccess();
        // First get the latest snapshot date for this agency
        String dateQ =
            'SELECT Snapshot_Date__c' +
            ' FROM Branch_Metric__c' +
            ' WHERE ' +
            buildBranchMetricWhereForAgency(agencyName) +
            ' AND Snapshot_Date__c != null' +
            ' ORDER BY Snapshot_Date__c DESC' +
            ' LIMIT 1';
        List<Branch_Metric__c> dateRecs = Database.query(dateQ);
        if (dateRecs.isEmpty()) {
            return new List<Branch_Metric__c>();
        }

        Date latestDate = dateRecs[0].Snapshot_Date__c;
        String q =
            'SELECT ' +
            BRANCH_METRIC_FIELDS +
            ' FROM Branch_Metric__c' +
            ' WHERE ' +
            buildBranchMetricWhereForAgency(agencyName) +
            ' AND Snapshot_Date__c = :latestDate';
        return Database.query(q);
    }

    /**
     * @description Get agency-to-branch mapping from Branch_Metric__c.
     * @return AggregateResult list with Agency__c and Branch_Name__c
     */
    public static List<AggregateResult> getAgencyBranchMapping() {
        checkBranchMetricAccess();
        String q =
            'SELECT Agency__c, Branch_Name__c' +
            ' FROM Branch_Metric__c' +
            ' WHERE Is_TestData__c = false' +
            ' AND Agency__c != null' +
            ' AND Branch_Name__c != null' +
            ' GROUP BY Agency__c, Branch_Name__c' +
            ' ORDER BY Agency__c, Branch_Name__c';
        return Database.query(q);
    }

    /**
     * @description Get Branch_Metric__c records for the end of month before last for an agency.
     * Used to get TotalActivePoliciesLastMonthEnd for the retention rate pipeline formula.
     * E.g., if today is April 6, returns Feb 28 snapshots (last day of month before last).
     * @param agencyName Agency name to filter by
     * @return List of records for the end of month before last
     */
    public static List<Branch_Metric__c> getEndOfMonthBeforeLastByAgency(String agencyName) {
        checkBranchMetricAccess();
        Date firstOfThisMonth = Date.today().toStartOfMonth();
        Date firstOfLastMonth = firstOfThisMonth.addMonths(-1);
        Date lastDayOfMonthBeforeLast = firstOfLastMonth.addDays(-1);

        String q =
            'SELECT Branch_Name__c, Total_Active_Policies__c' +
            ' FROM Branch_Metric__c' +
            ' WHERE ' +
            buildBranchMetricWhereForAgency(agencyName) +
            ' AND IsLastDayOfMonth__c = true' +
            ' AND Snapshot_Date__c = :lastDayOfMonthBeforeLast';
        return Database.query(q);
    }

    /**
     * @description Get Branch_Metric__c records for the end of last month for an agency.
     * Used to get TotalActivePoliciesLastMonthEnd for the current-month retention rate pipeline formula.
     * E.g., if today is April 6, returns Mar 31 snapshots (last day of last month).
     * @param agencyName Agency name to filter by
     * @return List of records for the end of last month
     */
    public static List<Branch_Metric__c> getEndOfLastMonthByAgency(String agencyName) {
        checkBranchMetricAccess();
        Date firstOfThisMonth = Date.today().toStartOfMonth();
        Date lastDayOfLastMonth = firstOfThisMonth.addDays(-1);

        String q =
            'SELECT Branch_Name__c, Total_Active_Policies__c' +
            ' FROM Branch_Metric__c' +
            ' WHERE ' +
            buildBranchMetricWhereForAgency(agencyName) +
            ' AND IsLastDayOfMonth__c = true' +
            ' AND Snapshot_Date__c = :lastDayOfLastMonth';
        return Database.query(q);
    }

    /**
     * @description Get Branch_Metric__c end-of-month records for a specific date for an agency.
     * Parameterized version of getEndOfLastMonthByAgency — used when the base period
     * is not relative to today (e.g., historical retention aggregation).
     * @param agencyName Agency name to filter by
     * @param endOfMonthDate The exact end-of-month date to fetch
     * @return List of records for that end-of-month date
     */
    public static List<Branch_Metric__c> getEndOfMonthByAgency(String agencyName, Date endOfMonthDate) {
        checkBranchMetricAccess();
        String q =
            'SELECT Branch_Name__c, Total_Active_Policies__c' +
            ' FROM Branch_Metric__c' +
            ' WHERE ' +
            buildBranchMetricWhereForAgency(agencyName) +
            ' AND IsLastDayOfMonth__c = true' +
            ' AND Snapshot_Date__c = :endOfMonthDate';
        return Database.query(q);
    }
}
