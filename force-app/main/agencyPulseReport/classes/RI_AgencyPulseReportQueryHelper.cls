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

    /**
     * @description Build date filter for demographic comparison - gets 2 records max:
     * End of previous period and end of current period
     * @param periodType Type of period (Monthly, Quarterly, Yearly)
     * @param periodValue Value of the period (month name, quarter range, or year)
     * @return SOQL date filter string
     */
    public static String buildDemographicDateFilter(String periodType, String periodValue) {
        Date today = Date.today();
        Integer currentYear = today.year();
        if (periodType == 'Monthly') {
            return buildDemographicMonthlyFilter(periodValue, currentYear, today);
        } else if (periodType == 'Quarterly') {
            return buildDemographicQuarterlyFilter(periodValue, currentYear, today);
        } else if (periodType == 'Yearly') {
            return buildDemographicYearlyFilter(periodValue, today);
        }
        return '';
    }

    private static String buildDemographicMonthlyFilter(String monthName, Integer year, Date today) {
        Integer month = getMonthNumber(monthName);
        if (month == null)
            return '';

        List<Date> targetDates = new List<Date>();

        // Previous month end date
        Integer prevMonth = month - 1;
        Integer prevYear = year;
        if (prevMonth == 0) {
            prevMonth = 12;
            prevYear = year - 1;
        }
        Date prevMonthEnd = Date.newInstance(prevYear, prevMonth, Date.daysInMonth(prevYear, prevMonth));
        targetDates.add(prevMonthEnd);

        // Current month end date (or today if month is not complete)
        Date currentMonthEnd = Date.newInstance(year, month, Date.daysInMonth(year, month));
        Boolean isCurrentMonth = (month == today.month() && year == today.year());
        Boolean monthNotComplete = (today < currentMonthEnd);

        if (isCurrentMonth && monthNotComplete) {
            targetDates.add(today);
        } else {
            targetDates.add(currentMonthEnd);
        }

        // Build IN clause for the 2 dates
        List<String> dateStrings = new List<String>();
        for (Date d : targetDates) {
            dateStrings.add(formatDateForSOQL(d));
        }

        return 'Snapshot_Date__c IN (' + String.join(dateStrings, ',') + ')';
    }

    private static String buildDemographicQuarterlyFilter(String quarterValue, Integer year, Date today) {
        List<Integer> months = getQuarterMonths(quarterValue);
        if (months == null || months.isEmpty())
            return '';

        List<Date> targetDates = new List<Date>();

        // Get last month of previous quarter
        Integer firstMonthOfQuarter = months[0];
        Integer prevQuarterLastMonth = firstMonthOfQuarter - 1;
        Integer prevYear = year;
        if (prevQuarterLastMonth == 0) {
            prevQuarterLastMonth = 12;
            prevYear = year - 1;
        }
        Date prevQuarterEnd = Date.newInstance(
            prevYear,
            prevQuarterLastMonth,
            Date.daysInMonth(prevYear, prevQuarterLastMonth)
        );
        targetDates.add(prevQuarterEnd);

        // Get last month of current quarter
        Integer lastMonthOfQuarter = months[months.size() - 1];
        Date currentQuarterEnd = Date.newInstance(year, lastMonthOfQuarter, Date.daysInMonth(year, lastMonthOfQuarter));

        // Check if we're currently IN this quarter and the quarter hasn't ended yet
        Boolean isCurrentYear = (year == today.year());
        Boolean isInQuarter = (today.month() >= firstMonthOfQuarter && today.month() <= lastMonthOfQuarter);
        Boolean quarterNotComplete = (today < currentQuarterEnd);

        if (isCurrentYear && isInQuarter && quarterNotComplete) {
            targetDates.add(today);
        } else {
            targetDates.add(currentQuarterEnd);
        }

        // Build IN clause for the 2 dates
        List<String> dateStrings = new List<String>();
        for (Date d : targetDates) {
            dateStrings.add(formatDateForSOQL(d));
        }

        return 'Snapshot_Date__c IN (' + String.join(dateStrings, ',') + ')';
    }

    private static String buildDemographicYearlyFilter(String yearValue, Date today) {
        Integer year = Integer.valueOf(yearValue);
        List<Date> targetDates = new List<Date>();

        // Previous year end date (December 31)
        Date prevYearEnd = Date.newInstance(year - 1, 12, 31);
        targetDates.add(prevYearEnd);

        // Current year end date (or today if year is not complete)
        if (year == today.year()) {
            targetDates.add(today);
        } else {
            Date currentYearEnd = Date.newInstance(year, 12, 31);
            targetDates.add(currentYearEnd);
        }

        // Build IN clause for the 2 dates
        List<String> dateStrings = new List<String>();
        for (Date d : targetDates) {
            dateStrings.add(formatDateForSOQL(d));
        }

        return 'Snapshot_Date__c IN (' + String.join(dateStrings, ',') + ')';
    }

    public static String buildDistributionSnapshotDateFilter(String periodType, String periodValue) {
        Date today = Date.today();
        Integer currentYear = today.year();
        if (periodType == 'Monthly') {
            return buildDistributionSnapshotMonthlyFilter(periodValue, currentYear, today);
        } else if (periodType == 'Quarterly') {
            return buildDistributionSnapshotQuarterlyFilter(periodValue, currentYear, today);
        } else if (periodType == 'Yearly') {
            return buildDistributionSnapshotYearlyFilter(periodValue, today);
        }
        return '';
    }

    private static String buildDistributionSnapshotMonthlyFilter(String monthName, Integer year, Date today) {
        Integer month = getMonthNumber(monthName);
        if (month == null)
            return '';

        Date monthEndDate = Date.newInstance(year, month, Date.daysInMonth(year, month));

        // If it's the current month and not complete, use today as end date
        if (year == today.year() && month == today.month()) {
            monthEndDate = today;
        }

        return 'Snapshot_Date__c = ' + formatDateForSOQL(monthEndDate);
    }

    private static String buildDistributionSnapshotQuarterlyFilter(String quarterValue, Integer year, Date today) {
        List<Integer> months = getQuarterMonths(quarterValue);
        if (months == null || months.isEmpty())
            return '';

        Date quarterEnd = today;

        for (Integer month : months) {
            Date monthEnd = Date.newInstance(year, month, Date.daysInMonth(year, month));
            // If it's current month and not complete, use today
            if (year == today.year() && month == today.month() && today < monthEnd) {
                quarterEnd = today;
                break;
            } else {
                quarterEnd = monthEnd;
            }
        }
        return 'Snapshot_Date__c = ' + formatDateForSOQL(quarterEnd);
    }

    private static String buildDistributionSnapshotYearlyFilter(String yearValue, Date today) {
        Integer year = Integer.valueOf(yearValue);
        Date yearEnd = Date.newInstance(year, 12, 31);

        if (year == today.year()) {
            yearEnd = today;
        }
        return 'Snapshot_Date__c = ' + formatDateForSOQL(yearEnd);
    }
}
