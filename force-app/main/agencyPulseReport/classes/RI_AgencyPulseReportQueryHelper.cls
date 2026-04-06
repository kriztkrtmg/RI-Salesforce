/**
 * @description Helper class for building date filters for Agency Pulse Report queries.
 * Four private helpers centralise all date-capping and SOQL clause formatting:
 *   effectiveMonthEnd   — last day of a month, capped at today if current and incomplete
 *   effectiveQuarterEnd — last day of a quarter, capped at today if currently inside it
 *   effectiveYearEnd    — Dec 31 of a year, capped at today if current year
 * @author System
 * @date 2025
 */
@SuppressWarnings('PMD.CognitiveComplexity,PMD.ExcessiveParameterList')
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

    private static Integer getMonthNumber(String monthName) {
        Map<String, Integer> monthMap = new Map<String, Integer>{
            'January' => 1,
            'February' => 2,
            'March' => 3,
            'April' => 4,
            'May' => 5,
            'June' => 6,
            'July' => 7,
            'August' => 8,
            'September' => 9,
            'October' => 10,
            'November' => 11,
            'December' => 12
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
    // getPeriodDateRange
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Returns [startDate, endDate] for the selected period.
     * @param periodType Type of period (Monthly, Quarterly, Yearly)
     * @param periodValue Value of the period (month name, quarter range, or year)
     * @return List with two Date elements: start date and end date
     */
    public static List<Date> getPeriodDateRange(String periodType, String periodValue) {
        Date today = Date.today();
        if (periodType == 'Monthly') {
            return getMonthlyDateRange(periodValue, today);
        }
        if (periodType == 'Quarterly') {
            return getQuarterlyDateRange(periodValue, today);
        }
        if (periodType == 'Yearly') {
            return getYearlyDateRange(periodValue, today);
        }
        return new List<Date>{ today, today };
    }

    private static List<Date> getMonthlyDateRange(String periodValue, Date today) {
        Integer month = getMonthNumber(periodValue);
        if (month == null) {
            return new List<Date>{ today, today };
        }
        Integer year = today.year();
        return new List<Date>{ Date.newInstance(year, month, 1), effectiveMonthEnd(year, month, today) };
    }

    private static List<Date> getQuarterlyDateRange(String periodValue, Date today) {
        List<Integer> months = getQuarterMonths(periodValue);
        if (months == null || months.isEmpty()) {
            return new List<Date>{ today, today };
        }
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
     * @param periodType Type of period (Monthly, Quarterly, Yearly)
     * @param periodValue Value of the period (month name, quarter range, or year)
     * @return List of 4 date-range lists, each containing [startDate, endDate]
     */
    public static List<List<Date>> getThreePeriodWindows(String periodType, String periodValue) {
        Date today = Date.today();
        Integer year = today.year();
        if (periodType == 'Monthly') {
            return getMonthlyWindows(periodValue, today, year);
        }
        if (periodType == 'Quarterly') {
            return getQuarterlyWindows(periodValue, today, year);
        }
        if (periodType == 'Yearly') {
            return getYearlyWindows(periodValue, today);
        }
        return new List<List<Date>>();
    }

    private static List<List<Date>> getMonthlyWindows(String periodValue, Date today, Integer currentYear) {
        List<List<Date>> windows = new List<List<Date>>();
        Integer month = getMonthNumber(periodValue);
        if (month == null) {
            return windows;
        }
        for (Integer offset = 3; offset >= 0; offset--) {
            Integer m = month - offset;
            Integer y = currentYear;
            if (m <= 0) {
                m += 12;
                y -= 1;
            }
            windows.add(new List<Date>{ Date.newInstance(y, m, 1), effectiveMonthEnd(y, m, today) });
        }
        return windows;
    }

    private static List<List<Date>> getQuarterlyWindows(String periodValue, Date today, Integer currentYear) {
        List<List<Date>> windows = new List<List<Date>>();
        List<Integer> months = getQuarterMonths(periodValue);
        if (months == null) {
            return windows;
        }
        Integer fm = months[0];
        Integer lm = months[months.size() - 1];
        for (Integer offset = 3; offset >= 0; offset--) {
            Integer f = fm - (offset * 3);
            Integer l = lm - (offset * 3);
            Integer y = currentYear;
            while (l <= 0) {
                l += 12;
                f += 12;
                y -= 1;
            }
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
}
