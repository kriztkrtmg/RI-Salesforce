/**
 * @description       : Test class for RI_CallLogController
 * @author            : Christopher Thokar
 * @group             : Call Management
 * @last modified on  : 06-20-2025
 * @last modified by  : Arijeet
 **/
@isTest
public class RI_CallLogController_TEST {
    /**
     * @description Test data setup method
     */
    @testSetup
    static void setupTestData() {
        Account testAcc1 = RI_TestUtility.createAccount('Test Account1');
        testAcc1.Phone = '1231231231';
        insert testAcc1;
    }

    /**
     * @description Test method for getting call logs by account ID
     */
    @isTest
    public static void testGetCallLogsByAccountId() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            Call_Log__c callLog = RI_TestUtility.createCallLog('INT-1');
            callLog.Customer_Number__c = '1231231231';
            insert callLog;

            Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account1' LIMIT 1];

            Test.startTest();
            List<Call_Log__c> result = RI_CallLogController.getCallLogsByAccountId(testAccount.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'Result should not be null');
            System.assertEquals(1, result.size(), 'Expected exactly 1 call log');
            System.assertEquals(callLog.Id, result[0].Id, 'Returned call log ID should match the created log');
        }
    }

    /**
     * @description Test method for getting call logs with no account link
     */
    @isTest
    public static void testGetCallLogsWithNoAccountLink() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            Call_Log__c callLog = RI_TestUtility.createCallLog('INT-2');
            callLog.Customer_Number__c = '2342342342';
            insert callLog;

            Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account1' LIMIT 1];

            Test.startTest();
            List<Call_Log__c> result = RI_CallLogController.getCallLogsByAccountId(testAccount.Id);
            Test.stopTest();

            System.assertEquals(0, result.size(), 'Expected empty list since no call log junction is created.');
        }
    }

    /**
     * @description Test method for getting recent call logs by ID
     */
    @isTest
    public static void testGetRecentCallLogsById() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            // Setup: Create Account and Call Log
            Account acc = [SELECT Id, Phone FROM Account WHERE Name = 'Test Account1' LIMIT 1];
            Call_Log__c callLog = RI_TestUtility.createCallLog('INT-3');
            callLog.Customer_Number__c = acc.Phone;
            insert callLog;

            // Create Event linked to Account and Call Log
            Event evt = RI_TestUtility.createEvent(acc.Id);
            evt.Call_Log__c = callLog.Id;
            insert evt;

            Test.startTest();
            List<Event> results = RI_CallLogController.getRecentCallLogsById(acc.Id);
            Test.stopTest();

            System.assertEquals(1, results.size(), 'Should return one event');
            System.assertEquals(callLog.Id, results[0].Call_Log__c, 'Event should reference the correct Call Log');
        }
    }
}
