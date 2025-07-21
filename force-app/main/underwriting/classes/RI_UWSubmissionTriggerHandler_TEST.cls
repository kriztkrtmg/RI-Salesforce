/**
 * @description       : Test class for RI_UnderwritingSubmissionTriggerHandler
 * @author            : Arijeet
 * @group             : Underwriting Submission
 * @last modified on  : 07-11-2025
 * @last modified by  : Arijeet
 **/
@isTest
private class RI_UWSubmissionTriggerHandler_TEST {
    /**
     * @description Setup users for testing
     */
    @testSetup
    static void setupUsers() {
        // Get RNG Producer Profile
        Profile rngProfile = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1];

        List<User> users = new List<User>();
        // Create Submitter (submission creator)
        User submitter = RI_TestUtility.createUser('User', 'One', rngProfile.Id);
        submitter.Username = 'test.user.one@yopmail.com';
        submitter.Email = 'test.user.one@yopmail.com';
        submitter.id = null;
        users.add(submitter);

        // Create Underwriter (submission updater)
        User underwriter = RI_TestUtility.createUser('User', 'Two', rngProfile.Id);
        underwriter.Username = 'test.user.two@yopmail.com';
        underwriter.Email = 'test.user.two@yopmail.com';
        underwriter.id = null;
        users.add(underwriter);
        insert users;

        // Assign minimal access permission set to access Risk_Profile__c
        Id minimalPermSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1]
        .Id;
        insert new PermissionSetAssignment(AssigneeId = submitter.Id, PermissionSetId = minimalPermSetId);
        insert new PermissionSetAssignment(AssigneeId = underwriter.Id, PermissionSetId = minimalPermSetId);

        Id uwQueuePermSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Underwriter_Queue' LIMIT 1].Id;
        insert new PermissionSetAssignment(AssigneeId = underwriter.Id, PermissionSetId = uwQueuePermSetId);

        // The submitter creates the account, policy and submission
        System.runAs(submitter) {
            // Create accounts
            List<Account> accounts = new List<Account>();
            Account account1 = RI_TestUtility.createAccount('Account for Submission note and notification');
            account1.VRNA__Email__c = 'account.1@yopmail.com';
            account1.Phone = '9998881111';
            account1.Agency__c = 'Renegade Insurance LLC';
            account1.Branch__c = 'Platform';
            account1.id = null;
            accounts.add(account1);
            Account account2 = RI_TestUtility.createAccount('Account for Submission status events');
            account2.VRNA__Email__c = 'account.2@yopmail.com';
            account2.Phone = '9998881111';
            account2.Agency__c = 'Renegade Insurance LLC';
            account2.Branch__c = 'Platform';
            account2.id = null;
            accounts.add(account2);
            insert accounts;

            // Create a Policies
            List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
            VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(account1.Id, null, false);
            policy1.id = null;
            policy1.VRNA__Agency__c = 'Renegade Insurance LLC';
            policy1.VRNA__Branch__c = 'Platform';
            policies.add(policy1);
            VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(account2.Id, null, false);
            policy2.id = null;
            policy2.VRNA__Agency__c = 'Renegade Insurance LLC';
            policy2.VRNA__Branch__c = 'Platform';
            policies.add(policy2);
            insert policies;

            // Creates a submissions
            List<Underwriting_Submission__c> submissions = new List<Underwriting_Submission__c>();
            Underwriting_Submission__c submission1 = new Underwriting_Submission__c(
                Policy__c = policy1.Id,
                Status__c = 'Submitted',
                Submitted_By__c = submitter.Id,
                OwnerId = underwriter.Id
            );
            submissions.add(submission1);
            Underwriting_Submission__c submission2 = new Underwriting_Submission__c(
                Policy__c = policy2.Id,
                Status__c = 'Submitted',
                Submitted_By__c = submitter.Id,
                OwnerId = underwriter.Id
            );
            submissions.add(submission2);
            insert submissions;
        }
    }

    /**
     * @description Test note and notification on submission update
     */
    @isTest
    static void testNotesOnSubmissionUpdate() {
        User submitter = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        User underwriter = [SELECT Id FROM User WHERE Username = 'test.user.two@yopmail.com' LIMIT 1];

        // The underwriter updates the submission
        System.runAs(underwriter) {
            Underwriting_Submission__c submissionToUpdate = [
                SELECT Id
                FROM Underwriting_Submission__c
                WHERE Policy__r.VRNA__Account__r.Name = 'Account for Submission note and notification'
            ];
            Test.startTest();
            submissionToUpdate.OwnerId = underwriter.Id;
            submissionToUpdate.Status__c = 'Needs Info';
            submissionToUpdate.Required_Information__c = 'Please provide additional docs.';
            submissionToUpdate.Claimed__c = true;
            update submissionToUpdate;
            Test.stopTest();
            // Assert a note was created on the submission and viewable by the underwriter
            List<RI_Notes__c> notes = [
                SELECT Id, Underwriting_Submission__c, Content__c
                FROM RI_Notes__c
                WHERE
                    Underwriting_Submission__r.Policy__r.VRNA__Account__r.Name = 'Account for Submission note and notification'
                    AND Name = 'Sent to Submitter - Needs Info'
            ];
            System.assertEquals(1, notes.size(), 'A note should be created on the submission');
            System.assertEquals('Please provide additional docs.', notes[0].Content__c, 'Note content should match');

            // Check that status date was updated (now happens in before trigger)
            List<Underwriting_Submission__c> submissions = [
                SELECT Id, Status__c, Rejected_Missing_Information_At__c
                FROM Underwriting_Submission__c
                WHERE Policy__r.VRNA__Account__r.Name = 'Account for Submission note and notification'
            ];
            System.assertEquals('Needs Info', submissions[0].Status__c, 'Status should be Needs Info');
            System.assertNotEquals(
                null,
                submissions[0].Rejected_Missing_Information_At__c,
                'Rejected_Missing_Information_At__c should be updated'
            );
        }
        System.runAs(submitter) {
            // Assert a note was created on the policy and viewable by the submitter
            List<RI_Notes__c> notes = [
                SELECT Id, Policy__c, Content__c, Name
                FROM RI_Notes__c
                WHERE
                    Policy__r.VRNA__Account__r.Name = 'Account for Submission note and notification'
                    AND Name = 'Underwriting Submission Update - Needs Info'
            ];
            System.assertEquals(1, notes.size(), 'A note should be created on the policy');
            System.assertEquals('Please provide additional docs.', notes[0].Content__c, 'Note content should match');
        }
    }

    /**
     * @description Test accepted status date update
     */
    @isTest
    static void testAcceptedStatusDateUpdate() {
        User underwriter = [SELECT Id FROM User WHERE Username = 'test.user.two@yopmail.com' LIMIT 1];
        System.runAs(underwriter) {
            // Create a new submission for this test to avoid conflicts
            Underwriting_Submission__c createdSubmission = [
                SELECT Id, Status__c, Accepted_At__c
                FROM Underwriting_Submission__c
                WHERE Policy__r.VRNA__Account__r.Name = 'Account for Submission Status Events'
                LIMIT 1
            ];

            System.assertEquals(null, createdSubmission.Accepted_At__c, 'Accepted_At__c should be null');
            Test.startTest();
            createdSubmission.Status__c = 'Accepted';
            createdSubmission.Claimed__c = true;
            update createdSubmission;
            Test.stopTest();
            Underwriting_Submission__c updatedSubmission = [
                SELECT Id, Status__c, Accepted_At__c
                FROM Underwriting_Submission__c
                WHERE Id = :createdSubmission.Id
            ];
            System.assertEquals('Accepted', updatedSubmission.Status__c, 'Status should be Accepted');
            System.assertNotEquals(null, updatedSubmission.Accepted_At__c, 'Accepted_At__c should be updated');
            System.assertEquals(
                System.today(),
                updatedSubmission.Accepted_At__c.date(),
                'Accepted_At__c should be today'
            );
        }
    }

    /**
     * @description Test reviewing status date update
     */
    @isTest
    static void testReviewingStatusDateUpdate() {
        User underwriter = [SELECT Id FROM User WHERE Username = 'test.user.two@yopmail.com' LIMIT 1];
        System.runAs(underwriter) {
            Underwriting_Submission__c createdSubmission = [
                SELECT Id, Status__c, In_Progress_At__c
                FROM Underwriting_Submission__c
                WHERE Policy__r.VRNA__Account__r.Name = 'Account for Submission Status Events'
                LIMIT 1
            ];
            System.assertEquals(null, createdSubmission.In_Progress_At__c, 'In_Progress_At__c should be null');
            Test.startTest();
            createdSubmission.Status__c = 'Reviewing';
            createdSubmission.Claimed__c = true;
            update createdSubmission;
            Test.stopTest();
            Underwriting_Submission__c updatedSubmission = [
                SELECT Id, Status__c, In_Progress_At__c
                FROM Underwriting_Submission__c
                WHERE Id = :createdSubmission.Id
            ];
            System.assertEquals('Reviewing', updatedSubmission.Status__c, 'Status should be Reviewing');
            System.assertNotEquals(null, updatedSubmission.In_Progress_At__c, 'In_Progress_At__c should be updated');
            System.assertEquals(
                System.today(),
                updatedSubmission.In_Progress_At__c.date(),
                'In_Progress_At__c should be today'
            );
        }
    }

    /**
     * @description Test needs info status date update
     */
    @isTest
    static void testNeedsInfoStatusDateUpdate() {
        User underwriter = [SELECT Id FROM User WHERE Username = 'test.user.two@yopmail.com' LIMIT 1];
        System.runAs(underwriter) {
            Underwriting_Submission__c createdSubmission = [
                SELECT Id, Status__c, Rejected_Missing_Information_At__c
                FROM Underwriting_Submission__c
                WHERE Policy__r.VRNA__Account__r.Name = 'Account for Submission Status Events'
                LIMIT 1
            ];
            System.assertEquals(
                null,
                createdSubmission.Rejected_Missing_Information_At__c,
                'Rejected_Missing_Information_At__c should be null'
            );
            Test.startTest();
            createdSubmission.Status__c = 'Needs Info';
            createdSubmission.Claimed__c = true;
            update createdSubmission;
            Test.stopTest();
            Underwriting_Submission__c updatedSubmission = [
                SELECT Id, Status__c, Rejected_Missing_Information_At__c
                FROM Underwriting_Submission__c
                WHERE Id = :createdSubmission.Id
            ];
            System.assertEquals('Needs Info', updatedSubmission.Status__c, 'Status should be Needs Info');
            System.assertNotEquals(
                null,
                updatedSubmission.Rejected_Missing_Information_At__c,
                'Rejected_Missing_Information_At__c should be updated'
            );
            System.assertEquals(
                System.today(),
                updatedSubmission.Rejected_Missing_Information_At__c.date(),
                'Rejected_Missing_Information_At__c should be today'
            );
        }
    }

    /**
     * @description Test quoting status date update
     */
    @isTest
    static void testQuotingStatusDateUpdate() {
        User underwriter = [SELECT Id FROM User WHERE Username = 'test.user.two@yopmail.com' LIMIT 1];
        System.runAs(underwriter) {
            Underwriting_Submission__c createdSubmission = [
                SELECT Id, Status__c, Quoting_At__c
                FROM Underwriting_Submission__c
                WHERE Policy__r.VRNA__Account__r.Name = 'Account for Submission Status Events'
                LIMIT 1
            ];
            System.assertEquals(null, createdSubmission.Quoting_At__c, 'Quoting_At__c should be null');
            Test.startTest();
            createdSubmission.Status__c = 'Quoting';
            createdSubmission.Claimed__c = true;
            update createdSubmission;
            Test.stopTest();
            Underwriting_Submission__c updatedSubmission = [
                SELECT Id, Status__c, Quoting_At__c
                FROM Underwriting_Submission__c
                WHERE Id = :createdSubmission.Id
            ];
            System.assertEquals('Quoting', updatedSubmission.Status__c, 'Status should be Quoting');
            System.assertNotEquals(null, updatedSubmission.Quoting_At__c, 'Quoting_At__c should be updated');
            System.assertEquals(
                System.today(),
                updatedSubmission.Quoting_At__c.date(),
                'Quoting_At__c should be today'
            );
        }
    }

    /**
     * @description Test quotes received status date update
     */
    @isTest
    static void testQuotesReceivedStatusDateUpdate() {
        User underwriter = [SELECT Id FROM User WHERE Username = 'test.user.two@yopmail.com' LIMIT 1];
        System.runAs(underwriter) {
            Underwriting_Submission__c createdSubmission = [
                SELECT Id, Status__c, Quote_Received_At__c
                FROM Underwriting_Submission__c
                WHERE Policy__r.VRNA__Account__r.Name = 'Account for Submission Status Events'
                LIMIT 1
            ];
            System.assertEquals(null, createdSubmission.Quote_Received_At__c, 'Quote_Received_At__c should be null');
            Test.startTest();
            createdSubmission.Status__c = 'Quotes Received';
            createdSubmission.Quote_added_to_Policy__c = true;
            createdSubmission.Claimed__c = true;
            update createdSubmission;
            Test.stopTest();
            Underwriting_Submission__c updatedSubmission = [
                SELECT Id, Status__c, Quote_Received_At__c
                FROM Underwriting_Submission__c
                WHERE Id = :createdSubmission.Id
            ];
            System.assertEquals('Quotes Received', updatedSubmission.Status__c, 'Status should be Quotes Received');
            System.assertNotEquals(
                null,
                updatedSubmission.Quote_Received_At__c,
                'Quote_Received_At__c should be updated'
            );
            System.assertEquals(
                System.today(),
                updatedSubmission.Quote_Received_At__c.date(),
                'Quote_Received_At__c should be today'
            );
        }
    }

    /**
     * @description Test closed status date update
     */
    @isTest
    static void testClosedStatusDateUpdate() {
        User underwriter = [SELECT Id FROM User WHERE Username = 'test.user.two@yopmail.com' LIMIT 1];
        System.runAs(underwriter) {
            Underwriting_Submission__c createdSubmission = [
                SELECT Id, Status__c, Closed_At__c
                FROM Underwriting_Submission__c
                WHERE Policy__r.VRNA__Account__r.Name = 'Account for Submission Status Events'
                LIMIT 1
            ];
            System.assertEquals(null, createdSubmission.Closed_At__c, 'Closed_At__c should be null');
            Test.startTest();
            createdSubmission.Status__c = 'Closed';
            createdSubmission.Claimed__c = true;
            update createdSubmission;
            Test.stopTest();
            Underwriting_Submission__c updatedSubmission = [
                SELECT Id, Status__c, Closed_At__c
                FROM Underwriting_Submission__c
                WHERE Id = :createdSubmission.Id
            ];
            System.assertEquals('Closed', updatedSubmission.Status__c, 'Status should be Closed');
            System.assertNotEquals(null, updatedSubmission.Closed_At__c, 'Closed_At__c should be updated');
            System.assertEquals(System.today(), updatedSubmission.Closed_At__c.date(), 'Closed_At__c should be today');
        }
    }

    /**
     * @description Test rejected no quote status date update
     */
    @isTest
    static void testRejectedNoQuoteStatusDateUpdate() {
        User underwriter = [SELECT Id FROM User WHERE Username = 'test.user.two@yopmail.com' LIMIT 1];
        System.runAs(underwriter) {
            Underwriting_Submission__c createdSubmission = [
                SELECT Id, Status__c, Rejected_No_Quote_At__c
                FROM Underwriting_Submission__c
                WHERE Policy__r.VRNA__Account__r.Name = 'Account for Submission Status Events'
                LIMIT 1
            ];
            System.assertEquals(
                null,
                createdSubmission.Rejected_No_Quote_At__c,
                'Rejected_No_Quote_At__c should be null'
            );
            Test.startTest();
            createdSubmission.Status__c = 'Closed - No Quotes';
            createdSubmission.Claimed__c = true;
            update createdSubmission;
            Test.stopTest();
            Underwriting_Submission__c updatedSubmission = [
                SELECT Id, Status__c, Rejected_No_Quote_At__c
                FROM Underwriting_Submission__c
                WHERE Id = :createdSubmission.Id
            ];
            System.assertEquals(
                'Closed - No Quotes',
                updatedSubmission.Status__c,
                'Status should be Closed - No Quotes'
            );
            System.assertNotEquals(
                null,
                updatedSubmission.Rejected_No_Quote_At__c,
                'Rejected_No_Quote_At__c should be updated'
            );
            System.assertEquals(
                System.today(),
                updatedSubmission.Rejected_No_Quote_At__c.date(),
                'Rejected_No_Quote_At__c should be today'
            );
        }
    }
}
