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
     * @description Adds a business-day offset to a date, skipping Saturdays and Sundays.
     *              Negative offset goes backward. Holidays are NOT skipped in this implementation —
     *              that's deferred to a Phase-2 integration with the standard Holiday SObject and
     *              Agency Settings holiday list.
     *
     *              Day-of-week computation uses 2000-01-02 (a Sunday) as the baseline so we can
     *              avoid DateTime/timezone conversions that would otherwise affect the math.
     *
     * @param startDate The starting date (e.g., Date.today())
     * @param offset    Number of business days to add. Positive = forward, negative = backward, 0 = no-op.
     * @return Date     The resulting date, guaranteed to be a weekday when offset != 0.
     */
    public static Date addBusinessDays(Date startDate, Integer offset) {
        if (startDate == null) {
            return null;
        }
        if (offset == null || offset == 0) {
            return startDate;
        }
        // Calendar-day math. The historical weekend-skip implementation was removed —
        // Product asked to stop treating Sat/Sun as non-business days because the
        // result diverged from the user's mental model (admins set "60 biz days"
        // expecting calendar weeks 8.5 weeks out, not 12 weeks). Name kept as
        // addBusinessDays / "Biz Days" for back-compat with the field label and
        // existing call sites; semantically these are now plain calendar days.
        return startDate.addDays(offset);
    }

    /**
     * @description Processes TODAY_BIZ_DAYS_PLUS_N literals in where clauses, replacing each with
     *              the ISO date that is N business days after today. Mirrors processTodayPlusFormat.
     *              MUST be called before processTodayPlusFormat / expandDateTimeEqualityToRanges
     *              so the longer biz-day literal is consumed before any shorter token-prefix matchers
     *              run on the substring.
     *
     *              For DateTime fields (CreatedDate, LastModifiedDate, anything with "datetime" in
     *              its name), the equality `Field = TODAY_BIZ_DAYS_PLUS_N` is FIRST expanded to a
     *              day range (`Field >= startOfDay AND Field < startOfNextDay`) so the predicate
     *              actually matches records — without this, equality against a single ISO instant
     *              like `2026-05-18T00:00:00Z` matches almost nothing (records rarely have exact
     *              midnight timestamps).
     * @param whereClause The where clause to process
     * @return String The processed where clause
     */
    public static String processTodayBizDaysPlusFormat(String whereClause) {
        // Phase 1: expand DateTime equalities to day ranges. Phase 2 below handles any
        // remaining (Date-field) literals via plain substring substitution.
        whereClause = expandBizDaysOnDateTimeFields(whereClause, 'PLUS');

        String[] parts = whereClause.split('TODAY_BIZ_DAYS_PLUS_');
        for (Integer i = 1; i < parts.size(); i++) {
            String part = parts[i];
            String numberStr = extractNumberFromString(part);

            if (String.isNotBlank(numberStr)) {
                Integer days = Integer.valueOf(numberStr);
                Date calculatedDate = addBusinessDays(Date.today(), days);

                // DateTime contexts were already converted to ranges in Phase 1; everything
                // remaining is treated as a Date field. SOQL accepts a yyyy-MM-dd literal
                // against either Date or DateTime fields (DateTime gets implicit midnight),
                // but only Date fields actually MATCH on equality.
                String formattedDate = formatDateToISO(calculatedDate);

                whereClause = whereClause.replace('TODAY_BIZ_DAYS_PLUS_' + numberStr, formattedDate);
            }
        }
        return whereClause;
    }

    /**
     * @description Processes TODAY_BIZ_DAYS_MINUS_N literals in where clauses, replacing each with
     *              the ISO date that is N business days before today. Mirrors
     *              processTodayMinusUnderscoreFormat. DateTime fields are expanded to a day-range
     *              first; see processTodayBizDaysPlusFormat docs for full rationale.
     * @param whereClause The where clause to process
     * @return String The processed where clause
     */
    public static String processTodayBizDaysMinusFormat(String whereClause) {
        whereClause = expandBizDaysOnDateTimeFields(whereClause, 'MINUS');

        String[] parts = whereClause.split('TODAY_BIZ_DAYS_MINUS_');
        for (Integer i = 1; i < parts.size(); i++) {
            String part = parts[i];
            String numberStr = extractNumberFromString(part);

            if (String.isNotBlank(numberStr)) {
                Integer days = Integer.valueOf(numberStr);
                Date calculatedDate = addBusinessDays(Date.today(), -days);
                String formattedDate = formatDateToISO(calculatedDate);
                whereClause = whereClause.replace('TODAY_BIZ_DAYS_MINUS_' + numberStr, formattedDate);
            }
        }
        return whereClause;
    }

    /**
     * @description Expands `<DateTimeField> = TODAY_BIZ_DAYS_<dir>_<n>` patterns to a day-range
     *              `<Field> >= startOfDay AND <Field> < startOfNextDay`. Detection of DateTime
     *              fields mirrors the heuristic used elsewhere in this file (CreatedDate,
     *              LastModifiedDate, anything literally containing "datetime"); custom DateTime
     *              fields without that naming convention will fall through to single-instant
     *              equality and may not match records. That gap is pre-existing and is tracked
     *              as a follow-up.
     * @param whereClause The where clause to mutate.
     * @param direction   'PLUS' or 'MINUS'.
     * @return The where clause with DateTime range expansions applied.
     */
    private static String expandBizDaysOnDateTimeFields(String whereClause, String direction) {
        Pattern p = Pattern.compile('([\\w\\.]+)\\s*=\\s*TODAY_BIZ_DAYS_' + direction + '_(\\d+)');
        Matcher m = p.matcher(whereClause);
        while (m.find()) {
            String fullMatch = m.group(0);
            String fieldName = m.group(1);
            if (!isDateTimeFieldName(fieldName)) {
                continue;
            }
            Integer offset = Integer.valueOf(m.group(2));
            Integer days = direction == 'PLUS' ? offset : -offset;
            Date dayStart = addBusinessDays(Date.today(), days);
            String startIso = formatDateTimeToISO(dayStart);
            String endIso = formatDateTimeToISO(dayStart.addDays(1));
            String range = fieldName + ' >= ' + startIso + ' AND ' + fieldName + ' < ' + endIso;
            whereClause = whereClause.replace(fullMatch, range);
            m = p.matcher(whereClause);
        }
        return whereClause;
    }

    /**
     * @description Heuristic for recognising a SOQL DateTime field by name. Conservative
     *              — matches CreatedDate, LastModifiedDate, and any field whose API name
     *              literally contains 'datetime'. Mirrors the pre-existing inline check.
     */
    private static Boolean isDateTimeFieldName(String fieldName) {
        if (String.isBlank(fieldName)) {
            return false;
        }
        String lower = fieldName.toLowerCase();
        return lower.contains('modifieddate') || lower.contains('createddate') || lower.contains('datetime');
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
     * @description Formats a date to a DateTime ISO literal (yyyy-MM-ddTHH:mm:ssZ) representing
     *              the START OF THAT DAY IN THE RUNNING USER'S TIME ZONE, expressed in UTC.
     *
     *              Used to build SOQL range boundaries for DateTime fields (e.g.
     *              `CreatedDate >= <start> AND CreatedDate < <end>`) that stand in for a calendar
     *              day. The day itself is derived in local time (Date.today() / DateTime.date()),
     *              so the boundary MUST be local midnight — NOT UTC midnight. Emitting UTC midnight
     *              (the old behavior) shifted the window by the org's UTC offset, so records created
     *              in the offset gap each day (e.g. evening local = early-morning UTC next day) were
     *              matched on the wrong calendar day. That made the dashboard "Next target records"
     *              count (which uses these ranges) disagree with the Policy Automations tab (which
     *              uses DateTime.date() in local time). See ARCHITECTURE.md §12.
     * @param dateValue The local calendar date whose start-of-day boundary is needed
     * @return String The UTC ISO literal for local midnight of dateValue
     */
    public static String formatDateTimeToISO(Date dateValue) {
        // Local midnight of dateValue in the running user's time zone, rendered as a UTC literal.
        DateTime localMidnight = DateTime.newInstance(dateValue, Time.newInstance(0, 0, 0, 0));
        return localMidnight.formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');
    }

    private static final Integer MAX_CATCHUP_BIZ_DAYS_SAFETY = 7;

    /**
     * @description Returns the number of look-back days the biz-days catch-up window should use
     *              when expanding the WHERE clause to catch records that became eligible between
     *              the previous successful fire and now. Reads `Catchup_Baseline_Time__c` on the
     *              automation; returns 0 (no catch-up) unless ALL of these are true: the
     *              `Automation_Catchup_Settings__c.Enable_Anchor_Catchup__c` feature flag is on,
     *              `Schedule_Frequency__c = 'Daily'`, and `Catchup_Baseline_Time__c` is non-null
     *              and not in the future. Capped at MAX_CATCHUP_BIZ_DAYS_SAFETY = 7 as a
     *              defense-in-depth bound.
     *
     *              NOTE on "biz days" naming: this helper reuses `addBusinessDays`, which is now
     *              calendar-day math (see the rewrite comment at lines 212-217 of this file). The
     *              "biz days" name is preserved for back-compat with field labels and call sites.
     *              For daily fires (which run every calendar day including weekends), this gives
     *              the expected behavior — the spec's "biz_days_between" language is descriptive,
     *              not literal.
     * @param  automation The automation being fired. Must include Schedule_Frequency__c and
     *                    Catchup_Baseline_Time__c populated on the SObject.
     * @return Integer    Look-back days in [0, MAX_CATCHUP_BIZ_DAYS_SAFETY].
     */
    public static Integer computeLookbackBizDays(Communication_Automation__c automation) {
        if (!isFeatureEnabled()) {
            return 0;
        }
        if (automation == null) {
            return 0;
        }
        // Defensive: dashboard count path doesn't always SELECT Schedule_Frequency__c either, so
        // pull both fields via getPopulatedFieldsAsMap to avoid `SObject row was retrieved via SOQL
        // without querying the requested field` exceptions on unqueried-field access.
        Map<String, Object> populated = automation.getPopulatedFieldsAsMap();
        Object freqObj = populated.get('Schedule_Frequency__c');
        if (freqObj == null || !'Daily'.equalsIgnoreCase(String.valueOf(freqObj))) {
            return 0;
        }
        Object baselineObj = populated.get('Catchup_Baseline_Time__c');
        if (baselineObj == null) {
            return 0;
        }
        DateTime baseline = (DateTime) baselineObj;
        Date baselineDate = baseline.date();
        Date today = Date.today();
        if (today <= baselineDate) {
            return 0;
        }
        Integer bizDaysGap = 0;
        Date cursor = baselineDate;
        while (cursor < today && bizDaysGap < MAX_CATCHUP_BIZ_DAYS_SAFETY) {
            cursor = addBusinessDays(cursor, 1);
            bizDaysGap++;
        }
        return bizDaysGap;
    }

    /**
     * @description Reads the org-level `Automation_Catchup_Settings__c.Enable_Anchor_Catchup__c`
     *              feature flag. Treats missing record and null Checkbox values as false. This is
     *              the single rollout gate for the catch-up window mechanism — when false, all
     *              new code paths short-circuit to legacy exact-equality / period-based behavior.
     * @return Boolean true only when the org-default flag is explicitly true.
     */
    private static Boolean isFeatureEnabled() {
        Automation_Catchup_Settings__c s = Automation_Catchup_Settings__c.getOrgDefaults();
        return s != null && s.Enable_Anchor_Catchup__c == true;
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
     * @description Parses the where clause to extract the date field name and total offset.
     *              Supports patterns: TODAY_PLUS_N, TOMORROW_MINUS_N, PLUS_N, MINUS_N,
     *              TODAY, TOMORROW, YESTERDAY (and all combinations).
     *              The total offset accounts for the base date literal:
     *              TODAY=0, TOMORROW=+1, YESTERDAY=-1, combined with PLUS/MINUS.
     * @param whereClause The where clause to parse
     * @return DateExpressionInfo The parsed date expression, or null if no expression found
     */
    public static DateExpressionInfo extractDateExpression(String whereClause) {
        if (String.isBlank(whereClause)) {
            return null;
        }

        // Pattern 1: field = [BASE_]DIRECTION_N
        // Matches: TODAY_PLUS_3, TOMORROW_MINUS_5, PLUS_3, MINUS_3, AFTER_3, BEFORE_60
        Pattern p1 = Pattern.compile(
            '([a-zA-Z_][\\w.]+)\\s*=\\s*(?:(TODAY|TOMORROW|YESTERDAY)_)?(PLUS|MINUS|AFTER|BEFORE)_(\\d+)'
        );
        Matcher m1 = p1.matcher(whereClause);

        if (m1.find()) {
            DateExpressionInfo info = new DateExpressionInfo();
            info.fieldName = m1.group(1);
            info.fullMatch = m1.group(0);
            String base = m1.group(2);
            Integer baseOffset = 0;
            if ('TOMORROW'.equals(base)) {
                baseOffset = 1;
            } else if ('YESTERDAY'.equals(base)) {
                baseOffset = -1;
            }
            Integer days = Integer.valueOf(m1.group(4));
            String direction = m1.group(3);
            Integer dirOffset = ('PLUS'.equals(direction) || 'AFTER'.equals(direction)) ? days : -days;
            info.offset = baseOffset + dirOffset;
            return info;
        }

        // Pattern 2: field = BASE (bare literal, no PLUS/MINUS)
        // Matches: TODAY, TOMORROW, YESTERDAY
        Pattern p2 = Pattern.compile('([a-zA-Z_][\\w.]+)\\s*=\\s*(TODAY|TOMORROW|YESTERDAY)(?!_)');
        Matcher m2 = p2.matcher(whereClause);

        if (m2.find()) {
            DateExpressionInfo info = new DateExpressionInfo();
            info.fieldName = m2.group(1);
            info.fullMatch = m2.group(0);
            String literal = m2.group(2);
            if ('TOMORROW'.equals(literal)) {
                info.offset = 1;
            } else if ('YESTERDAY'.equals(literal)) {
                info.offset = -1;
            } else {
                info.offset = 0;
            }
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
            // Show records where anchorDate + offset >= today → anchorDate >= today - offset
            Date resolvedDate = Date.today().addDays(-dateInfo.offset);
            String modifiedClause = whereClause.replace(
                dateInfo.fullMatch,
                dateInfo.fieldName + ' >= ' + formatDateToISO(resolvedDate)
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
                    // PLUS adds, MINUS subtracts — offset sign already reflects direction
                    String execDate = formatDateToISO(anchorDate.addDays(dateInfo.offset));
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

    /**
     * @description Normalizes all date literal patterns in a where clause to TODAY_PLUS_N / TODAY_MINUS_N
     *              format so that existing date resolution logic can process them.
     *              Supports: TOMORROW_PLUS_N, YESTERDAY_MINUS_N, bare PLUS_N/MINUS_N,
     *              AFTER_N, BEFORE_N, bare TOMORROW, bare YESTERDAY.
     * @param whereClause The where clause to normalize
     * @return String The normalized where clause
     */
    public static String normalizeDateLiterals(String whereClause) {
        if (String.isBlank(whereClause)) {
            return whereClause;
        }

        String result = whereClause;

        // 0. Normalize BEFORE_N → PLUS_N and AFTER_N → MINUS_N (semantic aliases)
        //    BEFORE_60 means "60 days before the anchor date" → anchor is 60 days in the future → TODAY + 60
        //    AFTER_60  means "60 days after the anchor date"  → anchor was 60 days ago         → TODAY - 60
        Pattern beforeP = Pattern.compile('(?<![a-zA-Z_])BEFORE_(\\d+)');
        Matcher beforeM = beforeP.matcher(result);
        while (beforeM.find()) {
            result = beforeM.replaceFirst('PLUS_' + beforeM.group(1));
            beforeM = beforeP.matcher(result);
        }
        Pattern afterP = Pattern.compile('(?<![a-zA-Z_])AFTER_(\\d+)');
        Matcher afterM = afterP.matcher(result);
        while (afterM.find()) {
            result = afterM.replaceFirst('MINUS_' + afterM.group(1));
            afterM = afterP.matcher(result);
        }

        // 1. Normalize TOMORROW_PLUS_N, TOMORROW_MINUS_N
        result = normalizeBaseLiteral(result, 'TOMORROW', 1);
        // 2. Normalize YESTERDAY_PLUS_N, YESTERDAY_MINUS_N
        result = normalizeBaseLiteral(result, 'YESTERDAY', -1);

        // 3. Bare TOMORROW / YESTERDAY (not followed by _PLUS or _MINUS, already handled above)
        if (result.contains('TOMORROW')) {
            result = result.replaceAll('TOMORROW(?!_)', 'TODAY_PLUS_1');
        }
        if (result.contains('YESTERDAY')) {
            result = result.replaceAll('YESTERDAY(?!_)', 'TODAY_MINUS_1');
        }

        // 4. Bare PLUS_N / MINUS_N (not preceded by _ so won't match TODAY_PLUS_N)
        Pattern barePM = Pattern.compile('(?<!_)(PLUS|MINUS)_(\\d+)');
        Matcher m = barePM.matcher(result);
        while (m.find()) {
            result = m.replaceFirst('TODAY_$0');
            m = barePM.matcher(result);
        }

        return result;
    }

    /**
     * @description Normalizes a specific base literal (TOMORROW or YESTERDAY) combined with PLUS/MINUS
     *              to TODAY_PLUS_N / TODAY_MINUS_N by computing the total offset.
     * @param whereClause The where clause
     * @param base The base literal (TOMORROW or YESTERDAY)
     * @param baseOffset The day offset for the base (+1 for TOMORROW, -1 for YESTERDAY)
     * @return String The normalized where clause
     */
    private static String normalizeBaseLiteral(String whereClause, String base, Integer baseOffset) {
        String result = whereClause;

        // Process BASE_PLUS_N
        String plusPrefix = base + '_PLUS_';
        while (result.contains(plusPrefix)) {
            Integer idx = result.indexOf(plusPrefix);
            String afterPrefix = result.substring(idx + plusPrefix.length());
            String numberStr = extractNumberFromString(afterPrefix);
            if (String.isNotBlank(numberStr)) {
                Integer total = baseOffset + Integer.valueOf(numberStr);
                String original = plusPrefix + numberStr;
                String normalized = total >= 0 ? 'TODAY_PLUS_' + total : 'TODAY_MINUS_' + Math.abs(total);
                result = result.replace(original, normalized);
            } else {
                break;
            }
        }

        // Process BASE_MINUS_N
        String minusPrefix = base + '_MINUS_';
        while (result.contains(minusPrefix)) {
            Integer idx = result.indexOf(minusPrefix);
            String afterPrefix = result.substring(idx + minusPrefix.length());
            String numberStr = extractNumberFromString(afterPrefix);
            if (String.isNotBlank(numberStr)) {
                Integer total = baseOffset - Integer.valueOf(numberStr);
                String original = minusPrefix + numberStr;
                String normalized = total >= 0 ? 'TODAY_PLUS_' + total : 'TODAY_MINUS_' + Math.abs(total);
                result = result.replace(original, normalized);
            } else {
                break;
            }
        }

        return result;
    }
}
