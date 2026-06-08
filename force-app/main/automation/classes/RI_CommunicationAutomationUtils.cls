/**
 * @description Utility class for Communication Automation date parsing, formatting, and where clause processing
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommunicationAutomationUtils {
    /**
     * @description Parses a datetime string from LWC datetime-local format
     * @param dateTimeString The datetime string in format "yyyy-MM-ddTHH:mm"
     * @return DateTime The parsed DateTime object
     */
    public static DateTime parseDateTime(String dateTimeString) {
        if (String.isBlank(dateTimeString)) {
            return null;
        }

        try {
            // The LWC sends datetime-local format: "yyyy-MM-ddTHH:mm" in user's local timezone
            // Parse the date and time components separately
            String[] parts = dateTimeString.split('T');

            if (parts.size() != 2) {
                return null;
            }

            // Parse date (yyyy-MM-dd)
            String[] dateComponents = parts[0].split('-');
            if (dateComponents.size() != 3) {
                return null;
            }

            // Parse time (HH:mm:ss.SSSZ or HH:mm)
            // Handle both formats: "05:32:00.000Z" and "05:32"
            String timeOnly = parts[1];
            if (timeOnly.contains('.')) {
                // Remove milliseconds and timezone: "05:32:00.000Z" -> "05:32:00"
                timeOnly = timeOnly.substring(0, timeOnly.indexOf('.'));
            } else if (timeOnly.endsWith('Z')) {
                // Remove timezone: "05:32:00Z" -> "05:32:00"
                timeOnly = timeOnly.substring(0, timeOnly.length() - 1);
            }

            String[] timeComponents = timeOnly.split(':');
            if (timeComponents.size() < 2) {
                return null;
            }

            return RI_CommunicationAutomationDateUtils.convertToUtc(dateTimeString);
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Processes dynamic date expressions in where clauses
     * @param whereClause The original where clause
     * @return String The processed where clause with dynamic dates
     */
    public static String processDynamicDates(String whereClause) {
        if (String.isBlank(whereClause)) {
            return whereClause;
        }

        // Normalize TOMORROW, YESTERDAY, bare PLUS/MINUS patterns to TODAY_PLUS_N / TODAY_MINUS_N
        whereClause = RI_CommunicationAutomationDateUtils.normalizeDateLiterals(whereClause);

        // Resolve TODAY_BIZ_DAYS_PLUS_N / TODAY_BIZ_DAYS_MINUS_N FIRST. The longer biz-day literal
        // contains the bare 'TODAY' token, which expandDateTimeEqualityToRanges below would
        // otherwise match (its regex treats TODAY as a base literal with optional _PLUS/_MINUS_N
        // suffix). Resolving biz-day to a concrete date first makes the substring inert.
        if (whereClause.contains('TODAY_BIZ_DAYS_PLUS_')) {
            whereClause = RI_CommunicationAutomationDateUtils.processTodayBizDaysPlusFormat(whereClause);
        }
        if (whereClause.contains('TODAY_BIZ_DAYS_MINUS_')) {
            whereClause = RI_CommunicationAutomationDateUtils.processTodayBizDaysMinusFormat(whereClause);
        }

        // Expand DateTime equality conditions to day ranges
        whereClause = RI_CommunicationAutomationDateUtils.expandDateTimeEqualityToRanges(whereClause);

        // Replace TODAY_PLUS_N with actual date calculations (new format)
        if (whereClause.contains('TODAY_PLUS_')) {
            whereClause = RI_CommunicationAutomationDateUtils.processTodayPlusFormat(whereClause);
        }

        // Replace TODAY_MINUS_N with actual date calculations (new format for negative days)
        if (whereClause.contains('TODAY_MINUS_')) {
            whereClause = RI_CommunicationAutomationDateUtils.processTodayMinusUnderscoreFormat(whereClause);
        }

        return whereClause;
    }

    /**
     * @description Normalizes a where clause for comparison by removing extra spaces and standardizing formatting
     * @param whereClause The where clause to normalize
     * @return String The normalized where clause
     */
    public static String normalizeWhereClause(String whereClause) {
        if (String.isBlank(whereClause)) {
            return '';
        }

        // Remove extra whitespace and standardize
        String normalized = whereClause.trim();

        // Replace multiple spaces with single space
        normalized = normalized.replaceAll('\\s+', ' ');

        // Remove spaces around operators for consistent comparison
        normalized = normalized.replaceAll('\\s*=\\s*', ' = ');
        normalized = normalized.replaceAll('\\s*!=\\s*', ' != ');
        normalized = normalized.replaceAll('\\s*>\\s*', ' > ');
        normalized = normalized.replaceAll('\\s*<\\s*', ' < ');
        normalized = normalized.replaceAll('\\s*>=\\s*', ' >= ');
        normalized = normalized.replaceAll('\\s*<=\\s*', ' <= ');
        normalized = normalized.replaceAll('\\s+LIKE\\s+', ' LIKE ');
        normalized = normalized.replaceAll('\\s+NOT\\s+LIKE\\s+', ' NOT LIKE ');
        normalized = normalized.replaceAll('\\s+AND\\s+', ' AND ');
        normalized = normalized.replaceAll('\\s+OR\\s+', ' OR ');

        // Remove spaces around parentheses
        normalized = normalized.replaceAll('\\s*\\(\\s*', '(');
        normalized = normalized.replaceAll('\\s*\\)\\s*', ')');

        return normalized;
    }
}
