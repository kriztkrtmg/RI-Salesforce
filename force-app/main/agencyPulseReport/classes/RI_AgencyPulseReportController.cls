/**
 * @description Controller for Agency Pulse Report LWC Component
 * @author System
 * @date 2026
 */

@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_AgencyPulseReportController {
    /**
     * @description Get list of available branches from Branch_Metric__c
     * @return List of unique branch names
     */
    @AuraEnabled(cacheable=true)
    public static List<String> getAvailableBranches() {
        try {
            return toStringList(RI_AgencyPulseReportBranchQueryService.getAvailableBranches(), 'Branch_Name__c');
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
            return toStringList(RI_AgencyPulseReportBranchQueryService.getAvailableAgencies(), 'Agency__c');
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching agencies: ' + e.getMessage());
        }
    }

    /**
     * @description Get Branch_Metric__c snapshot records filtered by branch and period.
     * @param branchName Branch name to filter by (optional)
     * @param periodType Type of period (Monthly, Quarterly, Yearly)
     * @param periodValue Value of the period (month name, quarter range, or year)
     * @return List of Branch_Metric__c records ordered by snapshot date ascending
     */
    @AuraEnabled(cacheable=true)
    public static List<Branch_Metric__c> getBranchMetricRecords(
        String branchName,
        String periodType,
        String periodValue
    ) {
        try {
            List<Date> dateRange = RI_AgencyPulseReportQueryHelper.getPeriodDateRange(periodType, periodValue);
            return RI_AgencyPulseReportBranchQueryService.getBranchMetricsByDateRange(
                branchName,
                dateRange[0],
                dateRange[1]
            );
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching branch metric records: ' + e.getMessage());
        }
    }

    /**
     * @description Get Branch_Metric__c records for the current and two preceding periods for comparison.
     * @param branchName Branch name to filter by (optional)
     * @param periodType Type of period (Monthly, Quarterly, Yearly)
     * @param periodValue Value of the period (month name, quarter range, or year)
     * @return List of up to 3 Branch_Metric__c records ordered by snapshot date ascending
     */
    @AuraEnabled(cacheable=false)
    public static List<Branch_Metric__c> getComparisonMetrics(
        String branchName,
        String periodType,
        String periodValue
    ) {
        List<Branch_Metric__c> branchMetricRecords = new List<Branch_Metric__c>();
        try {
            List<List<Date>> windows = RI_AgencyPulseReportQueryHelper.getThreePeriodWindows(periodType, periodValue);
            if (windows.isEmpty()) {
                return branchMetricRecords;
            }

            Date overallStart = windows[0][0];
            Date overallEnd = windows[windows.size() - 1][1];

            List<Branch_Metric__c> allRecords = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByDateRangeDesc(
                branchName,
                overallStart,
                overallEnd
            );

            for (List<Date> window : windows) {
                Date windowStart = window[0];
                Date windowEnd = window[1];
                for (Branch_Metric__c rec : allRecords) {
                    if (rec.Snapshot_Date__c >= windowStart && rec.Snapshot_Date__c <= windowEnd) {
                        branchMetricRecords.add(rec);
                        break;
                    }
                }
            }

            branchMetricRecords.sort(new SnapshotDateComparator());

            if (branchMetricRecords.size() > 3) {
                branchMetricRecords = new List<Branch_Metric__c>{
                    branchMetricRecords[branchMetricRecords.size() - 3],
                    branchMetricRecords[branchMetricRecords.size() - 2],
                    branchMetricRecords[branchMetricRecords.size() - 1]
                };
            }

            return branchMetricRecords;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching branch metric records: ' + e.getMessage());
        }
    }

    private class SnapshotDateComparator implements Comparator<Branch_Metric__c> {
        /**
         * @description Compare two Branch_Metric__c records by snapshot date ascending.
         * @param a First record
         * @param b Second record
         * @return -1, 0, or 1
         */
        public Integer compare(Branch_Metric__c a, Branch_Metric__c b) {
            if (a.Snapshot_Date__c == b.Snapshot_Date__c) {
                return 0;
            }
            return (a.Snapshot_Date__c < b.Snapshot_Date__c) ? -1 : 1;
        }
    }

    /**
     * @description Get Distribution_Snapshot__c records grouped by dimension type (LOB, Carrier, State).
     * @param branchName Branch name to filter by (optional)
     * @param periodType Type of period (Monthly, Quarterly, Yearly)
     * @param periodValue Value of the period (month name, quarter range, or year)
     * @return Map of dimension type to list of Distribution_Snapshot__c records
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, List<Distribution_Snapshot__c>> getDistributionSnapshots(
        String branchName,
        String periodType,
        String periodValue
    ) {
        try {
            List<Date> dateRange = RI_AgencyPulseReportQueryHelper.getPeriodDateRange(periodType, periodValue);
            List<Distribution_Snapshot__c> snapshots = RI_AgencyPulseReportBranchQueryService.getDistributionSnapshotsByDateRange(
                branchName,
                dateRange[0],
                dateRange[1]
            );
            return groupSnapshotsByDimensionType(snapshots);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching distribution snapshots ready: ' + e.getMessage());
        }
    }

    /**
     * @description Get live policy metrics directly from VRNA__Policy__c for the Agency Highlights section.
     * Returns counts and breakdowns computed at query time (no caching).
     * @param branchName Branch to filter by (matches VRNA__Branch__c)
     * @param periodType Type of period (Monthly, Quarterly, Yearly)
     * @param periodValue Value of the period
     * @return Map of metric keys to values
     */
    @AuraEnabled(cacheable=false)
    public static Map<String, Object> getLivePolicyMetrics(
        String branchName,
        String periodType,
        String periodValue
    ) {
        try {
            Map<String, Object> result = new Map<String, Object>();
            List<Date> dateRange = RI_AgencyPulseReportQueryHelper.getPeriodDateRange(periodType, periodValue);
            Date startDate = dateRange[0];
            Date endDate = dateRange[1];
            System.debug(LoggingLevel.DEBUG, 'getLivePolicyMetrics date range: ' + startDate + ' to ' + endDate);

            result.put('newPoliciesCount', sumAggregateCount(
                RI_AgencyPulseReportQueryService.getNewPolicies(branchName), 'NewPolicies'
            ));
            result.put('lostPoliciesCount', sumAggregateCount(
                RI_AgencyPulseReportQueryService.getLostPolicies(branchName), 'LostPolicies'
            ));

            buildActivePoliciesMetrics(result, branchName);
            result.put('lobBreakdown', buildBreakdown(
                RI_AgencyPulseReportQueryService.getLobBreakdown(branchName), 'lob', 'LineofBusiness'
            ));
            result.put('carrierBreakdown', buildBreakdown(
                RI_AgencyPulseReportQueryService.getCarrierBreakdown(branchName), 'carrier', 'BillingCarrier'
            ));

            return result;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching live policy metrics: ' + e.getMessage());
        }
    }

    private static Integer sumAggregateCount(List<AggregateResult> results, String key) {
        Integer total = 0;
        for (AggregateResult ar : results) {
            total += ar.get(key) != null ? (Integer) ar.get(key) : 0;
        }
        return total;
    }

    private static void buildActivePoliciesMetrics(Map<String, Object> result, String branchName) {
        Integer totalActivePolicies = 0;
        Integer totalCustomers = 0;
        Decimal totalActivePremium = 0;
        for (AggregateResult ar : RI_AgencyPulseReportQueryService.getActivePoliciesMetrics(branchName)) {
            totalActivePolicies += ar.get('policyCount') != null ? (Integer) ar.get('policyCount') : 0;
            totalCustomers += ar.get('customerCount') != null ? (Integer) ar.get('customerCount') : 0;
            totalActivePremium += ar.get('totalPremium') != null ? (Decimal) ar.get('totalPremium') : 0;
        }
        result.put('totalActivePolicies', totalActivePolicies);
        result.put('totalCustomers', totalCustomers);
        result.put('totalActivePremium', totalActivePremium);
    }

    /**
     * @description Extracts non-blank string values from an AggregateResult list by key.
     */
    private static List<String> toStringList(List<AggregateResult> results, String key) {
        List<String> items = new List<String>();
        for (AggregateResult ar : results) {
            String val = (String) ar.get(key);
            if (String.isNotBlank(val)) {
                items.add(val);
            }
        }
        return items;
    }

    /**
     * @description Builds a top-10-per-branch breakdown from an AggregateResult list.
     * @param dimensionKey Output map key for the dimension value (e.g. 'lob', 'carrier')
     * @param aliasKey     AggregateResult alias holding the dimension value
     */
    private static List<Map<String, Object>> buildBreakdown(
        List<AggregateResult> results,
        String dimensionKey,
        String aliasKey
    ) {
        List<Map<String, Object>> breakdown = new List<Map<String, Object>>();
        Map<String, Integer> branchCount = new Map<String, Integer>();
        for (AggregateResult ar : results) {
            String branch = (String) ar.get('Branch');
            Integer count = branchCount.containsKey(branch) ? branchCount.get(branch) : 0;
            if (count < 10) {
                breakdown.add(new Map<String, Object>{
                    'branch' => branch,
                    dimensionKey => ar.get(aliasKey),
                    'premium' => ar.get('TotalAnnualizedPremium')
                });
                branchCount.put(branch, count + 1);
            }
        }
        return breakdown;
    }

    /**
     * @description Get Distribution_Snapshot__c trend data for the Book of Business Growth chart.
     * Returns LOB-dimension snapshots across the past N months.
     * @param branchName Branch to filter by
     * @param monthsBack Number of months to look back (default 12)
     * @return List of Distribution_Snapshot__c records ordered by date ascending
     */
    @AuraEnabled(cacheable=true)
    public static List<Distribution_Snapshot__c> getDistributionTrend(String branchName, Integer monthsBack) {
        try {
            Integer months = (monthsBack == null || monthsBack <= 0) ? 12 : monthsBack;
            Date startDate = Date.today().addMonths(-months);
            return RI_AgencyPulseReportBranchQueryService.getDistributionTrend(branchName, startDate);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching distribution trend: ' + e.getMessage());
        }
    }

    private static Map<String, List<Distribution_Snapshot__c>> groupSnapshotsByDimensionType(
        List<Distribution_Snapshot__c> snapshots
    ) {
        Map<String, List<Distribution_Snapshot__c>> grouped = new Map<String, List<Distribution_Snapshot__c>>{
            'LOB' => new List<Distribution_Snapshot__c>(),
            'Carrier' => new List<Distribution_Snapshot__c>(),
            'State' => new List<Distribution_Snapshot__c>()
        };
        for (Distribution_Snapshot__c snapshot : snapshots) {
            String key = snapshot.Dimension_Type__c != null ? snapshot.Dimension_Type__c.toUpperCase() : null;
            if (key != null && grouped.containsKey(key)) {
                grouped.get(key).add(snapshot);
            }
        }
        return grouped;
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
            List<Branch_Metric__c> metrics = RI_AgencyPulseReportBranchQueryService.getLatestSnapshotDateRecord(
                branchName
            );
            if (!metrics.isEmpty() && metrics[0].Snapshot_Date__c != null) {
                return String.valueOf(metrics[0].Snapshot_Date__c);
            }
            return null;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching latest snapshot date: ' + e.getMessage());
        }
    }

    /**
     * @description Get a single Branch_Metric__c record for a branch at a given snapshot date.
     * @param branchName Branch name to filter by (optional)
     * @param snapshotDate Snapshot date in YYYY-MM-DD format (optional, uses latest if null)
     * @return Branch_Metric__c record or null if not found
     */
    @AuraEnabled(cacheable=true)
    public static Branch_Metric__c getBranchMetrics(String branchName, String snapshotDate) {
        try {
            List<Branch_Metric__c> metrics;
            if (String.isNotBlank(snapshotDate)) {
                Date snapshot = Date.valueOf(snapshotDate);
                metrics = RI_AgencyPulseReportBranchQueryService.getBranchMetricsOnDate(branchName, snapshot);
            } else {
                metrics = RI_AgencyPulseReportBranchQueryService.getLatestBranchMetricsRecord(branchName);
            }
            return metrics.isEmpty() ? null : metrics[0];
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching branch metrics: ' + e.getMessage());
        }
    }

    /**
     * @description Get Branch_Metric__c trend data for a branch over multiple months.
     * @param branchName Branch name to filter by (optional)
     * @param monthsBack Number of months to look back (default 12)
     * @return List of Branch_Metric__c records ordered by snapshot date ascending
     */
    @AuraEnabled(cacheable=true)
    public static List<Branch_Metric__c> getTrendData(String branchName, Integer monthsBack) {
        try {
            Integer months = (monthsBack == null || monthsBack <= 0) ? 12 : monthsBack;
            Date startDate = Date.today().addMonths(-months);
            return RI_AgencyPulseReportBranchQueryService.getTrendData(branchName, startDate);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching trend data: ' + e.getMessage());
        }
    }

    /**
     * @description Get the most recent Branch_Metric__c record for a branch (no period filter).
     * Used for Peer Benchmarks which always show the latest available snapshot.
     * @param branchName Branch name to filter by (optional)
     * @return Most recent Branch_Metric__c record or null if not found
     */
    @AuraEnabled(cacheable=true)
    public static Branch_Metric__c getLatestBranchMetric(String branchName) {
        try {
            List<Branch_Metric__c> records = RI_AgencyPulseReportBranchQueryService.getLatestBranchMetric(branchName);
            return records.isEmpty() ? null : records[0];
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching latest branch metric: ' + e.getMessage());
        }
    }

    /**
     * @description Get org-wide benchmark values derived from live VRNA__Policy__c records.
     * Returns Policies Per Customer, Premium Per Customer, and Personal/Commercial split
     * across all branches — used as comparison benchmarks in the Peer Benchmarks section.
     * Cached because org-wide figures are stable within a session.
     * @return Map with keys: policiesPerCustomer, premiumPerCustomer, personalPct, commercialPct
     */
    @AuraEnabled(cacheable=false)
    public static Map<String, Object> getOrgWideBenchmarks() {
        try {
            Map<String, Object> result = new Map<String, Object>();

            List<AggregateResult> summary = RI_AgencyPulseBenchmarkService.getOrgWidePoliciesAndPremium();
            if (!summary.isEmpty()) {
                AggregateResult row = summary[0];
                Integer policyCount   = row.get('policyCount')   != null ? (Integer) row.get('policyCount')   : 0;
                Integer customerCount = row.get('customerCount')  != null ? (Integer) row.get('customerCount')  : 0;
                Decimal totalPremium  = row.get('totalPremium')   != null ? (Decimal) row.get('totalPremium')   : 0;
                result.put('policiesPerCustomer', customerCount > 0 ? (Decimal) policyCount / customerCount : 0);
                result.put('premiumPerCustomer',  customerCount > 0 ? totalPremium / customerCount : 0);
            }

            List<AggregateResult> deptRows = RI_AgencyPulseBenchmarkService.getOrgWideDepartmentPremium();
            Decimal totalDeptPremium  = 0;
            Decimal personalPremium   = 0;
            Decimal commercialPremium = 0;
            for (AggregateResult dr : deptRows) {
                String dept  = (String) dr.get('dept');
                Decimal prem = dr.get('deptPremium') != null ? (Decimal) dr.get('deptPremium') : 0;
                totalDeptPremium += prem;
                if (dept == 'Personal')   personalPremium   = prem;
                if (dept == 'Commercial') commercialPremium = prem;
            }
            result.put('personalPct',   totalDeptPremium > 0 ? (personalPremium   / totalDeptPremium) * 100 : 0);
            result.put('commercialPct', totalDeptPremium > 0 ? (commercialPremium / totalDeptPremium) * 100 : 0);

            return result;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching org-wide benchmarks: ' + e.getMessage());
        }
    }

    /**
     * @description Get list of branch/agency names accessible to a given user via Agency_Member__c.
     * @param userId Id of the user to look up
     * @return List of branch name strings
     */
    @AuraEnabled(cacheable=true)
    public static List<String> getBranchForUser(String userId) {
        Set<String> branches = new Set<String>();
        try {
            for (Agency_Member__c agencyMember : RI_AgencyPulseReportBranchQueryService.getAgencyMembersForUser(userId)) {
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
     * @description Get distribution snapshots grouped by Carrier/LOB/State combination.
     * @param branchName Branch name to filter by (optional)
     * @param snapshotDate Snapshot date in YYYY-MM-DD format (optional, uses latest if null)
     * @return List of Distribution_Snapshot__c records with all dimension types
     */
    @AuraEnabled(cacheable=true)
    public static List<Distribution_Snapshot__c> getDistributionByCarrierLOBState(
        String branchName,
        String snapshotDate
    ) {
        try {
            Date targetDate;
            if (String.isNotBlank(snapshotDate)) {
                targetDate = Date.valueOf(snapshotDate);
            } else {
                List<Distribution_Snapshot__c> latestRec = RI_AgencyPulseReportBranchQueryService.getLatestDistributionSnapshotDateRecord(
                    branchName
                );
                if (latestRec.isEmpty() || latestRec[0].Snapshot_Date__c == null) {
                    return new List<Distribution_Snapshot__c>();
                }
                targetDate = latestRec[0].Snapshot_Date__c;
            }
            return RI_AgencyPulseReportBranchQueryService.getDistributionByCarrierLOBStateOnDate(
                branchName,
                targetDate
            );
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching distribution by Carrier/LOB/State: ' + e.getMessage());
        }
    }
}
