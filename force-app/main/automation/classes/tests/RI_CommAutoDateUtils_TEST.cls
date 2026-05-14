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
    static void addBusinessDays_plusOneFromFridayReturnsMonday() {
        Assert.areEqual(MONDAY, RI_CommunicationAutomationDateUtils.addBusinessDays(FRIDAY, 1));
    }

    @IsTest
    static void addBusinessDays_minusOneFromMondayReturnsFriday() {
        Assert.areEqual(FRIDAY, RI_CommunicationAutomationDateUtils.addBusinessDays(MONDAY, -1));
    }

    @IsTest
    static void addBusinessDays_plusFiveFromMondaySpansWeekend() {
        // Mon → Tue/Wed/Thu/Fri → next Mon = +5 biz days = +7 calendar days
        Date result = RI_CommunicationAutomationDateUtils.addBusinessDays(MONDAY, 5);
        Assert.areEqual(Date.newInstance(2026, 5, 18), result);
    }

    @IsTest
    static void addBusinessDays_largePositiveOffset() {
        // 30 biz days from Mon 2026-05-11 = 30 weekdays later = 6 weeks = 42 calendar days
        Date result = RI_CommunicationAutomationDateUtils.addBusinessDays(MONDAY, 30);
        Assert.areEqual(Date.newInstance(2026, 6, 22), result);
    }

    @IsTest
    static void addBusinessDays_startingOnSaturdayPlusOne() {
        // 2026-05-09 is a Saturday. +1 biz day should land on Monday 2026-05-11.
        Date saturday = Date.newInstance(2026, 5, 9);
        Date result = RI_CommunicationAutomationDateUtils.addBusinessDays(saturday, 1);
        Assert.areEqual(MONDAY, result);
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
    static void processTodayBizDaysPlusFormat_dateTimeFieldUsesIsoFormat() {
        Test.startTest();
        String result = RI_CommunicationAutomationDateUtils.processTodayBizDaysPlusFormat(
            'CreatedDate = TODAY_BIZ_DAYS_PLUS_2'
        );
        Test.stopTest();

        Date expected = RI_CommunicationAutomationDateUtils.addBusinessDays(Date.today(), 2);
        Assert.isTrue(
            result.contains(RI_CommunicationAutomationDateUtils.formatDateTimeToISO(expected)),
            'CreatedDate is a DateTime field; expected ISO datetime format. Got: ' + result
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
}
