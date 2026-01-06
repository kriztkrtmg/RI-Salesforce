/**
 * @description Controller for Agency Pulse Report LWC Component
 * @author System
 * @date 2025
 */
public with sharing class RI_AgencyPulseReportController {
    /**
     * @description Get list of available branches from Branch_Metric__c
     * @return List of unique branch names
     */
    @AuraEnabled(cacheable=true)
    public static List<String> getAvailableBranches() {
        try {
            List<String> branches = new List<String>();
            List<AggregateResult> results = [
                SELECT Branch_Name__c
                FROM Branch_Metric__c
                WHERE Branch_Name__c != NULL AND Is_TestData__c = FALSE
                GROUP BY Branch_Name__c
                ORDER BY Branch_Name__c
            ];

            for (AggregateResult ar : results) {
                String branchName = (String) ar.get('Branch_Name__c');
                if (String.isNotBlank(branchName)) {
                    branches.add(branchName);
                }
            }

            return branches;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching branches: ' + e.getMessage());
        }
    }

    /**
     * @description Get list of available agencies from Branch_Metric__c
     * @return List of unique agency names
     */
    @AuraEnabled(cacheable=true)
    public static List<String> getAvailableAgencies() {
        try {
            List<String> agencies = new List<String>();
            List<AggregateResult> results = [
                SELECT Agency__c
                FROM Branch_Metric__c
                WHERE Agency__c != NULL AND Is_TestData__c = FALSE
                GROUP BY Agency__c
                ORDER BY Agency__c
            ];

            for (AggregateResult ar : results) {
                String agencyName = (String) ar.get('Agency__c');
                if (String.isNotBlank(agencyName)) {
                    agencies.add(agencyName);
                }
            }

            return agencies;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching agencies: ' + e.getMessage());
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<Branch_Metric__c> getBranchMetricRecords(
        String branchName,
        String periodType,
        String periodValue
    ) {
        List<Branch_Metric__c> branchMetricRecords = new List<Branch_Metric__c>();
        try {
            // Build the date filter based on period type and value
            String dateFilter = RI_AgencyPulseReportQueryHelper.buildBranchMetricDateFilter(periodType, periodValue);

            // Build the main query
            String query =
                'SELECT Id, Agency__c, Branch_Name__c, ' +
                'Benefits_Customer__c, ' +
                'Benefits_Policies_Count__c, ' +
                'Benefits_Premium__c, ' +
                'Benefits_Split_Percentage__c, ' +
                'Cancelled_Policies__c, ' +
                'Commercial_Customer__c, ' +
                'Commercial_Policies_Count__c, ' +
                'Commercial_Premium__c, ' +
                'Commercial_Split_Percentage__c, ' +
                'Customer_Longevity__c, ' +
                'Customer_Retention_Rate__c, ' +
                'Customers_With_Email__c, ' +
                'Daily_Cancelled_Policies__c, ' +
                'Daily_Lost_Customers__c, ' +
                'Daily_New_Customers__c, ' +
                'Daily_New_Policies__c, ' +
                'Daily_Renewed_Policies__c, ' +
                'Daily_Retained_Customers__c, ' +
                'Daily_Rewritten_Policies__c, ' +
                'Lost_Customers_Count__c, ' +
                'New_Customers_Count__c, ' +
                'New_Policies_Count__c, ' +
                'Personal_Customer__c, ' +
                'Personal_Policies_Count__c, ' +
                'Personal_Premium__c, ' +
                'Personal_Split_Percentage__c, ' +
                'Policies_Per_Customer__c, ' +
                'Premium_Per_Customer__c, ' +
                'Premium_Per_Policy__c, ' +
                'Renew_Policies_Count__c, ' +
                'Retained_Customers_Count__c, ' +
                'Rewritten_Policies_Count__c, ' +
                'Snapshot_Date__c, ' +
                'Total_Active_Policies__c, ' +
                'Total_Annualized_Premium__c, ' +
                'Total_Customers__c, ' +
                'Total_Premium__c, ' +
                'Trucking_Customer__c, ' +
                'Trucking_Policies_Count__c, ' +
                'Trucking_Premium__c, ' +
                'Trucking_Split_Percentage__c ' +
                'FROM Branch_Metric__c ' +
                'WHERE Is_TestData__c = false';

            // Add branch filter if provided
            if (String.isNotBlank(branchName)) {
                query += ' AND Branch_Name__c = :branchName';
            }

            // Add date filter
            if (String.isNotBlank(dateFilter)) {
                query += ' AND ' + dateFilter;
            }
            query += ' ORDER BY Snapshot_Date__c ASC';
            branchMetricRecords = Database.query(query);
            return branchMetricRecords;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching branch metric records: ' + e.getMessage());
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<Branch_Metric__c> getComparisonMetrics(
        String branchName,
        String periodType,
        String periodValue
    ) {
        List<Branch_Metric__c> branchMetricRecords = new List<Branch_Metric__c>();
        try {
            // Build the date filter based on period type and value
            String dateFilter = RI_AgencyPulseReportQueryHelper.buildDemographicDateFilter(periodType, periodValue);

            // Build the main query
            String query =
                'SELECT Id, Agency__c, Branch_Name__c, ' +
                'Benefits_Customer__c, ' +
                'Benefits_Policies_Count__c, ' +
                'Benefits_Premium__c, ' +
                'Benefits_Split_Percentage__c, ' +
                'Cancelled_Policies__c, ' +
                'Commercial_Customer__c, ' +
                'Commercial_Policies_Count__c, ' +
                'Commercial_Premium__c, ' +
                'Commercial_Split_Percentage__c, ' +
                'Customer_Longevity__c, ' +
                'Customer_Retention_Rate__c, ' +
                'Customers_With_Email__c, ' +
                'Daily_Cancelled_Policies__c, ' +
                'Daily_Lost_Customers__c, ' +
                'Daily_New_Customers__c, ' +
                'Daily_New_Policies__c, ' +
                'Daily_Renewed_Policies__c, ' +
                'Daily_Retained_Customers__c, ' +
                'Daily_Rewritten_Policies__c, ' +
                'Lost_Customers_Count__c, ' +
                'New_Customers_Count__c, ' +
                'New_Policies_Count__c, ' +
                'Personal_Customer__c, ' +
                'Personal_Policies_Count__c, ' +
                'Personal_Premium__c, ' +
                'Personal_Split_Percentage__c, ' +
                'Policies_Per_Customer__c, ' +
                'Premium_Per_Customer__c, ' +
                'Premium_Per_Policy__c, ' +
                'Renew_Policies_Count__c, ' +
                'Retained_Customers_Count__c, ' +
                'Rewritten_Policies_Count__c, ' +
                'Snapshot_Date__c, ' +
                'Total_Active_Policies__c, ' +
                'Total_Annualized_Premium__c, ' +
                'Total_Customers__c, ' +
                'Total_Premium__c, ' +
                'Trucking_Customer__c, ' +
                'Trucking_Policies_Count__c, ' +
                'Trucking_Premium__c, ' +
                'Trucking_Split_Percentage__c ' +
                'FROM Branch_Metric__c ' +
                'WHERE Is_TestData__c = false';

            // Add branch filter if provided
            if (String.isNotBlank(branchName)) {
                query += ' AND Branch_Name__c = :branchName';
            }

            // Add date filter
            if (String.isNotBlank(dateFilter)) {
                query += ' AND ' + dateFilter;
            }
            query += ' ORDER BY Snapshot_Date__c ASC';
            branchMetricRecords = Database.query(query);
            return branchMetricRecords;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching branch metric records: ' + e.getMessage());
        }
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, List<Distribution_Snapshot__c>> getDistributionSnapshotsReady(
        String branchName,
        String periodType,
        String periodValue
    ) {
        Map<String, List<Distribution_Snapshot__c>> result = new Map<String, List<Distribution_Snapshot__c>>();
        try {
            String dateFilter = RI_AgencyPulseReportQueryHelper.buildDistributionSnapshotDateFilter(
                periodType,
                periodValue
            );

            // Build the main query
            String query =
                'SELECT Id, Agency__c, Branch__c, Snapshot_Date__c, ' +
                'Dimension_Type__c, Dimension_Value__c, ' +
                'Policy_Count__c, Customer_Count__c, ' +
                'Initial_Premium__c, Annualized_Premium__c, ' +
                'Policy_Distribution_Percentage__c, Account_Distribution_Percentage__c ' +
                'FROM Distribution_Snapshot__c ' +
                'WHERE Is_TestData__c = false AND Dimension_Type__c IN (\'LOB\', \'Carrier\', \'State\')';

            if (String.isNotBlank(branchName)) {
                query += ' AND Branch__c = :branchName';
            }
            if (String.isNotBlank(dateFilter)) {
                query += ' AND ' + dateFilter;
            }
            List<Distribution_Snapshot__c> snapshots = Database.query(query);
            return groupSnapshotsByDimensionType(snapshots);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching distribution snapshots ready: ' + e.getMessage());
        }
    }

    private static Map<String, List<Distribution_Snapshot__c>> groupSnapshotsByDimensionType(
        List<Distribution_Snapshot__c> snapshots
    ) {
        List<Distribution_Snapshot__c> lobSnapshots = new List<Distribution_Snapshot__c>();
        List<Distribution_Snapshot__c> carrierSnapshots = new List<Distribution_Snapshot__c>();
        List<Distribution_Snapshot__c> stateSnapshots = new List<Distribution_Snapshot__c>();

        for (Distribution_Snapshot__c snapshot : snapshots) {
            String dimensionType = snapshot.Dimension_Type__c;
            if (dimensionType != null) {
                if (dimensionType.equalsIgnoreCase('LOB')) {
                    lobSnapshots.add(snapshot);
                } else if (dimensionType.equalsIgnoreCase('Carrier')) {
                    carrierSnapshots.add(snapshot);
                } else if (dimensionType.equalsIgnoreCase('State')) {
                    stateSnapshots.add(snapshot);
                }
            }
        }
        return new Map<String, List<Distribution_Snapshot__c>>{
            'LOB' => lobSnapshots,
            'Carrier' => carrierSnapshots,
            'State' => stateSnapshots
        };
    }

    /**
     * @description Get latest snapshot date for a branch and/or agency
     * @param branchName Branch name to get latest snapshot for (optional)
     * @param agencyName Agency name to get latest snapshot for (optional)
     * @return Latest snapshot date as string (YYYY-MM-DD)
     */
    @AuraEnabled(cacheable=true)
    public static String getLatestSnapshotDate(String branchName, String agencyName) {
        try {
            String query =
                'SELECT Snapshot_Date__c FROM Branch_Metric__c ' +
                'WHERE Is_TestData__c = false AND Snapshot_Date__c != null';

            if (String.isNotBlank(branchName)) {
                query += ' AND Branch_Name__c = :branchName';
            }

            // if (String.isNotBlank(agencyName)) {
            //     query += ' AND Agency__c = :agencyName';
            // }

            query += ' ORDER BY Snapshot_Date__c DESC LIMIT 1';

            List<Branch_Metric__c> metrics = Database.query(query);

            if (!metrics.isEmpty() && metrics[0].Snapshot_Date__c != null) {
                return String.valueOf(metrics[0].Snapshot_Date__c);
            }

            return null;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching latest snapshot date: ' + e.getMessage());
        }
    }

    /**
     * @description Get Branch_Metric__c records for a specific branch/agency and snapshot date
     * @param branchName Branch name to filter by (optional)
     * @param agencyName Agency name to filter by (optional)
     * @param snapshotDate Snapshot date in YYYY-MM-DD format (optional, uses latest if null)
     * @return Branch_Metric__c record
     */
    @AuraEnabled(cacheable=true)
    public static Branch_Metric__c getBranchMetrics(String branchName, String snapshotDate) {
        try {
            String query =
                'SELECT Id, Name, Agency__c, Branch_Name__c, Snapshot_Date__c, ' +
                'Total_Customers__c, New_Customers_Count__c, Lost_Customers_Count__c, ' +
                'Retained_Customers_Count__c, Total_Active_Policies__c, ' +
                'Personal_Policies_Count__c, Commercial_Policies_Count__c, ' +
                'Trucking_Policies_Count__c, Benefits_Policies_Count__c, ' +
                'New_Policies_Count__c, Renew_Policies_Count__c, ' +
                'Rewritten_Policies_Count__c, Cancelled_Policies__c, ' +
                'Total_Premium__c, Total_Annualized_Premium__c, ' +
                'Personal_Premium__c, Commercial_Premium__c, ' +
                'Trucking_Premium__c, Benefits_Premium__c, ' +
                'Personal_Split_Percentage__c, Commercial_Split_Percentage__c, ' +
                'Trucking_Split_Percentage__c, Benefits_Split_Percentage__c, ' +
                'Personal_Customer__c, Commercial_Customer__c, ' +
                'Trucking_Customer__c, Benefits_Customer__c, ' +
                'Policies_Per_Customer__c, Premium_Per_Customer__c, ' +
                'Premium_Per_Policy__c, Customer_Retention_Rate__c, ' +
                'Customer_Longevity__c, Customers_With_Email__c, ' +
                'Personal_Commercial_Ratio__c, Personal_Commercial_Trucking_Ratio__c ' +
                'FROM Branch_Metric__c ' +
                'WHERE Is_TestData__c = false';

            if (String.isNotBlank(branchName)) {
                query += ' AND Branch_Name__c = :branchName';
            }

            if (String.isNotBlank(snapshotDate)) {
                Date snapshot = Date.valueOf(snapshotDate);
                query += ' AND Snapshot_Date__c = :snapshot';
            } else {
                query += ' ORDER BY Snapshot_Date__c DESC LIMIT 1';
            }

            List<Branch_Metric__c> metrics = Database.query(query);

            if (!metrics.isEmpty()) {
                return metrics[0];
            }

            return null;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching branch metrics: ' + e.getMessage());
        }
    }

    /**
     * @description Get Distribution_Snapshot__c records filtered by branch/agency, dimension type, and snapshot date
     * @param branchName Branch name to filter by (optional)
     * @param agencyName Agency name to filter by (optional)
     * @param dimensionType Dimension type (LOB, Carrier, State) - optional
     * @param snapshotDate Snapshot date in YYYY-MM-DD format (optional, uses latest if null)
     * @return List of Distribution_Snapshot__c records
     */
    @AuraEnabled(cacheable=true)
    public static List<Distribution_Snapshot__c> getDistributionSnapshots(
        String branchName,
        String dimensionType,
        String snapshotDate
    ) {
        try {
            String query =
                'SELECT Id, Name, Agency__c, Branch__c, Snapshot_Date__c, ' +
                'Dimension_Type__c, Dimension_Value__c, ' +
                'Policy_Count__c, Customer_Count__c, ' +
                'Initial_Premium__c, Annualized_Premium__c, ' +
                'Policy_Distribution_Percentage__c, Account_Distribution_Percentage__c ' +
                'FROM Distribution_Snapshot__c ' +
                'WHERE Is_TestData__c = false';

            if (String.isNotBlank(branchName)) {
                query += ' AND Branch__c = :branchName';
            }

            if (String.isNotBlank(dimensionType)) {
                query += ' AND Dimension_Type__c = :dimensionType';
            }

            if (String.isNotBlank(snapshotDate)) {
                Date snapshot = Date.valueOf(snapshotDate);
                query += ' AND Snapshot_Date__c = :snapshot';
            } else {
                // Get latest snapshot date
                String latestQuery =
                    'SELECT Snapshot_Date__c FROM Distribution_Snapshot__c ' +
                    'WHERE Is_TestData__c = false AND Snapshot_Date__c != null';
                if (String.isNotBlank(branchName)) {
                    latestQuery += ' AND Branch__c = :branchName';
                }
                latestQuery += ' ORDER BY Snapshot_Date__c DESC LIMIT 1';

                List<Distribution_Snapshot__c> latestSnapshots = Database.query(latestQuery);
                if (!latestSnapshots.isEmpty() && latestSnapshots[0].Snapshot_Date__c != null) {
                    Date latestDate = latestSnapshots[0].Snapshot_Date__c;
                    query += ' AND Snapshot_Date__c = :latestDate';
                }
            }

            query += ' ORDER BY Dimension_Type__c, Annualized_Premium__c DESC';

            return Database.query(query);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching distribution snapshots: ' + e.getMessage());
        }
    }

    /**
     * @description Get trend data for a branch/agency over multiple months
     * @param branchName Branch name to filter by (optional)
     * @param agencyName Agency name to filter by (optional)
     * @param monthsBack Number of months to look back (default 12)
     * @return List of Branch_Metric__c records ordered by date
     */
    @AuraEnabled(cacheable=true)
    public static List<Branch_Metric__c> getTrendData(String branchName, Integer monthsBack) {
        try {
            if (monthsBack == null || monthsBack <= 0) {
                monthsBack = 12;
            }

            Date startDate = Date.today().addMonths(-monthsBack);

            String query =
                'SELECT Id, Snapshot_Date__c, ' +
                'Total_Customers__c, Lost_Customers_Count__c, ' +
                'Total_Active_Policies__c, Total_Annualized_Premium__c, ' +
                'New_Customers_Count__c, New_Policies_Count__c, ' +
                'Renew_Policies_Count__c, Rewritten_Policies_Count__c, ' +
                'Cancelled_Policies__c ' +
                'FROM Branch_Metric__c ' +
                'WHERE Is_TestData__c = false ' +
                'AND Snapshot_Date__c >= :startDate ' +
                'AND Snapshot_Date__c != null';

            if (String.isNotBlank(branchName)) {
                query += ' AND Branch_Name__c = :branchName';
            }

            query += ' ORDER BY Snapshot_Date__c ASC';

            return Database.query(query);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching trend data: ' + e.getMessage());
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<String> getBranchForUser(String userId) {
        Set<String> branches = new Set<String>();
        try {
            List<Agency_Member__c> agencyMembers = [
                SELECT Agency__c, Agency__r.Name
                FROM Agency_Member__c
                WHERE User__c = :userId
            ];
            for (Agency_Member__c agencyMember : agencyMembers) {
                if (agencyMember.Agency__c != null) {
                    branches.add(agencyMember.Agency__r.Name);
                }
            }
            return new List<String>(branches);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching branch for user: ' + e.getMessage());
        }
    }

    /**
     * @description Get distribution snapshots grouped by Carrier/LOB/State combination
     * @param branchName Branch name to filter by (optional)
     * @param agencyName Agency name to filter by (optional)
     * @param snapshotDate Snapshot date in YYYY-MM-DD format (optional)
     * @return List of Distribution_Snapshot__c records with all dimension types
     */
    @AuraEnabled(cacheable=true)
    public static List<Distribution_Snapshot__c> getDistributionByCarrierLOBState(
        String branchName,
        String snapshotDate
    ) {
        try {
            String query =
                'SELECT Id, Name, Branch__c, Snapshot_Date__c, ' +
                'Dimension_Type__c, Dimension_Value__c, ' +
                'Policy_Count__c, Annualized_Premium__c, ' +
                'Policy_Distribution_Percentage__c ' +
                'FROM Distribution_Snapshot__c ' +
                'WHERE Is_TestData__c = false';

            if (String.isNotBlank(branchName)) {
                query += ' AND Branch__c = :branchName';
            }

            if (String.isNotBlank(snapshotDate)) {
                Date snapshot = Date.valueOf(snapshotDate);
                query += ' AND Snapshot_Date__c = :snapshot';
            } else {
                String latestQuery =
                    'SELECT Snapshot_Date__c FROM Distribution_Snapshot__c ' +
                    'WHERE Is_TestData__c = false AND Snapshot_Date__c != null';
                if (String.isNotBlank(branchName)) {
                    latestQuery += ' AND Branch__c = :branchName';
                }
                latestQuery += ' ORDER BY Snapshot_Date__c DESC LIMIT 1';

                List<Distribution_Snapshot__c> latestSnapshots = Database.query(latestQuery);
                if (!latestSnapshots.isEmpty() && latestSnapshots[0].Snapshot_Date__c != null) {
                    Date latestDate = latestSnapshots[0].Snapshot_Date__c;
                    query += ' AND Snapshot_Date__c = :latestDate';
                }
            }

            query += ' ORDER BY Dimension_Type__c, Dimension_Value__c';

            return Database.query(query);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching distribution by Carrier/LOB/State: ' + e.getMessage());
        }
    }
}
