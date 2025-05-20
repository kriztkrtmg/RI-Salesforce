/**
 * @description       : Test class for RI_CreateTaskFromFilesController
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 05-20-2025
 * @last modified by  : Sumee
**/
@IsTest
private class RI_CreateTaskFromFilesControllerTest {

    @IsTest
    static void testCreateTaskFromFilesSuccess() {

        Map<String, Id> profileMap = new Map<String, Id>();
		for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
			profileMap.put(p.Name, p.Id);
		}

        // Create Ledger setup to match the Agency name
        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;
        
        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;
        
        // Create Ledger record with the same name as the Agency used on policies
        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        ledger.Name = 'Renegade Insurance LLC'; // Match with Agency name
        insert ledger;
        
        User accountManagerUser = RI_TestUtility.createUser('New', 'AccountManager', profileMap.get('RNG Account Manager'));
		accountManagerUser.Username = 'accountManagerUser@renegadeinsurance.com';
		accountManagerUser.Email = 'accountManagerUser@renegadeinsurance.com';
		accountManagerUser.Id = null;
		accountManagerUser.VRNA__Account_Manager__c = true;
        
        insert accountManagerUser;
        
        // Create users
		User producerUser = RI_TestUtility.createUser('New', 'Producer', profileMap.get('RNG Producer'));
		producerUser.Username = 'producerUser@renegadeinsurance.com';
		producerUser.Email = 'producerUser@renegadeinsurance.com';
		producerUser.Id = null;

        insert producerUser;

        // Create test Account using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccount('TestAccount One');
        testAccount.Agency__c = 'Renegade Insurance LLC'; // Match the agency with the ledger name
        testAccount.Branch__c = 'Platform';
        insert testAccount;

        // Create Policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Quote Proposal', false);
        testPolicy.VRNA__Primary_Producer__c = producerUser.Id;
        testPolicy.VRNA__Account_Manager__c = accountManagerUser.Id;
        testPolicy.VRNA__Expiration_Date__c = System.today().addDays(60);
        testPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
        testPolicy.VRNA__Branch__c = 'Platform';
        insert testPolicy;

        // Update Policy
        testPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
        testPolicy.VRNA__Department__c = 'Personal';
        testPolicy.Date_Bound__c = System.today().addDays(15);
        testPolicy.VRNA__Effective_Date__c = System.today();
        testPolicy.VRNA__Branch__c = 'Main';
        testPolicy.VRNA__Account_Manager__c = accountManagerUser.Id; // use current user
        testPolicy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
        testPolicy.VRNA__Address_1__c = '123 Main St';
        testPolicy.VRNA__City__c = 'Atlanta';
        testPolicy.VRNA__Postal_Code__c = '30301';
        testPolicy.VRNA__State_txt__c = 'GA';
            
        update testPolicy;

        String activityDate = String.valueOf(Date.today());
        String description = 'Test description for quote proposal task.';

        // Create Task
        Test.startTest();
        RI_CreateTaskFromFilesController.createTaskFromFiles(testPolicy.Id, activityDate, description);
        Test.stopTest();

        // Assert
        Task resultTask = [SELECT Id, WhatId, Subject, Status, Type, Priority, ActivityDate, Description 
                           FROM Task 
                           WHERE WhatId = :testPolicy.Id 
                           LIMIT 1];

        System.assertEquals('Quote Proposal', resultTask.Subject, 'Task subject should be \"Quote Proposal\"');
        System.assertEquals('Completed', resultTask.Status, 'Task status should be \"Completed\"');
        System.assertEquals('Proposal', resultTask.Type, 'Task type should be \"Proposal\"');
        System.assertEquals('Normal', resultTask.Priority, 'Task priority should be \"Normal\"');
        System.assertEquals(Date.today(), resultTask.ActivityDate, 'Task activity date should match today date');
        System.assert(resultTask.Description.contains(description), 'Task description should contain the input');
    }

    @IsTest
    static void testCreateTaskFromFilesMissingPolicyId() {
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            RI_CreateTaskFromFilesController.createTaskFromFiles(null, String.valueOf(Date.today()), 'Missing ID Test');
        } catch (Exception e) {
            exceptionThrown = true;
            System.debug('Caught expected exception: ' + e.getMessage());
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Exception was expected but was not thrown.');
    }
}