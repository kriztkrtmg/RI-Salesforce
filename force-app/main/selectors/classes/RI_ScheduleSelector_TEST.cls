/**
 * @description Test class for RI_ScheduleSelector.
 *              Covers getSchedulesForPolicy with positive, negative, and bulk scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_ScheduleSelector_TEST {
    @TestSetup
    static void setup() {
        Account account = RI_TestUtility.createAccount('Schedule Test Account');
        insert account;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        List<VRNA__PL_Schedule__c> schedules = new List<VRNA__PL_Schedule__c>();
        for (Integer i = 0; i < 3; i++) {
            schedules.add(new VRNA__PL_Schedule__c(VRNA__Policy__c = policy.Id));
        }
        insert schedules;
    }

    @isTest
    static void testGetSchedulesForPolicyPositive() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        List<VRNA__PL_Schedule__c> result = RI_ScheduleSelector.getSchedulesForPolicy(policy.Id);
        Test.stopTest();

        System.assertEquals(3, result.size(), 'Expected 3 schedules for policy');
    }

    @isTest
    static void testGetSchedulesForPolicyNoResults() {
        Account account = RI_TestUtility.createAccount('Empty Policy Account');
        insert account;
        VRNA__Policy__c emptyPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert emptyPolicy;

        Test.startTest();
        List<VRNA__PL_Schedule__c> result = RI_ScheduleSelector.getSchedulesForPolicy(emptyPolicy.Id);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 schedules for policy with no schedules');
    }

    @isTest
    static void testGetSchedulesForPolicyWithMockedData() {
        VRNA__PL_Schedule__c mockSchedule = new VRNA__PL_Schedule__c();
        RI_ScheduleSelector.mockedData = new List<VRNA__PL_Schedule__c>{ mockSchedule };

        Test.startTest();
        List<VRNA__PL_Schedule__c> result = RI_ScheduleSelector.getSchedulesForPolicy(
            RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType)
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 mocked schedule');
    }

    @isTest
    static void testGetSchedulesForPolicyBulk() {
        Account account = RI_TestUtility.createAccount('Bulk Schedule Account');
        insert account;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        List<VRNA__PL_Schedule__c> schedules = new List<VRNA__PL_Schedule__c>();
        for (Integer i = 0; i < 200; i++) {
            schedules.add(new VRNA__PL_Schedule__c(VRNA__Policy__c = policy.Id));
        }
        insert schedules;

        Test.startTest();
        List<VRNA__PL_Schedule__c> result = RI_ScheduleSelector.getSchedulesForPolicy(policy.Id);
        Test.stopTest();

        System.assertEquals(200, result.size(), 'Expected 200 schedules for bulk policy');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
    }
}
