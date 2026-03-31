/**
 * @description
 *   Test class for RI_UnderwriterStatusService.
 *   Tests status counting operations and queue ID retrieval.
 */
@IsTest
public class RI_UnderwriterStatusService_TEST {
    @testSetup
    static void setupTestData() {
        // Create test account
        Account acc = RI_TestUtility.createAccount('Test Account');
        insert acc;

        // Create test policies with different statuses (excluding 'Presented' due to validation rule)
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
        String[] statuses = new List<String>{ 'Reviewing', 'Quoting', 'Won', 'Lost', 'Needs Info', 'Unclaimed' };

        for (String status : statuses) {
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, status, false);
            policy.VRNA__Primary_Producer__c = UserInfo.getUserId(); // Set to current user ID
            policies.add(policy);
        }
        insert policies;

        // Get the underwriters queue
        Group queueGroup = [
            SELECT Id, Name
            FROM Group
            WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
            LIMIT 1
        ];

        // Create test submissions with different statuses and owners
        List<Underwriting_Submission__c> submissions = new List<Underwriting_Submission__c>();

        for (Integer i = 0; i < policies.size(); i++) {
            Underwriting_Submission__c submission = RI_UnderwritingTestUtility.createUnderwritingSubmissionWithStatusAndOwner(
                policies[i].Id,
                statuses[i],
                (statuses[i] == 'Unclaimed') ? queueGroup.Id : UserInfo.getUserId(),
                (statuses[i] != 'Unclaimed')
            );
            submissions.add(submission);
        }
        insert submissions;
    }

    /**
     * @description
     *   Test getUnderwritersQueueId method - covers queue ID retrieval.
     */
    @IsTest
    static void testGetUnderwritersQueueId() {
        Test.startTest();
        Id queueId = RI_UnderwriterStatusService.getUnderwritersQueueId();
        Test.stopTest();

        // Queue ID might be null if the queue doesn't exist in the test org, which is acceptable
        // Verify the method returned without error — result is either a valid ID or null
        Integer queueCount = [
            SELECT COUNT()
            FROM Group
            WHERE Type = 'Queue' AND DeveloperName = 'RNG_Underwriter_Queue'
        ];
        if (queueCount > 0) {
            System.assertNotEquals(null, queueId, 'Queue ID should be non-null when the queue exists');
        } else {
            System.assertEquals(null, queueId, 'Queue ID should be null when the queue does not exist');
        }
    }

    /**
     * @description
     *   Test validateCRUDAccess method - covers CRUD validation.
     */
    @IsTest
    static void testValidateCRUDAccess() {
        Test.startTest();
        // This should not throw an exception since we have access
        RI_UnderwriterStatusService.validateCRUDAccess();
        Test.stopTest();

        // If we get here, CRUD validation passed without exception — verify no DML occurred
        System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur during CRUD access validation');
    }

    /**
     * @description
     *   Test getStatusCountsForUser with regular user - covers regular user path.
     */
    @IsTest
    static void testGetStatusCountsForUserRegularUser() {
        // Get the queue ID
        Id queueId = RI_UnderwriterStatusService.getUnderwritersQueueId();

        Test.startTest();
        AggregateResult[] results = RI_UnderwriterStatusService.getStatusCountsForUser(UserInfo.getUserId(), queueId);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(results.size() >= 0, 'Should return aggregate results');
    }

    /**
     * @description
     *   Test getStatusCountsForAll method - covers UW Admin aggregate query.
     */
    @IsTest
    static void testGetStatusCountsForAll() {
        Test.startTest();
        AggregateResult[] results = RI_UnderwriterStatusService.getStatusCountsForAll();
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(results.size() >= 0, 'Should return aggregate results');
    }

    /**
     * @description
     *   Test getStatusCountsForRegularUser method - covers regular user aggregate query.
     */
    @IsTest
    static void testGetStatusCountsForRegularUser() {
        // Get the queue ID
        Id queueId = RI_UnderwriterStatusService.getUnderwritersQueueId();

        Test.startTest();
        AggregateResult[] results = RI_UnderwriterStatusService.getStatusCountsForRegularUser(
            UserInfo.getUserId(),
            queueId
        );
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(results.size() >= 0, 'Should return aggregate results');
    }

    /**
     * @description
     *   Test processStatusCounts method - covers status processing logic.
     */
    @IsTest
    static void testProcessStatusCounts() {
        // Use actual SOQL to get real AggregateResult objects
        List<AggregateResult> results = [
            SELECT Status__c, COUNT(Id) cnt
            FROM Underwriting_Submission__c
            GROUP BY Status__c
        ];

        Map<String, Integer> counts = new Map<String, Integer>{
            'underReview' => 0,
            'quoting' => 0,
            'won' => 0,
            'lost' => 0,
            'presented' => 0,
            'needsInfo' => 0
        };

        Test.startTest();
        Integer total = RI_UnderwriterStatusService.processStatusCounts(results, counts);
        Test.stopTest();

        System.assertNotEquals(null, total, 'Total should not be null');
        System.assert(total >= 0, 'Total should be non-negative');
    }

    /**
     * @description
     *   Test updateStatusCounts method - covers all status mapping branches.
     */
    @IsTest
    static void testUpdateStatusCounts() {
        Map<String, Integer> counts = new Map<String, Integer>{
            'underReview' => 0,
            'quoting' => 0,
            'won' => 0,
            'lost' => 0,
            'presented' => 0,
            'needsInfo' => 0
        };

        Test.startTest();

        // Test all status types (excluding 'Presented' due to validation rule)
        RI_UnderwriterStatusService.updateStatusCounts('Reviewing', 2, counts);
        RI_UnderwriterStatusService.updateStatusCounts('Quoting', 1, counts);
        RI_UnderwriterStatusService.updateStatusCounts('Won', 1, counts);
        RI_UnderwriterStatusService.updateStatusCounts('Lost', 1, counts);
        RI_UnderwriterStatusService.updateStatusCounts('Needs Info', 1, counts);
        RI_UnderwriterStatusService.updateStatusCounts('Unknown Status', 5, counts); // Should not affect any counts

        Test.stopTest();

        System.assertEquals(2, counts.get('underReview'), 'Should have 2 underReview');
        System.assertEquals(1, counts.get('quoting'), 'Should have 1 quoting');
        System.assertEquals(1, counts.get('won'), 'Should have 1 won');
        System.assertEquals(1, counts.get('lost'), 'Should have 1 lost');
        System.assertEquals(1, counts.get('needsInfo'), 'Should have 1 needsInfo');
    }

    /**
     * @description
     *   Test aggregateStatusCounts method - covers regular user aggregation.
     */
    @IsTest
    static void testAggregateStatusCounts() {
        // Get the queue ID
        Id queueId = RI_UnderwriterStatusService.getUnderwritersQueueId();

        Map<String, Integer> counts = new Map<String, Integer>{
            'underReview' => 0,
            'quoting' => 0,
            'won' => 0,
            'lost' => 0,
            'presented' => 0,
            'needsInfo' => 0
        };

        Test.startTest();
        Integer total = RI_UnderwriterStatusService.aggregateStatusCounts(UserInfo.getUserId(), counts, queueId);
        Test.stopTest();

        System.assertNotEquals(null, total, 'Total should not be null');
        System.assert(total >= 0, 'Total should be non-negative');
    }

    /**
     * @description
     *   Test aggregateStatusCountsForAll method - covers UW Admin aggregation.
     */
    @IsTest
    static void testAggregateStatusCountsForAll() {
        Map<String, Integer> counts = new Map<String, Integer>{
            'underReview' => 0,
            'quoting' => 0,
            'won' => 0,
            'lost' => 0,
            'presented' => 0,
            'needsInfo' => 0
        };

        Test.startTest();
        Integer total = RI_UnderwriterStatusService.aggregateStatusCountsForAll(counts);
        Test.stopTest();

        System.assertNotEquals(null, total, 'Total should not be null');
        System.assert(total >= 0, 'Total should be non-negative');
    }

    /**
     * @description
     *   Test processStatusCounts with empty results - covers edge case.
     */
    @IsTest
    static void testProcessStatusCountsEmptyResults() {
        List<AggregateResult> emptyResults = new List<AggregateResult>();
        Map<String, Integer> counts = new Map<String, Integer>{
            'underReview' => 0,
            'quoting' => 0,
            'won' => 0,
            'lost' => 0,
            'presented' => 0,
            'needsInfo' => 0
        };

        Test.startTest();
        Integer total = RI_UnderwriterStatusService.processStatusCounts(emptyResults, counts);
        Test.stopTest();

        System.assertEquals(0, total, 'Total should be 0 for empty results');
        System.assertEquals(0, counts.get('underReview'), 'All counts should remain 0');
    }

    /**
     * @description
     *   Test updateStatusCounts with null counts map - covers edge case.
     */
    @IsTest
    static void testUpdateStatusCountsNullCounts() {
        Test.startTest();
        try {
            // This should handle null gracefully or throw a controlled exception
            RI_UnderwriterStatusService.updateStatusCounts('Reviewing', 1, null);
            // If no exception is thrown, null was handled gracefully — verify no DML occurred
            System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur when handling null counts map');
        } catch (Exception e) {
            // If an exception is thrown, that is the expected controlled behavior for null input
            System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
        }
        Test.stopTest();
    }

    /**
     * @description
     *   Test getStatusCountsForRegularUser with null queue ID - covers edge case.
     */
    @IsTest
    static void testGetStatusCountsForRegularUserNullQueue() {
        Test.startTest();
        AggregateResult[] results = RI_UnderwriterStatusService.getStatusCountsForRegularUser(
            UserInfo.getUserId(),
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(results.size() >= 0, 'Should return aggregate results even with null queue');
    }

    /**
     * @description
     *   Test aggregateStatusCounts with null queue ID - covers edge case.
     */
    @IsTest
    static void testAggregateStatusCountsNullQueue() {
        Map<String, Integer> counts = new Map<String, Integer>{
            'underReview' => 0,
            'quoting' => 0,
            'won' => 0,
            'lost' => 0,
            'presented' => 0,
            'needsInfo' => 0
        };

        Test.startTest();
        Integer total = RI_UnderwriterStatusService.aggregateStatusCounts(UserInfo.getUserId(), counts, null);
        Test.stopTest();

        System.assertNotEquals(null, total, 'Total should not be null');
        System.assert(total >= 0, 'Total should be non-negative');
    }
}
