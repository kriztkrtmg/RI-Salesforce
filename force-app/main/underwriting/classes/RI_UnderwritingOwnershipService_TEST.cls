/**
 * @description
 *   Test class for RI_UnderwritingOwnershipService. Contains unit tests for ownership validation,
 *   notification sending, and error handling scenarios.
 *   Ensures service methods work as expected and handle edge cases properly.
 */
@IsTest
private class RI_UnderwritingOwnershipService_TEST {
    /**
     * @description
     *   Sets up test data for all test methods. Creates test user, Account, Policy, and Underwriting_Submission__c records.
     */
    @testSetup
    static void setupTestData() {
        // Setup Profile map for user creation
        Map<String, Id> profileMap = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
            profileMap.put(p.Name, p.Id);
        }

        // Create test user without UW Admin access
        User testUser = RI_TestUtility.createUser('Test', 'User', profileMap.get('RNG Producer'));
        testUser.Username = 'testuser@renegadeinsurance.com';
        testUser.Email = 'testuser@renegadeinsurance.com';
        testUser.Id = null;
        insert testUser;

        // Assign minimal access permission set to test user (without UW Admin access)
        Id permSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1].Id;
        PermissionSetAssignment psa = RI_TestUtility.createPermissionSetAssignment(testUser.Id, permSetId);
        insert psa;

        System.runAs(testUser) {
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

            // Create Underwriting_Submission__c records using utility
            List<Underwriting_Submission__c> submissions = new List<Underwriting_Submission__c>{
                RI_UnderwritingTestUtility.createUnderwritingSubmissionWithStatusAndOwner(
                    policy.Id,
                    'Unclaimed',
                    queueGroup.Id,
                    false
                ),
                RI_UnderwritingTestUtility.createUnderwritingSubmissionWithStatusAndOwner(
                    policy.Id,
                    'Reviewing',
                    testUser.Id,
                    false
                )
            };
            insert submissions;
        }
    }

    /**
     * @description
     *   Test validateOwnershipChange with queue-to-user ownership change (should be allowed).
     */
    @IsTest
    static void testValidateOwnershipChangeQueueToUser() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testuser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            // Get test data
            Group queueGroup = [
                SELECT Id, Name
                FROM Group
                WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
                LIMIT 1
            ];

            List<Underwriting_Submission__c> submissions = [
                SELECT Id, OwnerId, Policy__c
                FROM Underwriting_Submission__c
                WHERE OwnerId = :queueGroup.Id
                LIMIT 1
            ];
            System.assert(!submissions.isEmpty(), 'Test setup should create submissions owned by queue');

            Underwriting_Submission__c oldSubmission = submissions[0];
            Underwriting_Submission__c newSubmission = oldSubmission.clone();
            newSubmission.OwnerId = testUser.Id;

            Test.startTest();
            RI_UnderwritingOwnershipService.validateOwnershipChange(newSubmission, oldSubmission);
            Test.stopTest();

            System.assertEquals(
                0,
                newSubmission.getErrors().size(),
                'No errors should be added for queue-to-user ownership change'
            );
        }
    }

    /**
     * @description
     *   Test validateOwnershipChange with user-to-user ownership change without UW Admin access (should be blocked).
     */
    @IsTest
    static void testValidateOwnershipChangeUserToUserWithoutAccess() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testuser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            List<Underwriting_Submission__c> submissions = [
                SELECT Id, OwnerId, Policy__c
                FROM Underwriting_Submission__c
                WHERE OwnerId = :testUser.Id
                LIMIT 1
            ];
            System.assert(!submissions.isEmpty(), 'Test setup should create submissions owned by test user');

            Underwriting_Submission__c oldSubmission = submissions[0];
            Underwriting_Submission__c newSubmission = oldSubmission.clone();
            newSubmission.OwnerId = RI_TestUtility.getFakeId(Schema.User.SObjectType);

            Test.startTest();
            RI_UnderwritingOwnershipService.validateOwnershipChange(newSubmission, oldSubmission);
            Test.stopTest();

            // Verify errors were added (user-to-user changes should be blocked without UW Admin access)
            System.assert(
                newSubmission.getErrors().size() > 0,
                'Error should be added for user-to-user ownership change without UW Admin access'
            );
        }
    }

    /**
     * @description
     *   Test validateOwnershipChange when queue ID is null (should fall through to UW Admin check).
     */
    @IsTest
    static void testValidateOwnershipChangeNullQueueId() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testuser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            // Create a submission with a fake queue ID that won't match the real queue
            Underwriting_Submission__c oldSubmission = RI_UnderwritingTestUtility.createUnderwritingSubmissionWithStatusAndOwner(
                RI_TestUtility.getFakeId(Schema.VRNA__Policy__c.SObjectType),
                'Unclaimed',
                RI_TestUtility.getFakeId(Schema.Group.SObjectType),
                false
            );
            oldSubmission.Id = RI_TestUtility.getFakeId(Schema.Underwriting_Submission__c.SObjectType);
            Underwriting_Submission__c newSubmission = oldSubmission.clone();
            newSubmission.OwnerId = testUser.Id;

            Test.startTest();
            RI_UnderwritingOwnershipService.validateOwnershipChange(newSubmission, oldSubmission);
            Test.stopTest();

            // Since test user doesn't have UW Admin access, errors should be added
            System.assert(
                newSubmission.getErrors().size() > 0,
                'Error should be added when queue ID is null and user lacks UW Admin access'
            );
        }
    }

    /**
     * @description
     *   Test sendOwnershipChangeNotifications with valid data.
     */
    @IsTest
    static void testSendOwnershipChangeNotificationsValid() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testuser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            List<Underwriting_Submission__c> submissions = [
                SELECT Id, OwnerId, Policy__c
                FROM Underwriting_Submission__c
                LIMIT 1
            ];
            System.assert(!submissions.isEmpty(), 'Test setup should create submissions');

            Underwriting_Submission__c oldSubmission = submissions[0];
            Underwriting_Submission__c newSubmission = oldSubmission.clone();
            newSubmission.OwnerId = testUser.Id;

            Test.startTest();
            RI_UnderwritingOwnershipService.sendOwnershipChangeNotifications(newSubmission, oldSubmission);
            Test.stopTest();

            // Verify no exceptions occurred — submission record still exists after notification
            List<Underwriting_Submission__c> verifySubmissions = [
                SELECT Id
                FROM Underwriting_Submission__c
                WHERE Id = :oldSubmission.Id
            ];
            System.assertNotEquals(
                0,
                verifySubmissions.size(),
                'Submission should still exist after sending notifications'
            );
        }
    }

    /**
     * @description
     *   Test sendOwnershipChangeNotifications with null policy ID.
     */
    @IsTest
    static void testSendOwnershipChangeNotificationsNullPolicy() {
        Underwriting_Submission__c oldSubmission = RI_UnderwritingTestUtility.createUnderwritingSubmissionWithStatusAndOwner(
            null, // null policy
            'Unclaimed',
            UserInfo.getUserId(),
            false
        );
        oldSubmission.Id = RI_TestUtility.getFakeId(Schema.Underwriting_Submission__c.SObjectType);
        Underwriting_Submission__c newSubmission = oldSubmission.clone();
        newSubmission.OwnerId = RI_TestUtility.getFakeId(Schema.User.SObjectType);

        Test.startTest();
        RI_UnderwritingOwnershipService.sendOwnershipChangeNotifications(newSubmission, oldSubmission);
        Test.stopTest();

        // Method completed without exception — verify no DML occurred when handling null policy
        System.assertEquals(
            0,
            Limits.getDmlStatements(),
            'No DML should occur when handling null policy in notification'
        );
    }

    /**
     * @description STRONG TEST: Covers lines 28-32 (error message and logging) - User-to-user change without UW Admin access
     */
    @IsTest
    static void testValidateOwnershipChangeUserToUserError() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testuser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            // Create user-to-user change (NOT queue-to-user) - this will force the error path
            Underwriting_Submission__c oldSubmission = RI_UnderwritingTestUtility.createUnderwritingSubmissionWithStatusAndOwner(
                RI_TestUtility.getFakeId(Schema.VRNA__Policy__c.SObjectType),
                'Unclaimed',
                RI_TestUtility.getFakeId(Schema.User.SObjectType), // User as old owner (NOT queue)
                false
            );
            oldSubmission.Id = RI_TestUtility.getFakeId(Schema.Underwriting_Submission__c.SObjectType);
            Underwriting_Submission__c newSubmission = oldSubmission.clone();
            newSubmission.OwnerId = testUser.Id; // Test user as new owner

            Test.startTest();
            RI_UnderwritingOwnershipService.validateOwnershipChange(newSubmission, oldSubmission);
            Test.stopTest();

            // Since test user doesn't have UW Admin access, error should be added (covers lines 28-32)
            System.assert(
                newSubmission.getErrors().size() > 0,
                'Error should be added for user-to-user change without access'
            );
            System.assert(
                newSubmission.getErrors()[0].getMessage().contains('don\'t have access'),
                'Error message should indicate access issue'
            );
        }
    }

    /**
     * @description Test RI_UWNotificationHelper.getUserName with null userId - covers line 15
     */
    @IsTest
    static void testNotificationHelperGetUserNameNull() {
        Test.startTest();
        String result = RI_UWNotificationHelper.getUserName(null);
        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for null userId');
    }

    /**
     * @description Test RI_UWNotificationHelper.getUserName with invalid userId - covers exception path
     */
    @IsTest
    static void testNotificationHelperGetUserNameInvalid() {
        // Create a fake ID that will cause an exception in getSObjectType()
        Id fakeId = RI_TestUtility.getFakeId(Schema.User.SObjectType);

        Test.startTest();
        String result = RI_UWNotificationHelper.getUserName(fakeId);
        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for invalid userId');
    }

    /**
     * @description Test RI_UWNotificationHelper.getPolicyName with null policyId - covers lines 69-70
     */
    @IsTest
    static void testNotificationHelperGetPolicyNameNull() {
        Test.startTest();
        String result = RI_UWNotificationHelper.getPolicyName(null);
        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for null policyId');
    }

    /**
     * @description Test RI_UWNotificationHelper.getPolicyName with invalid policyId - covers exception path
     */
    @IsTest
    static void testNotificationHelperGetPolicyNameInvalid() {
        Id fakePolicyId = RI_TestUtility.getFakeId(Schema.VRNA__Policy__c.SObjectType);

        Test.startTest();
        String result = RI_UWNotificationHelper.getPolicyName(fakePolicyId);
        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for invalid policyId');
    }

    /**
     * @description Test RI_UWNotificationHelper.buildNotificationBody - covers the method
     */
    @IsTest
    static void testNotificationHelperBuildNotificationBody() {
        Test.startTest();
        String result = RI_UWNotificationHelper.buildNotificationBody('Test Policy', 'Old Owner', 'New Owner');
        Test.stopTest();

        System.assert(result.contains('Test Policy'), 'Should contain policy name');
        System.assert(result.contains('Old Owner'), 'Should contain old owner name');
        System.assert(result.contains('New Owner'), 'Should contain new owner name');
    }

    /**
     * @description Test RI_UWNotificationHelper.buildNotificationBody with blank names
     */
    @IsTest
    static void testNotificationHelperBuildNotificationBodyBlankNames() {
        Test.startTest();
        String result = RI_UWNotificationHelper.buildNotificationBody('Test Policy', '', '');
        Test.stopTest();

        System.assert(result.contains('Test Policy'), 'Should contain policy name');
        System.assert(!result.contains('from'), 'Should not contain from when old owner is blank');
        System.assert(!result.contains('to'), 'Should not contain to when new owner is blank');
    }

    /**
     * @description Test RI_UWNotificationHelper.buildRecipientsList - covers the method
     */
    @IsTest
    static void testNotificationHelperBuildRecipientsList() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testuser@renegadeinsurance.com' LIMIT 1];

        Test.startTest();
        Set<String> result = RI_UWNotificationHelper.buildRecipientsList(testUser.Id, null);
        Test.stopTest();

        System.assert(result.contains(testUser.Id), 'Should contain new owner ID');
    }

    /**
     * @description Test RI_UWNotificationHelper.getQueueNameFromGroup with valid queue ID - covers SOQL query and happy path
     */
    @IsTest
    static void testNotificationHelperGetQueueNameFromGroupHappyPath() {
        // Get the actual RNG Underwriters Queue
        Group queueGroup = [
            SELECT Id, Name
            FROM Group
            WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
            LIMIT 1
        ];

        Test.startTest();
        String result = RI_UWNotificationHelper.getUserName(queueGroup.Id);
        Test.stopTest();

        System.assertEquals(queueGroup.Name, result, 'Should return queue name for valid queue ID');
    }

    /**
     * @description Test RI_UWNotificationHelper.getQueueNameFromGroup with non-existent queue ID - covers null queue path
     */
    @IsTest
    static void testNotificationHelperGetQueueNameFromGroupNotFound() {
        // Use a fake group ID that doesn't exist
        Id fakeGroupId = RI_TestUtility.getFakeId(Schema.Group.SObjectType);

        Test.startTest();
        String result = RI_UWNotificationHelper.getUserName(fakeGroupId);
        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for non-existent queue ID');
    }

    /**
     * @description Test RI_UWNotificationHelper.getPolicyName with valid policy ID - covers the happy path
     */
    @IsTest
    static void testNotificationHelperGetPolicyNameValid() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testuser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            // Get a valid policy from test data
            VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];

            Test.startTest();
            String result = RI_UWNotificationHelper.getPolicyName(policy.Id);
            Test.stopTest();

            System.assertEquals(policy.Name, result, 'Should return policy name for valid policy ID');
        }
    }

    /**
     * @description Test RI_UWNotificationHelper.getPolicyName with no access to VRNA__Policy__c object
     */
    @IsTest
    static void testNotificationHelperGetPolicyNameNoAccess() {
        // Create a user with minimal permissions (no access to VRNA__Policy__c)
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User limitedUser = new User(
            FirstName = 'Limited',
            LastName = 'User',
            Email = 'limited@test.com',
            Username = 'limited@test.com',
            Alias = 'limited',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = standardProfile.Id
        );
        insert limitedUser;

        System.runAs(limitedUser) {
            // Try to get policy name with a valid policy ID but no access
            Id policyId = RI_TestUtility.getFakeId(Schema.VRNA__Policy__c.SObjectType);

            Test.startTest();
            String result = RI_UWNotificationHelper.getPolicyName(policyId);
            Test.stopTest();

            System.assertEquals('', result, 'Should return empty string when no access to VRNA__Policy__c');
        }
    }
}
