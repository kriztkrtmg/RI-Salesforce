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
     * @description Inner class to hold parsed date expression information from a where clause
     */
    public class DateExpressionInfo {
        public String fieldName;
        public String fullMatch;
        public Integer offset; // positive for PLUS, negative for MINUS
    }

    /**
     * @description Parses the where clause to extract the date field name, operator, and offset
     *              from expressions like "VRNA__Expiration_Date__c = TODAY_PLUS_30"
     * @param whereClause The where clause to parse
     * @return DateExpressionInfo The parsed date expression, or null if no expression found
     */
    public static DateExpressionInfo extractDateExpression(String whereClause) {
        if (String.isBlank(whereClause)) {
            return null;
        }

        // Match: field_name = TODAY_PLUS_N or field_name = TODAY_MINUS_N
        Pattern p = Pattern.compile('([a-zA-Z_][\\w.]+)\\s*=\\s*TODAY_(PLUS|MINUS)_(\\d+)');
        Matcher m = p.matcher(whereClause);

        if (m.find()) {
            DateExpressionInfo info = new DateExpressionInfo();
            info.fieldName = m.group(1);
            info.fullMatch = m.group(0);
            Integer days = Integer.valueOf(m.group(3));
            info.offset = m.group(2) == 'PLUS' ? days : -days;
            return info;
        }

        return null;
    }

    /**
     * @description Calculates all upcoming execution dates for an automation by querying actual records
     *              from the target object. Finds all matching records' date values and works backwards
     *              to determine when the automation will execute for each.
     *              Example: WHERE VRNA__Expiration_Date__c = TODAY_PLUS_30
     *              Policy expires May 23 → execution date = May 23 - 30 = April 23
     *              Policy expires Jun 15 → execution date = Jun 15 - 30 = May 16
     *              If no date expression is found, defaults to today.
     * @param targetObject The target object API name (e.g. VRNA__Policy__c)
     * @param whereClause The where clause containing date expressions
     * @return List<String> Distinct execution dates in ISO format (yyyy-MM-dd), sorted ascending
     */
    @SuppressWarnings('PMD.ApexSOQLInjection,PMD.ApexCRUDViolation')
    public static List<String> calculateExecutionDates(String targetObject, String whereClause) {
        List<String> executionDates = new List<String>();

        if (String.isBlank(whereClause) || String.isBlank(targetObject)) {
            executionDates.add(formatDateToISO(Date.today()));
            return executionDates;
        }

        DateExpressionInfo dateInfo = extractDateExpression(whereClause);

        if (dateInfo == null) {
            executionDates.add(formatDateToISO(Date.today()));
            return executionDates;
        }

        try {
            // Replace "field = TODAY_PLUS/MINUS_N" with a range that captures both
            // future-anchor records (fire N days before) and past-anchor records (fire N days after)
            Date resolvedFutureDate = Date.today().addDays(dateInfo.offset);
            Date resolvedPastDate = Date.today().addDays(-dateInfo.offset);
            String futureClause = dateInfo.fieldName + ' >= ' + formatDateToISO(resolvedFutureDate);
            String pastClause =
                '(' +
                dateInfo.fieldName +
                ' <= ' +
                formatDateToISO(Date.today()) +
                ' AND ' +
                dateInfo.fieldName +
                ' >= ' +
                formatDateToISO(resolvedPastDate) +
                ')';
            String modifiedClause = whereClause.replace(
                dateInfo.fullMatch,
                '(' + futureClause + ' OR ' + pastClause + ')'
            );

            // Process any remaining dynamic dates in the clause
            modifiedClause = RI_CommunicationAutomationUtils.processDynamicDates(modifiedClause);

            // Query all matching records ordered by date
            String query =
                'SELECT ' +
                dateInfo.fieldName +
                ' FROM ' +
                targetObject +
                ' WHERE ' +
                modifiedClause +
                ' ORDER BY ' +
                dateInfo.fieldName +
                ' ASC';

            List<SObject> results = Database.query(query);

            // Collect distinct execution dates
            Set<String> distinctDates = new Set<String>();
            for (SObject record : results) {
                Object dateValue = record.get(dateInfo.fieldName);
                Date anchorDate = null;

                if (dateValue instanceof Date) {
                    anchorDate = (Date) dateValue;
                } else if (dateValue instanceof DateTime) {
                    anchorDate = ((DateTime) dateValue).date();
                }

                if (anchorDate != null) {
                    // For past anchor dates with positive offset where the normal
                    // execution (anchor - offset) is already past, try anchor + offset instead.
                    Date normalExec = anchorDate.addDays(-dateInfo.offset);
                    Date execDateValue = normalExec;
                    if (anchorDate < Date.today() && dateInfo.offset > 0 && normalExec < Date.today()) {
                        Date invertedExec = anchorDate.addDays(dateInfo.offset);
                        if (invertedExec >= Date.today()) {
                            execDateValue = invertedExec;
                        }
                    }
                    String execDate = formatDateToISO(execDateValue);
                    distinctDates.add(execDate);
                }
            }

            if (!distinctDates.isEmpty()) {
                executionDates.addAll(distinctDates);
                executionDates.sort();
                return executionDates;
            }
        } catch (Exception e) {
            // Fall through to default
        }

        // Fallback: resolve from expression only (today + offset)
        executionDates.add(formatDateToISO(Date.today().addDays(dateInfo.offset)));
        return executionDates;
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
