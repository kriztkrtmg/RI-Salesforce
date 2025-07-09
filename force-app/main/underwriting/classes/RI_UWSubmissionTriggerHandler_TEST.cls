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
         User user1 = RI_TestUtility.createUser('User', 'One', rngProfile.Id);
         user1.Username = 'test.user.one@yopmail.com';
         user1.Email = 'test.user.one@yopmail.com';
         user1.id = null;
         users.add(user1);

         // Create User 2 (submission updater)
         User user2 = RI_TestUtility.createUser('User', 'Two', rngProfile.Id);
         user2.Username = 'test.user.two@yopmail.com';
         user2.Email = 'test.user.two@yopmail.com';
         user2.id = null;
         users.add(user2);
         insert users;

         // Assign minimal access permission set to access Risk_Profile__c
         Id minimalPermSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1].Id;
         insert new PermissionSetAssignment(AssigneeId = user1.Id, PermissionSetId = minimalPermSetId);
         insert new PermissionSetAssignment(AssigneeId = user2.Id, PermissionSetId = minimalPermSetId);

         Id uwQueuePermSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Underwriter_Queue' LIMIT 1].Id;
         insert new PermissionSetAssignment(AssigneeId = user2.Id, PermissionSetId = uwQueuePermSetId);
    }

    /**
     * @description Test note and notification on submission update
     */
    @isTest
    static void testNoteAndNotificationOnSubmissionUpdate() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        User user2 = [SELECT Id FROM User WHERE Username = 'test.user.two@yopmail.com' LIMIT 1];

        // The submitter creates the account, policy and submission
        System.runAs(user1) {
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
                Submitted_By__c = user1.Id,
                OwnerId = user2.Id
            );
            insert submission;
        }

        // The underwriter updates the submission
        System.runAs(user2) {
            Underwriting_Submission__c submissionToUpdate = [
                SELECT
                Id
                FROM Underwriting_Submission__c
                WHERE Policy__r.VRNA__Account__r.Name = 'Account for Submission note and notification'
            ];
            Test.startTest();
            submissionToUpdate.OwnerId = user2.Id;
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
                AND Name = 'Submission Update - Needs Info'
            ];
            System.assertEquals(1, notes.size(), 'A note should be created on the submission');
            System.assertEquals('Please provide additional docs.', notes[0].Content__c, 'Note content should match');
        }
        System.runAs(user1) {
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
}