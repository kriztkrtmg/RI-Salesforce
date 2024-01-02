@isTest
public class RI_AccountRecordTypeInitialBatch_TEST {
	@isTest
    static void testBatch() {
        Account testAccount = RI_TestUtility.createAccount('testAccount');
        insert testAccount;

        Test.startTest();
        // Execute the batch
        RI_AccountRecordTypeInitialBatch batchInstance = new RI_AccountRecordTypeInitialBatch();
        Database.executeBatch(batchInstance);
        Test.stopTest();
        // Verify
        List<Account> updatedAccounts = [SELECT Id, Record_Type_Initial__c FROM Account];
        System.assertEquals('Individual', updatedAccounts[0].Record_Type_Initial__c, 'The Record_Type_Initial__c must be Individual.');

    }
}