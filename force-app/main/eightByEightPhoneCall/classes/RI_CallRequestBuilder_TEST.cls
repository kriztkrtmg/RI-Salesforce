/**
 * @description Test class for RI_CallRequestBuilder
 */
@IsTest
public class RI_CallRequestBuilder_TEST {
    @TestSetup
    static void setupTestData() {
        // Standard test setup
        User userWithAgentId = RI_TestUtility.createAdminUser();
        userWithAgentId.Eightx8_Agent_ID__c = 'AGENT_123';
        update userWithAgentId;

        System.runAs(userWithAgentId) {
            AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
            insert billingFormat;

            AcctSeed__GL_Account__c bank = RI_TestUtility.createBankAccount();
            insert bank;

            AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bank.Id);
            ledger.Name = 'Renegade Insurance';
            insert ledger;

            List<Agency_Meta__c> agencyMetas = new List<Agency_Meta__c>();

            Agency_Meta__c agencyMetaHIG = new Agency_Meta__c(
                Agency_Name__c = 'HIG Insurance',
                Phone__c = '3869445555',
                OB_Queue_Id__c = '237'
            );
            agencyMetas.add(agencyMetaHIG);

            Agency_Meta__c agencyMetaCharleston = new Agency_Meta__c(
                Agency_Name__c = 'Charleston',
                Phone__c = '7707233933',
                OB_Queue_Id__c = '111'
            );
            agencyMetas.add(agencyMetaCharleston);

            insert agencyMetas;

            Account billingCompany = RI_TestUtility.createCarrierAccount('TestCarrier');
            insert billingCompany;
        }
    }

    /**
     * @description Test building call request from a Policy record
     */
    @IsTest
    static void testBuildCallRequestFromPolicy() {
        User user = [SELECT Id, Eightx8_Agent_ID__c FROM User WHERE Eightx8_Agent_ID__c != NULL LIMIT 1];

        System.runAs(user) {
            Account acc = RI_TestUtility.createAccount('Test Account');
            acc.Agency__c = 'Renegade Insurance';
            acc.Branch__c = 'HIG Insurance';
            acc.Phone = '9876543210';
            insert acc;

            VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
            policy.VRNA__Agency__c = 'Renegade Insurance';
            policy.VRNA__Branch__c = 'HIG Insurance';
            insert policy;

            Test.startTest();
            RI_CallRequestDTO result = RI_CallRequestBuilder.buildCallRequest(policy.Id, 'TestSource');
            Test.stopTest();

            // Verify results
            System.assertEquals(policy.Id, result.policyId, 'Policy Id mismatch');
            System.assertEquals(null, result.taskId, 'Task Id must be empty');
            System.assertEquals(acc.Id, result.accountId, 'Account Id mismatch');
            System.assertEquals('237', result.queueId, 'Queue Id mismatch');
            System.assertEquals('TestSource', result.callSource, 'Call Source mismatch');
            System.assertEquals('9876543210', result.contactNumber, 'Contact Number mismatch');
            System.assertEquals('AGENT_123', result.agentId, 'Agent ID mismatch');
        }
    }

    /**
     * @description Test building call request from an Account record
     */
    @IsTest
    static void testBuildCallRequestFromAccount() {
        User user = [SELECT Id, Eightx8_Agent_ID__c FROM User WHERE Eightx8_Agent_ID__c != NULL LIMIT 1];

        System.runAs(user) {
            Account acc = RI_TestUtility.createAccount('Test Account');
            acc.Agency__c = 'Renegade Insurance';
            acc.Branch__c = 'Charleston';
            acc.Phone = '9876543210';
            insert acc;

            Test.startTest();
            RI_CallRequestDTO result = RI_CallRequestBuilder.buildCallRequest(acc.Id, 'AccountSource');
            Test.stopTest();

            // Verify results
            System.assertEquals(null, result.policyId, 'Policy Id should be null');
            System.assertEquals(null, result.taskId, 'Task Id should be null');
            System.assertEquals(acc.Id, result.accountId, 'Account Id mismatch');
            System.assertEquals('111', result.queueId, 'Queue Id mismatch');
            System.assertEquals('AccountSource', result.callSource, 'Call Source mismatch');
            System.assertEquals('9876543210', result.contactNumber, 'Contact Number mismatch');
        }
    }

    /**
     * @description Test building call request from a Task related to a Policy
     */
    @IsTest
    static void testBuildCallRequestFromTaskWithPolicy() {
        User user = [SELECT Id, Eightx8_Agent_ID__c FROM User WHERE Eightx8_Agent_ID__c != NULL LIMIT 1];

        System.runAs(user) {
            Account acc = RI_TestUtility.createAccount('Test Account');
            acc.Agency__c = 'Renegade Insurance';
            acc.Branch__c = 'HIG Insurance';
            acc.Phone = '9876543210';
            insert acc;

            VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
            policy.VRNA__Agency__c = 'Renegade Insurance';
            policy.VRNA__Branch__c = 'HIG Insurance';
            insert policy;

            Task task = RI_TestUtility.createTask(policy.Id);
            insert task;

            Test.startTest();
            RI_CallRequestDTO result = RI_CallRequestBuilder.buildCallRequest(task.Id, 'FromTask');
            Test.stopTest();

            // Verify results
            System.assertEquals(task.Id, result.taskId, 'Task Id mismatch');
            System.assertEquals(policy.Id, result.policyId, 'Policy Id mismatch');
            System.assertEquals(acc.Id, result.accountId, 'Account Id mismatch');
            System.assertEquals('237', result.queueId, 'Queue Id mismatch');
            System.assertEquals('FromTask', result.callSource, 'Call Source mismatch');
            System.assertEquals('9876543210', result.contactNumber, 'Contact Number mismatch');
        }
    }

    /**
     * @description Test building call request from a Task related to an Account
     */
    @IsTest
    static void testBuildCallRequestFromTaskWithAccount() {
        User user = [SELECT Id, Eightx8_Agent_ID__c FROM User WHERE Eightx8_Agent_ID__c != NULL LIMIT 1];

        System.runAs(user) {
            Account acc = RI_TestUtility.createAccount('Test Account');
            acc.Agency__c = 'Renegade Insurance';
            acc.Branch__c = 'Charleston';
            acc.Phone = '9876543210';
            insert acc;

            Task task = RI_TestUtility.createTask(acc.Id);
            insert task;

            Test.startTest();
            RI_CallRequestDTO result = RI_CallRequestBuilder.buildCallRequest(task.Id, 'AccountTask');
            Test.stopTest();

            // Verify results
            System.assertEquals(task.Id, result.taskId, 'Task Id mismatch');
            System.assertEquals(null, result.policyId, 'Policy Id should be null');
            System.assertEquals(acc.Id, result.accountId, 'Account Id mismatch');
            System.assertEquals('111', result.queueId, 'Queue Id mismatch');
            System.assertEquals('AccountTask', result.callSource, 'Call Source mismatch');
            System.assertEquals('9876543210', result.contactNumber, 'Contact Number mismatch');
        }
    }

    /**
     * @description Test handling Task with null WhatId
     */
    @IsTest
    static void testTaskWithNullWhatId() {
        User user = [SELECT Id, Eightx8_Agent_ID__c FROM User WHERE Eightx8_Agent_ID__c != NULL LIMIT 1];

        System.runAs(user) {
            // Create test data with no WhatId
            Task task = RI_TestUtility.createTaskWithoutWhatId();
            insert task;

            try {
                Test.startTest();
                RI_CallRequestBuilder.buildCallRequest(task.Id, 'TestSource');
                Test.stopTest();
                System.assert(false, 'Expected AuraHandledException');
            } catch (AuraHandledException e) {
                System.assertEquals(
                    true,
                    e.getMessage().contains('Call initiation failed'),
                    'Exception message mismatch: ' + e.getMessage()
                );
            }
        }
    }

    /**
     * @description Test handling Task related to an unsupported object type
     */
    @IsTest
    static void testTaskWithUnsupportedWhatId() {
        User user = [SELECT Id, Eightx8_Agent_ID__c FROM User WHERE Eightx8_Agent_ID__c != NULL LIMIT 1];

        System.runAs(user) {
            // Create related record of unsupported type
            Opportunity opp = RI_TestUtility.createOpportunity();

            // Create task with unsupported WhatId
            Task task = RI_TestUtility.createTask(opp.Id);
            insert task;

            try {
                Test.startTest();
                RI_CallRequestBuilder.buildCallRequest(task.Id, 'TestSource');
                Test.stopTest();
                System.assert(false, 'Expected AuraHandledException');
            } catch (AuraHandledException e) {
                System.assertEquals(
                    true,
                    e.getMessage().contains('Call initiation failed'),
                    'Exception message mismatch: ' + e.getMessage()
                );
            }
        }
    }

    /**
     * @description Test handling unsupported record type
     */
    @IsTest
    static void testUnsupportedRecordType() {
        User user = [SELECT Id, Eightx8_Agent_ID__c FROM User WHERE Eightx8_Agent_ID__c != NULL LIMIT 1];

        System.runAs(user) {
            // Create a record of unsupported type
            Opportunity opp = RI_TestUtility.createOpportunity();

            try {
                Test.startTest();
                RI_CallRequestBuilder.buildCallRequest(opp.Id, 'TestSource');
                Test.stopTest();
                System.assert(false, 'Expected AuraHandledException');
            } catch (AuraHandledException e) {
                System.assertEquals(
                    true,
                    e.getMessage().contains('Call Functionality is only available for'),
                    'Exception message mismatch: ' + e.getMessage()
                );
            }
        }
    }

    /**
     * @description Test missing Agent ID throws exception
     */
    @IsTest
    static void testMissingAgentIdThrowsException() {
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
        User user = RI_TestUtility.createUser('Test', 'User', profileId); // no agent ID
        user.Id = null;
        insert user;

        System.runAs(user) {
            Account acc = RI_TestUtility.createAccount('Test Account');
            acc.Agency__c = 'Renegade Insurance';
            acc.Branch__c = 'HIG Insurance';
            acc.Phone = '9876543210';
            insert acc;

            VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
            policy.VRNA__Agency__c = 'Renegade Insurance';
            policy.VRNA__Branch__c = 'HIG Insurance';
            insert policy;

            try {
                Test.startTest();
                RI_CallRequestBuilder.buildCallRequest(policy.Id, 'TestSource');
                Test.stopTest();
                System.assert(false, 'Expected AuraHandledException');
            } catch (AuraHandledException e) {
                System.assertEquals(
                    true,
                    e.getMessage().contains('Agent ID not found'),
                    'Exception message mismatch: ' + e.getMessage()
                );
            }
        }
    }

    /**
     * @description Test missing Account Phone throws exception
     */
    @IsTest
    static void testMissingAccountPhoneThrowsException() {
        User user = [SELECT Id, Eightx8_Agent_ID__c FROM User WHERE Eightx8_Agent_ID__c != NULL LIMIT 1];

        System.runAs(user) {
            // Create account with no phone
            Account acc = RI_TestUtility.createAccount('Test Account');
            acc.Agency__c = 'Renegade Insurance';
            acc.Branch__c = 'HIG Insurance';
            acc.Phone = null; // No phone number
            insert acc;

            VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
            policy.VRNA__Agency__c = 'Renegade Insurance';
            policy.VRNA__Branch__c = 'HIG Insurance';
            insert policy;

            try {
                Test.startTest();
                RI_CallRequestBuilder.buildCallRequest(policy.Id, 'TestSource');
                Test.stopTest();
                System.assert(false, 'Expected AuraHandledException');
            } catch (AuraHandledException e) {
                System.assertEquals(
                    true,
                    e.getMessage().contains('Phone number not found'),
                    'Exception message mismatch: ' + e.getMessage()
                );
            }
        }
    }

    /**
     * @description Test missing Queue ID throws exception
     */
    @IsTest
    static void testMissingQueueIdThrowsException() {
        User user = [SELECT Id, Eightx8_Agent_ID__c FROM User WHERE Eightx8_Agent_ID__c != NULL LIMIT 1];

        System.runAs(user) {
            // Create with invalid branch
            Account acc = RI_TestUtility.createAccount('Test Account');
            acc.Agency__c = 'Renegade Insurance';
            acc.Branch__c = 'Morning Star Insurance Agency'; // Not in map
            acc.Phone = '9876543210';
            insert acc;

            VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
            policy.VRNA__Agency__c = 'Renegade Insurance';
            policy.VRNA__Branch__c = 'Morning Star Insurance Agency';
            insert policy;

            try {
                Test.startTest();
                RI_CallRequestBuilder.buildCallRequest(policy.Id, 'TestSource');
                Test.stopTest();
                System.assert(false, 'Expected AuraHandledException');
            } catch (AuraHandledException e) {
                System.assertEquals(
                    true,
                    e.getMessage()
                        .contains(
                            'Outbound calling is not set up for your agency. Please contact Product Support Team.'
                        ),
                    'Exception message mismatch: ' + e.getMessage()
                );
            }
        }
    }
}
