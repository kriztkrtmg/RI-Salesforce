/**
 * @description Tests for RI_CommunicationAutomationDateUtils business-day helpers introduced
 *              for the per-record offset feature (Communication_Automation__c.Biz_Days_From_Anchor__c).
 *              Covers addBusinessDays edge cases plus the TODAY_BIZ_DAYS_PLUS_N /
 *              TODAY_BIZ_DAYS_MINUS_N literal processors.
 */
@IsTest
private class RI_CommAutoDateUtils_TEST {
    // 2026-05-08 is a Friday; +1 biz day → Monday 2026-05-11.
    private static final Date FRIDAY = Date.newInstance(2026, 5, 8);
    // 2026-05-11 is a Monday; -1 biz day → Friday 2026-05-08.
    private static final Date MONDAY = Date.newInstance(2026, 5, 11);

    @IsTest
    static void addBusinessDays_zeroOffsetReturnsInput() {
        Date d = Date.newInstance(2026, 5, 6);
        Assert.areEqual(d, RI_CommunicationAutomationDateUtils.addBusinessDays(d, 0));
    }

    @IsTest
    static void addBusinessDays_nullStartReturnsNull() {
        Assert.areEqual(null, RI_CommunicationAutomationDateUtils.addBusinessDays(null, 5));
    }

    @IsTest
    static void addBusinessDays_nullOffsetReturnsInput() {
        Date d = Date.newInstance(2026, 5, 6);
        Assert.areEqual(d, RI_CommunicationAutomationDateUtils.addBusinessDays(d, null));
    }

    @IsTest
    static void addBusinessDays_plusOneFromFridayLandsOnSaturday() {
        Assert.areEqual(Date.newInstance(2026, 5, 9), RI_CommunicationAutomationDateUtils.addBusinessDays(FRIDAY, 1));
    }

    @IsTest
    static void addBusinessDays_minusOneFromMondayLandsOnSunday() {
        Assert.areEqual(Date.newInstance(2026, 5, 10), RI_CommunicationAutomationDateUtils.addBusinessDays(MONDAY, -1));
    }

    @IsTest
    static void addBusinessDays_plusFiveFromMonday() {
        Date result = RI_CommunicationAutomationDateUtils.addBusinessDays(MONDAY, 5);
        Assert.areEqual(Date.newInstance(2026, 5, 16), result);
    }

    @IsTest
    static void addBusinessDays_largePositiveOffset() {
        // Calendar-day math. MON 2026-05-11 + 30 = 2026-06-10.
        Date result = RI_CommunicationAutomationDateUtils.addBusinessDays(MONDAY, 30);
        Assert.areEqual(Date.newInstance(2026, 6, 10), result);
    }

    @IsTest
    static void addBusinessDays_startingOnSaturdayPlusOne() {
        // 2026-05-09 is a Saturday. Calendar-day math: + 1 = Sunday 2026-05-10.
        Date saturday = Date.newInstance(2026, 5, 9);
        Date result = RI_CommunicationAutomationDateUtils.addBusinessDays(saturday, 1);
        Assert.areEqual(Date.newInstance(2026, 5, 10), result);
    }

    @IsTest
    static void processTodayBizDaysPlusFormat_replacesLiteralWithDate() {
        Test.startTest();
        String result = RI_CommunicationAutomationDateUtils.processTodayBizDaysPlusFormat(
            'VRNA__Effective_Date__c = TODAY_BIZ_DAYS_PLUS_3'
        );
        Test.stopTest();

        Date expected = RI_CommunicationAutomationDateUtils.addBusinessDays(Date.today(), 3);
        Assert.areEqual(
            'VRNA__Effective_Date__c = ' + RI_CommunicationAutomationDateUtils.formatDateToISO(expected),
            result
        );
    }

    @IsTest
    static void processTodayBizDaysMinusFormat_replacesLiteralWithDate() {
        Test.startTest();
        String result = RI_CommunicationAutomationDateUtils.processTodayBizDaysMinusFormat(
            'VRNA__Expiration_Date__c = TODAY_BIZ_DAYS_MINUS_5'
        );
        Test.stopTest();

        Date expected = RI_CommunicationAutomationDateUtils.addBusinessDays(Date.today(), -5);
        Assert.areEqual(
            'VRNA__Expiration_Date__c = ' + RI_CommunicationAutomationDateUtils.formatDateToISO(expected),
            result
        );
    }

    @IsTest
    static void processTodayBizDaysPlusFormat_dateTimeFieldExpandsToDayRange() {
        // CreatedDate is a DateTime field. A single-instant equality predicate would never
        // match real records (timestamps are rarely exact midnight UTC), so the biz-days
        // processor expands `CreatedDate = TODAY_BIZ_DAYS_PLUS_N` into a day-range
        // `CreatedDate >= startOfDay AND CreatedDate < startOfNextDay`.
        Test.startTest();
        String result = RI_CommunicationAutomationDateUtils.processTodayBizDaysPlusFormat(
            'CreatedDate = TODAY_BIZ_DAYS_PLUS_2'
        );
        Test.stopTest();

        Date expectedStart = RI_CommunicationAutomationDateUtils.addBusinessDays(Date.today(), 2);
        String startIso = RI_CommunicationAutomationDateUtils.formatDateTimeToISO(expectedStart);
        String endIso = RI_CommunicationAutomationDateUtils.formatDateTimeToISO(expectedStart.addDays(1));

        Assert.isTrue(
            result.contains('CreatedDate >= ' + startIso),
            'Expected lower bound `CreatedDate >= ' + startIso + '` in: ' + result
        );
        Assert.isTrue(
            result.contains('CreatedDate < ' + endIso),
            'Expected upper bound `CreatedDate < ' + endIso + '` in: ' + result
        );
        Assert.isFalse(
            result.contains('TODAY_BIZ_DAYS_PLUS_'),
            'The biz-days literal should be fully consumed: ' + result
        );
    }

    @IsTest
    static void processTodayBizDaysMinusFormat_dateTimeFieldExpandsToDayRange() {
        Test.startTest();
        String result = RI_CommunicationAutomationDateUtils.processTodayBizDaysMinusFormat(
            'CreatedDate = TODAY_BIZ_DAYS_MINUS_3'
        );
        Test.stopTest();

        Date expectedStart = RI_CommunicationAutomationDateUtils.addBusinessDays(Date.today(), -3);
        String startIso = RI_CommunicationAutomationDateUtils.formatDateTimeToISO(expectedStart);
        String endIso = RI_CommunicationAutomationDateUtils.formatDateTimeToISO(expectedStart.addDays(1));

        Assert.isTrue(
            result.contains('CreatedDate >= ' + startIso),
            'Expected lower bound `CreatedDate >= ' + startIso + '` in: ' + result
        );
        Assert.isTrue(
            result.contains('CreatedDate < ' + endIso),
            'Expected upper bound `CreatedDate < ' + endIso + '` in: ' + result
        );
        Assert.isFalse(
            result.contains('TODAY_BIZ_DAYS_MINUS_'),
            'The biz-days literal should be fully consumed: ' + result
        );
    }

    @IsTest
    static void processTodayBizDaysPlusFormat_DateFieldStillUsesDayLiteral() {
        // Regression guard: pure Date fields (no DateTime semantics) still get a
        // day-literal substitution, not a range.
        Test.startTest();
        String result = RI_CommunicationAutomationDateUtils.processTodayBizDaysPlusFormat(
            'VRNA__Effective_Date__c = TODAY_BIZ_DAYS_PLUS_5'
        );
        Test.stopTest();

        Date expected = RI_CommunicationAutomationDateUtils.addBusinessDays(Date.today(), 5);
        Assert.areEqual(
            'VRNA__Effective_Date__c = ' + RI_CommunicationAutomationDateUtils.formatDateToISO(expected),
            result,
            'Date fields should remain as simple `Field = yyyy-MM-dd` (no range expansion).'
        );
    }

    @IsTest
    static void processDynamicDates_resolvesBizDaysBeforeTodayPlus() {
        // Order-sensitivity guard: a clause mixing TODAY_BIZ_DAYS_PLUS_N and TODAY_PLUS_N should
        // resolve both correctly. If processTodayPlusFormat ran first it could prematurely
        // attempt to consume the BIZ_DAYS literal — verify the final string has both replaced
        // with concrete dates.
        Test.startTest();
        String result = RI_CommunicationAutomationUtils.processDynamicDates(
            'A = TODAY_BIZ_DAYS_PLUS_2 AND B = TODAY_PLUS_3'
        );
        Test.stopTest();

        Assert.isFalse(result.contains('TODAY_BIZ_DAYS_PLUS_'), 'BIZ_DAYS literal should be resolved: ' + result);
        Assert.isFalse(result.contains('TODAY_PLUS_'), 'TODAY_PLUS_ literal should be resolved: ' + result);
    }

    @IsTest
    static void processDynamicDates_handlesBlankClause() {
        Assert.areEqual(null, RI_CommunicationAutomationUtils.processDynamicDates(null));
        Assert.areEqual('', RI_CommunicationAutomationUtils.processDynamicDates(''));
    }

    // ------------------------------------------------------------------
    // computeLookbackBizDays — catch-up window mechanism
    // ------------------------------------------------------------------

    @IsTest
    static void computeLookbackBizDays_returnsZero_whenFeatureDisabled() {
        Communication_Automation__c a = new Communication_Automation__c(
            Schedule_Frequency__c = 'Daily',
            Catchup_Baseline_Time__c = DateTime.now().addDays(-1)
        );
        Assert.areEqual(0, RI_CommunicationAutomationDateUtils.computeLookbackBizDays(a));
    }

    @IsTest
    static void computeLookbackBizDays_returnsZero_whenBaselineNull() {
        enableFeatureFlag();
        Communication_Automation__c a = new Communication_Automation__c(
            Schedule_Frequency__c = 'Daily',
            Catchup_Baseline_Time__c = null
        );
        Assert.areEqual(0, RI_CommunicationAutomationDateUtils.computeLookbackBizDays(a));
    }

    @IsTest
    static void computeLookbackBizDays_returnsZero_whenFrequencyNotDaily() {
        enableFeatureFlag();
        Communication_Automation__c a = new Communication_Automation__c(
            Schedule_Frequency__c = 'Weekly',
            Catchup_Baseline_Time__c = DateTime.now().addDays(-3)
        );
        Assert.areEqual(0, RI_CommunicationAutomationDateUtils.computeLookbackBizDays(a));
    }

    @IsTest
    static void computeLookbackBizDays_returnsBizDaysGap_inSteadyState() {
        enableFeatureFlag();
        Communication_Automation__c a = new Communication_Automation__c(
            Schedule_Frequency__c = 'Daily',
            Catchup_Baseline_Time__c = DateTime.newInstance(Date.today().addDays(-1), Time.newInstance(9, 0, 0, 0))
        );
        Integer lookback = RI_CommunicationAutomationDateUtils.computeLookbackBizDays(a);
        Assert.areEqual(1, lookback, 'Steady-state daily lookback (baseline = yesterday) must be exactly 1');
    }

    @IsTest
    static void computeLookbackBizDays_cappedAtSeven() {
        enableFeatureFlag();
        Communication_Automation__c a = new Communication_Automation__c(
            Schedule_Frequency__c = 'Daily',
            Catchup_Baseline_Time__c = DateTime.now().addDays(-30)
        );
        Integer lookback = RI_CommunicationAutomationDateUtils.computeLookbackBizDays(a);
        Assert.areEqual(7, lookback, 'Lookback must be capped at MAX_CATCHUP_BIZ_DAYS_SAFETY = 7');
    }

    private static void enableFeatureFlag() {
        Automation_Catchup_Settings__c s = Automation_Catchup_Settings__c.getOrgDefaults();
        if (s.Id == null) {
            s = new Automation_Catchup_Settings__c(SetupOwnerId = UserInfo.getOrganizationId());
        }
        s.Enable_Anchor_Catchup__c = true;
        upsert s;
    }
}
