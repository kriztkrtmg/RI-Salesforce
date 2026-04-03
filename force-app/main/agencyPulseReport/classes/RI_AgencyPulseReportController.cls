/**
 * @description Controller for Agency Pulse Report LWC Component.
 * Supports both branch-level and agency-level views. When agencyName is provided
 * and branchName is blank, data is aggregated across all branches in the agency.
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
                List<Branch_Metric__c> allRecords = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByAgencyAndDateRange(agencyName, dateRange[0], dateRange[1]);
                return RI_AgencyPulseReportAggregationService.aggregateByDate(allRecords);
            }
            return RI_AgencyPulseReportBranchQueryService.getBranchMetricsByDateRange(
                branchName, dateRange[0], dateRange[1]
            );
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching branch metric records: ' + e.getMessage());
        }
    }

    /**
     * @description Get Branch_Metric__c records for comparison (current + 2 preceding periods).
     * When agencyName is provided, aggregates across all branches per period window.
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
                // Agency mode: get all branch records, aggregate by date, then pick one per window
                List<Branch_Metric__c> allRecords = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByAgencyAndDateRangeDesc(agencyName, overallStart, overallEnd);
                List<Branch_Metric__c> aggregated = RI_AgencyPulseReportAggregationService.aggregateByDate(allRecords);
                // Sort DESC for window matching (latest first)
                aggregated.sort(new SnapshotDateComparatorDesc());
                return pickOnePerWindow(aggregated, windows);
            }

            // Branch mode: existing logic
            List<Branch_Metric__c> allRecords = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByDateRangeDesc(
                branchName, overallStart, overallEnd
            );
            return pickOnePerWindow(allRecords, windows);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching branch metric records: ' + e.getMessage());
        }
    }

    /**
     * @description Picks the latest record per period window, returns sorted ASC, max 3 records.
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

    private class SnapshotDateComparator implements Comparator<Branch_Metric__c> {
        public Integer compare(Branch_Metric__c a, Branch_Metric__c b) {
            if (a.Snapshot_Date__c == b.Snapshot_Date__c) return 0;
            return (a.Snapshot_Date__c < b.Snapshot_Date__c) ? -1 : 1;
        }
    }

    private class SnapshotDateComparatorDesc implements Comparator<Branch_Metric__c> {
        public Integer compare(Branch_Metric__c a, Branch_Metric__c b) {
            if (a.Snapshot_Date__c == b.Snapshot_Date__c) return 0;
            return (a.Snapshot_Date__c > b.Snapshot_Date__c) ? -1 : 1;
        }
    }

    /**
     * @description Get live policy metrics from VRNA__Policy__c for the Agency Highlights section.
     * Supports both branch-level and agency-level filtering.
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
            String bn = isAgencyMode(branchName, agencyName) ? null : branchName;
            String an = isAgencyMode(branchName, agencyName) ? agencyName : null;

            result.put('newPoliciesCount', sumAggregateCount(
                RI_AgencyPulseReportQueryService.getNewPolicies(bn, an), 'NewPolicies'
            ));
            result.put('lostPoliciesCount', sumAggregateCount(
                RI_AgencyPulseReportQueryService.getLostPolicies(bn, an), 'LostPolicies'
            ));

            buildActivePoliciesMetrics(result, bn, an);

            List<Map<String, Object>> lobBreakdown = buildBreakdown(
                RI_AgencyPulseReportQueryService.getLobBreakdown(bn, an), 'lob', 'LineofBusiness'
            );
            List<Map<String, Object>> carrierBreakdown = buildBreakdown(
                RI_AgencyPulseReportQueryService.getCarrierBreakdown(bn, an), 'carrier', 'BillingCarrier'
            );

            // In agency mode, consolidate breakdowns across branches and take top 10
            if (isAgencyMode(branchName, agencyName)) {
                lobBreakdown = consolidateBreakdown(lobBreakdown, 'lob', 10);
                carrierBreakdown = consolidateBreakdown(carrierBreakdown, 'carrier', 10);
            }

            result.put('lobBreakdown', lobBreakdown);
            result.put('carrierBreakdown', carrierBreakdown);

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
     * @description Consolidates breakdown rows across branches by dimension, sums premium,
     * sorts DESC, and returns top N entries. Used for agency-level LOB/Carrier charts.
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
            if (dim == null) continue;
            Decimal existing = premiumByDimension.containsKey(dim) ? premiumByDimension.get(dim) : 0;
            Decimal premium = row.get('premium') != null ? (Decimal) row.get('premium') : 0;
            premiumByDimension.put(dim, existing + premium);
        }

        // Sort by premium descending
        List<Map<String, Object>> consolidated = new List<Map<String, Object>>();
        for (String dim : premiumByDimension.keySet()) {
            consolidated.add(new Map<String, Object>{
                dimensionKey => dim,
                'premium' => premiumByDimension.get(dim),
                'branch' => 'All Branches'
            });
        }
        consolidated.sort(new BreakdownPremiumComparator());

        // Take top N
        List<Map<String, Object>> topResults = new List<Map<String, Object>>();
        for (Integer i = 0; i < Math.min(topN, consolidated.size()); i++) {
            topResults.add(consolidated[i]);
        }
        return topResults;
    }

    private class BreakdownPremiumComparator implements Comparator<Map<String, Object>> {
        public Integer compare(Map<String, Object> a, Map<String, Object> b) {
            Decimal pa = a.get('premium') != null ? (Decimal) a.get('premium') : 0;
            Decimal pb = b.get('premium') != null ? (Decimal) b.get('premium') : 0;
            if (pa == pb) return 0;
            return pa > pb ? -1 : 1;
        }
    }

    /**
     * @description Get Branch_Metric__c trend data over multiple months.
     * When agencyName is provided, aggregates across all branches.
     */
    @AuraEnabled(cacheable=true)
    public static List<Branch_Metric__c> getTrendData(String branchName, String agencyName, Integer monthsBack) {
        try {
            Integer months = (monthsBack == null || monthsBack <= 0) ? 12 : monthsBack;
            Date startDate = Date.today().addMonths(-months);
            if (isAgencyMode(branchName, agencyName)) {
                List<Branch_Metric__c> allRecords = RI_AgencyPulseReportBranchQueryService.getTrendDataByAgency(agencyName, startDate);
                return RI_AgencyPulseReportAggregationService.aggregateByDate(allRecords);
            }
            return RI_AgencyPulseReportBranchQueryService.getTrendData(branchName, startDate);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching trend data: ' + e.getMessage());
        }
    }

    /**
     * @description Get the most recent Branch_Metric__c record (no period filter).
     * When agencyName is provided, aggregates across all branches for the latest date.
     */
    @AuraEnabled(cacheable=true)
    public static Branch_Metric__c getLatestBranchMetric(String branchName, String agencyName) {
        try {
            if (isAgencyMode(branchName, agencyName)) {
                List<Branch_Metric__c> records = RI_AgencyPulseReportBranchQueryService.getLatestBranchMetricsByAgency(agencyName);
                if (records.isEmpty()) return null;
                return RI_AgencyPulseReportAggregationService.aggregateSingle(records);
            }
            List<Branch_Metric__c> records = RI_AgencyPulseReportBranchQueryService.getLatestBranchMetric(branchName);
            return records.isEmpty() ? null : records[0];
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching latest branch metric: ' + e.getMessage());
        }
    }

    /**
     * @description Get org-wide benchmark values derived from live VRNA__Policy__c records.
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
     * @description Determines if the request is for agency-level aggregation.
     */
    private static Boolean isAgencyMode(String branchName, String agencyName) {
        return String.isNotBlank(agencyName) && String.isBlank(branchName);
    }
}
