/**
 * @description Helper class for building date filters for Agency Pulse Report queries
 * @author System
 * @date 2025
 */
public with sharing class RI_AgencyPulseReportQueryHelper {
    /**
     * @description Build date filter for SOQL query based on period type and value
     * @param periodType Type of period (Monthly, Quarterly, Yearly)
     * @param periodValue Value of the period (month name, quarter range, or year)
     * @return SOQL date filter string
     */
    public static String buildBranchMetricDateFilter(String periodType, String periodValue) {
        Date today = Date.today();
        Integer currentYear = today.year();
        if (periodType == 'Monthly') {
            return buildBranchMetricMonthlyFilter(periodValue, currentYear, today);
        } else if (periodType == 'Quarterly') {
            return buildBranchMetricQuarterlyFilter(periodValue, currentYear, today);
        } else if (periodType == 'Yearly') {
            return buildBranchMetricYearlyFilter(periodValue, today);
        }
        return '';
    }

    /**
     * @description Build filter for monthly period - gets all records in that month
     * If current month and not complete, use records up to today
     * @param monthName Name of the month (e.g., "January", "December")
     * @param year Year to filter
     * @param today Today's date
     * @return SOQL date filter string
     */
    private static String buildBranchMetricMonthlyFilter(String monthName, Integer year, Date today) {
        Integer month = getMonthNumber(monthName);
        if (month == null)
            return '';
        Date startDate = Date.newInstance(year, month, 1);
        Date endDate = Date.newInstance(year, month, Date.daysInMonth(year, month));

        // If it's the current month and not complete, use today as end date
        if (month == today.month() && year == today.year()) {
            endDate = today;
        }
        return 'Snapshot_Date__c >= ' +
            formatDateForSOQL(startDate) +
            ' AND Snapshot_Date__c <= ' +
            formatDateForSOQL(endDate);
    }

    /**
     * @description Build filter for quarterly period - gets only last day of each month in quarter
     * If current month is in quarter and not complete, use today for current month
     * @param quarterValue Quarter range (e.g., "Jan-Mar", "Oct-Dec")
     * @param year Year to filter
     * @param today Today's date
     * @return SOQL date filter string
     */
    private static String buildBranchMetricQuarterlyFilter(String quarterValue, Integer year, Date today) {
        List<Integer> months = getQuarterMonths(quarterValue);
        if (months == null || months.isEmpty())
            return '';

        List<Date> targetDates = new List<Date>();

        for (Integer month : months) {
            Date monthEnd = Date.newInstance(year, month, Date.daysInMonth(year, month));

            // If it's current month and not complete, use today
            if (month == today.month() && year == today.year() && today < monthEnd) {
                targetDates.add(today);
            } else {
                targetDates.add(monthEnd);
            }
        }

        // Build IN clause for multiple dates
        List<String> dateStrings = new List<String>();
        for (Date d : targetDates) {
            dateStrings.add(formatDateForSOQL(d));
        }

        return 'Snapshot_Date__c IN (' + String.join(dateStrings, ',') + ')';
    }

    /**
     * @description Build filter for yearly period - gets only last day of each month in year
     * Only includes months up to current month if year is current year
     * @param yearValue Year as string (e.g., "2025")
     * @param today Today's date
     * @return SOQL date filter string
     */
    private static String buildBranchMetricYearlyFilter(String yearValue, Date today) {
        Integer year = Integer.valueOf(yearValue);
        List<Date> targetDates = new List<Date>();

        Integer maxMonth = (year == today.year()) ? today.month() : 12;

        for (Integer month = 1; month <= maxMonth; month++) {
            Date monthEnd = Date.newInstance(year, month, Date.daysInMonth(year, month));

            // If it's current month and not complete, use today
            if (month == today.month() && year == today.year() && today < monthEnd) {
                targetDates.add(today);
            } else {
                targetDates.add(monthEnd);
            }
        }

        // Build IN clause for multiple dates
        List<String> dateStrings = new List<String>();
        for (Date d : targetDates) {
            dateStrings.add(formatDateForSOQL(d));
        }

        return 'Snapshot_Date__c IN (' + String.join(dateStrings, ',') + ')';
    }

    /**
     * @description Get month number from month name
     * @param monthName Full month name (e.g., "January")
     * @return Month number (1-12) or null if not found
     */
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

    /**
     * @description Get list of months in a quarter from quarter value
     * @param quarterValue Quarter range (e.g., "Jan-Mar")
     * @return List of month numbers in the quarter
     */
    private static List<Integer> getQuarterMonths(String quarterValue) {
        Map<String, List<Integer>> quarterMap = new Map<String, List<Integer>>{
            'Jan-Mar' => new List<Integer>{ 1, 2, 3 },
            'Apr-Jun' => new List<Integer>{ 4, 5, 6 },
            'Jul-Sep' => new List<Integer>{ 7, 8, 9 },
            'Oct-Dec' => new List<Integer>{ 10, 11, 12 }
        };
        return quarterMap.get(quarterValue);
    }

    /**
     * @description Format date for SOQL in YYYY-MM-DD format
     * @param d Date to format
     * @return Formatted date string for SOQL
     */
    private static String formatDateForSOQL(Date d) {
        return String.valueOf(d);
    }
}
