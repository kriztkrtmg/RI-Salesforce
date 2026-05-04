/**
 * @description Controller for Agency Pulse Report LWC Component.
 * Supports both branch-level and agency-level views. When agencyName is provided
 * and branchName is blank, data is aggregated across all branches in the agency.
 * @author System
 * @date 2026
 */
@SuppressWarnings(
    'PMD.CognitiveComplexity,PMD.ExcessiveParameterList,PMD.CyclomaticComplexity,PMD.StdCyclomaticComplexity,PMD.NcssMethodCount'
)
public with sharing class RI_AgencyPulseReportController {
    /**
     * @description DTO for the three retention-rate columns shown on the Policy Retention Rate row.
     * current = latest snapshot's Current_Month_Retention_Rate__c (in-progress month)
     * previous = Customer_Retention_Rate__c from the day-15 snapshot of the current month
     * twoBack = Customer_Retention_Rate__c from the day-15 snapshot of the prior month
     */
    public class RetentionRateDTO {
        @AuraEnabled
        public Decimal current;
        @AuraEnabled
        public Decimal previous;
        @AuraEnabled
        public Decimal twoBack;
    }

    /**
     * @description Get list of available branches from Branch_Metric__c.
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
     * @description Get agency-to-branch mapping for the dropdown UI.
     * @return Map of agency name to list of branch names
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, List<String>> getAgencyBranchMap() {
        try {
            Map<String, List<String>> agencyMap = new Map<String, List<String>>();
            for (AggregateResult ar : RI_AgencyPulseReportBranchQueryService.getAgencyBranchMapping()) {
                String agency = (String) ar.get('Agency__c');
                String branch = (String) ar.get('Branch_Name__c');
                if (!agencyMap.containsKey(agency)) {
                    agencyMap.put(agency, new List<String>());
                }
                agencyMap.get(agency).add(branch);
            }
            return agencyMap;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching agency branch map: ' + e.getMessage());
        }
    }

    /**
     * @description Get Branch_Metric__c snapshot records filtered by branch/agency and period.
     * When agencyName is provided, aggregates across all branches in the agency.
     * @param branchName Optional branch name filter
     * @param agencyName Optional agency name filter (triggers aggregation mode)
     * @param periodType Type of period (Monthly, Quarterly, Yearly)
     * @param periodValue Value of the period (month name, quarter range, or year)
     * @return List of Branch_Metric__c records ordered by snapshot date ascending
     */
    @AuraEnabled(cacheable=true)
    public static List<Branch_Metric__c> getBranchMetricRecords(
        String branchName,
        String agencyName,
        String periodType,
        String periodValue
    ) {
        try {
            List<Date> dateRange = RI_AgencyPulseReportQueryHelper.getPeriodDateRange(periodType, periodValue);
            if (isAgencyMode(branchName, agencyName)) {
                List<Branch_Metric__c> allRecords = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByAgencyAndDateRange(
                    agencyName,
                    dateRange[0],
                    dateRange[1]
                );
                List<Branch_Metric__c> aggregated = RI_AgencyPulseReportAggregationService.aggregateByDate(allRecords);
                applyAgencyRetention(agencyName, aggregated);
                return aggregated;
            }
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
     * @description Get Branch_Metric__c records for comparison (current + 2 preceding periods).
     * When agencyName is provided, aggregates across all branches per period window.
     * @param branchName Optional branch name filter
     * @param agencyName Optional agency name filter (triggers aggregation mode)
     * @param periodType Type of period (Monthly, Quarterly, Yearly)
     * @param periodValue Value of the period (month name, quarter range, or year)
     * @return List of up to 3 Branch_Metric__c records ordered by snapshot date ascending
     */
    @AuraEnabled(cacheable=false)
    public static List<Branch_Metric__c> getComparisonMetrics(
        String branchName,
        String agencyName,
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

            if (isAgencyMode(branchName, agencyName)) {
                List<Branch_Metric__c> allRecords = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByAgencyAndDateRangeDesc(
                    agencyName,
                    overallStart,
                    overallEnd
                );
                List<Branch_Metric__c> aggregated = RI_AgencyPulseReportAggregationService.aggregateByDate(allRecords);
                applyAgencyRetention(agencyName, aggregated);
                aggregated.sort(new SnapshotDateComparatorDesc());
                return pickOnePerWindow(aggregated, windows);
            }

            List<Branch_Metric__c> allRecords = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByDateRangeDesc(
                branchName,
                overallStart,
                overallEnd
            );
            return pickOnePerWindow(allRecords, windows);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching branch metric records: ' + e.getMessage());
        }
    }

    /**
     * @description Picks the latest record per period window, returns sorted ASC, max 3 records.
     * @param descRecords Records ordered by date descending
     * @param windows List of date range windows to pick from
     * @return List of up to 3 records, one per window, sorted ascending
     */
    private static List<Branch_Metric__c> pickOnePerWindow(
        List<Branch_Metric__c> descRecords,
        List<List<Date>> windows
    ) {
        List<Branch_Metric__c> result = new List<Branch_Metric__c>();
        for (List<Date> window : windows) {
            Date windowStart = window[0];
            Date windowEnd = window[1];
            for (Branch_Metric__c rec : descRecords) {
                if (rec.Snapshot_Date__c >= windowStart && rec.Snapshot_Date__c <= windowEnd) {
                    result.add(rec);
                    break;
                }
            }
        }
        result.sort(new SnapshotDateComparator());
        if (result.size() > 3) {
            result = new List<Branch_Metric__c>{
                result[result.size() - 3],
                result[result.size() - 2],
                result[result.size() - 1]
            };
        }
        return result;
    }

    /**
     * @description Comparator to sort Branch_Metric__c records by Snapshot_Date__c ascending.
     */
    private class SnapshotDateComparator implements Comparator<Branch_Metric__c> {
        /**
         * @description Compare two records by snapshot date ascending.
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
     * @description Comparator to sort Branch_Metric__c records by Snapshot_Date__c descending.
     */
    private class SnapshotDateComparatorDesc implements Comparator<Branch_Metric__c> {
        /**
         * @description Compare two records by snapshot date descending.
         * @param a First record
         * @param b Second record
         * @return -1, 0, or 1
         */
        public Integer compare(Branch_Metric__c a, Branch_Metric__c b) {
            if (a.Snapshot_Date__c == b.Snapshot_Date__c) {
                return 0;
            }
            return (a.Snapshot_Date__c > b.Snapshot_Date__c) ? -1 : 1;
        }
    }

    /**
     * @description Get live policy metrics from VRNA__Policy__c for the Agency Highlights section.
     * Supports both branch-level and agency-level filtering.
     * @param branchName Optional branch name filter
     * @param agencyName Optional agency name filter (triggers aggregation mode)
     * @param periodType Type of period (Monthly, Quarterly, Yearly)
     * @param periodValue Value of the period
     * @return Map of metric keys to values
     */
    @AuraEnabled(cacheable=false)
    public static Map<String, Object> getLivePolicyMetrics(
        String branchName,
        String agencyName,
        String periodType,
        String periodValue
    ) {
        try {
            Map<String, Object> result = new Map<String, Object>();

            if (isAgencyMode(branchName, agencyName)) {
                // All Branches — split queries by department to stay under 50K row limit
                result.put('newPoliciesCount', RI_AgencyPulseAllBranchQueryService.getNewPoliciesCount(agencyName));
                result.put('lostPoliciesCount', RI_AgencyPulseAllBranchQueryService.getLostPoliciesCount(agencyName));
                result.putAll(RI_AgencyPulseAllBranchQueryService.getActivePoliciesMetrics(agencyName));

                List<Map<String, Object>> lobBreakdown = buildBreakdown(
                    RI_AgencyPulseAllBranchQueryService.getLobBreakdown(agencyName),
                    'lob',
                    'LineofBusiness'
                );
                List<Map<String, Object>> carrierBreakdown = buildBreakdown(
                    RI_AgencyPulseAllBranchQueryService.getCarrierBreakdown(agencyName),
                    'carrier',
                    'BillingCarrier'
                );
                result.put('lobBreakdown', consolidateBreakdown(lobBreakdown, 'lob', 10));
                result.put('carrierBreakdown', consolidateBreakdown(carrierBreakdown, 'carrier', 10));
            } else {
                // Single branch — use existing direct queries
                result.put(
                    'newPoliciesCount',
                    sumAggregateCount(RI_AgencyPulseReportQueryService.getNewPolicies(branchName, null), 'NewPolicies')
                );
                result.put(
                    'lostPoliciesCount',
                    sumAggregateCount(
                        RI_AgencyPulseReportQueryService.getLostPolicies(branchName, null),
                        'LostPolicies'
                    )
                );
                buildActivePoliciesMetrics(result, branchName, null);

                List<Map<String, Object>> lobBreakdown = buildBreakdown(
                    RI_AgencyPulseReportQueryService.getLobBreakdown(branchName, null),
                    'lob',
                    'LineofBusiness'
                );
                List<Map<String, Object>> carrierBreakdown = buildBreakdown(
                    RI_AgencyPulseReportQueryService.getCarrierBreakdown(branchName, null),
                    'carrier',
                    'BillingCarrier'
                );
                result.put('lobBreakdown', lobBreakdown);
                result.put('carrierBreakdown', carrierBreakdown);
            }

            return result;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching live policy metrics: ' + e.getMessage());
        }
    }

    /**
     * @description Sums an integer aggregate field across all AggregateResult rows.
     * @param results AggregateResult list to sum
     * @param key Alias key for the aggregate field
     * @return Summed integer value
     */
    private static Integer sumAggregateCount(List<AggregateResult> results, String key) {
        Integer total = 0;
        for (AggregateResult ar : results) {
            total += ar.get(key) != null ? (Integer) ar.get(key) : 0;
        }
        return total;
    }

    /**
     * @description Builds active policy metrics (count, customers, premium) from aggregate results.
     * @param result Map to populate with metric values
     * @param branchName Optional branch filter
     * @param agencyName Optional agency filter
     */
    private static void buildActivePoliciesMetrics(Map<String, Object> result, String branchName, String agencyName) {
        Integer totalActivePolicies = 0;
        Integer totalCustomers = 0;
        Decimal totalActivePremium = 0;
        for (AggregateResult ar : RI_AgencyPulseReportQueryService.getActivePoliciesMetrics(branchName, agencyName)) {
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
     * @param results AggregateResult list to extract from
     * @param key Alias key for the string field
     * @return List of non-blank string values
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
     * @param results AggregateResult list with branch, dimension, and premium data
     * @param dimensionKey Output map key for the dimension value (e.g. 'lob', 'carrier')
     * @param aliasKey AggregateResult alias holding the dimension value
     * @return List of breakdown maps with branch, dimension, and premium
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
                breakdown.add(
                    new Map<String, Object>{
                        'branch' => branch,
                        dimensionKey => ar.get(aliasKey),
                        'premium' => ar.get('TotalAnnualizedPremium')
                    }
                );
                branchCount.put(branch, count + 1);
            }
        }
        return breakdown;
    }

    /**
     * @description Consolidates breakdown rows across branches by dimension, sums premium,
     * sorts DESC, and returns top N entries. Used for agency-level LOB/Carrier charts.
     * @param breakdown List of breakdown maps to consolidate
     * @param dimensionKey The key holding the dimension value (e.g. 'lob', 'carrier')
     * @param topN Maximum number of entries to return
     * @return Consolidated and sorted list of top N breakdown maps
     */
    @TestVisible
    private static List<Map<String, Object>> consolidateBreakdown(
        List<Map<String, Object>> breakdown,
        String dimensionKey,
        Integer topN
    ) {
        Map<String, Decimal> premiumByDimension = new Map<String, Decimal>();
        for (Map<String, Object> row : breakdown) {
            String dim = (String) row.get(dimensionKey);
            if (dim == null) {
                continue;
            }
            Decimal existing = premiumByDimension.containsKey(dim) ? premiumByDimension.get(dim) : 0;
            Decimal premium = row.get('premium') != null ? (Decimal) row.get('premium') : 0;
            premiumByDimension.put(dim, existing + premium);
        }

        List<Map<String, Object>> consolidated = new List<Map<String, Object>>();
        for (String dim : premiumByDimension.keySet()) {
            consolidated.add(
                new Map<String, Object>{
                    dimensionKey => dim,
                    'premium' => premiumByDimension.get(dim),
                    'branch' => 'All Branches'
                }
            );
        }
        consolidated.sort(new BreakdownPremiumComparator());

        List<Map<String, Object>> topResults = new List<Map<String, Object>>();
        for (Integer i = 0; i < Math.min(topN, consolidated.size()); i++) {
            topResults.add(consolidated[i]);
        }
        return topResults;
    }

    /**
     * @description Comparator to sort breakdown maps by premium descending.
     */
    private class BreakdownPremiumComparator implements Comparator<Map<String, Object>> {
        /**
         * @description Compare two breakdown maps by premium value descending.
         * @param a First map
         * @param b Second map
         * @return -1, 0, or 1
         */
        public Integer compare(Map<String, Object> a, Map<String, Object> b) {
            Decimal pa = a.get('premium') != null ? (Decimal) a.get('premium') : 0;
            Decimal pb = b.get('premium') != null ? (Decimal) b.get('premium') : 0;
            if (pa == pb) {
                return 0;
            }
            return pa > pb ? -1 : 1;
        }
    }

    /**
     * @description Get Branch_Metric__c trend data over multiple months.
     * When agencyName is provided, aggregates across all branches.
     * @param branchName Optional branch name filter
     * @param agencyName Optional agency name filter (triggers aggregation mode)
     * @param monthsBack Number of months to look back (default 12)
     * @return List of Branch_Metric__c records ordered by snapshot date ascending
     */
    @AuraEnabled(cacheable=true)
    public static List<Branch_Metric__c> getTrendData(String branchName, String agencyName, Integer monthsBack) {
        try {
            Integer months = (monthsBack == null || monthsBack <= 0) ? 12 : monthsBack;
            Date startDate = Date.today().addMonths(-months);
            if (isAgencyMode(branchName, agencyName)) {
                List<Branch_Metric__c> allRecords = RI_AgencyPulseReportBranchQueryService.getTrendDataByAgency(
                    agencyName,
                    startDate
                );
                List<Branch_Metric__c> aggregated = RI_AgencyPulseReportAggregationService.aggregateByDate(allRecords);
                applyAgencyRetention(agencyName, aggregated);
                return aggregated;
            }
            return RI_AgencyPulseReportBranchQueryService.getTrendData(branchName, startDate);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching trend data: ' + e.getMessage());
        }
    }

    /**
     * @description Get the most recent Branch_Metric__c record (no period filter).
     * When agencyName is provided, aggregates across all branches for the latest date.
     * @param branchName Optional branch name filter
     * @param agencyName Optional agency name filter (triggers aggregation mode)
     * @return Most recent Branch_Metric__c record or null if not found
     */
    @AuraEnabled(cacheable=true)
    public static Branch_Metric__c getLatestBranchMetric(String branchName, String agencyName) {
        try {
            if (isAgencyMode(branchName, agencyName)) {
                List<Branch_Metric__c> records = RI_AgencyPulseReportBranchQueryService.getLatestBranchMetricsByAgency(
                    agencyName
                );
                if (records.isEmpty()) {
                    return null;
                }
                Branch_Metric__c aggregated = RI_AgencyPulseReportAggregationService.aggregateSingle(records);
                applyAgencyRetention(agencyName, new List<Branch_Metric__c>{ aggregated });
                return aggregated;
            }
            List<Branch_Metric__c> records = RI_AgencyPulseReportBranchQueryService.getLatestBranchMetric(branchName);
            return records.isEmpty() ? null : records[0];
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching latest branch metric: ' + e.getMessage());
        }
    }

    /**
     * @description Get org-wide benchmark values derived from live VRNA__Policy__c records.
     * Returns Policies Per Customer, Premium Per Customer, and Personal/Commercial split.
     * @return Map with keys: policiesPerCustomer, premiumPerCustomer, personalPct, commercialPct
     */
    /**
     * @description Primary org-wide benchmark: Personal department + customer count.
     * Runs in its own transaction to stay under 50K row limit.
     * @return Map with keys: personalPolicies, personalPremium, totalCustomers
     */
    @AuraEnabled(cacheable=false)
    public static Map<String, Object> getOrgWideBenchmarksPrimary() {
        try {
            return RI_AgencyPulseAllBranchQueryService.getOrgWideBenchmarksPrimary();
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching primary benchmarks: ' + e.getMessage());
        }
    }

    /**
     * @description Secondary org-wide benchmark: all non-Personal departments.
     * Runs in its own transaction to stay under 50K row limit.
     * @return Map with keys: otherPolicies, otherPremium, commercialPremium
     */
    @AuraEnabled(cacheable=false)
    public static Map<String, Object> getOrgWideBenchmarksSecondary() {
        try {
            return RI_AgencyPulseAllBranchQueryService.getOrgWideBenchmarksSecondary();
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching secondary benchmarks: ' + e.getMessage());
        }
    }

    /**
     * @description Get list of branch names accessible to a given user via Agency_Member__c.
     * Hybrid resolution preserves multi-agency dropdown for Retail/Franchise members while
     * letting Hive/Platform members map to a real Branch_Metric branch when one exists:
     *   - Retail/Franchise → agency name (each membership contributes its own dropdown entry)
     *   - Hive/Platform   → Employee Account.Branch__c (real branch when available, "Platform"
     *                       when not — see isUserPlatformOnly() for exclusion gating)
     * @param userId Id of the user to look up
     * @return List of branch name strings (distinct, non-blank)
     */
    @AuraEnabled(cacheable=true)
    public static List<String> getBranchForUser(String userId) {
        Set<String> branches = new Set<String>();
        try {
            for (Agency_Member__c m : [
                SELECT Agency__r.Name, Agency__r.Agency_Type__c, Employee_Record_Account__r.Branch__c
                FROM Agency_Member__c
                WHERE
                    User__c = :userId
                    AND Active_Status__c = 'Active'
                    AND Agency__r.Agency_Status__c = 'Active'
                    AND Employee_Record_Account__c != NULL
            ]) {
                String agencyType = m.Agency__r.Agency_Type__c;
                String resolvedBranch;
                if (
                    agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
                    agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
                ) {
                    resolvedBranch = m.Agency__r.Name;
                } else {
                    resolvedBranch = m.Employee_Record_Account__r.Branch__c;
                }
                if (String.isNotBlank(resolvedBranch)) {
                    branches.add(resolvedBranch);
                }
            }
            return new List<String>(branches);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching branch for user: ' + e.getMessage());
        }
    }

    /**
     * @description Determines if a user is a "Platform-only" user (i.e., every active
     * Agency_Member__c → Employee Account has Branch__c = "Platform"). Used by the Agency
     * Horizon LWC to hide the dashboard for users who don't have any real branch assignment.
     * Returns false if the user has no active Agency_Member__c records or if any of their
     * memberships point to an Employee Account with a non-Platform branch.
     * @param userId Id of the user to look up
     * @return True only if every membership's Employee Account.Branch__c equals "Platform"
     */
    @AuraEnabled(cacheable=true)
    public static Boolean isUserPlatformOnly(String userId) {
        try {
            List<Agency_Member__c> members = [
                SELECT Employee_Record_Account__r.Branch__c
                FROM Agency_Member__c
                WHERE
                    User__c = :userId
                    AND Active_Status__c = 'Active'
                    AND Agency__r.Agency_Status__c = 'Active'
                    AND Employee_Record_Account__c != NULL
            ];
            if (members.isEmpty()) {
                return false;
            }
            for (Agency_Member__c m : members) {
                if (m.Employee_Record_Account__r.Branch__c != 'Platform') {
                    return false;
                }
            }
            return true;
        } catch (Exception e) {
            throw new AuraHandledException('Error checking platform-only status: ' + e.getMessage());
        }
    }

    /**
     * @description Determines if the request is for agency-level aggregation.
     * @param branchName Branch name value (should be blank for agency mode)
     * @param agencyName Agency name value (should be non-blank for agency mode)
     * @return True if agency mode is active
     */
    private static Boolean isAgencyMode(String branchName, String agencyName) {
        return String.isNotBlank(agencyName) && String.isBlank(branchName);
    }

    /**
     * @description Applies the pipeline retention formula to aggregated agency records.
     * Queries end-of-month-before-last snapshots to get TotalActivePoliciesLastMonthEnd,
     * then calculates annualized retention rate for each aggregated record.
     * @param agencyName Agency name to query end-of-month data for
     * @param aggregatedRecords List of aggregated Branch_Metric__c records to update
     */
    private static void applyAgencyRetention(String agencyName, List<Branch_Metric__c> aggregatedRecords) {
        List<Branch_Metric__c> endOfMonthBeforeLastRecs = RI_AgencyPulseReportBranchQueryService.getEndOfMonthBeforeLastByAgency(
            agencyName
        );
        Decimal totalActivePoliciesLastMonthEnd = 0;
        for (Branch_Metric__c rec : endOfMonthBeforeLastRecs) {
            totalActivePoliciesLastMonthEnd += (rec.Total_Active_Policies__c != null
                ? rec.Total_Active_Policies__c
                : 0);
        }

        List<Branch_Metric__c> endOfLastMonthRecs = RI_AgencyPulseReportBranchQueryService.getEndOfLastMonthByAgency(
            agencyName
        );
        Decimal totalActivePoliciesEndOfLastMonth = 0;
        for (Branch_Metric__c rec : endOfLastMonthRecs) {
            totalActivePoliciesEndOfLastMonth += (rec.Total_Active_Policies__c != null
                ? rec.Total_Active_Policies__c
                : 0);
        }

        for (Branch_Metric__c agg : aggregatedRecords) {
            Decimal lostLastMonth = agg.LostPoliciesLastMonth__c != null ? agg.LostPoliciesLastMonth__c : 0;
            RI_AgencyPulseReportAggregationService.calculateAgencyRetention(
                totalActivePoliciesLastMonthEnd,
                lostLastMonth,
                agg
            );

            Decimal cancelledThisMonth = agg.Cancelled_Policies_This_Month__c != null
                ? agg.Cancelled_Policies_This_Month__c
                : 0;
            RI_AgencyPulseReportAggregationService.calculateAgencyCurrentMonthRetention(
                totalActivePoliciesEndOfLastMonth,
                cancelledThisMonth,
                agg
            );
        }
    }

    // ─── Policy Retention Rate (3-column specialized view) ────────────────────────────

    /**
     * @description Returns the three retention-rate values shown on the Policy Retention Rate row.
     * Column rules (Monthly period only):
     *   current  = latest snapshot's Current_Month_Retention_Rate__c (in-progress month)
     *   previous = Customer_Retention_Rate__c from the day-15 snapshot of the current month
     *   twoBack  = Customer_Retention_Rate__c from the day-15 snapshot of the prior month
     * For All Branches mode, agency-level values are recomputed from the aggregated
     * day-15 records using the same pipeline formula as Customer_Retention_Rate__c.
     */
    @AuraEnabled(cacheable=true)
    public static RetentionRateDTO getRetentionRateComparison(
        String branchName,
        String agencyName,
        String periodType,
        String periodValue
    ) {
        RetentionRateDTO result = new RetentionRateDTO();
        if (periodType != 'Monthly' || String.isBlank(periodValue)) {
            return result;
        }
        Integer displayMonth = RI_AgencyPulseReportQueryHelper.getMonthNumber(periodValue);
        if (displayMonth == null || displayMonth == 0) {
            return result;
        }

        Integer displayYear = Date.today().year();
        if (displayMonth > Date.today().month()) {
            displayYear -= 1;
        }

        Date previousDay15 = Date.newInstance(displayYear, displayMonth, 15);
        Integer prevMonth = displayMonth == 1 ? 12 : displayMonth - 1;
        Integer prevYear = displayMonth == 1 ? displayYear - 1 : displayYear;
        Date twoBackDay15 = Date.newInstance(prevYear, prevMonth, 15);

        Date monthStart = Date.newInstance(displayYear, displayMonth, 1);
        Date monthEnd = monthStart.addMonths(1).addDays(-1);
        if (monthEnd > Date.today()) {
            monthEnd = Date.today();
        }

        try {
            if (!isAgencyMode(branchName, agencyName)) {
                return buildBranchRetentionDTO(branchName, previousDay15, twoBackDay15, monthStart, monthEnd);
            }
            return buildAgencyRetentionDTO(agencyName, previousDay15, twoBackDay15, monthStart, monthEnd);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching retention rate comparison: ' + e.getMessage());
        }
    }

    private static RetentionRateDTO buildBranchRetentionDTO(
        String branchName,
        Date previousDay15,
        Date twoBackDay15,
        Date monthStart,
        Date monthEnd
    ) {
        RetentionRateDTO result = new RetentionRateDTO();

        List<Branch_Metric__c> previousRecs = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByDateRange(
            branchName,
            previousDay15,
            previousDay15
        );
        if (!previousRecs.isEmpty()) {
            result.previous = previousRecs[0].Customer_Retention_Rate__c;
        }

        List<Branch_Metric__c> twoBackRecs = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByDateRange(
            branchName,
            twoBackDay15,
            twoBackDay15
        );
        if (!twoBackRecs.isEmpty()) {
            result.twoBack = twoBackRecs[0].Customer_Retention_Rate__c;
        }

        List<Branch_Metric__c> currentRecs = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByDateRangeDesc(
            branchName,
            monthStart,
            monthEnd
        );
        if (!currentRecs.isEmpty()) {
            result.current = currentRecs[0].Current_Month_Retention_Rate__c;
        }
        return result;
    }

    private static RetentionRateDTO buildAgencyRetentionDTO(
        String agencyName,
        Date previousDay15,
        Date twoBackDay15,
        Date monthStart,
        Date monthEnd
    ) {
        RetentionRateDTO result = new RetentionRateDTO();

        // Previous (day-15 of current month) — represents prior month's retention (stored value)
        List<Branch_Metric__c> previousRecs = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByAgencyAndDateRange(
            agencyName,
            previousDay15,
            previousDay15
        );
        if (!previousRecs.isEmpty()) {
            Branch_Metric__c agg = RI_AgencyPulseReportAggregationService.aggregateSingle(previousRecs);
            Date endOfMonthBeforePrev = monthStart.addMonths(-1).addDays(-1);
            Decimal baseActive = sumEndOfMonthActivePolicies(agencyName, endOfMonthBeforePrev);
            Decimal lostLastMonth = agg.LostPoliciesLastMonth__c != null ? agg.LostPoliciesLastMonth__c : 0;
            RI_AgencyPulseReportAggregationService.calculateAgencyRetention(baseActive, lostLastMonth, agg);
            result.previous = agg.Customer_Retention_Rate__c;
        }

        // TwoBack (day-15 of prior month)
        List<Branch_Metric__c> twoBackRecs = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByAgencyAndDateRange(
            agencyName,
            twoBackDay15,
            twoBackDay15
        );
        if (!twoBackRecs.isEmpty()) {
            Branch_Metric__c agg = RI_AgencyPulseReportAggregationService.aggregateSingle(twoBackRecs);
            Date endOfMonthBeforeTwoBack = Date.newInstance(twoBackDay15.year(), twoBackDay15.month(), 1)
                .addMonths(-1)
                .addDays(-1);
            Decimal baseActive = sumEndOfMonthActivePolicies(agencyName, endOfMonthBeforeTwoBack);
            Decimal lostLastMonth = agg.LostPoliciesLastMonth__c != null ? agg.LostPoliciesLastMonth__c : 0;
            RI_AgencyPulseReportAggregationService.calculateAgencyRetention(baseActive, lostLastMonth, agg);
            result.twoBack = agg.Customer_Retention_Rate__c;
        }

        // Current (latest snapshot within the displayed month)
        List<Branch_Metric__c> currentRecs = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByAgencyAndDateRangeDesc(
            agencyName,
            monthStart,
            monthEnd
        );
        if (!currentRecs.isEmpty()) {
            Date latestDate = currentRecs[0].Snapshot_Date__c;
            List<Branch_Metric__c> latestBatch = new List<Branch_Metric__c>();
            for (Branch_Metric__c r : currentRecs) {
                if (r.Snapshot_Date__c == latestDate) {
                    latestBatch.add(r);
                }
            }
            Branch_Metric__c agg = RI_AgencyPulseReportAggregationService.aggregateSingle(latestBatch);
            Date endOfPrevMonth = monthStart.addDays(-1);
            Decimal baseActive = sumEndOfMonthActivePolicies(agencyName, endOfPrevMonth);
            Decimal cancelledThisMonth = agg.Cancelled_Policies_This_Month__c != null
                ? agg.Cancelled_Policies_This_Month__c
                : 0;
            RI_AgencyPulseReportAggregationService.calculateAgencyCurrentMonthRetention(
                baseActive,
                cancelledThisMonth,
                agg
            );
            result.current = agg.Current_Month_Retention_Rate__c;
        }
        return result;
    }

    private static Decimal sumEndOfMonthActivePolicies(String agencyName, Date endOfMonthDate) {
        Decimal total = 0;
        for (
            Branch_Metric__c r : RI_AgencyPulseReportBranchQueryService.getEndOfMonthByAgency(
                agencyName,
                endOfMonthDate
            )
        ) {
            total += (r.Total_Active_Policies__c != null ? r.Total_Active_Policies__c : 0);
        }
        return total;
    }
}
