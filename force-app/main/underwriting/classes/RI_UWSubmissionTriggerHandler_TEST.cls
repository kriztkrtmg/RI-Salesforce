/**
 * @description       : Test class for RI_UnderwritingSubmissionTriggerHandler
 * @author            : Arijeet
 * @group             : Underwriting Submission
 * @last modified on  : 07-09-2025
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
         // Create User 1 (submission creator)
         User submitter = RI_TestUtility.createUser('User', 'One', rngProfile.Id);
         submitter.Username = 'test.user.one@yopmail.com';
         submitter.Email = 'test.user.one@yopmail.com';
         submitter.id = null;
         users.add(submitter);

         // Create User 2 (submission updater)
         User underwriter = RI_TestUtility.createUser('User', 'Two', rngProfile.Id);
         underwriter.Username = 'test.user.two@yopmail.com';
         underwriter.Email = 'test.user.two@yopmail.com';
         underwriter.id = null;
         users.add(underwriter);
         insert users;

         // Assign minimal access permission set to access Risk_Profile__c
         Id minimalPermSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1].Id;
         insert new PermissionSetAssignment(AssigneeId = submitter.Id, PermissionSetId = minimalPermSetId);
         insert new PermissionSetAssignment(AssigneeId = underwriter.Id, PermissionSetId = minimalPermSetId);

         Id uwQueuePermSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Underwriter_Queue' LIMIT 1].Id;
         insert new PermissionSetAssignment(AssigneeId = underwriter.Id, PermissionSetId = uwQueuePermSetId);

         // The submitter creates the account, policy and submission
        System.runAs(submitter) {
            // Create an account
            Account account = RI_TestUtility.createAccount('Account for Submission note and notification');
            account.VRNA__Email__c = 'account.a@yopmail.com';
            account.Phone = '9998881111';
            account.Agency__c = 'Renegade Insurance LLC';
            account.Branch__c = 'Platform';
            account.id = null;
            insert account;
            // Create a Policy
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
            policy.id = null;
            policy.VRNA__Agency__c = 'Renegade Insurance LLC';
            policy.VRNA__Branch__c = 'Platform';
            insert policy;

            // Creates a submission
            Underwriting_Submission__c submission = new Underwriting_Submission__c(
                Policy__c = policy.Id,
                Status__c = 'Submitted',
                Submitted_By__c = submitter.Id,
                OwnerId = underwriter.Id
            );
            insert submission;
        }
    }

    /**
     * @description Test note and notification on submission update
     */
    @isTest
    static void testNoteAndNotificationOnSubmissionUpdate() {
        User submitter = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        User underwriter = [SELECT Id FROM User WHERE Username = 'test.user.two@yopmail.com' LIMIT 1];

        // The underwriter updates the submission
        System.runAs(underwriter) {
            Underwriting_Submission__c submissionToUpdate = [
                SELECT
                Id
                FROM Underwriting_Submission__c
                WHERE Policy__r.VRNA__Account__r.Name = 'Account for Submission note and notification'
            ];
            Test.startTest();
            submissionToUpdate.OwnerId = underwriter.Id;
            submissionToUpdate.Status__c = 'Needs Info';
            submissionToUpdate.Required_Information__c = 'Please provide additional docs.';
            update submissionToUpdate;
            Test.stopTest();
            // Assert a note was created on the submission and viewable by the underwriter
            List<RI_Notes__c> notes = [
                SELECT
                Id, Underwriting_Submission__c, Content__c
                FROM RI_Notes__c
                WHERE Underwriting_Submission__r.Policy__r.VRNA__Account__r.Name = 'Account for Submission note and notification'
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
            System.assertNotEquals(null, submissions[0].Rejected_Missing_Information_At__c, 'Rejected_Missing_Information_At__c should be updated');
        }
        System.runAs(submitter) {
            // Assert a note was created on the policy and viewable by the submitter
            List<RI_Notes__c> notes = [
                SELECT Id, Policy__c, Content__c, Name
                FROM RI_Notes__c
                WHERE Policy__r.VRNA__Account__r.Name = 'Account for Submission note and notification'
                AND Name = 'Underwriting Submission Update - Needs Info'
            ];
            System.assertEquals(1, notes.size(), 'A note should be created on the policy');
            System.assertEquals('Please provide additional docs.', notes[0].Content__c, 'Note content should match');
        }
    }

    /**
     * @description Test that status dates are updated asynchronously
     */
    @isTest
    static void testStatusDateUpdate() {
        User underwriter = [SELECT Id FROM User WHERE Username = 'test.user.two@yopmail.com' LIMIT 1];

        // The underwriter updates the submission
        System.runAs(underwriter) {
            Underwriting_Submission__c submissionToUpdate = [
                SELECT Id
                FROM Underwriting_Submission__c
                WHERE Policy__r.VRNA__Account__r.Name = 'Account for Submission note and notification'
            ];

            Test.startTest();
            submissionToUpdate.Status__c = 'Reviewing';
            update submissionToUpdate;
            Test.stopTest();

            List<Underwriting_Submission__c> submissions = [
                SELECT Id, Status__c, In_Progress_At__c
                FROM Underwriting_Submission__c
                WHERE Policy__r.VRNA__Account__r.Name = 'Account for Submission note and notification'
            ];

            System.assertEquals('Reviewing', submissions[0].Status__c, 'Status should be Reviewing');
            System.assertNotEquals(null, submissions[0].In_Progress_At__c, 'In_Progress_At__c should be updated');
        }
    }
}