/**
 * @description Utility class for date processing in Communication Automation
 *              Contains methods for date formatting, parsing, and dynamic date expression processing
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_CommunicationAutomationDateUtils {
    /**
     * @description Converts a datetime string to UTC
     * @param dateTimeString The datetime string in format "yyyy-MM-ddTHH:mm"
     * @return DateTime The converted DateTime object
     */
    public static DateTime convertToUtc(String dateTimeString) {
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
     * @description Expands DateTime field equality conditions with date literals to day ranges
     * Note: Exact dates are already converted to ranges in JavaScript
     * @param whereClause The where clause to process
     * @return String The processed where clause
     */
    public static String expandDateTimeEqualityToRanges(String whereClause) {
        // List of DateTime fields that need range expansion
        List<String> dateTimeFields = new List<String>{ 'CreatedDate', 'LastModifiedDate', 'SystemModstamp' };

        for (String field : dateTimeFields) {
            // Pattern: FieldName = DATE_LITERAL (only, exact dates are handled in JS)
            // Only match TODAY-based literals
            Pattern datePattern = Pattern.compile('(' + field + ')\\s*=\\s*(TODAY(?:_PLUS_\\d+|_MINUS_\\d+)?)(?!T)');
            Matcher matcher = datePattern.matcher(whereClause);

            while (matcher.find()) {
                String fullMatch = matcher.group(0);
                String fieldName = matcher.group(1);
                String dateValue = matcher.group(2);

                // For literals, expand to range
                String rangeCondition =
                    fieldName +
                    ' >= ' +
                    dateValue +
                    '_START AND ' +
                    fieldName +
                    ' < ' +
                    dateValue +
                    '_END';

                whereClause = whereClause.replace(fullMatch, rangeCondition);
                // Reset matcher for next iteration
                matcher = datePattern.matcher(whereClause);
            }
        }

        // Now process the _START and _END markers for literals
        whereClause = whereClause.replace('TODAY_START', formatDateTimeToISO(Date.today()));
        whereClause = whereClause.replace('TODAY_END', formatDateTimeToISO(Date.today().addDays(1)));

        // Process TODAY_PLUS_N_START and TODAY_PLUS_N_END
        whereClause = processDateRangeMarkers(whereClause, 'TODAY_PLUS_', '_START', false);
        whereClause = processDateRangeMarkers(whereClause, 'TODAY_PLUS_', '_END', true);

        // Process TODAY_MINUS_N_START and TODAY_MINUS_N_END
        whereClause = processDateRangeMarkers(whereClause, 'TODAY_MINUS_', '_START', false);
        whereClause = processDateRangeMarkers(whereClause, 'TODAY_MINUS_', '_END', true);

        return whereClause;
    }

    /**
     * @description Processes date range markers like TODAY_PLUS_5_START
     * @param whereClause The where clause
     * @param prefix The prefix (TODAY_PLUS_ or TODAY_MINUS_)
     * @param suffix The suffix (_START or _END)
     * @param addDay Whether to add one day (for END markers)
     * @return String The processed where clause
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static String processDateRangeMarkers(String whereClause, String prefix, String suffix, Boolean addDay) {
        Pattern pattern = Pattern.compile(prefix + '(\\d+)' + suffix);
        Matcher matcher = pattern.matcher(whereClause);

        while (matcher.find()) {
            String fullMatch = matcher.group(0);
            String numberStr = matcher.group(1);
            Integer days = Integer.valueOf(numberStr);

            if (prefix.contains('MINUS')) {
                days = -days;
            }

            Date targetDate = Date.today().addDays(days);
            if (addDay) {
                targetDate = targetDate.addDays(1);
            }

            String formatted = formatDateTimeToISO(targetDate);
            whereClause = whereClause.replace(fullMatch, formatted);

            // Reset matcher for next iteration
            matcher = pattern.matcher(whereClause);
        }

        return whereClause;
    }

    /**
     * @description Processes TODAY_PLUS_N format in where clauses
     * @param whereClause The where clause to process
     * @return String The processed where clause
     */
    public static String processTodayPlusFormat(String whereClause) {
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
     * @description Processes TODAY_MINUS_N format in where clauses (new format with underscores)
     * @param whereClause The where clause to process
     * @return String The processed where clause
     */
    public static String processTodayMinusUnderscoreFormat(String whereClause) {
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
     * @description Formats a date to ISO format (yyyy-MM-dd)
     * @param dateValue The date to format
     * @return String The formatted date string
     */
    public static String formatDateToISO(Date dateValue) {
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
    public static String formatDateTimeToISO(Date dateValue) {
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
    public static String extractNumberFromString(String inputString) {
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
}
