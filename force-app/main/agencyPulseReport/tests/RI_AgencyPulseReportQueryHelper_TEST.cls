/**
 * @description Test class for RI_AgencyPulseReportQueryHelper.
 * Validates date range and period window calculations.
 * @author System
 * @date 2026
 */
@IsTest
private class RI_AgencyPulseReportQueryHelper_TEST {

    @IsTest
    static void testGetPeriodDateRangeMonthly() {
        Test.startTest();
        List<Date> range = RI_AgencyPulseReportQueryHelper.getPeriodDateRange('Monthly', 'January');
        Test.stopTest();

        System.assertEquals(2, range.size(), 'Should return start and end date');
        System.assertEquals(1, range[0].month(), 'Start should be January');
        System.assertEquals(1, range[0].day(), 'Start should be 1st');
    }

    @IsTest
    static void testGetPeriodDateRangeQuarterly() {
        Test.startTest();
        List<Date> range = RI_AgencyPulseReportQueryHelper.getPeriodDateRange('Quarterly', 'Jan-Mar');
        Test.stopTest();

        System.assertEquals(2, range.size(), 'Should return start and end date');
        System.assertEquals(1, range[0].month(), 'Start should be January');
    }

    @IsTest
    static void testGetPeriodDateRangeYearly() {
        Test.startTest();
        List<Date> range = RI_AgencyPulseReportQueryHelper.getPeriodDateRange('Yearly', '2025');
        Test.stopTest();

        System.assertEquals(2, range.size(), 'Should return start and end date');
        System.assertEquals(Date.newInstance(2025, 1, 1), range[0], 'Start should be Jan 1 2025');
        System.assertEquals(Date.newInstance(2025, 12, 31), range[1], 'End should be Dec 31 2025');
    }

    @IsTest
    static void testGetPeriodDateRangeInvalidType() {
        Test.startTest();
        List<Date> range = RI_AgencyPulseReportQueryHelper.getPeriodDateRange('Invalid', 'January');
        Test.stopTest();

        System.assertEquals(2, range.size(), 'Should return today as fallback');
    }

    @IsTest
    static void testGetPeriodDateRangeInvalidMonth() {
        Test.startTest();
        List<Date> range = RI_AgencyPulseReportQueryHelper.getPeriodDateRange('Monthly', 'InvalidMonth');
        Test.stopTest();

        System.assertEquals(2, range.size(), 'Should return today as fallback');
    }

    @IsTest
    static void testGetThreePeriodWindowsMonthly() {
        Test.startTest();
        List<List<Date>> windows = RI_AgencyPulseReportQueryHelper.getThreePeriodWindows('Monthly', 'April');
        Test.stopTest();

        System.assertEquals(4, windows.size(), 'Should return 4 windows');
        for (List<Date> window : windows) {
            System.assertEquals(2, window.size(), 'Each window should have start and end');
            System.assert(window[0] <= window[1], 'Start should be before or equal to end');
        }
    }

    @IsTest
    static void testGetThreePeriodWindowsQuarterly() {
        Test.startTest();
        List<List<Date>> windows = RI_AgencyPulseReportQueryHelper.getThreePeriodWindows('Quarterly', 'Apr-Jun');
        Test.stopTest();

        System.assertEquals(4, windows.size(), 'Should return 4 quarterly windows');
    }

    @IsTest
    static void testGetThreePeriodWindowsYearly() {
        Test.startTest();
        List<List<Date>> windows = RI_AgencyPulseReportQueryHelper.getThreePeriodWindows('Yearly', '2026');
        Test.stopTest();

        System.assertEquals(4, windows.size(), 'Should return 4 yearly windows');
    }

    @IsTest
    static void testGetThreePeriodWindowsInvalidType() {
        Test.startTest();
        List<List<Date>> windows = RI_AgencyPulseReportQueryHelper.getThreePeriodWindows('Invalid', 'April');
        Test.stopTest();

        System.assertEquals(0, windows.size(), 'Invalid type should return empty');
    }

    @IsTest
    static void testGetThreePeriodWindowsJanuaryWrapAround() {
        Test.startTest();
        List<List<Date>> windows = RI_AgencyPulseReportQueryHelper.getThreePeriodWindows('Monthly', 'January');
        Test.stopTest();

        System.assertEquals(4, windows.size(), 'Should handle year wrap-around');
    }

    @IsTest
    static void testGetPeriodDateRangeInvalidQuarter() {
        Test.startTest();
        List<Date> range = RI_AgencyPulseReportQueryHelper.getPeriodDateRange('Quarterly', 'InvalidQuarter');
        Test.stopTest();

        System.assertEquals(2, range.size(), 'Should return today as fallback');
    }
}
