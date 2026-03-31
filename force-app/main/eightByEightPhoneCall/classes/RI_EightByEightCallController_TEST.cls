@IsTest
public class RI_EightByEightCallController_TEST {
    @TestSetup
    static void setupTestData() {
        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bank = RI_TestUtility.createBankAccount();
        insert bank;

        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bank.Id);
        ledger.Name = 'Renegade Insurance';
        insert ledger;

        Agency_Meta__c agencyMeta = new Agency_Meta__c(
            Agency_Name__c = 'HIG Insurance',
            Phone__c = '3869445555',
            OB_Queue_Id__c = '237'
        );
        insert agencyMeta;

        Account billingCompany = RI_TestUtility.createCarrierAccount('TestCarrier');
        insert billingCompany;
    }

    // Mock for successful response
    private class EightByEightResponseMock implements HttpCalloutMock {
        /**
         * @description Mock response for successful call
         * @param req The HTTP request
         * @return The HTTP response
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            res.setBody(JSON.serialize(new Map<String, Object>{ 'interactionGuid' => 'guid123', 'message' => 'OK' }));
            return res;
        }
    }

    @IsTest
    static void testInitiatePhoneCallToCustomer() {
        Test.setMock(HttpCalloutMock.class, new EightByEightResponseMock());

        User user = createUserWithAgentId();
        System.runAs(user) {
            Account acc = RI_TestUtility.createAccount('Test Account');
            acc.Agency__c = 'Renegade Insurance';
            acc.Branch__c = 'HIG Insurance';
            acc.Phone = '9877654321';
            insert acc;

            VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
            policy.VRNA__Agency__c = 'Renegade Insurance';
            policy.VRNA__Branch__c = 'HIG Insurance';
            insert policy;

            Test.startTest();
            // Use try/catch to ensure no exception is thrown
            try {
                RI_EightByEightCallController.initiatePhoneCallToCustomer(policy.Id, 'Risk Review Call');
                // Call executed successfully — verify the policy still exists
                VRNA__Policy__c verifyPolicy = [SELECT Id FROM VRNA__Policy__c WHERE Id = :policy.Id];
                System.assertNotEquals(
                    null,
                    verifyPolicy,
                    'Policy record should still exist after successful call initiation'
                );
            } catch (Exception e) {
                System.assert(false, 'Did not expect exception: ' + e.getMessage());
            }

            Test.stopTest();
        }
    }

    @isTest
    static void testGetTaskInfoWithPolicyWhatId() {
        // Create test data
        Account acc = RI_TestUtility.createAccount('Test Account');
        acc.Agency__c = 'Renegade Insurance';
        acc.Branch__c = 'HIG Insurance';
        acc.Phone = '9877654321';
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        policy.VRNA__Agency__c = 'Renegade Insurance';
        policy.VRNA__Branch__c = 'HIG Insurance';
        insert policy;

        // Create a Task related to the policy
        Task policyTask = RI_TestUtility.createTask(policy.Id);
        policyTask.Type = 'Policy Review';
        insert policyTask;

        // Call the method under test
        Test.startTest();
        Map<String, Object> taskInfo = RI_EightByEightCallController.getTaskInfo(policyTask.Id);
        Test.stopTest();

        // Verify the result
        System.assertEquals(policy.Id, taskInfo.get('whatId'), 'The returned whatId should match the Policy Id');
        System.assertEquals('VRNA__Policy__c', taskInfo.get('whatType'), 'The whatType should be VRNA__Policy__c');
        System.assertEquals(true, taskInfo.get('isValidForCall'), 'Policy tasks should be valid for call');
        System.assertEquals('Policy Review', taskInfo.get('taskType'), 'Task type should match');
    }

    @isTest
    static void testGetTaskInfoWithValidAccountType() {
        // Create a Account with valid record type
        Account acc = RI_TestUtility.createAccount('Test Account');
        acc.Agency__c = 'Renegade Insurance';
        acc.Branch__c = 'HIG Insurance';
        acc.Phone = '9877654321';
        insert acc;

        // Create a Task related to the account
        Task accountTask = RI_TestUtility.createTask(acc.Id);
        accountTask.Type = 'Account Review';
        insert accountTask;

        // Call the method under test
        Test.startTest();
        Map<String, Object> taskInfo = RI_EightByEightCallController.getTaskInfo(accountTask.Id);
        Test.stopTest();

        // Verify the result
        System.assertEquals(acc.Id, taskInfo.get('whatId'), 'The returned whatId should match the Account Id');
        System.assertEquals('Account', taskInfo.get('whatType'), 'The whatType should be Account');
        System.assertEquals(true, taskInfo.get('isValidForCall'), 'Valid Account tasks should be valid for call');
        System.assertEquals('Account Review', taskInfo.get('taskType'), 'Task type should match');
    }

    @isTest
    static void testGetTaskInfoWithInvalidAccountType() {
        // Create an Account with invalid record type for calls
        Account invalidAcc = RI_TestUtility.createCarrierAccount('Test Carrier');
        insert invalidAcc;

        // Create a Task related to the account
        Task accountTask = RI_TestUtility.createTask(invalidAcc.Id);
        accountTask.Type = 'Account Review';
        insert accountTask;

        // Call the method under test
        Test.startTest();
        Map<String, Object> taskInfo = RI_EightByEightCallController.getTaskInfo(accountTask.Id);
        Test.stopTest();

        // Verify the result
        System.assertEquals(invalidAcc.Id, taskInfo.get('whatId'), 'The returned whatId should match the Account Id');
        System.assertEquals('Account', taskInfo.get('whatType'), 'The whatType should be Account');
        System.assertEquals(
            false,
            taskInfo.get('isValidForCall'),
            'Invalid Account type tasks should not be valid for call'
        );
        System.assertEquals('Account Review', taskInfo.get('taskType'), 'Task type should match');
    }

    @isTest
    static void testGetTaskInfoWithOtherObjectWhatId() {
        // Create an Opportunity or other object that's not Policy or Account
        Opportunity opp = RI_TestUtility.createOpportunity();

        // Create a Task related to that object
        Task otherTask = RI_TestUtility.createTask(opp.Id);
        otherTask.Type = 'Other Review';
        insert otherTask;

        // Call the method under test
        Test.startTest();
        Map<String, Object> taskInfo = RI_EightByEightCallController.getTaskInfo(otherTask.Id);
        Test.stopTest();

        // Verify the result
        System.assertEquals(opp.Id, taskInfo.get('whatId'), 'The returned whatId should match the Opportunity Id');
        System.assertEquals(
            null,
            taskInfo.get('whatType'),
            'The whatType should be null for non-Policy/Account objects'
        );
        System.assertEquals(false, taskInfo.get('isValidForCall'), 'Other object tasks should not be valid for call');
        System.assertEquals('Other Review', taskInfo.get('taskType'), 'Task type should match');
    }

    @isTest
    static void testGetTaskInfoWithNullWhatId() {
        // Create a Task with null WhatId
        Task otherTask = RI_TestUtility.createTask(null);
        insert otherTask;

        // Call the method under test
        Test.startTest();
        Map<String, Object> taskInfo = RI_EightByEightCallController.getTaskInfo(otherTask.Id);
        Test.stopTest();

        // Verify the result
        System.assertEquals(null, taskInfo.get('whatId'), 'The returned whatId should be null');
        System.assertEquals(null, taskInfo.get('whatType'), 'The whatType should be null');
        System.assertEquals(
            false,
            taskInfo.get('isValidForCall'),
            'Tasks with null WhatId should not be valid for call'
        );
    }

    @isTest
    static void testGetTaskInfoWithInvalidTaskId() {
        // This test expects an exception for a non-existent Task ID
        Test.startTest();
        Task task = new Task();

        try {
            RI_EightByEightCallController.getTaskInfo(task.Id);
            System.assert(false, 'Expected exception for invalid Task Id');
        } catch (Exception e) {
            System.assert(
                e.getMessage().contains('Error Fetching Task Information'),
                'Expected Exception for missing Task'
            );
        }
        Test.stopTest();
    }

    private static User createUserWithAgentId() {
        User user = RI_TestUtility.createAdminUser();
        user.Eightx8_Agent_ID__c = 'AGENT_X123';
        update user;
        return user;
    }
}
