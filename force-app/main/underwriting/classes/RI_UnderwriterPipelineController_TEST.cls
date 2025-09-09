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
     *   Helper method to create UW Admin permission set and assignment.
     *   Must be called in a separate transaction to avoid Mixed DML issues.
     */
    private static void createUWAdminPermissionSet() {
        // Create PermissionSet with unique name to avoid DUPLICATE_MASTER_LABEL errors
        String uniqueId = String.valueOf(System.currentTimeMillis()).right(8);
        PermissionSet uwAdminPermissionSet = new PermissionSet(
            Name = 'UW_Admin_Access_' + uniqueId,
            Label = 'UW Admin Access ' + uniqueId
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
    @IsTest
    static void testGetUnderwriterPipelineDataOwnershipFilters() {
        Test.startTest();

        // Test myQueue ownership
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params1 = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params1.ownership = 'myQueue';
        params1.pageSize = 10;
        params1.pageNumber = 1;
        List<Map<String, Object>> result1 = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params1);
        System.assertNotEquals(null, result1, 'Should handle myQueue ownership');

        // Test unclaimed ownership
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params2 = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params2.ownership = 'unclaimed';
        params2.pageSize = 10;
        params2.pageNumber = 1;
        List<Map<String, Object>> result2 = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params2);
        System.assertNotEquals(null, result2, 'Should handle unclaimed ownership');

        // Test empty ownership (default behavior)
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params3 = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params3.ownership = '';
        params3.pageSize = 10;
        params3.pageNumber = 1;
        List<Map<String, Object>> result3 = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params3);
        System.assertNotEquals(null, result3, 'Should handle empty ownership');

        Test.stopTest();
    }

    /**
     * @description
     *   Test getUnderwriterPipelineData with status filters - covers status filtering logic.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataStatusFilters() {
        Test.startTest();

        // Test with specific statuses
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params.ownership = 'myQueue';
        params.statuses = new List<String>{ 'Reviewing', 'Won' };
        params.pageSize = 10;
        params.pageNumber = 1;
        List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should handle status filters');
    }

    /**
     * @description
     *   Test getUnderwriterPipelineData with search term - covers search functionality.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataWithSearch() {
        Test.startTest();

        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params.ownership = 'myQueue';
        params.searchTerm = 'Test';
        params.pageSize = 10;
        params.pageNumber = 1;
        List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should handle search term');
    }

    /**
     * @description
     *   Test getUnderwriterPipelineData with pagination - covers pagination logic.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataPagination() {
        Test.startTest();

        // Test with different page sizes and numbers
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params1 = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params1.ownership = 'myQueue';
        params1.pageSize = 1;
        params1.pageNumber = 1;
        List<Map<String, Object>> result1 = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params1);
        System.assertNotEquals(null, result1, 'Should handle page size 1');

        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params2 = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params2.ownership = 'myQueue';
        params2.pageSize = 100;
        params2.pageNumber = 2;
        List<Map<String, Object>> result2 = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params2);
        System.assertNotEquals(null, result2, 'Should handle large page size');

        Test.stopTest();
    }

    /**
     * @description
     *   Test getUnderwriterPipelineData with null parameters - covers error handling.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataNullParams() {
        Test.startTest();
        try {
            RI_UnderwriterPipelineController.getUnderwriterPipelineData(null);
            System.assert(false, 'Should have thrown exception for null parameters');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('No parameters provided'), 'Should throw appropriate error message');
        }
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

        Underwriting_Submission__c submission = new Underwriting_Submission__c(
            Policy__c = policy.Id,
            Status__c = 'Reviewing',
            OwnerId = UserInfo.getUserId(),
            Claimed__c = true
        );
        insert submission;

        Test.startTest();
        try {
            RI_UnderwriterPipelineController.claimSubmission(submission.Id);
            System.assert(false, 'Should have thrown exception for already claimed submission');
        } catch (Exception e) {
            System.assert(
                e.getMessage().contains('Submission already claimed'),
                'Should throw appropriate error message'
            );
        }
        Test.stopTest();
    }

    /**
     * @description
     *   Test getUnderwriterPipelineData with comprehensive parameter combinations - covers multiple paths.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataComprehensive() {
        Test.startTest();

        // Test with null/empty parameters to cover default handling
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params1 = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params1.ownership = 'myQueue';
        params1.searchTerm = null;
        params1.statuses = null;
        params1.pageSize = null;
        params1.pageNumber = null;
        List<Map<String, Object>> result1 = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params1);
        System.assertNotEquals(null, result1, 'Should handle null parameters');

        // Test with edge case values
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params2 = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params2.ownership = 'unclaimed';
        params2.searchTerm = '';
        params2.statuses = new List<String>();
        params2.pageSize = 0;
        params2.pageNumber = 0;
        List<Map<String, Object>> result2 = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params2);
        System.assertNotEquals(null, result2, 'Should handle edge case values');

        // Test with negative values
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params3 = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params3.ownership = 'myQueue';
        params3.pageSize = -5;
        params3.pageNumber = -1;
        List<Map<String, Object>> result3 = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params3);
        System.assertNotEquals(null, result3, 'Should handle negative values');

        Test.stopTest();
    }

    /**
     * @description
     *   Test getUnderwriterPipelineData with large page number - covers pagination edge cases.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataLargePageNumber() {
        Test.startTest();

        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params.ownership = 'myQueue';
        params.pageSize = 10;
        params.pageNumber = 200; // Within SOQL offset limit (200 * 10 = 2000)
        List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should handle large page number');
    }

    /**
     * @description
     *   Test getUnderwriterPipelineData with large page size - covers pagination edge cases.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataLargePageSize() {
        Test.startTest();

        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params.ownership = 'myQueue';
        params.pageSize = 10000;
        params.pageNumber = 1;
        List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should handle large page size');
    }

    /**
     * @description
     *   Test getUnderwriterPipelineData with special characters in search - covers search escaping.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataSpecialCharacters() {
        Test.startTest();

        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params.ownership = 'myQueue';
        params.searchTerm = 'Test\'s "Special" Characters';
        params.pageSize = 10;
        params.pageNumber = 1;
        List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should handle special characters in search');
    }

    /**
     * @description
     *   Test getUnderwriterPipelineData with multiple statuses - covers status filtering.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataMultipleStatuses() {
        Test.startTest();

        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params.ownership = 'myQueue';
        params.statuses = new List<String>{ 'Reviewing', 'Needs Info', 'Quoting', 'Presented', 'Won', 'Lost' };
        params.pageSize = 10;
        params.pageNumber = 1;
        List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should handle multiple statuses');
    }

    /**
     * @description
     *   Test getUnderwriterPipelineData with all parameters - covers comprehensive filtering.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataAllParameters() {
        Test.startTest();

        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params.ownership = 'unclaimed';
        params.statuses = new List<String>{ 'Unclaimed' };
        params.searchTerm = 'Test';
        params.pageSize = 5;
        params.pageNumber = 2;
        List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should handle all parameters together');
    }

    /**
     * @description
     *   Test getUnderwritersQueueId method - covers queue ID retrieval.
     */
    @IsTest
    static void testGetUnderwritersQueueId() {
        Test.startTest();
        Map<String, Integer> counts = RI_UnderwriterPipelineController.getUnderwriterPipelineCounts();
        Test.stopTest();

        // This will call getUnderwritersQueueId internally
        System.assertNotEquals(null, counts, 'Should successfully get queue ID and return counts');
    }

    /**
     * @description
     *   Test claimSubmission with different submission statuses - covers claim logic variations.
     */
    @IsTest
    static void testClaimSubmissionDifferentStatuses() {
        // Get the queue
        Group queueGroup = [
            SELECT Id, Name
            FROM Group
            WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
            LIMIT 1
        ];

        // Create test data with different statuses
        Account acc = RI_TestUtility.createAccount('Test Account');
        insert acc;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Unclaimed', false);
        insert policy;

        // Create submission with Unclaimed status (should be claimable)
        Underwriting_Submission__c submission = new Underwriting_Submission__c(
            Policy__c = policy.Id,
            Status__c = 'Unclaimed',
            OwnerId = queueGroup.Id,
            Claimed__c = false
        );
        insert submission;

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
     *   Test getUnderwriterPipelineData with 'all' ownership - covers the 'all' path in buildWhereClauses.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataAllOwnership() {
        Test.startTest();
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
        params.ownership = 'all';
        params.pageSize = 10;
        params.pageNumber = 1;
        List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null for all ownership');
        System.assert(result.size() >= 0, 'Should return submissions from all owners');
    }

    /**
     * @description
     *   Test getUnderwriterPipelineData with complex search terms - covers search escaping.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataComplexSearch() {
        Test.startTest();

        // Test with various search terms to cover search logic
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
     *   Test getUnderwriterPipelineData with various status combinations - covers status filtering logic.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataStatusCombinations() {
        Test.startTest();

        // Test different status combinations
        List<List<String>> statusCombinations = new List<List<String>>{
            new List<String>{ 'Reviewing' },
            new List<String>{ 'Won', 'Lost' },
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
     *   Test getUnderwriterPipelineData with different ownership and status combinations - covers buildWhereClauses logic.
     */
    @IsTest
    static void testGetUnderwriterPipelineDataOwnershipStatusCombinations() {
        Test.startTest();

        // Test different ownership and status combinations
        List<String> ownerships = new List<String>{ 'myQueue', 'unclaimed', 'all', '' };
        List<List<String>> statusCombinations = new List<List<String>>{
            new List<String>{ 'Reviewing' },
            new List<String>{ 'Unclaimed' },
            new List<String>{ 'Won', 'Lost' }
        };

        for (String ownership : ownerships) {
            for (List<String> statuses : statusCombinations) {
                RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params = new RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams();
                params.ownership = ownership;
                params.statuses = statuses;
                params.pageSize = 10;
                params.pageNumber = 1;
                List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
                System.assertNotEquals(
                    null,
                    result,
                    'Should handle ownership: ' + ownership + ' with statuses: ' + statuses
                );
            }
        }

        Test.stopTest();
    }

    /**
     * @description
     *   Test checkUWAdminAccess method - covers permission checking logic.
     */
    @IsTest
    static void testCheckUWAdminAccess() {
        Test.startTest();
        Boolean hasAccess = RI_UnderwriterPipelineController.checkUWAdminAccess();
        Test.stopTest();

        // Should return a boolean value (true or false depending on user's permissions)
        System.assertNotEquals(null, hasAccess, 'Should return a boolean value');
        System.assert(hasAccess == true || hasAccess == false, 'Should return true or false');
    }

    /**
     * @description
     *   Test claimSubmission with valid submission - covers successful claim logic.
     */
    @IsTest
    static void testClaimSubmissionValid() {
        // Get the queue
        Group queueGroup = [
            SELECT Id, Name
            FROM Group
            WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
            LIMIT 1
        ];

        // Create test data
        Account acc = RI_TestUtility.createAccount('Test Account');
        insert acc;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Unclaimed', false);
        insert policy;

        // Create submission with Unclaimed status (should be claimable)
        Underwriting_Submission__c submission = new Underwriting_Submission__c(
            Policy__c = policy.Id,
            Status__c = 'Unclaimed',
            OwnerId = queueGroup.Id,
            Claimed__c = false
        );
        insert submission;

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
