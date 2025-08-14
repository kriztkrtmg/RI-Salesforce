/**
 * @description
 *   Test class for RI_UnderwriterPipelineController. Contains unit tests for pipeline data retrieval,
 *   counts, and claim submission logic for Underwriting_Submission__c records.
 *   Ensures controller methods work as expected and handle edge cases.
 */
@IsTest
private class RI_UnderwriterPipelineController_TEST {
    /**
     * @description
     *   Sets up test data for all test methods. Creates an Account, Policy, and several Underwriting_Submission__c records.
     */
    @testSetup
    static void setupTestData() {
        // Create Account and Policy
        Account acc = RI_TestUtility.createAccount('Test Account');
        insert acc;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Unclaimed', false);
        insert policy;

        // Get the RNG Underwriters Queue
        Group queueGroup = [
            SELECT Id, Name
            FROM Group
            WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
            LIMIT 1
        ];

        // Create Underwriting_Submission__c records
        List<Underwriting_Submission__c> submissions = new List<Underwriting_Submission__c>{
            new Underwriting_Submission__c(
                Policy__c = policy.Id,
                Status__c = 'Unclaimed',
                OwnerId = queueGroup.Id,
                Claimed__c = false
            ),
            new Underwriting_Submission__c(Policy__c = policy.Id, Status__c = 'Needs Info'),
            new Underwriting_Submission__c(Policy__c = policy.Id, Status__c = 'Won')
        };
        insert submissions;
    }

    /**
     * @description
     *   Test that manually creates a submission owned by the queue to test claim logic.
     */
    @IsTest
    static void testClaimSubmissionManual() {
        // Get the queue
        Group queueGroup = [
            SELECT Id, Name
            FROM Group
            WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
            LIMIT 1
        ];

        // Create test data manually
        Account acc = RI_TestUtility.createAccount('Test Account');
        insert acc;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Unclaimed', false);
        insert policy;

        // Create submission owned by queue
        Underwriting_Submission__c submission = new Underwriting_Submission__c(
            Policy__c = policy.Id,
            Status__c = 'Unclaimed',
            OwnerId = queueGroup.Id,
            Claimed__c = false
        );
        insert submission;

        // Verify the submission is owned by the queue
        System.assertEquals(queueGroup.Id, submission.OwnerId, 'Submission should be owned by queue');

        Test.startTest();
        RI_UnderwriterPipelineController.claimSubmission(submission.Id);
        Test.stopTest();

        Underwriting_Submission__c updated = [
            SELECT OwnerId, Claimed__c
            FROM Underwriting_Submission__c
            WHERE Id = :submission.Id
        ];
        System.assertEquals(UserInfo.getUserId(), updated.OwnerId, 'Submission should be claimed by current user');
        System.assertEquals(true, updated.Claimed__c, 'Submission should be marked as claimed');
    }

    @IsTest
    static void testGetUnderwriterPipelineDataWithPagination() {
        // Test pagination
        Test.startTest();
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params.pageSize = 5;
        params.pageNumber = 2;
        List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return non-null result with pagination');
    }

    @IsTest
    static void testGetUnderwriterPipelineDataWithSpecialCharactersInSearch() {
        // Test search with special characters
        Test.startTest();
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params.searchTerm = 'Test\'s "Special" Characters';
        params.pageSize = 10;
        params.pageNumber = 1;
        List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return non-null result with special characters');
    }

    /**
     * @description
     *   Tests the getUnderwriterPipelineData method to ensure it returns non-null results and at least one record.
     */
    @IsTest
    static void testGetUnderwriterPipelineData() {
        Test.startTest();
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params.searchTerm = 'Test';
        params.statuses = new List<String>{ 'Unclaimed', 'Needs Info' };
        params.pageSize = 10;
        params.pageNumber = 1;
        List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
        Test.stopTest();
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Should return at least one record');
    }

    /**
     * @description
     *   Tests the getUnderwriterPipelineData method with ownership filter.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataWithOwnership() {
        Test.startTest();
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params.ownership = 'unclaimed';
        params.pageSize = 10;
        params.pageNumber = 1;
        List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
        Test.stopTest();
        System.assertNotEquals(null, result, 'Result should not be null');
    }

    /**
     * @description
     *   Tests the getUnderwriterPipelineData method with null parameters.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataWithNullParams() {
        Boolean exceptionThrown = false;
        try {
            Test.startTest();
            RI_UnderwriterPipelineController.getUnderwriterPipelineData(null);
            Test.stopTest();
        } catch (Exception e) {
            exceptionThrown = true;
        }
        System.assert(exceptionThrown, 'Exception should be thrown for null parameters');
    }

    /**
     * @description
     *   Tests the getUnderwriterPipelineCounts method to ensure it returns a non-null map containing the expected keys.
     */
    @IsTest
    static void testGetUnderwriterPipelineCounts() {
        Test.startTest();
        Map<String, Integer> counts = RI_UnderwriterPipelineController.getUnderwriterPipelineCounts();
        Test.stopTest();
        System.assertNotEquals(null, counts, 'Counts should not be null');
        System.assert(counts.containsKey('total'), 'Counts should contain total');
        System.assert(counts.containsKey('openForClaim'), 'Counts should contain openForClaim');
        System.assert(counts.containsKey('myQueue'), 'Counts should contain myQueue');
        System.assert(counts.containsKey('underReview'), 'Counts should contain underReview');
        System.assert(counts.containsKey('quoting'), 'Counts should contain quoting');
        System.assert(counts.containsKey('won'), 'Counts should contain won');
        System.assert(counts.containsKey('lost'), 'Counts should contain lost');
        System.assert(counts.containsKey('presented'), 'Counts should contain presented');
        System.assert(counts.containsKey('needsInfo'), 'Counts should contain needsInfo');
    }

    /**
     * @description
     *   Tests the claimSubmission method to ensure an unclaimed submission can be claimed successfully.
     */
    @IsTest
    static void testClaimSubmission() {
        // Get the queue
        Group queueGroup = [
            SELECT Id, Name
            FROM Group
            WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
            LIMIT 1
        ];

        // Get an unclaimed submission owned by RNG Underwriters Queue
        List<Underwriting_Submission__c> unclaimedSubs = [
            SELECT Id, OwnerId, Claimed__c
            FROM Underwriting_Submission__c
            WHERE OwnerId = :queueGroup.Id
            LIMIT 1
        ];
        System.assert(!unclaimedSubs.isEmpty(), 'Test setup should create submissions owned by RNG Underwriters Queue');
        Underwriting_Submission__c submission = unclaimedSubs[0];

        // Verify the submission is owned by the queue before claiming
        System.assertEquals(queueGroup.Id, submission.OwnerId, 'Submission should be owned by RNG Underwriters Queue');

        Test.startTest();
        RI_UnderwriterPipelineController.claimSubmission(submission.Id);
        Test.stopTest();

        Underwriting_Submission__c updated = [
            SELECT OwnerId, Claimed__c
            FROM Underwriting_Submission__c
            WHERE Id = :submission.Id
        ];
        System.assertEquals(UserInfo.getUserId(), updated.OwnerId, 'Submission should be claimed by current user');
        System.assertEquals(true, updated.Claimed__c, 'Submission should be marked as claimed');
    }

    /**
     * @description
     *   Tests the claimSubmission method to ensure an exception is thrown when attempting to claim an already claimed submission.
     */
    @IsTest
    static void testClaimSubmissionAlreadyClaimed() {
        // Get a submission and claim it first
        Underwriting_Submission__c submission = [SELECT Id, OwnerId FROM Underwriting_Submission__c LIMIT 1];
        submission.OwnerId = UserInfo.getUserId();
        submission.Claimed__c = true; // Set claimed to true to avoid validation rule
        update submission;

        Boolean exceptionThrown = false;
        try {
            Test.startTest();
            RI_UnderwriterPipelineController.claimSubmission(submission.Id);
            Test.stopTest();
        } catch (Exception e) {
            exceptionThrown = true;
        }
        System.assert(exceptionThrown, 'Exception should be thrown for already claimed submission');
    }

    /**
     * @description
     *   Tests the claimSubmission method with invalid submission ID.
     */
    @IsTest
    static void testClaimSubmissionInvalidId() {
        Boolean exceptionThrown = false;
        try {
            Id fakeId = RI_TestUtility.getFakeId(Schema.Underwriting_Submission__c.SObjectType);
            Test.startTest();
            RI_UnderwriterPipelineController.claimSubmission(fakeId);
            Test.stopTest();
        } catch (Exception e) {
            exceptionThrown = true;
        }
        System.assert(exceptionThrown, 'Exception should be thrown for invalid submission ID');
    }

    /**
     * @description
     *   Test that claiming a submission changes status from Unclaimed to Reviewing.
     */
    @IsTest
    static void testClaimSubmissionStatusChange() {
        // Get the queue
        Group queueGroup = [
            SELECT Id, Name
            FROM Group
            WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
            LIMIT 1
        ];

        // Create test data manually
        Account acc = RI_TestUtility.createAccount('Test Account');
        insert acc;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Unclaimed', false);
        insert policy;

        // Create submission owned by queue with Unclaimed status
        Underwriting_Submission__c submission = new Underwriting_Submission__c(
            Policy__c = policy.Id,
            Status__c = 'Unclaimed',
            OwnerId = queueGroup.Id,
            Claimed__c = false
        );
        insert submission;

        // Verify the submission is owned by the queue and has Unclaimed status
        System.assertEquals(queueGroup.Id, submission.OwnerId, 'Submission should be owned by queue');
        System.assertEquals('Unclaimed', submission.Status__c, 'Submission should have Unclaimed status');

        Test.startTest();
        RI_UnderwriterPipelineController.claimSubmission(submission.Id);
        Test.stopTest();

        Underwriting_Submission__c updated = [
            SELECT OwnerId, Claimed__c, Status__c
            FROM Underwriting_Submission__c
            WHERE Id = :submission.Id
        ];
        System.assertEquals(UserInfo.getUserId(), updated.OwnerId, 'Submission should be claimed by current user');
        System.assertEquals(true, updated.Claimed__c, 'Submission should be marked as claimed');
        System.assertEquals('Reviewing', updated.Status__c, 'Status should be changed to Reviewing');
    }
}
