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
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Date> range = RI_AgencyPulseReportQueryHelper.getPeriodDateRange('Monthly', 'January');
            Test.stopTest();

            System.assertEquals(2, range.size(), 'Should return start and end date');
            System.assertEquals(1, range[0].month(), 'Start should be January');
            System.assertEquals(1, range[0].day(), 'Start should be 1st');
        }
    }

    @IsTest
    static void testGetPeriodDateRangeQuarterly() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Date> range = RI_AgencyPulseReportQueryHelper.getPeriodDateRange('Quarterly', 'Jan-Mar');
            Test.stopTest();

            System.assertEquals(2, range.size(), 'Should return start and end date');
            System.assertEquals(1, range[0].month(), 'Start should be January');
        }
    }

    @IsTest
    static void testGetPeriodDateRangeYearly() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Date> range = RI_AgencyPulseReportQueryHelper.getPeriodDateRange('Yearly', '2025');
            Test.stopTest();

            System.assertEquals(2, range.size(), 'Should return start and end date');
            System.assertEquals(Date.newInstance(2025, 1, 1), range[0], 'Start should be Jan 1 2025');
            System.assertEquals(Date.newInstance(2025, 12, 31), range[1], 'End should be Dec 31 2025');
        }
    }

    @IsTest
    static void testGetPeriodDateRangeInvalidType() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Date> range = RI_AgencyPulseReportQueryHelper.getPeriodDateRange('Invalid', 'January');
            Test.stopTest();

            System.assertEquals(2, range.size(), 'Should return today as fallback');
        }
    }

    @IsTest
    static void testGetPeriodDateRangeInvalidMonth() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Date> range = RI_AgencyPulseReportQueryHelper.getPeriodDateRange('Monthly', 'InvalidMonth');
            Test.stopTest();

            System.assertEquals(2, range.size(), 'Should return today as fallback');
        }
    }

    @IsTest
    static void testGetThreePeriodWindowsMonthly() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<List<Date>> windows = RI_AgencyPulseReportQueryHelper.getThreePeriodWindows('Monthly', 'April');
            Test.stopTest();

            System.assertEquals(4, windows.size(), 'Should return 4 windows');
            for (List<Date> window : windows) {
                System.assertEquals(2, window.size(), 'Each window should have start and end');
                System.assert(window[0] <= window[1], 'Start should be before or equal to end');
            }
        }
    }

    @IsTest
    static void testGetThreePeriodWindowsQuarterly() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<List<Date>> windows = RI_AgencyPulseReportQueryHelper.getThreePeriodWindows('Quarterly', 'Apr-Jun');
            Test.stopTest();

            System.assertEquals(4, windows.size(), 'Should return 4 quarterly windows');
        }
    }

    @IsTest
    static void testGetThreePeriodWindowsYearly() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<List<Date>> windows = RI_AgencyPulseReportQueryHelper.getThreePeriodWindows('Yearly', '2026');
            Test.stopTest();

            System.assertEquals(4, windows.size(), 'Should return 4 yearly windows');
        }
    }

    @IsTest
    static void testGetThreePeriodWindowsInvalidType() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<List<Date>> windows = RI_AgencyPulseReportQueryHelper.getThreePeriodWindows('Invalid', 'April');
            Test.stopTest();

            System.assertEquals(0, windows.size(), 'Invalid type should return empty');
        }
    }

    @IsTest
    static void testGetThreePeriodWindowsJanuaryWrapAround() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<List<Date>> windows = RI_AgencyPulseReportQueryHelper.getThreePeriodWindows('Monthly', 'January');
            Test.stopTest();

            System.assertEquals(4, windows.size(), 'Should handle year wrap-around');
        }
    }

    @IsTest
    static void testGetPeriodDateRangeInvalidQuarter() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Date> range = RI_AgencyPulseReportQueryHelper.getPeriodDateRange('Quarterly', 'InvalidQuarter');
            Test.stopTest();

            System.assertEquals(2, range.size(), 'Should return today as fallback');
        }
    }
}
