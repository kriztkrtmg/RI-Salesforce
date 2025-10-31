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

            return convertToUtc(dateTimeString);
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Converts a datetime string to UTC
     * @param dateTimeString The datetime string in format "yyyy-MM-ddTHH:mm"
     * @return DateTime The converted DateTime object
     */
    private static DateTime convertToUtc(String dateTimeString) {
        TimeZone userTz = UserInfo.getTimeZone();

        // Parse the datetime string to extract date and time components
        String[] dateTimeParts = dateTimeString.split('T');
        String[] dateComponents = dateTimeParts[0].split('-');
        String[] timeComponents = dateTimeParts[1].split(':');

        Integer year = Integer.valueOf(dateComponents[0]);
        Integer month = Integer.valueOf(dateComponents[1]);
        Integer day = Integer.valueOf(dateComponents[2]);
        Integer hour = Integer.valueOf(timeComponents[0]);
        Integer minute = Integer.valueOf(timeComponents[1]);

        // Create DateTime in user's timezone using newInstance
        DateTime localDateTime = DateTime.newInstance(year, month, day, hour, minute, 0);

        // Get the offset in milliseconds and convert to seconds
        Integer offsetInSeconds = userTz.getOffset(localDateTime) / 1000;

        // Convert local time to UTC by adding the offset
        // When we have local time and want UTC, we add the offset
        return localDateTime.addSeconds(offsetInSeconds);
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

        // Replace TODAY_PLUS_N with actual date calculations (new format)
        if (whereClause.contains('TODAY_PLUS_')) {
            whereClause = processTodayPlusFormat(whereClause);
        }

        // Replace TODAY_MINUS_N with actual date calculations (new format for negative days)
        if (whereClause.contains('TODAY_MINUS_')) {
            whereClause = processTodayMinusUnderscoreFormat(whereClause);
        }

        // Replace TODAY + N with actual date calculations (old format)
        if (whereClause.contains('TODAY +')) {
            whereClause = processTodayPlusOldFormat(whereClause);
        }

        // Replace TODAY - N with actual date calculations (negative days format - old format with space)
        if (whereClause.contains('TODAY -')) {
            whereClause = processTodayMinusFormat(whereClause);
        }

        return whereClause;
    }

    /**
     * @description Processes TODAY_PLUS_N format in where clauses
     * @param whereClause The where clause to process
     * @return String The processed where clause
     */
    private static String processTodayPlusFormat(String whereClause) {
        String[] parts = whereClause.split('TODAY_PLUS_');
        for (Integer i = 1; i < parts.size(); i++) {
            String part = parts[i];
            String numberStr = extractNumberFromString(part);

            if (String.isNotBlank(numberStr)) {
                Integer days = Integer.valueOf(numberStr);
                Date calculatedDate = Date.today().addDays(days);

                // Check if this is for a DateTime field by looking at the field name before TODAY_PLUS_
                String beforeToken = i > 0 ? parts[i - 1] : '';
                Boolean isDateTimeField =
                    beforeToken.toLowerCase().contains('modifieddate') ||
                    beforeToken.toLowerCase().contains('createddate') ||
                    beforeToken.toLowerCase().contains('datetime');

                String formattedDate = isDateTimeField
                    ? formatDateTimeToISO(calculatedDate)
                    : formatDateToISO(calculatedDate);

                whereClause = whereClause.replace('TODAY_PLUS_' + numberStr, formattedDate);
            }
        }
        return whereClause;
    }

    /**
     * @description Processes TODAY + N format in where clauses
     * @param whereClause The where clause to process
     * @return String The processed where clause
     */
    private static String processTodayPlusOldFormat(String whereClause) {
        String[] parts = whereClause.split('TODAY \\+');
        for (Integer i = 1; i < parts.size(); i++) {
            String part = parts[i];
            String numberStr = extractNumberFromString(part);

            if (String.isNotBlank(numberStr)) {
                Integer days = Integer.valueOf(numberStr);
                Date calculatedDate = Date.today().addDays(days);
                String formattedDate = formatDateToISO(calculatedDate);

                whereClause = whereClause.replace('TODAY +' + numberStr, formattedDate);
            }
        }
        return whereClause;
    }

    /**
     * @description Processes TODAY_MINUS_N format in where clauses (new format with underscores)
     * @param whereClause The where clause to process
     * @return String The processed where clause
     */
    private static String processTodayMinusUnderscoreFormat(String whereClause) {
        String[] parts = whereClause.split('TODAY_MINUS_');
        for (Integer i = 1; i < parts.size(); i++) {
            String part = parts[i];
            String numberStr = extractNumberFromString(part);

            if (String.isNotBlank(numberStr)) {
                Integer days = Integer.valueOf(numberStr);
                Date calculatedDate = Date.today().addDays(-days); // Subtract days

                // Check if this is for a DateTime field by looking at the field name before TODAY_MINUS_
                String beforeToken = i > 0 ? parts[i - 1] : '';
                Boolean isDateTimeField =
                    beforeToken.toLowerCase().contains('modifieddate') ||
                    beforeToken.toLowerCase().contains('createddate') ||
                    beforeToken.toLowerCase().contains('datetime');

                String formattedDate = isDateTimeField
                    ? formatDateTimeToISO(calculatedDate)
                    : formatDateToISO(calculatedDate);

                whereClause = whereClause.replace('TODAY_MINUS_' + numberStr, formattedDate);
            }
        }
        return whereClause;
    }

    /**
     * @description Processes TODAY - N format in where clauses (old format with space)
     * @param whereClause The where clause to process
     * @return String The processed where clause
     */
    private static String processTodayMinusFormat(String whereClause) {
        String[] parts = whereClause.split('TODAY -');
        for (Integer i = 1; i < parts.size(); i++) {
            String part = parts[i];
            String numberStr = extractNumberFromString(part);

            if (String.isNotBlank(numberStr)) {
                Integer days = Integer.valueOf(numberStr);
                Date calculatedDate = Date.today().addDays(-days); // Subtract days
                String formattedDate = formatDateToISO(calculatedDate);

                whereClause = whereClause.replace('TODAY -' + numberStr, formattedDate);
            }
        }
        return whereClause;
    }

    /**
     * @description Formats a date to ISO format (yyyy-MM-dd)
     * @param dateValue The date to format
     * @return String The formatted date string
     */
    private static String formatDateToISO(Date dateValue) {
        String year = String.valueOf(dateValue.year());
        String month = String.valueOf(dateValue.month()).leftPad(2, '0');
        String day = String.valueOf(dateValue.day()).leftPad(2, '0');
        return year + '-' + month + '-' + day;
    }

    /**
     * @description Formats a date to DateTime ISO format (yyyy-MM-ddTHH:mm:ssZ) at start of day
     * @param dateValue The date to format
     * @return String The formatted datetime string
     */
    private static String formatDateTimeToISO(Date dateValue) {
        String year = String.valueOf(dateValue.year());
        String month = String.valueOf(dateValue.month()).leftPad(2, '0');
        String day = String.valueOf(dateValue.day()).leftPad(2, '0');
        // Return as start of day in UTC (midnight)
        return year + '-' + month + '-' + day + 'T00:00:00Z';
    }

    /**
     * @description Extracts numeric characters from the beginning of a string (including negative numbers)
     * @param inputString The string to extract numbers from
     * @return String The extracted number string
     */
    private static String extractNumberFromString(String inputString) {
        String numberStr = '';
        for (Integer j = 0; j < inputString.length(); j++) {
            String currentChar = inputString.substring(j, j + 1);
            if (currentChar.isNumeric() || (j == 0 && currentChar == '-')) {
                numberStr += currentChar;
            } else {
                break;
            }
        }
        return numberStr;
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
