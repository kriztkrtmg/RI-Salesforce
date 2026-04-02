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
        'Cancelled_Policies__c, Commercial_Customer__c, Commercial_Policies_Count__c, ' +
        'Commercial_Premium__c, Commercial_Split_Percentage__c, Customer_Longevity__c, ' +
        'Customer_Retention_Rate__c, Customers_With_Email__c, Daily_Cancelled_Policies__c, ' +
        'Daily_Lost_Customers__c, Daily_New_Customers__c, Daily_New_Policies__c, ' +
        'Daily_Renewed_Policies__c, Daily_Retained_Customers__c, Daily_Rewritten_Policies__c, ' +
        'Lost_Customers_Count__c, New_Customers_Count__c, New_Policies_Count__c, ' +
        'Personal_Commercial_Ratio__c, Personal_Commercial_Trucking_Ratio__c, ' +
        'Personal_Customer__c, Personal_Policies_Count__c, Personal_Premium__c, Personal_Split_Percentage__c, ' +
        'Policies_Per_Customer__c, Premium_Per_Customer__c, Premium_Per_Policy__c, ' +
        'Renew_Policies_Count__c, Retained_Customers_Count__c, Rewritten_Policies_Count__c, ' +
        'Total_Active_Policies__c, Total_Annualized_Premium__c, Total_Customers__c, Total_Premium__c, ' +
        'Trucking_Customer__c, Trucking_Policies_Count__c, Trucking_Premium__c, Trucking_Split_Percentage__c';

    // ─────────────────────────────────────────────────────────────────────────
    // Field sets — Distribution_Snapshot__c
    // ─────────────────────────────────────────────────────────────────────────

    private static final String DIST_RANGE_FIELDS =
        'Id, Agency__c, Branch__c, Snapshot_Date__c, Dimension_Type__c, Dimension_Value__c, ' +
        'Policy_Count__c, Customer_Count__c, Initial_Premium__c, Annualized_Premium__c, ' +
        'Policy_Distribution_Percentage__c, Account_Distribution_Percentage__c';

    private static final String DIST_ON_DATE_FIELDS =
        'Id, Name, Branch__c, Snapshot_Date__c, Dimension_Type__c, Dimension_Value__c, ' +
        'Policy_Count__c, Annualized_Premium__c, Policy_Distribution_Percentage__c';

    private static final String DIST_TREND_FIELDS =
        'Id, Branch__c, Snapshot_Date__c, Dimension_Type__c, Dimension_Value__c, ' +
        'Policy_Count__c, Annualized_Premium__c';

    // ─────────────────────────────────────────────────────────────────────────
    // Field sets — peer benchmarks / trends
    // ─────────────────────────────────────────────────────────────────────────

    private static final String PEER_BENCHMARK_FIELDS =
        'Id, Branch_Name__c, Snapshot_Date__c, Policies_Per_Customer__c, ' +
        'Premium_Per_Customer__c, Customer_Longevity__c, Personal_Premium__c, ' +
        'Commercial_Premium__c, Total_Premium__c';

    private static final String TREND_FIELDS =
        'Id, Snapshot_Date__c, Total_Customers__c, Lost_Customers_Count__c, ' +
        'Total_Active_Policies__c, Total_Annualized_Premium__c, New_Customers_Count__c, ' +
        'New_Policies_Count__c, Renew_Policies_Count__c, Rewritten_Policies_Count__c, ' +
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

    private static void checkDistributionSnapshotAccess() {
        if (!Schema.sObjectType.Distribution_Snapshot__c.isAccessible()) {
            throw new AuraHandledException('Insufficient access to Distribution Snapshot records.');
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
     * @description Builds the shared WHERE clause for Distribution_Snapshot__c queries.
     * Always includes Is_TestData__c = false; appends Branch__c filter when provided.
     * @param branchName Optional branch filter (bound as :branchName)
     * @return Assembled WHERE clause string (no leading "WHERE")
     */
    private static String buildDistSnapshotWhere(String branchName) {
        List<String> conditions = new List<String>{ 'Is_TestData__c = false' };
        if (String.isNotBlank(branchName)) {
            conditions.add('Branch__c = :branchName');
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
            ' WHERE ' + buildBranchMetricWhere(null) +
            ' AND Branch_Name__c != NULL' +
            ' GROUP BY Branch_Name__c' +
            ' ORDER BY Branch_Name__c';
        return Database.query(q);
    }

    /**
     * @description Get distinct agency names from Branch_Metric__c.
     * @return AggregateResult list with alias Agency__c
     */
    public static List<AggregateResult> getAvailableAgencies() {
        checkBranchMetricAccess();
        String q =
            'SELECT Agency__c' +
            ' FROM Branch_Metric__c' +
            ' WHERE ' + buildBranchMetricWhere(null) +
            ' AND Agency__c != NULL' +
            ' GROUP BY Agency__c' +
            ' ORDER BY Agency__c';
        return Database.query(q);
    }

    /**
     * @description Get agency names accessible to a user via Agency_Member__c.
     * @param userId User record Id
     * @return List of Agency_Member__c records
     */
    public static List<Agency_Member__c> getAgencyMembersForUser(String userId) {
        checkAgencyMemberAccess();
        return [SELECT Agency__c, Agency__r.Name FROM Agency_Member__c WHERE User__c = :userId];
    }

    /**
     * @description Get the latest snapshot date, optionally filtered by branch.
     * @param branchName Optional branch filter
     * @return List with 0 or 1 Branch_Metric__c records (Snapshot_Date__c only)
     */
    public static List<Branch_Metric__c> getLatestSnapshotDateRecord(String branchName) {
        checkBranchMetricAccess();
        String q =
            'SELECT Snapshot_Date__c' +
            ' FROM Branch_Metric__c' +
            ' WHERE ' + buildBranchMetricWhere(branchName) +
            ' AND Snapshot_Date__c != null' +
            ' ORDER BY Snapshot_Date__c DESC' +
            ' LIMIT 1';
        return Database.query(q);
    }

    /**
     * @description Get the most recent Branch_Metric__c record for peer benchmarks.
     * @param branchName Optional branch filter
     * @return List with 0 or 1 records
     */
    public static List<Branch_Metric__c> getLatestBranchMetric(String branchName) {
        checkBranchMetricAccess();
        String q =
            'SELECT ' + PEER_BENCHMARK_FIELDS +
            ' FROM Branch_Metric__c' +
            ' WHERE ' + buildBranchMetricWhere(branchName) +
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
            'SELECT ' + TREND_FIELDS +
            ' FROM Branch_Metric__c' +
            ' WHERE ' + buildBranchMetricWhere(branchName) +
            ' AND Snapshot_Date__c >= :startDate' +
            ' AND Snapshot_Date__c != null' +
            ' ORDER BY Snapshot_Date__c ASC';
        return Database.query(q);
    }

    /**
     * @description Get a single Branch_Metric__c record at a specific snapshot date.
     * @param branchName Optional branch filter
     * @param snapshot Exact snapshot date to match
     * @return List with 0 or 1 records
     */
    public static List<Branch_Metric__c> getBranchMetricsOnDate(String branchName, Date snapshot) {
        checkBranchMetricAccess();
        String q =
            'SELECT ' + BRANCH_METRIC_FIELDS +
            ' FROM Branch_Metric__c' +
            ' WHERE ' + buildBranchMetricWhere(branchName) +
            ' AND Snapshot_Date__c = :snapshot';
        return Database.query(q);
    }

    /**
     * @description Get the most recent Branch_Metric__c record (no specific date).
     * @param branchName Optional branch filter
     * @return List with 0 or 1 records
     */
    public static List<Branch_Metric__c> getLatestBranchMetricsRecord(String branchName) {
        checkBranchMetricAccess();
        String q =
            'SELECT ' + BRANCH_METRIC_FIELDS +
            ' FROM Branch_Metric__c' +
            ' WHERE ' + buildBranchMetricWhere(branchName) +
            ' ORDER BY Snapshot_Date__c DESC' +
            ' LIMIT 1';
        return Database.query(q);
    }

    /**
     * @description Get Branch_Metric__c records within a date range ordered by date ASC.
     * @param branchName Optional branch filter
     * @param startDate Start of date range (inclusive)
     * @param endDate End of date range (inclusive)
     * @return List ordered by Snapshot_Date__c ASC
     */
    public static List<Branch_Metric__c> getBranchMetricsByDateRange(
        String branchName,
        Date startDate,
        Date endDate
    ) {
        checkBranchMetricAccess();
        String q =
            'SELECT ' + BRANCH_METRIC_FIELDS +
            ' FROM Branch_Metric__c' +
            ' WHERE ' + buildBranchMetricWhere(branchName) +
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
            'SELECT ' + BRANCH_METRIC_FIELDS +
            ' FROM Branch_Metric__c' +
            ' WHERE ' + buildBranchMetricWhere(branchName) +
            ' AND Snapshot_Date__c >= :startDate' +
            ' AND Snapshot_Date__c <= :endDate' +
            ' ORDER BY Snapshot_Date__c DESC';
        return Database.query(q);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Distribution_Snapshot__c queries
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Get Distribution_Snapshot__c records within a date range.
     * @param branchName Optional branch filter
     * @param startDate Start of date range (inclusive)
     * @param endDate End of date range (inclusive)
     * @return List of Distribution_Snapshot__c records
     */
    public static List<Distribution_Snapshot__c> getDistributionSnapshotsByDateRange(
        String branchName,
        Date startDate,
        Date endDate
    ) {
        checkDistributionSnapshotAccess();
        String q =
            'SELECT ' + DIST_RANGE_FIELDS +
            ' FROM Distribution_Snapshot__c' +
            ' WHERE ' + buildDistSnapshotWhere(branchName) +
            ' AND Dimension_Type__c IN (\'LOB\', \'Carrier\', \'State\')' +
            ' AND Snapshot_Date__c >= :startDate' +
            ' AND Snapshot_Date__c <= :endDate';
        return Database.query(q);
    }

    /**
     * @description Get the latest Distribution_Snapshot__c date, optionally filtered by branch.
     * @param branchName Optional branch filter
     * @return List with 0 or 1 Distribution_Snapshot__c records (Snapshot_Date__c only)
     */
    public static List<Distribution_Snapshot__c> getLatestDistributionSnapshotDateRecord(
        String branchName
    ) {
        checkDistributionSnapshotAccess();
        String q =
            'SELECT Snapshot_Date__c' +
            ' FROM Distribution_Snapshot__c' +
            ' WHERE ' + buildDistSnapshotWhere(branchName) +
            ' AND Snapshot_Date__c != null' +
            ' ORDER BY Snapshot_Date__c DESC' +
            ' LIMIT 1';
        return Database.query(q);
    }

    /**
     * @description Get Distribution_Snapshot__c records at a specific snapshot date.
     * @param branchName Optional branch filter
     * @param snapshotDate Exact snapshot date to match
     * @return List ordered by Dimension_Type__c, Dimension_Value__c
     */
    public static List<Distribution_Snapshot__c> getDistributionByCarrierLOBStateOnDate(
        String branchName,
        Date snapshotDate
    ) {
        checkDistributionSnapshotAccess();
        String q =
            'SELECT ' + DIST_ON_DATE_FIELDS +
            ' FROM Distribution_Snapshot__c' +
            ' WHERE ' + buildDistSnapshotWhere(branchName) +
            ' AND Snapshot_Date__c = :snapshotDate' +
            ' ORDER BY Dimension_Type__c, Dimension_Value__c';
        return Database.query(q);
    }

    /**
     * @description Get Distribution_Snapshot__c LOB trend records for chart rendering.
     * @param branchName Optional branch filter
     * @param startDate Earliest snapshot date to include
     * @return List ordered by Snapshot_Date__c ASC
     */
    public static List<Distribution_Snapshot__c> getDistributionTrend(
        String branchName,
        Date startDate
    ) {
        checkDistributionSnapshotAccess();
        String q =
            'SELECT ' + DIST_TREND_FIELDS +
            ' FROM Distribution_Snapshot__c' +
            ' WHERE ' + buildDistSnapshotWhere(branchName) +
            ' AND Dimension_Type__c = \'LOB\'' +
            ' AND Snapshot_Date__c >= :startDate' +
            ' ORDER BY Snapshot_Date__c ASC';
        return Database.query(q);
    }
}