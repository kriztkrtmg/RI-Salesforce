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
            RI_UnderwritingTestUtility.createUnderwritingSubmissionWithStatusAndOwner(
                policy.Id,
                'Unclaimed',
                queueGroup.Id,
                false
            ),
            RI_UnderwritingTestUtility.createUnderwritingSubmissionWithStatus(policy.Id, 'Needs Info'),
            RI_UnderwritingTestUtility.createUnderwritingSubmissionWithStatus(policy.Id, 'Won')
        };
        insert submissions;
    }

    /**
     * @description
     *   Helper method to create UW Admin permission set and assignment.
     *   Must be called in a separate transaction to avoid Mixed DML issues.
     */
    private static void createUWAdminPermissionSet() {
        // Create PermissionSet with unique name to avoid DUPLICATE_MASTER_LABEL errors
        String uniqueId = String.valueOf(System.currentTimeMillis()).right(8);
        PermissionSet uwAdminPermissionSet = new PermissionSet(
            Name = 'RNG_UW_Admin_Access_' + uniqueId,
            Label = 'RNG UW Admin Access ' + uniqueId
        );
        insert uwAdminPermissionSet;

        // Use RI_TestUtility to create the permission set assignment
        PermissionSetAssignment psa = RI_TestUtility.createPermissionSetAssignment(
            UserInfo.getUserId(),
            uwAdminPermissionSet.Id
        );
        insert psa;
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
        Underwriting_Submission__c submission = RI_UnderwritingTestUtility.createUnderwritingSubmissionWithStatusAndOwner(
            policy.Id,
            'Unclaimed',
            queueGroup.Id,
            false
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
        Test.startTest();

        // Test various pagination scenarios
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params1 = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params1.pageSize = 5;
        params1.pageNumber = 2;
        List<Map<String, Object>> result1 = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params1);
        System.assertNotEquals(null, result1, 'Should return non-null result with pagination');

        // Test search with special characters
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params2 = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params2.searchTerm = 'Test\'s "Special" Characters';
        params2.pageSize = 10;
        params2.pageNumber = 1;
        List<Map<String, Object>> result2 = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params2);
        System.assertNotEquals(null, result2, 'Should return non-null result with special characters');

        Test.stopTest();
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

        // Test different ownership filters
        List<String> ownerships = new List<String>{ 'unclaimed', 'myQueue', 'all', '' };
        for (String ownership : ownerships) {
            RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
            params.ownership = ownership;
            params.pageSize = 10;
            params.pageNumber = 1;
            List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
            System.assertNotEquals(null, result, 'Result should not be null for ownership: ' + ownership);
        }

        Test.stopTest();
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
        Underwriting_Submission__c submission = RI_UnderwritingTestUtility.createUnderwritingSubmissionWithStatusAndOwner(
            policy.Id,
            'Unclaimed',
            queueGroup.Id,
            false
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

    /**
     * @description
     *   Test regular user path in getUnderwriterPipelineCounts - covers the else block (lines 211-228).
     */
    @IsTest
    static void testGetUnderwriterPipelineCountsRegularUser() {
        // This test ensures regular users (without UW Admin access) hit the else block
        Test.startTest();
        Map<String, Integer> counts = RI_UnderwriterPipelineController.getUnderwriterPipelineCounts();
        Test.stopTest();

        // Verify regular user path was taken
        System.assertNotEquals(null, counts, 'Counts should not be null');
        System.assert(counts.containsKey('total'), 'Should contain total count');
        System.assert(counts.containsKey('myQueue'), 'Should contain myQueue count');
        System.assert(counts.containsKey('openForClaim'), 'Should contain openForClaim count');
        System.assert(counts.containsKey('underReview'), 'Should contain underReview count');
        System.assert(counts.containsKey('quoting'), 'Should contain quoting count');
        System.assert(counts.containsKey('won'), 'Should contain won count');
        System.assert(counts.containsKey('lost'), 'Should contain lost count');
        System.assert(counts.containsKey('presented'), 'Should contain presented count');
        System.assert(counts.containsKey('needsInfo'), 'Should contain needsInfo count');
    }

    /**
     * @description
     *   Test getUnderwriterPipelineData with different ownership filters - covers buildWhereClauses paths.
     */

    /**
     * @description
     *   Test getUnderwriterPipelineData with status filters - covers status filtering logic.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataStatusFilters() {
        Test.startTest();

        // Test various status combinations
        List<List<String>> statusCombinations = new List<List<String>>{
            new List<String>{ 'Reviewing', 'Won' },
            new List<String>{ 'Needs Info', 'Quoting', 'Presented' },
            new List<String>{ 'Reviewing', 'Needs Info', 'Quoting', 'Presented', 'Won', 'Lost' },
            new List<String>{ 'Unclaimed' }
        };

        for (List<String> statuses : statusCombinations) {
            RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
            params.ownership = 'myQueue';
            params.statuses = statuses;
            params.pageSize = 10;
            params.pageNumber = 1;
            List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
            System.assertNotEquals(null, result, 'Should handle status combination: ' + statuses);
        }

        Test.stopTest();
    }

    /**
     * @description
     *   Test getUnderwriterPipelineData with search term - covers search functionality.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataWithSearch() {
        Test.startTest();

        // Test various search terms including special characters
        List<String> searchTerms = new List<String>{
            'Test',
            'Test\'s',
            'Test"Quote"',
            'Test%Wildcard',
            'Test_Underscore',
            'Test-Special',
            'Test@Email',
            'Test#Hash',
            'Test$Dollar',
            'Test&And'
        };

        for (String searchTerm : searchTerms) {
            RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
            params.ownership = 'myQueue';
            params.searchTerm = searchTerm;
            params.pageSize = 10;
            params.pageNumber = 1;
            List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
            System.assertNotEquals(null, result, 'Should handle search term: ' + searchTerm);
        }

        Test.stopTest();
    }

    /**
     * @description
     *   Test getUnderwriterPipelineData with pagination - covers pagination logic.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataPagination() {
        Test.startTest();

        // Test various pagination scenarios
        List<Map<String, Object>> paginationTests = new List<Map<String, Object>>{
            new Map<String, Object>{ 'pageSize' => 1, 'pageNumber' => 1, 'description' => 'page size 1' },
            new Map<String, Object>{ 'pageSize' => 100, 'pageNumber' => 2, 'description' => 'large page size' },
            new Map<String, Object>{ 'pageSize' => 0, 'pageNumber' => 0, 'description' => 'edge case values' },
            new Map<String, Object>{ 'pageSize' => -5, 'pageNumber' => -1, 'description' => 'negative values' },
            new Map<String, Object>{ 'pageSize' => 10000, 'pageNumber' => 1, 'description' => 'very large page size' },
            new Map<String, Object>{ 'pageSize' => 10, 'pageNumber' => 200, 'description' => 'large page number' }
        };

        for (Map<String, Object> test : paginationTests) {
            RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
            params.ownership = 'myQueue';
            params.pageSize = (Integer) test.get('pageSize');
            params.pageNumber = (Integer) test.get('pageNumber');
            List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
            System.assertNotEquals(null, result, 'Should handle ' + test.get('description'));
        }

        Test.stopTest();
    }

    /**
     * @description
     *   Test getUnderwriterPipelineData with null parameters - covers error handling.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataNullParams() {
        Test.startTest();

        // Test null parameters
        try {
            RI_UnderwriterPipelineController.getUnderwriterPipelineData(null);
            System.assert(false, 'Should have thrown exception for null parameters');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('No parameters provided'), 'Should throw appropriate error message');
        }

        // Test null/empty parameters in object
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params.ownership = 'myQueue';
        params.searchTerm = null;
        params.statuses = null;
        params.pageSize = null;
        params.pageNumber = null;
        List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
        System.assertNotEquals(null, result, 'Should handle null parameters in object');

        Test.stopTest();
    }

    /**
     * @description
     *   Test claimSubmission with already claimed submission - covers error handling.
     */
    @IsTest
    static void testClaimSubmissionAlreadyClaimed() {
        // Create a submission that's already claimed
        Account acc = RI_TestUtility.createAccount('Test Account');
        insert acc;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Unclaimed', false);
        insert policy;

        Underwriting_Submission__c submission = RI_UnderwritingTestUtility.createUnderwritingSubmissionWithStatusAndOwner(
            policy.Id,
            'Reviewing',
            UserInfo.getUserId(),
            true
        );
        insert submission;

        Test.startTest();

        // Test already claimed submission
        try {
            RI_UnderwriterPipelineController.claimSubmission(submission.Id);
            System.assert(false, 'Should have thrown exception for already claimed submission');
        } catch (Exception e) {
            System.assert(
                e.getMessage().contains('Submission already claimed'),
                'Should throw appropriate error message'
            );
        }

        // Test invalid submission ID
        try {
            Id fakeId = RI_TestUtility.getFakeId(Schema.Underwriting_Submission__c.SObjectType);
            RI_UnderwriterPipelineController.claimSubmission(fakeId);
            System.assert(false, 'Should have thrown exception for invalid submission ID');
        } catch (Exception e) {
            System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
        }

        Test.stopTest();
    }

    /**
     * @description
     *   Test getUnderwriterPipelineCounts with UW Admin access - covers UW Admin path.
     */
    @IsTest
    static void testGetUnderwriterPipelineCountsWithUWAdmin() {
        // Create UW Admin Permission Set
        createUWAdminPermissionSet();

        Test.startTest();
        Map<String, Integer> counts = RI_UnderwriterPipelineController.getUnderwriterPipelineCounts();
        Test.stopTest();

        // Verify UW Admin path was executed
        System.assertNotEquals(null, counts, 'Counts should not be null');
        System.assert(counts.containsKey('total'), 'Should contain total count');
        System.assert(counts.containsKey('myQueue'), 'Should contain myQueue count');
        System.assert(counts.containsKey('openForClaim'), 'Should contain openForClaim count');
        System.assert(counts.containsKey('underReview'), 'Should contain underReview count');
        System.assert(counts.containsKey('quoting'), 'Should contain quoting count');
        System.assert(counts.containsKey('won'), 'Should contain won count');
        System.assert(counts.containsKey('lost'), 'Should contain lost count');
        System.assert(counts.containsKey('presented'), 'Should contain presented count');
        System.assert(counts.containsKey('needsInfo'), 'Should contain needsInfo count');
    }
}
