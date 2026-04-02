/**
 * @description Helper class for building date filters for Agency Pulse Report queries.
 * Four private helpers centralise all date-capping and SOQL clause formatting:
 *   effectiveMonthEnd   — last day of a month, capped at today if current and incomplete
 *   effectiveQuarterEnd — last day of a quarter, capped at today if currently inside it
 *   effectiveYearEnd    — Dec 31 of a year, capped at today if current year
 *   toInClause          — converts a date list to a Snapshot_Date__c IN (...) string
 * @author System
 * @date 2025
 */
@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_AgencyPulseReportQueryHelper {

    // ─────────────────────────────────────────────────────────────────────────
    // Shared date helpers
    // ─────────────────────────────────────────────────────────────────────────

    private static Date effectiveMonthEnd(Integer year, Integer month, Date today) {
        Date monthEnd = Date.newInstance(year, month, Date.daysInMonth(year, month));
        return (year == today.year() && month == today.month() && today < monthEnd) ? today : monthEnd;
    }

    private static Date effectiveQuarterEnd(Integer year, Integer firstMonth, Integer lastMonth, Date today) {
        if (year == today.year() && today.month() >= firstMonth && today.month() <= lastMonth) {
            return today;
        }
        return Date.newInstance(year, lastMonth, Date.daysInMonth(year, lastMonth));
    }

    private static Date effectiveYearEnd(Integer year, Date today) {
        return (year == today.year()) ? today : Date.newInstance(year, 12, 31);
    }

    private static String toInClause(List<Date> dates) {
        List<String> strs = new List<String>();
        for (Date d : dates) {
            strs.add(formatDateForSOQL(d));
        }
        return 'Snapshot_Date__c IN (' + String.join(strs, ',') + ')';
    }

    private static String formatDateForSOQL(Date d) {
        return String.valueOf(d);
    }

    private static Integer getMonthNumber(String monthName) {
        Map<String, Integer> monthMap = new Map<String, Integer>{
            'January' => 1, 'February' => 2, 'March' => 3,
            'April' => 4, 'May' => 5, 'June' => 6,
            'July' => 7, 'August' => 8, 'September' => 9,
            'October' => 10, 'November' => 11, 'December' => 12
        };
        return monthMap.get(monthName);
    }

    private static List<Integer> getQuarterMonths(String quarterValue) {
        Map<String, List<Integer>> quarterMap = new Map<String, List<Integer>>{
            'Jan-Mar' => new List<Integer>{ 1, 2, 3 },
            'Apr-Jun' => new List<Integer>{ 4, 5, 6 },
            'Jul-Sep' => new List<Integer>{ 7, 8, 9 },
            'Oct-Dec' => new List<Integer>{ 10, 11, 12 }
        };
        return quarterMap.get(quarterValue);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // buildBranchMetricDateFilter
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Build Snapshot_Date__c filter for Branch_Metric__c queries.
     * Monthly → range; Quarterly/Yearly → IN clause of month-end dates.
     */
    public static String buildBranchMetricDateFilter(String periodType, String periodValue) {
        Date today = Date.today();
        Integer year = today.year();
        if (periodType == 'Monthly') return buildBranchMetricMonthlyFilter(periodValue, year, today);
        if (periodType == 'Quarterly') return buildBranchMetricQuarterlyFilter(periodValue, year, today);
        if (periodType == 'Yearly') return buildBranchMetricYearlyFilter(periodValue, today);
        return '';
    }

    private static String buildBranchMetricMonthlyFilter(String monthName, Integer year, Date today) {
        Integer month = getMonthNumber(monthName);
        if (month == null) return '';
        return 'Snapshot_Date__c >= ' + formatDateForSOQL(Date.newInstance(year, month, 1)) +
            ' AND Snapshot_Date__c <= ' + formatDateForSOQL(effectiveMonthEnd(year, month, today));
    }

    private static String buildBranchMetricQuarterlyFilter(String quarterValue, Integer year, Date today) {
        List<Integer> months = getQuarterMonths(quarterValue);
        if (months == null || months.isEmpty()) return '';
        List<Date> dates = new List<Date>();
        for (Integer month : months) {
            dates.add(effectiveMonthEnd(year, month, today));
        }
        return toInClause(dates);
    }

    private static String buildBranchMetricYearlyFilter(String yearValue, Date today) {
        Integer year = Integer.valueOf(yearValue);
        Integer maxMonth = (year == today.year()) ? today.month() : 12;
        List<Date> dates = new List<Date>();
        for (Integer m = 1; m <= maxMonth; m++) {
            dates.add(effectiveMonthEnd(year, m, today));
        }
        return toInClause(dates);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // buildThreePeriodComparisonFilter
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Build Snapshot_Date__c IN clause covering 3 period-end dates:
     * [2 periods ago, 1 period ago, current period].
     */
    public static String buildThreePeriodComparisonFilter(String periodType, String periodValue) {
        Date today = Date.today();
        Integer year = today.year();
        if (periodType == 'Monthly') return buildThreePeriodMonthlyFilter(periodValue, year, today);
        if (periodType == 'Quarterly') return buildThreePeriodQuarterlyFilter(periodValue, year, today);
        if (periodType == 'Yearly') return buildThreePeriodYearlyFilter(periodValue, today);
        return '';
    }

    private static String buildThreePeriodMonthlyFilter(String monthName, Integer year, Date today) {
        Integer month = getMonthNumber(monthName);
        if (month == null) return '';
        List<Date> dates = new List<Date>();
        for (Integer offset = 2; offset >= 0; offset--) {
            Integer m = month - offset;
            Integer y = year;
            if (m <= 0) { m += 12; y -= 1; }
            dates.add(effectiveMonthEnd(y, m, today));
        }
        return toInClause(dates);
    }

    private static String buildThreePeriodQuarterlyFilter(String quarterValue, Integer year, Date today) {
        List<Integer> months = getQuarterMonths(quarterValue);
        if (months == null || months.isEmpty()) return '';
        Integer fm = months[0];
        Integer lm = months[months.size() - 1];
        List<Date> dates = new List<Date>();
        for (Integer offset = 2; offset >= 0; offset--) {
            Integer f = fm - (offset * 3);
            Integer l = lm - (offset * 3);
            Integer y = year;
            while (l <= 0) { l += 12; f += 12; y -= 1; }
            dates.add(effectiveQuarterEnd(y, f, l, today));
        }
        return toInClause(dates);
    }

    private static String buildThreePeriodYearlyFilter(String yearValue, Date today) {
        Integer year = Integer.valueOf(yearValue);
        return toInClause(new List<Date>{
            effectiveYearEnd(year - 2, today),
            effectiveYearEnd(year - 1, today),
            effectiveYearEnd(year, today)
        });
    }

    // ─────────────────────────────────────────────────────────────────────────
    // buildDemographicDateFilter
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Build Snapshot_Date__c IN clause for 2 dates: previous period end and current period end.
     */
    public static String buildDemographicDateFilter(String periodType, String periodValue) {
        Date today = Date.today();
        Integer year = today.year();
        if (periodType == 'Monthly') return buildDemographicMonthlyFilter(periodValue, year, today);
        if (periodType == 'Quarterly') return buildDemographicQuarterlyFilter(periodValue, year, today);
        if (periodType == 'Yearly') return buildDemographicYearlyFilter(periodValue, today);
        return '';
    }

    private static String buildDemographicMonthlyFilter(String monthName, Integer year, Date today) {
        Integer month = getMonthNumber(monthName);
        if (month == null) return '';
        Integer prevMonth = (month == 1) ? 12 : month - 1;
        Integer prevYear = (month == 1) ? year - 1 : year;
        return toInClause(new List<Date>{
            effectiveMonthEnd(prevYear, prevMonth, today),
            effectiveMonthEnd(year, month, today)
        });
    }

    private static String buildDemographicQuarterlyFilter(String quarterValue, Integer year, Date today) {
        List<Integer> months = getQuarterMonths(quarterValue);
        if (months == null || months.isEmpty()) return '';
        Integer fm = months[0];
        Integer lm = months[months.size() - 1];
        Integer prevLm = (fm == 1) ? 12 : fm - 1;
        Integer prevFm = prevLm - 2;
        Integer prevYear = (fm == 1) ? year - 1 : year;
        return toInClause(new List<Date>{
            effectiveQuarterEnd(prevYear, prevFm, prevLm, today),
            effectiveQuarterEnd(year, fm, lm, today)
        });
    }

    private static String buildDemographicYearlyFilter(String yearValue, Date today) {
        Integer year = Integer.valueOf(yearValue);
        return toInClause(new List<Date>{
            effectiveYearEnd(year - 1, today),
            effectiveYearEnd(year, today)
        });
    }

    // ─────────────────────────────────────────────────────────────────────────
    // getPeriodDateRange
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Returns [startDate, endDate] for the selected period.
     */
    public static List<Date> getPeriodDateRange(String periodType, String periodValue) {
        Date today = Date.today();
        if (periodType == 'Monthly') return getMonthlyDateRange(periodValue, today);
        if (periodType == 'Quarterly') return getQuarterlyDateRange(periodValue, today);
        if (periodType == 'Yearly') return getYearlyDateRange(periodValue, today);
        return new List<Date>{ today, today };
    }

    private static List<Date> getMonthlyDateRange(String periodValue, Date today) {
        Integer month = getMonthNumber(periodValue);
        if (month == null) return new List<Date>{ today, today };
        Integer year = today.year();
        return new List<Date>{ Date.newInstance(year, month, 1), effectiveMonthEnd(year, month, today) };
    }

    private static List<Date> getQuarterlyDateRange(String periodValue, Date today) {
        List<Integer> months = getQuarterMonths(periodValue);
        if (months == null || months.isEmpty()) return new List<Date>{ today, today };
        Integer year = today.year();
        Integer fm = months[0];
        Integer lm = months[months.size() - 1];
        return new List<Date>{ Date.newInstance(year, fm, 1), effectiveQuarterEnd(year, fm, lm, today) };
    }

    private static List<Date> getYearlyDateRange(String periodValue, Date today) {
        Integer year = Integer.valueOf(periodValue);
        return new List<Date>{ Date.newInstance(year, 1, 1), effectiveYearEnd(year, today) };
    }

    // ─────────────────────────────────────────────────────────────────────────
    // getThreePeriodWindows
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Returns 4 [startDate, endDate] windows: 3 periods ago through current.
     * Index 0 = 3 periods ago, Index 3 = current period.
     */
    public static List<List<Date>> getThreePeriodWindows(String periodType, String periodValue) {
        Date today = Date.today();
        Integer year = today.year();
        if (periodType == 'Monthly') return getMonthlyWindows(periodValue, today, year);
        if (periodType == 'Quarterly') return getQuarterlyWindows(periodValue, today, year);
        if (periodType == 'Yearly') return getYearlyWindows(periodValue, today);
        return new List<List<Date>>();
    }

    private static List<List<Date>> getMonthlyWindows(String periodValue, Date today, Integer currentYear) {
        List<List<Date>> windows = new List<List<Date>>();
        Integer month = getMonthNumber(periodValue);
        if (month == null) return windows;
        for (Integer offset = 3; offset >= 0; offset--) {
            Integer m = month - offset;
            Integer y = currentYear;
            if (m <= 0) { m += 12; y -= 1; }
            windows.add(new List<Date>{ Date.newInstance(y, m, 1), effectiveMonthEnd(y, m, today) });
        }
        return windows;
    }

    private static List<List<Date>> getQuarterlyWindows(String periodValue, Date today, Integer currentYear) {
        List<List<Date>> windows = new List<List<Date>>();
        List<Integer> months = getQuarterMonths(periodValue);
        if (months == null) return windows;
        Integer fm = months[0];
        Integer lm = months[months.size() - 1];
        for (Integer offset = 3; offset >= 0; offset--) {
            Integer f = fm - (offset * 3);
            Integer l = lm - (offset * 3);
            Integer y = currentYear;
            while (l <= 0) { l += 12; f += 12; y -= 1; }
            windows.add(new List<Date>{ Date.newInstance(y, f, 1), effectiveQuarterEnd(y, f, l, today) });
        }
        return windows;
    }

    private static List<List<Date>> getYearlyWindows(String periodValue, Date today) {
        List<List<Date>> windows = new List<List<Date>>();
        Integer year = Integer.valueOf(periodValue);
        for (Integer offset = 3; offset >= 0; offset--) {
            Integer y = year - offset;
            windows.add(new List<Date>{ Date.newInstance(y, 1, 1), effectiveYearEnd(y, today) });
        }
        return windows;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // buildDistributionSnapshotDateFilter
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Build Snapshot_Date__c = <date> filter for a single distribution snapshot.
     */
    public static String buildDistributionSnapshotDateFilter(String periodType, String periodValue) {
        Date today = Date.today();
        Integer year = today.year();
        if (periodType == 'Monthly') return buildDistributionSnapshotMonthlyFilter(periodValue, year, today);
        if (periodType == 'Quarterly') return buildDistributionSnapshotQuarterlyFilter(periodValue, year, today);
        if (periodType == 'Yearly') return buildDistributionSnapshotYearlyFilter(periodValue, today);
        return '';
    }

    private static String buildDistributionSnapshotMonthlyFilter(String monthName, Integer year, Date today) {
        Integer month = getMonthNumber(monthName);
        if (month == null) return '';
        return 'Snapshot_Date__c = ' + formatDateForSOQL(effectiveMonthEnd(year, month, today));
    }

    private static String buildDistributionSnapshotQuarterlyFilter(String quarterValue, Integer year, Date today) {
        List<Integer> months = getQuarterMonths(quarterValue);
        if (months == null || months.isEmpty()) return '';
        Integer fm = months[0];
        Integer lm = months[months.size() - 1];
        return 'Snapshot_Date__c = ' + formatDateForSOQL(effectiveQuarterEnd(year, fm, lm, today));
    }

    private static String buildDistributionSnapshotYearlyFilter(String yearValue, Date today) {
        Integer year = Integer.valueOf(yearValue);
        return 'Snapshot_Date__c = ' + formatDateForSOQL(effectiveYearEnd(year, today));
    }
}
