/**
 * @description       : Test class for RI_EmailHistoryService.
 * @author            : Arijeet
 * @group             : Email Management
 * @last modified on  : 06-23-2025
 * @last modified by  : Arijeet
**/
@IsTest
private class RI_EmailHistoryService_TEST {

    /**
     * @description Test data setup method. Creates test users, accounts, policies, contacts,
     *              and email messages to be used by test methods.
     */
    @TestSetup
    static void setupTestData() {
        User testUser = RI_TestUtility.createAdminUser();

        System.runAs(testUser) {
            // Create test account and policy
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            insert testAccount;

            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            insert testPolicy;

            // Create test email messages
            List<EmailMessage> messagesToInsert = new List<EmailMessage>();

            // Email related to Account
            EmailMessage accountEmail = new EmailMessage(
                Subject = 'Account Email 1',
                FromAddress = 'sender@example.com',
                ToAddress = 'recipient@example.com',
                Status = '3', // Sent
                RelatedToId = testAccount.Id,
                MessageDate = System.now().addDays(-1)
            );
            messagesToInsert.add(accountEmail);

            EmailMessage accountEmail2 = new EmailMessage(
                Subject = 'Account Email 2',
                FromAddress = 'sender@example.com',
                ToAddress = 'recipient@example.com',
                Status = '3', // Sent
                RelatedToId = testAccount.Id,
                MessageDate = System.now().addDays(-2)
            );
            messagesToInsert.add(accountEmail2);

            // Email related to Policy
            EmailMessage policyEmail = new EmailMessage(
                Subject = 'Policy Email 1',
                FromAddress = 'sender@example.com',
                ToAddress = 'recipient@example.com',
                Status = '3', // Sent
                RelatedToId = testPolicy.Id,
                MessageDate = System.now().addDays(-3)
            );
            messagesToInsert.add(policyEmail);

            EmailMessage policyEmail2 = new EmailMessage(
                Subject = 'Policy Email 2',
                FromAddress = 'sender@example.com',
                ToAddress = 'recipient@example.com',
                Status = '3', // Sent
                RelatedToId = testPolicy.Id,
                MessageDate = System.now().addDays(-4)
            );
            messagesToInsert.add(policyEmail2);

            EmailMessage policyEmail3 = new EmailMessage(
                Subject = 'Policy Email 3',
                FromAddress = 'sender@example.com',
                ToAddress = 'recipient@example.com',
                Status = '3', // Sent
                RelatedToId = testPolicy.Id,
                MessageDate = System.now().addDays(-5)
            );
            messagesToInsert.add(policyEmail3);

            // Draft email (should not be included)
            EmailMessage draftEmail = new EmailMessage(
                Subject = 'Draft Email',
                FromAddress = 'sender@example.com',
                ToAddress = 'recipient@example.com',
                Status = '0', // Draft
                RelatedToId = testPolicy.Id,
                MessageDate = System.now().addDays(-7)
            );
            messagesToInsert.add(draftEmail);

            insert messagesToInsert;
        }
    }

    /**
     * @description Retrieves the test user created during setup.
     * @return User The test user record.
     */
    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
    }

    /**
     * @description Tests fetching recent emails for a policy record.
     *              Verifies that only sent emails are returned and limited to 5.
     */
    @IsTest
    static void testGetRecentEmailsForRecordPolicy() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<EmailMessage> emails = RI_EmailHistoryService.getRecentEmailsForRecord(testPolicy.Id);
            Test.stopTest();

            // Should return up to 5 sent emails for the policy
            System.assertEquals(3, emails.size(), 'Should return 3 sent emails for the policy.');

            // Verify all returned emails are sent and related to the policy
            for (EmailMessage email : emails) {
                System.assertEquals('3', email.Status, 'Should only return sent emails.');
                System.assertEquals(testPolicy.Id, email.RelatedToId, 'Email should be related to the policy.');
            }

            // Verify emails are ordered by MessageDate descending
            DateTime lastDate = System.now().addYears(1); // Initialize with a future date
            for (EmailMessage email : emails) {
                System.assert(email.MessageDate <= lastDate, 'Emails should be in descending order of message date.');
                lastDate = email.MessageDate;
            }
        }
    }

    /**
     * @description Tests fetching recent emails for an account record.
     */
    @IsTest
    static void testGetRecentEmailsForRecordAccount() {
        User testUser = getTestUser();
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<EmailMessage> emails = RI_EmailHistoryService.getRecentEmailsForRecord(testAccount.Id);
            Test.stopTest();

            // Should return up to 5 sent emails for the account
            System.assertEquals(2, emails.size(), 'Should return 2 sent emails for the account.');

            // Verify all returned emails are sent and related to the account
            for (EmailMessage email : emails) {
                System.assertEquals('3', email.Status, 'Should only return sent emails.');
                System.assertEquals(testAccount.Id, email.RelatedToId, 'Email should be related to the account.');
            }
        }
    }

    /**
     * @description Tests fetching recent emails for an invalid record ID.
     *              Should return empty list.
     */
    @IsTest
    static void testGetRecentEmailsForRecordInvalidId() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            List<EmailMessage> emails = RI_EmailHistoryService.getRecentEmailsForRecord(null);
            Test.stopTest();

            // Should return empty list for null record ID
            System.assertEquals(0, emails.size(), 'Should return empty list for null record ID.');
        }
    }

    /**
     * @description Tests fetching recent emails for a record with no emails.
     */
    @IsTest
    static void testGetRecentEmailsForRecordNoEmails() {
        User testUser = getTestUser();
        // Use a user ID, which won't have related emails
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
        User unrelatedUser = RI_TestUtility.createUser('Test', 'User', profileId);
        unrelatedUser.Id = null;
        insert unrelatedUser;

        System.runAs(testUser) {
            Test.startTest();
            List<EmailMessage> emails = RI_EmailHistoryService.getRecentEmailsForRecord(unrelatedUser.Id);
            Test.stopTest();

            // Should return empty list for record with no emails
            System.assertEquals(0, emails.size(), 'Should return empty list for record with no emails.');
        }
    }

    /**
     * @description Tests that draft emails are not included in results.
     */
    @IsTest
    static void testDraftEmailsNotIncluded() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<EmailMessage> emails = RI_EmailHistoryService.getRecentEmailsForRecord(testPolicy.Id);
            Test.stopTest();

            // Verify no draft emails are included
            for (EmailMessage email : emails) {
                System.assertNotEquals('0', email.Status, 'Should not include draft emails.');
            }
        }
    }

    /**
     * @description Tests that the method respects the limit of 5 emails.
     */
    @IsTest
    static void testEmailLimit() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<EmailMessage> emails = RI_EmailHistoryService.getRecentEmailsForRecord(testPolicy.Id);
            Test.stopTest();

            // Should not exceed 5 emails
            System.assert(emails.size() <= 5, 'Should not return more than 5 emails.');
        }
    }

    /**
     * @description Tests that the method returns cached results when called multiple times.
     */
    @IsTest
    static void testCaching() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();

            // First call
            List<EmailMessage> emails1 = RI_EmailHistoryService.getRecentEmailsForRecord(testPolicy.Id);

            // Second call (should be cached)
            List<EmailMessage> emails2 = RI_EmailHistoryService.getRecentEmailsForRecord(testPolicy.Id);

            Test.stopTest();

            // Both calls should return the same results
            System.assertEquals(emails1.size(), emails2.size(), 'Both calls should return the same number of emails.');

            // Verify the content is the same
            for (Integer i = 0; i < emails1.size(); i++) {
                System.assertEquals(emails1[i].Id, emails2[i].Id, 'Email IDs should match.');
                System.assertEquals(emails1[i].Subject, emails2[i].Subject, 'Email subjects should match.');
            }
        }
    }

    /**
     * @description Tests that emails are properly ordered by MessageDate descending.
     */
    @IsTest
    static void testEmailOrdering() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<EmailMessage> emails = RI_EmailHistoryService.getRecentEmailsForRecord(testPolicy.Id);
            Test.stopTest();

            // Verify emails are ordered by MessageDate descending
            if (emails.size() > 1) {
                for (Integer i = 0; i < emails.size() - 1; i++) {
                    System.assert(emails[i].MessageDate >= emails[i + 1].MessageDate,
                        'Emails should be ordered by MessageDate descending.');
                }
            }
        }
    }
}