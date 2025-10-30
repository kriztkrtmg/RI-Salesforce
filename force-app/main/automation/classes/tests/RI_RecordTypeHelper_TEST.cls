/**
 * @description Test class for RI_RecordTypeHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_RecordTypeHelper_TEST {
    @IsTest
    static void testIsPolicyRecord() {
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        VRNA__Policy__c policy = new VRNA__Policy__c(VRNA__Account__c = testAccount.Id);
        insert policy;

        Test.startTest();
        Boolean isPolicy = RI_RecordTypeHelper.isPolicyRecord(policy);
        Boolean isNotPolicy = RI_RecordTypeHelper.isPolicyRecord(testAccount);
        Test.stopTest();

        System.assertEquals(true, isPolicy, 'Should identify policy record');
        System.assertEquals(false, isNotPolicy, 'Should not identify account as policy');
    }

    @IsTest
    static void testIsAccountRecord() {
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        VRNA__Policy__c policy = new VRNA__Policy__c(VRNA__Account__c = testAccount.Id);
        insert policy;

        Test.startTest();
        Boolean isAccount = RI_RecordTypeHelper.isAccountRecord(testAccount);
        Boolean isNotAccount = RI_RecordTypeHelper.isAccountRecord(policy);
        Test.stopTest();

        System.assertEquals(true, isAccount, 'Should identify account record');
        System.assertEquals(false, isNotAccount, 'Should not identify policy as account');
    }
}
