/**
 * @description Aggregation service for Agency-level metrics in the Agency Pulse Report.
 * Accepts multiple Branch_Metric__c records (one per branch) and produces a single
 * aggregated record shaped identically to Branch_Metric__c so downstream LWC consumers
 * require zero changes.
 *
 * SUM-SAFE fields are directly summed. Ratio fields (Policies_Per_Customer, etc.) are
 * recalculated from their summed constituents. Customer_Longevity uses a weighted average.
 * @author System
 * @date 2026
 */
@SuppressWarnings('PMD.CyclomaticComplexity,PMD.StdCyclomaticComplexity,PMD.NcssMethodCount')
public with sharing class RI_AgencyPulseReportAggregationService {
    /**
     * @description Groups records by Snapshot_Date__c, aggregates each group, returns sorted list.
     * @param records All Branch_Metric__c records for an agency across multiple dates
     * @return Aggregated list with one record per unique Snapshot_Date__c, ordered ASC
     */
    public static List<Branch_Metric__c> aggregateByDate(List<Branch_Metric__c> records) {
        if (records == null || records.isEmpty()) {
            return new List<Branch_Metric__c>();
        }

        Map<Date, List<Branch_Metric__c>> grouped = new Map<Date, List<Branch_Metric__c>>();
        for (Branch_Metric__c rec : records) {
            Date d = rec.Snapshot_Date__c;
            if (d == null) {
                continue;
            }
            if (!grouped.containsKey(d)) {
                grouped.put(d, new List<Branch_Metric__c>());
            }
            grouped.get(d).add(rec);
        }

        List<Date> dates = new List<Date>(grouped.keySet());
        dates.sort();

        List<Branch_Metric__c> result = new List<Branch_Metric__c>();
        for (Date d : dates) {
            Branch_Metric__c agg = aggregateSingle(grouped.get(d));
            agg.Snapshot_Date__c = d;
            result.add(agg);
        }
        return result;
    }

    /**
     * @description Aggregates a list of Branch_Metric__c records (typically for the same
     * snapshot date) into a single virtual record. SUM-SAFE fields are summed; ratio and
     * percentage fields are recalculated from summed constituents.
     * @param records Branch_Metric__c records to aggregate
     * @return Single aggregated Branch_Metric__c (in-memory, not inserted)
     */
    public static Branch_Metric__c aggregateSingle(List<Branch_Metric__c> records) {
        Branch_Metric__c agg = new Branch_Metric__c();
        if (records == null || records.isEmpty()) {
            return agg;
        }

        // ── SUM accumulators ────────────────────────────────────────────────
        Decimal totalCustomers = 0;
        Decimal totalActivePolicies = 0;
        Decimal totalPremium = 0;
        Decimal totalAnnualizedPremium = 0;

        Decimal personalPolicies = 0;
        Decimal commercialPolicies = 0;
        Decimal truckingPolicies = 0;
        Decimal benefitsPolicies = 0;

        Decimal personalPremium = 0;
        Decimal commercialPremium = 0;
        Decimal truckingPremium = 0;
        Decimal benefitsPremium = 0;

        Decimal personalCustomers = 0;
        Decimal commercialCustomers = 0;
        Decimal truckingCustomers = 0;
        Decimal benefitsCustomers = 0;

        Decimal newCustomers = 0;
        Decimal lostCustomers = 0;
        Decimal retainedCustomers = 0;
        Decimal customersWithEmail = 0;

        Decimal newPolicies = 0;
        Decimal renewPolicies = 0;
        Decimal rewrittenPolicies = 0;
        Decimal cancelledPolicies = 0;
        Decimal cancelledPoliciesThisMonth = 0;

        // Lost policies last month (for retention rate pipeline formula)
        Decimal lostPoliciesLastMonth = 0;

        // New business premium (for trend chart)
        Decimal newBusinessPremium = 0;

        // Daily metrics
        Decimal dailyNewCustomers = 0;
        Decimal dailyLostCustomers = 0;
        Decimal dailyNewPolicies = 0;
        Decimal dailyRenewedPolicies = 0;
        Decimal dailyRewrittenPolicies = 0;
        Decimal dailyCancelledPolicies = 0;

        // Weighted average accumulator
        Decimal weightedLongevitySum = 0;
        Decimal weightedCurrentMonthRetentionSum = 0;
        Decimal currentMonthRetentionWeight = 0;

        // ── Summation loop ──────────────────────────────────────────────────
        for (Branch_Metric__c rec : records) {
            Decimal custCount = val(rec.Total_Customers__c);

            totalCustomers += custCount;
            totalActivePolicies += val(rec.Total_Active_Policies__c);
            totalPremium += val(rec.Total_Premium__c);
            totalAnnualizedPremium += val(rec.Total_Annualized_Premium__c);

            personalPolicies += val(rec.Personal_Policies_Count__c);
            commercialPolicies += val(rec.Commercial_Policies_Count__c);
            truckingPolicies += val(rec.Trucking_Policies_Count__c);
            benefitsPolicies += val(rec.Benefits_Policies_Count__c);

            personalPremium += val(rec.Personal_Premium__c);
            commercialPremium += val(rec.Commercial_Premium__c);
            truckingPremium += val(rec.Trucking_Premium__c);
            benefitsPremium += val(rec.Benefits_Premium__c);

            personalCustomers += val(rec.Personal_Customer__c);
            commercialCustomers += val(rec.Commercial_Customer__c);
            truckingCustomers += val(rec.Trucking_Customer__c);
            benefitsCustomers += val(rec.Benefits_Customer__c);

            newCustomers += val(rec.New_Customers_Count__c);
            lostCustomers += val(rec.Lost_Customers_Count__c);
            retainedCustomers += val(rec.Retained_Customers_Count__c);
            customersWithEmail += val(rec.Customers_With_Email__c);

            newPolicies += val(rec.New_Policies_Count__c);
            renewPolicies += val(rec.Renew_Policies_Count__c);
            rewrittenPolicies += val(rec.Rewritten_Policies_Count__c);
            cancelledPolicies += val(rec.Cancelled_Policies__c);
            cancelledPoliciesThisMonth += val(rec.Cancelled_Policies_This_Month__c);
            lostPoliciesLastMonth += val(rec.LostPoliciesLastMonth__c);
            newBusinessPremium += val(rec.New_Business_Premium__c);

            dailyNewCustomers += val(rec.Daily_New_Customers__c);
            dailyLostCustomers += val(rec.Daily_Lost_Customers__c);
            dailyNewPolicies += val(rec.Daily_New_Policies__c);
            dailyRenewedPolicies += val(rec.Daily_Renewed_Policies__c);
            dailyRewrittenPolicies += val(rec.Daily_Rewritten_Policies__c);
            dailyCancelledPolicies += val(rec.Daily_Cancelled_Policies__c);

            // Weighted longevity: longevity * customer count per branch
            weightedLongevitySum += val(rec.Customer_Longevity__c) * custCount;
        }

        // ── Assign SUM-SAFE fields ──────────────────────────────────────────
        agg.Total_Customers__c = totalCustomers;
        agg.Total_Active_Policies__c = totalActivePolicies;
        agg.Total_Premium__c = totalPremium;
        agg.Total_Annualized_Premium__c = totalAnnualizedPremium;

        agg.Personal_Policies_Count__c = personalPolicies;
        agg.Commercial_Policies_Count__c = commercialPolicies;
        agg.Trucking_Policies_Count__c = truckingPolicies;
        agg.Benefits_Policies_Count__c = benefitsPolicies;

        agg.Personal_Premium__c = personalPremium;
        agg.Commercial_Premium__c = commercialPremium;
        agg.Trucking_Premium__c = truckingPremium;
        agg.Benefits_Premium__c = benefitsPremium;

        agg.Personal_Customer__c = personalCustomers;
        agg.Commercial_Customer__c = commercialCustomers;
        agg.Trucking_Customer__c = truckingCustomers;
        agg.Benefits_Customer__c = benefitsCustomers;

        agg.New_Customers_Count__c = newCustomers;
        agg.Lost_Customers_Count__c = lostCustomers;
        agg.Retained_Customers_Count__c = retainedCustomers;
        agg.Customers_With_Email__c = customersWithEmail;

        agg.New_Policies_Count__c = newPolicies;
        agg.Renew_Policies_Count__c = renewPolicies;
        agg.Rewritten_Policies_Count__c = rewrittenPolicies;
        agg.Cancelled_Policies__c = cancelledPolicies;
        agg.Cancelled_Policies_This_Month__c = cancelledPoliciesThisMonth;
        agg.LostPoliciesLastMonth__c = lostPoliciesLastMonth;
        agg.New_Business_Premium__c = newBusinessPremium;

        agg.Daily_New_Customers__c = dailyNewCustomers;
        agg.Daily_Lost_Customers__c = dailyLostCustomers;
        agg.Daily_New_Policies__c = dailyNewPolicies;
        agg.Daily_Renewed_Policies__c = dailyRenewedPolicies;
        agg.Daily_Rewritten_Policies__c = dailyRewrittenPolicies;
        agg.Daily_Cancelled_Policies__c = dailyCancelledPolicies;

        // ── Recalculate RATIO fields ────────────────────────────────────────
        agg.Policies_Per_Customer__c = totalCustomers > 0 ? totalActivePolicies / totalCustomers : 0;
        agg.Premium_Per_Customer__c = totalCustomers > 0 ? totalPremium / totalCustomers : 0;
        agg.Premium_Per_Policy__c = totalActivePolicies > 0 ? totalPremium / totalActivePolicies : 0;

        // Weighted average for Customer Longevity
        agg.Customer_Longevity__c = totalCustomers > 0 ? weightedLongevitySum / totalCustomers : 0;

        // Retention rate from constituent counts
        Decimal retainedPlusLost = retainedCustomers + lostCustomers;
        agg.Customer_Retention_Rate__c = retainedPlusLost > 0 ? (retainedCustomers / retainedPlusLost) * 100 : 0;

        // Split percentages from summed premiums
        agg.Personal_Split_Percentage__c = totalPremium > 0 ? (personalPremium / totalPremium) * 100 : 0;
        agg.Commercial_Split_Percentage__c = totalPremium > 0 ? (commercialPremium / totalPremium) * 100 : 0;
        agg.Trucking_Split_Percentage__c = totalPremium > 0 ? (truckingPremium / totalPremium) * 100 : 0;
        agg.Benefits_Split_Percentage__c = totalPremium > 0 ? (benefitsPremium / totalPremium) * 100 : 0;

        // Personal/Commercial ratios (String fields)
        Decimal pcTotal = personalPremium + commercialPremium;
        Decimal pcRatio = pcTotal > 0 ? (personalPremium / pcTotal) * 100 : 0;
        agg.Personal_Commercial_Ratio__c = pcRatio.setScale(2).toPlainString();
        Decimal pctTotal = personalPremium + commercialPremium + truckingPremium;
        Decimal pctRatio = pctTotal > 0 ? (personalPremium / pctTotal) * 100 : 0;
        agg.Personal_Commercial_Trucking_Ratio__c = pctRatio.setScale(2).toPlainString();

        return agg;
    }

    // ── Agency retention rate using pipeline formula ──────────────────────────

    /**
     * @description Calculates agency-level retention rate using the pipeline formula.
     * Uses TotalActivePoliciesLastMonthEnd (from end of month before last) and
     * LostPoliciesLastMonth (from latest snapshot) to calculate annualized churn.
     * @param totalActivePoliciesLastMonthEnd SUM of Total_Active_Policies__c from end of month before last
     * @param lostPoliciesLastMonth SUM of LostPoliciesLastMonth__c from latest snapshot
     * @param target The aggregated Branch_Metric__c record to update
     */
    public static void calculateAgencyRetention(
        Decimal totalActivePoliciesLastMonthEnd,
        Decimal lostPoliciesLastMonth,
        Branch_Metric__c target
    ) {
        // Retained Customers = TotalActivePoliciesLastMonthEnd - LostPoliciesLastMonth
        Decimal retained = totalActivePoliciesLastMonthEnd - lostPoliciesLastMonth;
        target.Retained_Customers_Count__c = retained < 0 ? 0 : retained;

        // Annualized Retention Rate = (1 - (LostPoliciesLastMonth / TotalActivePoliciesLastMonthEnd) * 12) * 100
        if (totalActivePoliciesLastMonthEnd > 0) {
            Decimal annualizedChurn = (lostPoliciesLastMonth / totalActivePoliciesLastMonthEnd) * 12;
            Decimal retentionRate = (1 - annualizedChurn) * 100;
            target.Customer_Retention_Rate__c = retentionRate < 0 ? 0 : retentionRate;
        } else {
            target.Customer_Retention_Rate__c = 0;
        }
    }

    /**
     * @description Calculates agency-level current-month retention rate using the pipeline formula.
     * Mirrors calculateAgencyRetention but uses end-of-last-month as the base and
     * Cancelled_Policies_This_Month__c as the churn input (in-progress month).
     * @param totalActivePoliciesLastMonthEnd SUM of Total_Active_Policies__c from end of last month (e.g. Mar 31)
     * @param cancelledPoliciesThisMonth SUM of Cancelled_Policies_This_Month__c across branches at latest snapshot
     * @param target The aggregated Branch_Metric__c record to update
     */
    public static void calculateAgencyCurrentMonthRetention(
        Decimal totalActivePoliciesLastMonthEnd,
        Decimal cancelledPoliciesThisMonth,
        Branch_Metric__c target
    ) {
        // Annualized Retention Rate = (1 - (CancelledThisMonth / TotalActivePoliciesLastMonthEnd) * 12) * 100
        if (totalActivePoliciesLastMonthEnd > 0) {
            Decimal annualizedChurn = (cancelledPoliciesThisMonth / totalActivePoliciesLastMonthEnd) * 12;
            Decimal retentionRate = (1 - annualizedChurn) * 100;
            target.Current_Month_Retention_Rate__c = retentionRate < 0 ? 0 : retentionRate;
        } else {
            target.Current_Month_Retention_Rate__c = null;
        }
    }

    // ── Null-safe value helper ──────────────────────────────────────────────
    private static Decimal val(Decimal v) {
        return v != null ? v : 0;
    }
}
