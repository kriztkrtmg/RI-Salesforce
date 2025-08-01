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
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Submitted', false);
        insert policy;
        // Create Underwriting_Submission__c records
        List<Underwriting_Submission__c> submissions = new List<Underwriting_Submission__c>{
            new Underwriting_Submission__c(
                Policy__c = policy.Id,
                Status__c = 'Submitted',
                OwnerId = null
            ),
            new Underwriting_Submission__c(
                Policy__c = policy.Id,
                Status__c = 'Needs Info'
            ),
            new Underwriting_Submission__c(
                Policy__c = policy.Id,
                Status__c = 'Closed'
            )
        };
        insert submissions;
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
        params.statuses = new List<String>{'Submitted', 'Needs Info'};
        List<Map<String, Object>> result = RI_UnderwriterPipelineController.getUnderwriterPipelineData(params);
        Test.stopTest();
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Should return at least one record');
    }

    /**
     * @description
     *   Tests the getUnderwriterPipelineCounts method to ensure it returns a non-null map containing the 'total' key.
     */
    @IsTest
    static void testGetUnderwriterPipelineCounts() {
        Test.startTest();
        Map<String, Integer> counts = RI_UnderwriterPipelineController.getUnderwriterPipelineCounts();
        Test.stopTest();
        System.assertNotEquals(null, counts, 'Counts should not be null');
        System.assert(counts.containsKey('total'), 'Counts should contain total');
    }

    /**
     * @description
     *   Tests the claimSubmission method to ensure an unclaimed submission can be claimed successfully.
     */
    @IsTest
    static void testClaimSubmission() {
        // Get an unclaimed submission
        List<Underwriting_Submission__c> unclaimedSubs = [SELECT Id, OwnerId FROM Underwriting_Submission__c WHERE OwnerId = null LIMIT 1];
        System.assert(!unclaimedSubs.isEmpty(), 'Test setup should create unclaimed submissions');
        Underwriting_Submission__c submission = unclaimedSubs[0];
        
        Test.startTest();
        RI_UnderwriterPipelineController.claimSubmission(submission.Id);
        Test.stopTest();
        
        Underwriting_Submission__c updated = [SELECT OwnerId FROM Underwriting_Submission__c WHERE Id = :submission.Id];
        System.assertNotEquals(null, updated.OwnerId, 'Submission should be claimed');
    }

    /**
     * @description
     *   Tests the claimSubmission method to ensure an exception is thrown when attempting to claim an already claimed submission.
     */
    @IsTest
    static void testClaimSubmissionAlreadyClaimed() {
        // Get a claimed submission or claim one
        Underwriting_Submission__c submission = [SELECT Id FROM Underwriting_Submission__c LIMIT 1];
        submission.OwnerId = UserInfo.getUserId();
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
} 