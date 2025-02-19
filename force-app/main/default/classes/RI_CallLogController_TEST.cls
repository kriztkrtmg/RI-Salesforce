@isTest
public class RI_CallLogController_TEST {
    
    @testSetup
    static void setupTestData() {
        Account testAcc1 = RI_TestUtility.createAccount('Test Account1');
        testAcc1.Phone = '1231231231';
        insert testAcc1;
    }
    
    @isTest
    public static void testGetCallLogsByAccountId() {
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
    
    @isTest
    public static void testGetCallLogsWithNoAccountLink() {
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