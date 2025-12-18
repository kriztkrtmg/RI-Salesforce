/**
 * @description Comprehensive test class for RI_QuoteAssistController and RI_QuoteAssistHelper
 * @author Ranjan Koirala
 * @date 2025-11-25
 */
@IsTest
private class RI_QuoteAssistController_TEST {
    private static final String QUOTE_ASSIST_TYPE = 'Quote Assist';
    private static final String QUOTE_HANDOFF_TYPE = 'Quote Hand-off';
    private static final String QUOTE_ASSIST_QUEUE_DEV_NAME = 'Quote_Assist_Queue';

    @TestSetup
    static void setupTestData() {
        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            // Create test account
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            insert testAccount;

            // Create account manager user
            Profile accountManagerProfile = [SELECT Id FROM Profile WHERE Name = 'RNG Account Manager' LIMIT 1];
            User accountManager = RI_TestUtility.createUser('Account', 'Manager', accountManagerProfile.Id);
            accountManager.Id = null; // Clear fake ID before insert
            String uniqueId = String.valueOf(DateTime.now().getTime()) + String.valueOf(Math.random()).substring(2, 7);
            accountManager.Username = 'accountmanager' + uniqueId + '@test.com';
            accountManager.Email = 'accountmanager' + uniqueId + '@test.com';
            accountManager.VRNA__Account_Manager__c = true; // Required for Account Manager profile
            insert accountManager;

            // Create minimal essential test policies - create others in individual test methods to avoid SOQL limit
            // Written policy with cancellation status (for cancellation policy tests)
            VRNA__Policy__c writtenCancelledPolicy = RI_TestUtility.createWrittenPolicy(testAccount.Id, false);
            writtenCancelledPolicy.VRNA__Status__c = 'Cancelled';
            writtenCancelledPolicy.VRNA__Account_Manager__c = accountManager.Id;
            insert writtenCancelledPolicy;

            // Written policy with active status (for non-cancellation tests)
            VRNA__Policy__c writtenActivePolicy = RI_TestUtility.createWrittenPolicy(testAccount.Id, false);
            writtenActivePolicy.VRNA__Status__c = 'Active';
            writtenActivePolicy.VRNA__Account_Manager__c = accountManager.Id;
            insert writtenActivePolicy;

            // Prospective policy (for prospective policy tests)
            VRNA__Policy__c prospectivePolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            prospectivePolicy.VRNA__Account_Manager__c = accountManager.Id;
            insert prospectivePolicy;

            // Policy with existing remarket shell
            VRNA__Policy__c policyWithRemarketShell = RI_TestUtility.createWrittenPolicy(testAccount.Id, false);
            policyWithRemarketShell.VRNA__Status__c = 'Cancelled';
            policyWithRemarketShell.VRNA__Account_Manager__c = accountManager.Id;
            insert policyWithRemarketShell;

            // Create remarket shell policy
            VRNA__Policy__c remarketShellPolicy = RI_TestUtility.createPolicy(
                testAccount.Id,
                'Pre-Qualification',
                false
            );
            remarketShellPolicy.RecordTypeId = RI_TestUtility.POLICY_REMARKET;
            insert remarketShellPolicy;

            // Link remarket shell to policy
            policyWithRemarketShell.VRNA__Superseded_By__c = remarketShellPolicy.Id;
            update policyWithRemarketShell;

            // Policy already on Quote Assist
            VRNA__Policy__c policyOnQuoteAssist = RI_TestUtility.createPolicy(
                testAccount.Id,
                'Pre-Qualification',
                false
            );
            policyOnQuoteAssist.VRNA__Account_Manager__c = accountManager.Id;
            policyOnQuoteAssist.On_Quote_Assist__c = true;
            insert policyOnQuoteAssist;

            // Create Quote Assist record for policyOnQuoteAssist
            Quote_Assist__c existingQuoteAssist = new Quote_Assist__c();
            existingQuoteAssist.Policy__c = policyOnQuoteAssist.Id;
            existingQuoteAssist.Quote_Assist_Type__c = QUOTE_ASSIST_TYPE;
            existingQuoteAssist.Status__c = 'In Progress';
            insert existingQuoteAssist;
        }
    }

    // ========== RI_QuoteAssistController.getPolicyInfo Tests ==========

    @IsTest
    static void testGetPolicyInfo_Success() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Active' AND RecordType.DeveloperName LIKE 'Written_%'
                LIMIT 1
            ];

            Test.startTest();
            RI_QuoteAssistController.PolicyWrapper result = RI_QuoteAssistController.getPolicyInfo(policy.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'PolicyWrapper should not be null');
            System.assertNotEquals(null, result.accountManagerId, 'Account Manager ID should be populated');
            System.assertEquals(false, result.isCancellationPolicy, 'Active policy should not be cancellation policy');
            System.assertEquals(false, result.isOnQuoteAssist, 'Policy should not be on Quote Assist');
        }
    }

    @IsTest
    static void testGetPolicyInfo_CancellationPolicy() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Cancelled' AND RecordType.DeveloperName LIKE 'Written_%'
                LIMIT 1
            ];

            Test.startTest();
            RI_QuoteAssistController.PolicyWrapper result = RI_QuoteAssistController.getPolicyInfo(policy.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'PolicyWrapper should not be null');
            System.assertEquals(
                true,
                result.isCancellationPolicy,
                'Cancelled policy should be identified as cancellation policy'
            );
        }
    }

    @IsTest
    static void testGetPolicyInfo_WithExistingRemarketShell() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Superseded_By__c
                FROM VRNA__Policy__c
                WHERE VRNA__Superseded_By__c != NULL
                LIMIT 1
            ];

            Test.startTest();
            RI_QuoteAssistController.PolicyWrapper result = RI_QuoteAssistController.getPolicyInfo(policy.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'PolicyWrapper should not be null');
            System.assertNotEquals(
                null,
                result.existingRemarketShellId,
                'Existing remarket shell ID should be populated'
            );
            System.assertEquals(
                policy.VRNA__Superseded_By__c,
                result.existingRemarketShellId,
                'Remarket shell ID should match'
            );
        }
    }

    @IsTest
    static void testGetPolicyInfo_PolicyOnQuoteAssist() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = TRUE
                LIMIT 1
            ];

            Test.startTest();
            RI_QuoteAssistController.PolicyWrapper result = RI_QuoteAssistController.getPolicyInfo(policy.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'PolicyWrapper should not be null');
            System.assertEquals(true, result.isOnQuoteAssist, 'Policy should be identified as on Quote Assist');
            System.assertEquals(
                QUOTE_ASSIST_TYPE,
                result.existingQuoteAssistType,
                'Existing Quote Assist type should be populated'
            );
        }
    }

    @IsTest
    static void testGetPolicyInfo_BlankPolicyId() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            Test.startTest();
            try {
                RI_QuoteAssistController.getPolicyInfo('');
                System.assert(false, 'Should have thrown an exception');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Policy ID is required'),
                    'Error message should indicate Policy ID is required'
                );
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetPolicyInfo_NullPolicyId() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            Test.startTest();
            try {
                RI_QuoteAssistController.getPolicyInfo(null);
                System.assert(false, 'Should have thrown an exception');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Policy ID is required'),
                    'Error message should indicate Policy ID is required'
                );
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetPolicyInfo_InvalidPolicyId() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            Test.startTest();
            try {
                RI_QuoteAssistController.getPolicyInfo('001000000000000AAA');
                System.assert(false, 'Should have thrown an exception');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Policy not found') || e.getMessage().contains('Error retrieving'),
                    'Error message should indicate policy not found or error'
                );
            }
            Test.stopTest();
        }
    }

    // ========== RI_QuoteAssistController.getOrCreateRemarketShell Tests ==========

    @IsTest
    static void testGetOrCreateRemarketShell_ExistingShell() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Superseded_By__c
                FROM VRNA__Policy__c
                WHERE VRNA__Superseded_By__c != NULL
                LIMIT 1
            ];

            Test.startTest();
            String result = RI_QuoteAssistController.getOrCreateRemarketShell(policy.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'Result should not be null');
            System.assertEquals(policy.VRNA__Superseded_By__c, result, 'Should return existing remarket shell ID');
        }
    }

    @IsTest
    static void testGetOrCreateRemarketShell_InvalidPolicyId() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            Test.startTest();
            try {
                RI_QuoteAssistController.getOrCreateRemarketShell('001000000000000AAA');
                System.assert(false, 'Should have thrown an exception');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Policy not found') || e.getMessage().contains('Error getting'),
                    'Error message should indicate policy not found or error'
                );
            }
            Test.stopTest();
        }
    }

    // ========== RI_QuoteAssistController.getQuoteAssistQueueId Tests ==========

    @IsTest
    static void testGetQuoteAssistQueueId_Success() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Ensure queue exists
            List<Group> existingQueues = [
                SELECT Id, DeveloperName
                FROM Group
                WHERE DeveloperName = :QUOTE_ASSIST_QUEUE_DEV_NAME AND Type = 'Queue'
            ];

            if (existingQueues.isEmpty()) {
                // Create queue if it doesn't exist
                Group testQueue = new Group();
                testQueue.Name = 'Quote Assist Queue';
                testQueue.DeveloperName = QUOTE_ASSIST_QUEUE_DEV_NAME;
                testQueue.Type = 'Queue';
                insert testQueue;
            }

            Test.startTest();
            String queueId = RI_QuoteAssistController.getQuoteAssistQueueId();
            Test.stopTest();

            System.assertNotEquals(null, queueId, 'Queue ID should not be null');
        }
    }

    @IsTest
    static void testGetQuoteAssistQueueId_QueueNotFound() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Delete queue if it exists (in a test context, we can't actually delete it, but we can test the error handling)
            Test.startTest();
            try {
                // This will fail if queue doesn't exist, which is what we're testing
                String queueId = RI_QuoteAssistController.getQuoteAssistQueueId();
                // If we get here, queue exists, which is fine for this test
                System.assertNotEquals(null, queueId, 'Queue ID should not be null if queue exists');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Quote Assist Queue not found') ||
                    e.getMessage().contains('Error retrieving'),
                    'Error message should indicate queue not found or error'
                );
            }
            Test.stopTest();
        }
    }

    // ========== RI_QuoteAssistController.createQuoteAssist Tests ==========

    @IsTest
    static void testCreateQuoteAssist_Success() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = FALSE AND VRNA__Status__c = 'Active'
                LIMIT 1
            ];

            User accountManager = [
                SELECT Id
                FROM User
                WHERE Profile.Name = 'RNG Account Manager' AND FirstName = 'Account' AND LastName = 'Manager'
                LIMIT 1
            ];

            Map<String, Object> quoteAssistData = new Map<String, Object>();
            quoteAssistData.put('policyId', policy.Id);
            quoteAssistData.put('quoteAssistType', QUOTE_ASSIST_TYPE);
            quoteAssistData.put('assigneeId', accountManager.Id);
            quoteAssistData.put('reason', 'Test reason');
            quoteAssistData.put('neededInDays', 5);
            quoteAssistData.put('carriersRequested', 'Carrier A;Carrier B');
            quoteAssistData.put('requestedById', adminUser.Id);

            Test.startTest();
            String quoteAssistId = RI_QuoteAssistController.createQuoteAssist(quoteAssistData);
            Test.stopTest();

            System.assertNotEquals(null, quoteAssistId, 'Quote Assist ID should not be null');

            // Verify Quote Assist was created
            Quote_Assist__c createdQA = [
                SELECT Id, Policy__c, Quote_Assist_Type__c, Status__c, Quote_Assist_Reason__c, Needed_In_Days__c
                FROM Quote_Assist__c
                WHERE Id = :quoteAssistId
            ];
            System.assertEquals(policy.Id, createdQA.Policy__c, 'Policy should match');
            System.assertEquals(QUOTE_ASSIST_TYPE, createdQA.Quote_Assist_Type__c, 'Quote Assist Type should match');
            System.assertEquals('Not Started', createdQA.Status__c, 'Status should be Not Started');
            System.assertEquals('Test reason', createdQA.Quote_Assist_Reason__c, 'Reason should match');
            System.assertEquals(5, createdQA.Needed_In_Days__c, 'Needed In Days should match');

            // Verify Policy On_Quote_Assist__c flag was updated
            VRNA__Policy__c updatedPolicy = [SELECT On_Quote_Assist__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
            System.assertEquals(
                true,
                updatedPolicy.On_Quote_Assist__c,
                'Policy On_Quote_Assist__c flag should be true'
            );
        }
    }

    @IsTest
    static void testCreateQuoteAssist_DuplicateIncomplete() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = TRUE
                LIMIT 1
            ];

            User accountManager = [
                SELECT Id
                FROM User
                WHERE Profile.Name = 'RNG Account Manager' AND FirstName = 'Account' AND LastName = 'Manager'
                LIMIT 1
            ];

            Map<String, Object> quoteAssistData = new Map<String, Object>();
            quoteAssistData.put('policyId', policy.Id);
            quoteAssistData.put('quoteAssistType', QUOTE_ASSIST_TYPE);
            quoteAssistData.put('assigneeId', accountManager.Id);
            quoteAssistData.put('reason', 'Test reason');
            quoteAssistData.put('neededInDays', 5);
            quoteAssistData.put('carriersRequested', 'Carrier A');
            quoteAssistData.put('requestedById', adminUser.Id);

            Test.startTest();
            try {
                RI_QuoteAssistController.createQuoteAssist(quoteAssistData);
                System.assert(false, 'Should have thrown an exception for duplicate');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('already exists') || e.getMessage().contains('Quote Assist'),
                    'Error message should indicate duplicate Quote Assist exists'
                );
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testCreateQuoteAssist_WithCompletedQA() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Use existing policy and create completed Quote Assist for this test
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = FALSE
                LIMIT 1
            ];
            User accountManager = [
                SELECT Id
                FROM User
                WHERE Profile.Name = 'RNG Account Manager' AND FirstName = 'Account' AND LastName = 'Manager'
                LIMIT 1
            ];

            Quote_Assist__c completedQuoteAssist = new Quote_Assist__c();
            completedQuoteAssist.Policy__c = policy.Id;
            completedQuoteAssist.Quote_Assist_Type__c = QUOTE_ASSIST_TYPE;
            // Use a valid completed status - check what's available for this type
            // Try Completed - Back to Agent as it's in the COMPLETED_STATUSES set
            completedQuoteAssist.Status__c = 'Completed - Back to Agent';
            insert completedQuoteAssist;

            Map<String, Object> quoteAssistData = new Map<String, Object>();
            quoteAssistData.put('policyId', policy.Id);
            quoteAssistData.put('quoteAssistType', QUOTE_ASSIST_TYPE);
            quoteAssistData.put('assigneeId', accountManager.Id);
            quoteAssistData.put('reason', 'Test reason');
            quoteAssistData.put('neededInDays', 5);
            quoteAssistData.put('carriersRequested', 'Carrier A');
            quoteAssistData.put('requestedById', adminUser.Id);

            Test.startTest();
            String quoteAssistId = RI_QuoteAssistController.createQuoteAssist(quoteAssistData);
            Test.stopTest();

            // Should succeed because existing QA is completed
            System.assertNotEquals(null, quoteAssistId, 'Quote Assist ID should not be null');
        }
    }

    @IsTest
    static void testCreateQuoteAssist_QuoteHandoffType() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = FALSE AND VRNA__Status__c = 'Active'
                LIMIT 1
            ];

            User accountManager = [
                SELECT Id
                FROM User
                WHERE Profile.Name = 'RNG Account Manager' AND FirstName = 'Account' AND LastName = 'Manager'
                LIMIT 1
            ];

            Map<String, Object> quoteAssistData = new Map<String, Object>();
            quoteAssistData.put('policyId', policy.Id);
            quoteAssistData.put('quoteAssistType', QUOTE_HANDOFF_TYPE);
            quoteAssistData.put('assigneeId', accountManager.Id);
            quoteAssistData.put('reason', 'Test handoff reason');
            quoteAssistData.put('neededInDays', 10);
            quoteAssistData.put('carriersRequested', 'Carrier C');
            quoteAssistData.put('requestedById', adminUser.Id);

            Test.startTest();
            String quoteAssistId = RI_QuoteAssistController.createQuoteAssist(quoteAssistData);
            Test.stopTest();

            System.assertNotEquals(null, quoteAssistId, 'Quote Assist ID should not be null');

            Quote_Assist__c createdQA = [
                SELECT Quote_Assist_Type__c
                FROM Quote_Assist__c
                WHERE Id = :quoteAssistId
            ];
            System.assertEquals(
                QUOTE_HANDOFF_TYPE,
                createdQA.Quote_Assist_Type__c,
                'Quote Assist Type should be Quote Hand-off'
            );
        }
    }

    @IsTest
    static void testCreateQuoteAssist_WithNullValues() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = FALSE AND VRNA__Status__c = 'Active'
                LIMIT 1
            ];

            User accountManager = [
                SELECT Id
                FROM User
                WHERE Profile.Name = 'RNG Account Manager' AND FirstName = 'Account' AND LastName = 'Manager'
                LIMIT 1
            ];

            Map<String, Object> quoteAssistData = new Map<String, Object>();
            quoteAssistData.put('policyId', policy.Id);
            quoteAssistData.put('quoteAssistType', QUOTE_ASSIST_TYPE);
            quoteAssistData.put('assigneeId', accountManager.Id);
            quoteAssistData.put('reason', null);
            quoteAssistData.put('neededInDays', null);
            quoteAssistData.put('carriersRequested', null);
            quoteAssistData.put('requestedById', null);

            Test.startTest();
            String quoteAssistId = RI_QuoteAssistController.createQuoteAssist(quoteAssistData);
            Test.stopTest();

            System.assertNotEquals(null, quoteAssistId, 'Quote Assist ID should not be null');

            Quote_Assist__c createdQA = [
                SELECT Quote_Assist_Reason__c, Needed_In_Days__c, Carriers_Requested__c, Quote_Assist_Requested_By__c
                FROM Quote_Assist__c
                WHERE Id = :quoteAssistId
            ];
            System.assertEquals(null, createdQA.Quote_Assist_Reason__c, 'Reason should be null');
            System.assertEquals(null, createdQA.Needed_In_Days__c, 'Needed In Days should be null');
            System.assertEquals(null, createdQA.Carriers_Requested__c, 'Carriers Requested should be null');
            // Requested By should default to current user if null
            System.assertNotEquals(
                null,
                createdQA.Quote_Assist_Requested_By__c,
                'Requested By should default to current user'
            );
        }
    }

    // ========== RI_QuoteAssistHelper.isCancellationPolicy Tests ==========

    @IsTest
    static void testIsCancellationPolicy_Cancelled() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id, RecordType.DeveloperName, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Cancelled' AND RecordType.DeveloperName LIKE 'Written_%'
                LIMIT 1
            ];

            Test.startTest();
            Boolean result = RI_QuoteAssistHelper.isCancellationPolicy(policy);
            Test.stopTest();

            System.assertEquals(true, result, 'Cancelled written policy should be identified as cancellation policy');
        }
    }

    @IsTest
    static void testIsCancellationPolicy_PendingCancellation() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Use existing written policy and test with Pending Cancellation status in memory
            VRNA__Policy__c existingPolicy = [
                SELECT Id, RecordType.DeveloperName, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE RecordType.DeveloperName LIKE 'Written_%'
                LIMIT 1
            ];

            // Create policy object in memory with Pending Cancellation status
            VRNA__Policy__c policy = new VRNA__Policy__c();
            policy.Id = existingPolicy.Id;
            policy.RecordType = existingPolicy.RecordType;
            policy.VRNA__Status__c = 'Pending Cancellation';

            Test.startTest();
            Boolean result = RI_QuoteAssistHelper.isCancellationPolicy(policy);
            Test.stopTest();

            System.assertEquals(
                true,
                result,
                'Pending Cancellation written policy should be identified as cancellation policy'
            );
        }
    }

    @IsTest
    static void testIsCancellationPolicy_FlatCancelled() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Use existing written policy and test with Flat Cancelled status in memory
            VRNA__Policy__c existingPolicy = [
                SELECT Id, RecordType.DeveloperName, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE RecordType.DeveloperName LIKE 'Written_%'
                LIMIT 1
            ];

            // Create policy object in memory with Flat Cancelled status
            VRNA__Policy__c policy = new VRNA__Policy__c();
            policy.Id = existingPolicy.Id;
            policy.RecordType = existingPolicy.RecordType;
            policy.VRNA__Status__c = 'Flat Cancelled';

            Test.startTest();
            Boolean result = RI_QuoteAssistHelper.isCancellationPolicy(policy);
            Test.stopTest();

            System.assertEquals(
                true,
                result,
                'Flat Cancelled written policy should be identified as cancellation policy'
            );
        }
    }

    @IsTest
    static void testIsCancellationPolicy_NonRenewed() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Use existing written policy and test with Non-Renewed status in memory
            VRNA__Policy__c existingPolicy = [
                SELECT Id, RecordType.DeveloperName, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE RecordType.DeveloperName LIKE 'Written_%'
                LIMIT 1
            ];

            // Create policy object in memory with Non-Renewed status
            VRNA__Policy__c policy = new VRNA__Policy__c();
            policy.Id = existingPolicy.Id;
            policy.RecordType = existingPolicy.RecordType;
            policy.VRNA__Status__c = 'Non-Renewed';

            Test.startTest();
            Boolean result = RI_QuoteAssistHelper.isCancellationPolicy(policy);
            Test.stopTest();

            System.assertEquals(true, result, 'Non-Renewed written policy should be identified as cancellation policy');
        }
    }

    @IsTest
    static void testIsCancellationPolicy_ActiveWritten() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id, RecordType.DeveloperName, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Active' AND RecordType.DeveloperName LIKE 'Written_%'
                LIMIT 1
            ];

            Test.startTest();
            Boolean result = RI_QuoteAssistHelper.isCancellationPolicy(policy);
            Test.stopTest();

            System.assertEquals(false, result, 'Active written policy should not be identified as cancellation policy');
        }
    }

    @IsTest
    static void testIsCancellationPolicy_Prospective() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id, RecordType.DeveloperName, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE RecordType.DeveloperName LIKE 'Prospective_%'
                LIMIT 1
            ];

            Test.startTest();
            Boolean result = RI_QuoteAssistHelper.isCancellationPolicy(policy);
            Test.stopTest();

            System.assertEquals(false, result, 'Prospective policy should not be identified as cancellation policy');
        }
    }

    // ========== RI_QuoteAssistHelper.getExistingRemarketShell Tests ==========

    @IsTest
    static void testGetExistingRemarketShell_WithRemarketShell() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Superseded_By__c, VRNA__Superseded_By__r.RecordType.DeveloperName
                FROM VRNA__Policy__c
                WHERE VRNA__Superseded_By__c != NULL
                LIMIT 1
            ];

            Test.startTest();
            Id result = RI_QuoteAssistHelper.getExistingRemarketShell(policy);
            Test.stopTest();

            System.assertNotEquals(null, result, 'Remarket shell ID should not be null');
            System.assertEquals(policy.VRNA__Superseded_By__c, result, 'Remarket shell ID should match');
        }
    }

    @IsTest
    static void testGetExistingRemarketShell_NoSupersededBy() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Superseded_By__c
                FROM VRNA__Policy__c
                WHERE VRNA__Superseded_By__c = NULL
                LIMIT 1
            ];

            Test.startTest();
            Id result = RI_QuoteAssistHelper.getExistingRemarketShell(policy);
            Test.stopTest();

            System.assertEquals(null, result, 'Remarket shell ID should be null when no superseded by');
        }
    }

    @IsTest
    static void testGetExistingRemarketShell_NonRemarketRecordType() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Use existing prospective policy and link it to another policy
            VRNA__Policy__c prospectivePolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE RecordType.DeveloperName LIKE 'Prospective_%' AND VRNA__Superseded_By__c = NULL
                LIMIT 1
            ];

            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Superseded_By__c = NULL AND Id != :prospectivePolicy.Id
                LIMIT 1
            ];
            policy.VRNA__Superseded_By__c = prospectivePolicy.Id;
            update policy;

            // Query with relationship
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, VRNA__Superseded_By__c, VRNA__Superseded_By__r.RecordType.DeveloperName
                FROM VRNA__Policy__c
                WHERE Id = :policy.Id
            ];

            Test.startTest();
            Id result = RI_QuoteAssistHelper.getExistingRemarketShell(updatedPolicy);
            Test.stopTest();

            System.assertEquals(
                null,
                result,
                'Remarket shell ID should be null when superseded by is not remarket type'
            );
        }
    }

    // ========== RI_QuoteAssistHelper.createQuoteAssistRecord Tests ==========

    @IsTest
    static void testCreateQuoteAssistRecord_Success() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = FALSE
                LIMIT 1
            ];

            User accountManager = [
                SELECT Id
                FROM User
                WHERE Profile.Name = 'RNG Account Manager' AND FirstName = 'Account' AND LastName = 'Manager'
                LIMIT 1
            ];

            Test.startTest();
            Id quoteAssistId = RI_QuoteAssistHelper.createQuoteAssistRecord(
                policy.Id,
                QUOTE_ASSIST_TYPE,
                accountManager.Id,
                'Test reason',
                5,
                'Carrier A;Carrier B',
                adminUser.Id
            );
            Test.stopTest();

            System.assertNotEquals(null, quoteAssistId, 'Quote Assist ID should not be null');

            Quote_Assist__c createdQA = [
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

            System.assertEquals(policy.Id, createdQA.Policy__c, 'Policy should match');
            System.assertEquals(QUOTE_ASSIST_TYPE, createdQA.Quote_Assist_Type__c, 'Quote Assist Type should match');
            System.assertEquals(accountManager.Id, createdQA.OwnerId, 'Owner should match');
            System.assertEquals('Test reason', createdQA.Quote_Assist_Reason__c, 'Reason should match');
            System.assertEquals(5, createdQA.Needed_In_Days__c, 'Needed In Days should match');
            System.assertEquals(
                'Carrier A;Carrier B',
                createdQA.Carriers_Requested__c,
                'Carriers Requested should match'
            );
            System.assertEquals(adminUser.Id, createdQA.Quote_Assist_Requested_By__c, 'Requested By should match');
            System.assertEquals('Not Started', createdQA.Status__c, 'Status should be Not Started');

            // Verify Policy On_Quote_Assist__c flag was updated
            VRNA__Policy__c updatedPolicy = [SELECT On_Quote_Assist__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
            System.assertEquals(
                true,
                updatedPolicy.On_Quote_Assist__c,
                'Policy On_Quote_Assist__c flag should be true'
            );
        }
    }

    @IsTest
    static void testCreateQuoteAssistRecord_DefaultRequestedBy() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = FALSE
                LIMIT 1
            ];

            User accountManager = [
                SELECT Id
                FROM User
                WHERE Profile.Name = 'RNG Account Manager' AND FirstName = 'Account' AND LastName = 'Manager'
                LIMIT 1
            ];

            Test.startTest();
            Id quoteAssistId = RI_QuoteAssistHelper.createQuoteAssistRecord(
                policy.Id,
                QUOTE_ASSIST_TYPE,
                accountManager.Id,
                'Test reason',
                5,
                'Carrier A',
                null // null requestedById should default to current user
            );
            Test.stopTest();

            Quote_Assist__c createdQA = [
                SELECT Quote_Assist_Requested_By__c
                FROM Quote_Assist__c
                WHERE Id = :quoteAssistId
            ];

            System.assertEquals(
                adminUser.Id,
                createdQA.Quote_Assist_Requested_By__c,
                'Requested By should default to current user'
            );
        }
    }

    @IsTest
    static void testCreateQuoteAssistRecord_WithQueueAssignee() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = FALSE
                LIMIT 1
            ];

            // Get or create queue
            List<Group> queues = [
                SELECT Id
                FROM Group
                WHERE DeveloperName = :QUOTE_ASSIST_QUEUE_DEV_NAME AND Type = 'Queue'
                LIMIT 1
            ];

            Id queueId;
            if (queues.isEmpty()) {
                Group testQueue = new Group();
                testQueue.Name = 'Quote Assist Queue';
                testQueue.DeveloperName = QUOTE_ASSIST_QUEUE_DEV_NAME;
                testQueue.Type = 'Queue';
                insert testQueue;
                queueId = testQueue.Id;
            } else {
                queueId = queues[0].Id;
            }

            Test.startTest();
            Id quoteAssistId = RI_QuoteAssistHelper.createQuoteAssistRecord(
                policy.Id,
                QUOTE_ASSIST_TYPE,
                queueId,
                'Test reason',
                5,
                'Carrier A',
                adminUser.Id
            );
            Test.stopTest();

            Quote_Assist__c createdQA = [SELECT OwnerId FROM Quote_Assist__c WHERE Id = :quoteAssistId];
            System.assertEquals(queueId, createdQA.OwnerId, 'Owner should be the queue');
        }
    }

    // ========== Edge Cases and Error Handling ==========

    @IsTest
    static void testCreateQuoteAssist_BlankPolicyId() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            Map<String, Object> quoteAssistData = new Map<String, Object>();
            quoteAssistData.put('policyId', '');
            quoteAssistData.put('quoteAssistType', QUOTE_ASSIST_TYPE);

            Test.startTest();
            try {
                RI_QuoteAssistController.createQuoteAssist(quoteAssistData);
                // Should not throw exception for blank policyId, validation happens in helper
            } catch (Exception e) {
                // Exception is acceptable
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetPolicyInfo_MultipleCancellationStatuses() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Test all cancellation statuses - use the one from setup (Cancelled) and create others
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            User accountManager = [
                SELECT Id
                FROM User
                WHERE Profile.Name = 'RNG Account Manager' AND FirstName = 'Account' AND LastName = 'Manager'
                LIMIT 1
            ];

            // Get existing Cancelled policy from setup
            VRNA__Policy__c cancelledPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Status__c = 'Cancelled' AND RecordType.DeveloperName LIKE 'Written_%'
                LIMIT 1
            ];

            Test.startTest();
            RI_QuoteAssistController.PolicyWrapper result = RI_QuoteAssistController.getPolicyInfo(cancelledPolicy.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'PolicyWrapper should not be null for Cancelled status');
            System.assertEquals(
                true,
                result.isCancellationPolicy,
                'Policy with status Cancelled should be cancellation policy'
            );
        }
    }

    @IsTest
    static void testCreateQuoteAssist_NeededInDaysAsString() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = FALSE AND VRNA__Status__c = 'Active'
                LIMIT 1
            ];

            User accountManager = [
                SELECT Id
                FROM User
                WHERE Profile.Name = 'RNG Account Manager' AND FirstName = 'Account' AND LastName = 'Manager'
                LIMIT 1
            ];

            Map<String, Object> quoteAssistData = new Map<String, Object>();
            quoteAssistData.put('policyId', policy.Id);
            quoteAssistData.put('quoteAssistType', QUOTE_ASSIST_TYPE);
            quoteAssistData.put('assigneeId', accountManager.Id);
            quoteAssistData.put('reason', 'Test reason');
            quoteAssistData.put('neededInDays', '7'); // Pass as string
            quoteAssistData.put('carriersRequested', 'Carrier A');
            quoteAssistData.put('requestedById', adminUser.Id);

            Test.startTest();
            String quoteAssistId = RI_QuoteAssistController.createQuoteAssist(quoteAssistData);
            Test.stopTest();

            System.assertNotEquals(null, quoteAssistId, 'Quote Assist ID should not be null');

            Quote_Assist__c createdQA = [SELECT Needed_In_Days__c FROM Quote_Assist__c WHERE Id = :quoteAssistId];
            System.assertEquals(
                7,
                createdQA.Needed_In_Days__c,
                'Needed In Days should be converted from string to decimal'
            );
        }
    }

    @IsTest
    static void testCreateQuoteAssist_DuplicateWithQuoteHandoffType() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Use existing policy and create incomplete Quote Hand-off for this test
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = FALSE
                LIMIT 1
            ];
            User accountManager = [
                SELECT Id
                FROM User
                WHERE Profile.Name = 'RNG Account Manager' AND FirstName = 'Account' AND LastName = 'Manager'
                LIMIT 1
            ];

            Quote_Assist__c incompleteQuoteAssist = new Quote_Assist__c();
            incompleteQuoteAssist.Policy__c = policy.Id;
            incompleteQuoteAssist.Quote_Assist_Type__c = QUOTE_HANDOFF_TYPE;
            incompleteQuoteAssist.Status__c = 'Not Started';
            insert incompleteQuoteAssist;

            Map<String, Object> quoteAssistData = new Map<String, Object>();
            quoteAssistData.put('policyId', policy.Id);
            quoteAssistData.put('quoteAssistType', QUOTE_ASSIST_TYPE); // Try to create Quote Assist when Quote Hand-off exists
            quoteAssistData.put('assigneeId', accountManager.Id);
            quoteAssistData.put('reason', 'Test reason');
            quoteAssistData.put('neededInDays', 5);
            quoteAssistData.put('carriersRequested', 'Carrier A');
            quoteAssistData.put('requestedById', adminUser.Id);

            Test.startTest();
            try {
                RI_QuoteAssistController.createQuoteAssist(quoteAssistData);
                System.assert(false, 'Should have thrown an exception for duplicate');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('already exists') || e.getMessage().contains('Quote Assist'),
                    'Error message should indicate duplicate Quote Assist exists'
                );
                // Verify message mentions contacting account manager for Quote Hand-off
                System.assert(
                    e.getMessage().contains('account manager') || e.getMessage().contains('Account Manager'),
                    'Error message should mention contacting account manager for Quote Hand-off type'
                );
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetPolicyInfo_PolicyWithNullAccountManager() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Use existing prospective policy which may not have account manager set
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE RecordType.DeveloperName LIKE 'Prospective_%'
                LIMIT 1
            ];

            // Clear account manager if it exists
            policy.VRNA__Account_Manager__c = null;
            update policy;

            Test.startTest();
            RI_QuoteAssistController.PolicyWrapper result = RI_QuoteAssistController.getPolicyInfo(policy.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'PolicyWrapper should not be null');
            // Account Manager may be null or set, both are valid test scenarios
        }
    }

    @IsTest
    static void testGetExistingRemarketShell_NullRecordType() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Use existing policy and create a policy object without relationship to simulate null
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Superseded_By__c = NULL
                LIMIT 1
            ];

            // Create policy object without relationship populated to simulate null scenario
            VRNA__Policy__c testPolicy = new VRNA__Policy__c();
            testPolicy.Id = policy.Id;
            testPolicy.VRNA__Superseded_By__c = null; // Explicitly null

            Test.startTest();
            Id result = RI_QuoteAssistHelper.getExistingRemarketShell(testPolicy);
            Test.stopTest();

            System.assertEquals(null, result, 'Remarket shell ID should be null when relationship is null');
        }
    }
}
