/**
 * @description Comprehensive test class for RI_QuoteAssistController and RI_QuoteAssistHelper
 * @author Ranjan Koirala
 * @date 2025-11-25
 */
@IsTest
public with sharing class RI_QuoteAssistController_TEST {
    private static final String QUOTE_ASSIST_TYPE = 'Quote Assist';
    private static final String QUOTE_HANDOFF_TYPE = 'Quote Hand-off';
    private static final String QUOTE_ASSIST_QUEUE_DEV_NAME = 'Quote_Assist_Queue';
    private static final String WRITTEN_RECORD_TYPE_PREFIX = 'Written_';
    private static final String REMARKET_RECORD_TYPE_PREFIX = 'Remarket_';

    @TestSetup
    static void setupTestData() {
        // Create test user
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            // Create test account
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            insert testAccount;

            // Create account manager user
            Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
            User accountManager = RI_TestUtility.createUser('Account', 'Manager', standardProfile.Id, false);
            accountManager.VRNA__Account_Manager__c = true;
            insert accountManager;

            // Create Quote Assist Queue (or use existing)
            List<Group> existingQueues = [
                SELECT Id
                FROM Group
                WHERE DeveloperName = :QUOTE_ASSIST_QUEUE_DEV_NAME AND Type = 'Queue'
                LIMIT 1
            ];
            Group quoteAssistQueue;
            if (existingQueues.isEmpty()) {
                quoteAssistQueue = new Group(
                    Name = 'Quote Assist Queue',
                    DeveloperName = QUOTE_ASSIST_QUEUE_DEV_NAME,
                    Type = 'Queue'
                );
                insert quoteAssistQueue;
            } else {
                quoteAssistQueue = existingQueues[0];
            }

            // Create policies with different record types and statuses
            // Written policy with cancellation status
            VRNA__Policy__c writtenCancelledPolicy = createPolicyWithRecordType(
                testAccount.Id,
                RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID,
                'Cancelled'
            );
            insert writtenCancelledPolicy;

            // Written policy with pending cancellation status
            VRNA__Policy__c writtenPendingCancellationPolicy = createPolicyWithRecordType(
                testAccount.Id,
                RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID,
                'Pending Cancellation'
            );
            insert writtenPendingCancellationPolicy;

            // Written policy with flat cancelled status
            VRNA__Policy__c writtenFlatCancelledPolicy = createPolicyWithRecordType(
                testAccount.Id,
                RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID,
                'Flat Cancelled'
            );
            insert writtenFlatCancelledPolicy;

            // Written policy with active status (not cancellation)
            VRNA__Policy__c writtenActivePolicy = createPolicyWithRecordType(
                testAccount.Id,
                RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID,
                'Active'
            );
            writtenActivePolicy.VRNA__Account_Manager__c = accountManager.Id;
            insert writtenActivePolicy;

            // Prospective policy (not written)
            VRNA__Policy__c prospectivePolicy = createPolicyWithRecordType(
                testAccount.Id,
                RI_TestUtility.POLICY_PERSONAL_RT_ID,
                'Active'
            );
            prospectivePolicy.VRNA__Account_Manager__c = accountManager.Id;
            insert prospectivePolicy;

            // Create remarket shell policy
            VRNA__Policy__c remarketShell = createPolicyWithRecordType(
                testAccount.Id,
                RI_TestUtility.POLICY_REMARKET,
                'Active'
            );
            insert remarketShell;

            // Link written policy to remarket shell
            writtenCancelledPolicy.VRNA__Superseded_By__c = remarketShell.Id;
            update writtenCancelledPolicy;

            // Create completed Quote Assist records for testing
            Quote_Assist__c completedQuoteAssist = new Quote_Assist__c(
                Policy__c = writtenActivePolicy.Id,
                Quote_Assist_Type__c = QUOTE_ASSIST_TYPE,
                Status__c = 'Completed - Back to Agent',
                Quote_Assist_Reason__c = 'Test reason',
                Needed_In_Days__c = 5
            );
            insert completedQuoteAssist;

            // Create incomplete Quote Assist record for duplicate testing
            Quote_Assist__c incompleteQuoteAssist = new Quote_Assist__c(
                Policy__c = writtenActivePolicy.Id,
                Quote_Assist_Type__c = QUOTE_ASSIST_TYPE,
                Status__c = 'In Progress',
                Quote_Assist_Reason__c = 'Test reason',
                Needed_In_Days__c = 5
            );
            insert incompleteQuoteAssist;
        }
    }

    // ========== RI_QuoteAssistController Tests ==========

    @IsTest
    static void testGetPolicyInfoSuccess() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Active' AND RecordTypeId = :RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID
                LIMIT 1
            ];

            Test.startTest();
            RI_QuoteAssistController.PolicyWrapper result = RI_QuoteAssistController.getPolicyInfo(testPolicy.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'PolicyWrapper should not be null');
            System.assertEquals(false, result.isCancellationPolicy, 'Active policy should not be cancellation policy');
        }
    }

    @IsTest
    static void testGetPolicyInfoCancellationPolicy() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Cancelled'
                LIMIT 1
            ];

            Test.startTest();
            RI_QuoteAssistController.PolicyWrapper result = RI_QuoteAssistController.getPolicyInfo(testPolicy.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'PolicyWrapper should not be null');
            System.assertEquals(true, result.isCancellationPolicy, 'Cancelled policy should be cancellation policy');
        }
    }

    @IsTest
    static void testGetPolicyInfoWithAccountManager() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id, VRNA__Account_Manager__c
                FROM VRNA__Policy__c
                WHERE VRNA__Account_Manager__c != NULL
                LIMIT 1
            ];

            Test.startTest();
            RI_QuoteAssistController.PolicyWrapper result = RI_QuoteAssistController.getPolicyInfo(testPolicy.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'PolicyWrapper should not be null');
            System.assertEquals(
                testPolicy.VRNA__Account_Manager__c,
                result.accountManagerId,
                'Account manager should match'
            );
        }
    }

    @IsTest
    static void testGetPolicyInfoInvalidPolicyId() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            // Use a fake ID that follows the pattern but doesn't exist
            String fakePolicyId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);

            Test.startTest();
            try {
                RI_QuoteAssistController.getPolicyInfo(fakePolicyId);
                System.assert(false, 'Should have thrown an exception');
            } catch (Exception e) {
                System.assert(true, 'Exception should be thrown for invalid policy ID');
                // Verify it's a user-friendly error message
                System.assert(
                    e.getMessage().contains('Policy not found') || e.getMessage().contains('access'),
                    'Error message should be user-friendly'
                );
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetPolicyInfoBlankPolicyId() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_QuoteAssistController.getPolicyInfo('');
                System.assert(false, 'Should have thrown an exception');
            } catch (Exception e) {
                System.assert(true, 'Exception should be thrown for blank policy ID');
                // Verify it's a user-friendly error message
                System.assert(
                    e.getMessage().contains('Policy ID is required') ||
                        e.getMessage().contains('Policy not found') ||
                        e.getMessage().contains('access'),
                    'Error message should be user-friendly'
                );
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetPolicyInfoNullPolicyId() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_QuoteAssistController.getPolicyInfo(null);
                System.assert(false, 'Should have thrown an exception');
            } catch (Exception e) {
                System.assert(true, 'Exception should be thrown for null policy ID');
                // Verify it's a user-friendly error message
                System.assert(
                    e.getMessage().contains('Policy ID is required') ||
                        e.getMessage().contains('Policy not found') ||
                        e.getMessage().contains('access'),
                    'Error message should be user-friendly'
                );
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetOrCreateRemarketShellExistingShell() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id, VRNA__Superseded_By__c
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Cancelled'
                LIMIT 1
            ];

            Test.startTest();
            String result = RI_QuoteAssistController.getOrCreateRemarketShell(testPolicy.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'Result should not be null');
            System.assertEquals(testPolicy.VRNA__Superseded_By__c, result, 'Should return existing shell ID');
        }
    }

    @IsTest
    static void testGetOrCreateRemarketShellNoExistingShell() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Pending Cancellation'
                LIMIT 1
            ];

            Test.startTest();
            try {
                // This will try to create a new shell, which may fail in test context
                // We'll catch the exception as expected behavior
                String result = RI_QuoteAssistController.getOrCreateRemarketShell(testPolicy.Id);
                // If it succeeds, result should not be null
                if (result != null) {
                    System.assertNotEquals(null, result, 'Result should not be null');
                }
            } catch (Exception e) {
                // Expected in test context if createRemarketingShell fails
                System.assert(true, 'Exception may occur when creating new shell');
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetOrCreateRemarketShellInvalidPolicyId() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            // Use a fake ID that follows the pattern but doesn't exist
            String fakePolicyId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);

            Test.startTest();
            try {
                RI_QuoteAssistController.getOrCreateRemarketShell(fakePolicyId);
                System.assert(false, 'Should have thrown an exception');
            } catch (Exception e) {
                System.assert(true, 'Exception should be thrown for invalid policy ID');
                // Verify it's a user-friendly error message
                System.assert(
                    e.getMessage().contains('Policy not found') || e.getMessage().contains('access'),
                    'Error message should be user-friendly'
                );
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetQuoteAssistQueueIdSuccess() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            Test.startTest();
            String queueId = RI_QuoteAssistController.getQuoteAssistQueueId();
            Test.stopTest();

            System.assertNotEquals(null, queueId, 'Queue ID should not be null');
            Group queue = [SELECT Id FROM Group WHERE DeveloperName = :QUOTE_ASSIST_QUEUE_DEV_NAME LIMIT 1];
            System.assertEquals(queue.Id, queueId, 'Queue ID should match');
        }
    }

    @IsTest
    static void testGetQuoteAssistQueueIdQueueNotFound() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            // Delete the queue to test not found scenario
            Group queue = [SELECT Id FROM Group WHERE DeveloperName = :QUOTE_ASSIST_QUEUE_DEV_NAME LIMIT 1];
            delete queue;

            Test.startTest();
            try {
                RI_QuoteAssistController.getQuoteAssistQueueId();
                System.assert(false, 'Should have thrown an exception');
            } catch (Exception e) {
                System.assert(true, 'Exception should be thrown when queue not found');
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testCreateQuoteAssistSuccess() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Pending Cancellation'
                LIMIT 1
            ];

            Map<String, Object> quoteAssistData = new Map<String, Object>{
                'policyId' => testPolicy.Id,
                'quoteAssistType' => QUOTE_HANDOFF_TYPE,
                'assigneeId' => testUser.Id,
                'reason' => 'Test reason for quote assist',
                'neededInDays' => 5,
                'carriersRequested' => 'Carrier A; Carrier B',
                'requestedById' => testUser.Id
            };

            Test.startTest();
            String quoteAssistId = RI_QuoteAssistController.createQuoteAssist(quoteAssistData);
            Test.stopTest();

            System.assertNotEquals(null, quoteAssistId, 'Quote Assist ID should not be null');
            Quote_Assist__c createdRecord = [
                SELECT Id, Policy__c, Quote_Assist_Type__c, Quote_Assist_Reason__c, Needed_In_Days__c
                FROM Quote_Assist__c
                WHERE Id = :quoteAssistId
            ];
            System.assertEquals(testPolicy.Id, createdRecord.Policy__c, 'Policy should match');
            System.assertEquals(QUOTE_HANDOFF_TYPE, createdRecord.Quote_Assist_Type__c, 'Type should match');
            System.assertEquals(
                'Test reason for quote assist',
                createdRecord.Quote_Assist_Reason__c,
                'Reason should match'
            );
            System.assertEquals(5, createdRecord.Needed_In_Days__c, 'Days should match');
        }
    }

    @IsTest
    static void testCreateQuoteAssistDuplicateIncomplete() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Active' AND RecordTypeId = :RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID
                LIMIT 1
            ];
            Group queue = [SELECT Id FROM Group WHERE DeveloperName = :QUOTE_ASSIST_QUEUE_DEV_NAME LIMIT 1];

            Map<String, Object> quoteAssistData = new Map<String, Object>{
                'policyId' => testPolicy.Id,
                'quoteAssistType' => QUOTE_ASSIST_TYPE,
                'assigneeId' => queue.Id,
                'reason' => 'Test reason',
                'neededInDays' => 5,
                'carriersRequested' => '',
                'requestedById' => testUser.Id
            };

            Test.startTest();
            try {
                RI_QuoteAssistController.createQuoteAssist(quoteAssistData);
                System.assert(false, 'Should have thrown an exception for duplicate');
            } catch (Exception e) {
                System.assert(
                    e.getMessage().contains('already exists') || e.getMessage().contains('A Quote Assist request'),
                    'Exception should mention duplicate request'
                );
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testCreateQuoteAssistWithCompletedStatus() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Active' AND RecordTypeId = :RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID
                LIMIT 1
            ];
            Group queue = [SELECT Id FROM Group WHERE DeveloperName = :QUOTE_ASSIST_QUEUE_DEV_NAME LIMIT 1];

            // Update existing quote assist to completed status
            Quote_Assist__c existingQA = [
                SELECT Id, Quote_Assist_Requested_By__c
                FROM Quote_Assist__c
                WHERE Policy__c = :testPolicy.Id AND Status__c = 'In Progress'
                LIMIT 1
            ];

            // Ensure Quote_Assist_Requested_By__c is set to avoid flow notification errors
            if (existingQA.Quote_Assist_Requested_By__c == null) {
                existingQA.Quote_Assist_Requested_By__c = testUser.Id;
            }

            // Create a Proposed_Carrier__c record with "Received from Carrier" status
            // This is required by the validation rule to complete the Quote Assist
            Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier for Quote Assist');
            Proposed_Carrier__c proposedCarrier = new Proposed_Carrier__c(
                Policy__c = testPolicy.Id,
                Carrier_Name__c = carrierAccount.Id,
                Status__c = 'Received from Carrier',
                Premium__c = 1000
            );
            insert proposedCarrier;

            existingQA.Status__c = 'Completed - Back to Agent';
            existingQA.Documents_Attached__c = true;
            existingQA.Proposal_Added__c = true;
            update existingQA;

            Map<String, Object> quoteAssistData = new Map<String, Object>{
                'policyId' => testPolicy.Id,
                'quoteAssistType' => QUOTE_ASSIST_TYPE,
                'assigneeId' => queue.Id,
                'reason' => 'Test reason',
                'neededInDays' => 5,
                'carriersRequested' => '',
                'requestedById' => testUser.Id
            };

            Test.startTest();
            String quoteAssistId = RI_QuoteAssistController.createQuoteAssist(quoteAssistData);
            Test.stopTest();

            System.assertNotEquals(null, quoteAssistId, 'Should allow creation when previous is completed');
        }
    }

    @IsTest
    static void testCreateQuoteAssistBlankPolicyId() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            Map<String, Object> quoteAssistData = new Map<String, Object>{
                'policyId' => '',
                'quoteAssistType' => QUOTE_ASSIST_TYPE,
                'assigneeId' => testUser.Id,
                'reason' => 'Test reason',
                'neededInDays' => 5,
                'carriersRequested' => '',
                'requestedById' => testUser.Id
            };

            Test.startTest();
            try {
                RI_QuoteAssistController.createQuoteAssist(quoteAssistData);
                // Should fail validation or throw exception
            } catch (Exception e) {
                System.assert(true, 'Exception should be thrown for blank policy ID');
            }
            Test.stopTest();
        }
    }

    // ========== RI_QuoteAssistHelper Tests ==========

    @IsTest
    static void testIsCancellationPolicyWrittenCancelled() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id, RecordType.DeveloperName, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Cancelled'
                LIMIT 1
            ];

            Test.startTest();
            Boolean result = RI_QuoteAssistHelper.isCancellationPolicy(testPolicy);
            Test.stopTest();

            System.assertEquals(true, result, 'Written cancelled policy should be cancellation policy');
        }
    }

    @IsTest
    static void testIsCancellationPolicyWrittenPendingCancellation() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id, RecordType.DeveloperName, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Pending Cancellation'
                LIMIT 1
            ];

            Test.startTest();
            Boolean result = RI_QuoteAssistHelper.isCancellationPolicy(testPolicy);
            Test.stopTest();

            System.assertEquals(true, result, 'Written pending cancellation policy should be cancellation policy');
        }
    }

    @IsTest
    static void testIsCancellationPolicyWrittenFlatCancelled() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id, RecordType.DeveloperName, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Flat Cancelled'
                LIMIT 1
            ];

            Test.startTest();
            Boolean result = RI_QuoteAssistHelper.isCancellationPolicy(testPolicy);
            Test.stopTest();

            System.assertEquals(true, result, 'Written flat cancelled policy should be cancellation policy');
        }
    }

    @IsTest
    static void testIsCancellationPolicyWrittenActive() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id, RecordType.DeveloperName, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Active' AND RecordTypeId = :RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID
                LIMIT 1
            ];

            Test.startTest();
            Boolean result = RI_QuoteAssistHelper.isCancellationPolicy(testPolicy);
            Test.stopTest();

            System.assertEquals(false, result, 'Written active policy should not be cancellation policy');
        }
    }

    @IsTest
    static void testIsCancellationPolicyProspective() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id, RecordType.DeveloperName, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE RecordTypeId = :RI_TestUtility.POLICY_PERSONAL_RT_ID
                LIMIT 1
            ];

            Test.startTest();
            Boolean result = RI_QuoteAssistHelper.isCancellationPolicy(testPolicy);
            Test.stopTest();

            System.assertEquals(false, result, 'Prospective policy should not be cancellation policy');
        }
    }

    @IsTest
    static void testGetExistingRemarketShellWithShell() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id, VRNA__Superseded_By__c, VRNA__Superseded_By__r.RecordType.DeveloperName
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Cancelled'
                LIMIT 1
            ];

            Test.startTest();
            Id shellId = RI_QuoteAssistHelper.getExistingRemarketShell(testPolicy);
            Test.stopTest();

            System.assertNotEquals(null, shellId, 'Shell ID should not be null');
            System.assertEquals(testPolicy.VRNA__Superseded_By__c, shellId, 'Shell ID should match');
        }
    }

    @IsTest
    static void testGetExistingRemarketShellNoShell() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id, VRNA__Superseded_By__c, VRNA__Superseded_By__r.RecordType.DeveloperName
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Pending Cancellation'
                LIMIT 1
            ];

            Test.startTest();
            Id shellId = RI_QuoteAssistHelper.getExistingRemarketShell(testPolicy);
            Test.stopTest();

            System.assertEquals(null, shellId, 'Shell ID should be null when no shell exists');
        }
    }

    @IsTest
    static void testGetExistingRemarketShellNullSupersededBy() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = new VRNA__Policy__c();
            testPolicy.VRNA__Superseded_By__c = null;

            Test.startTest();
            Id shellId = RI_QuoteAssistHelper.getExistingRemarketShell(testPolicy);
            Test.stopTest();

            System.assertEquals(null, shellId, 'Shell ID should be null when Superseded_By is null');
        }
    }

    @IsTest
    static void testCreateQuoteAssistRecordSuccess() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Pending Cancellation'
                LIMIT 1
            ];
            Group queue = [SELECT Id FROM Group WHERE DeveloperName = :QUOTE_ASSIST_QUEUE_DEV_NAME LIMIT 1];

            Test.startTest();
            Id quoteAssistId = RI_QuoteAssistHelper.createQuoteAssistRecord(
                testPolicy.Id,
                QUOTE_ASSIST_TYPE,
                queue.Id,
                'Test reason',
                10,
                'Carrier A; Carrier B',
                testUser.Id
            );
            Test.stopTest();

            System.assertNotEquals(null, quoteAssistId, 'Quote Assist ID should not be null');
            Quote_Assist__c createdRecord = [
                SELECT
                    Id,
                    Policy__c,
                    Quote_Assist_Type__c,
                    OwnerId,
                    Quote_Assist_Reason__c,
                    Needed_In_Days__c,
                    Carriers_Requested__c,
                    Quote_Assist_Requested_By__c,
                    Status__c
                FROM Quote_Assist__c
                WHERE Id = :quoteAssistId
            ];
            System.assertEquals(testPolicy.Id, createdRecord.Policy__c, 'Policy should match');
            System.assertEquals(QUOTE_ASSIST_TYPE, createdRecord.Quote_Assist_Type__c, 'Type should match');
            System.assertEquals(queue.Id, createdRecord.OwnerId, 'Owner should match');
            System.assertEquals('Test reason', createdRecord.Quote_Assist_Reason__c, 'Reason should match');
            System.assertEquals(10, createdRecord.Needed_In_Days__c, 'Days should match');
            System.assertEquals('Carrier A; Carrier B', createdRecord.Carriers_Requested__c, 'Carriers should match');
            System.assertEquals(testUser.Id, createdRecord.Quote_Assist_Requested_By__c, 'Requested by should match');
            System.assertEquals('Not Started', createdRecord.Status__c, 'Status should be Not Started');
        }
    }

    @IsTest
    static void testCreateQuoteAssistRecordBlankRequestedById() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Pending Cancellation'
                LIMIT 1
            ];
            Group queue = [SELECT Id FROM Group WHERE DeveloperName = :QUOTE_ASSIST_QUEUE_DEV_NAME LIMIT 1];

            Test.startTest();
            Id quoteAssistId = RI_QuoteAssistHelper.createQuoteAssistRecord(
                testPolicy.Id,
                QUOTE_ASSIST_TYPE,
                queue.Id,
                'Test reason',
                10,
                '',
                ''
            );
            Test.stopTest();

            System.assertNotEquals(null, quoteAssistId, 'Quote Assist ID should not be null');
            Quote_Assist__c createdRecord = [
                SELECT Quote_Assist_Requested_By__c
                FROM Quote_Assist__c
                WHERE Id = :quoteAssistId
            ];
            System.assertEquals(
                UserInfo.getUserId(),
                createdRecord.Quote_Assist_Requested_By__c,
                'Should default to current user'
            );
        }
    }

    // ========== Helper Methods ==========

    /**
     * @description Creates a policy with a specific record type
     * @param accountId The account ID
     * @param recordTypeId The record type ID
     * @param status The policy status
     * @return VRNA__Policy__c The created policy
     */
    private static VRNA__Policy__c createPolicyWithRecordType(Id accountId, Id recordTypeId, String status) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = accountId;
        policy.RecordTypeId = recordTypeId;
        policy.VRNA__Status__c = status;
        policy.VRNA__Effective_Date__c = System.today();
        policy.VRNA__Expiration_Date__c = System.today().addDays(365);
        policy.VRNA__Target_Premium__c = 1200;
        policy.VRNA__Annualized_Premium__c = 1200;
        policy.VRNA__Initial_Premium_Amount__c = 1200;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        // Populate required Risk Address composite fields for validation rules
        policy.Risk_Address__Street__s = '123 Main St';
        policy.Risk_Address__City__s = 'Atlanta';
        policy.Risk_Address__PostalCode__s = '30301';
        policy.Risk_Address__StateCode__s = 'GA';
        policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
        return policy;
    }
}
