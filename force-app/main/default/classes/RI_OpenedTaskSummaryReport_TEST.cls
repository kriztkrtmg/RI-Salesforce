@isTest
private class RI_OpenedTaskSummaryReport_TEST {
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'Veruna Power User'].Id;

    @testSetup
    static void setupTestData() {
        // Create Profile

        // Create two test users
        User userA = RI_TestUtility.createUser('Test', 'UserA', profileId);
        userA.Username = 'test.user.a@yopmail.com';
        userA.Email = 'test.user.a@yopmail.com';
        userA.VRNA__Producer__c = True;
        userA.VRNA__Account_Manager__c = True;
        userA.Id = null;

        User userB = RI_TestUtility.createUser('Test', 'UserB', profileId);
        userB.Username = 'test.user.b@yopmail.com';
        userB.Email = 'test.user.b@yopmail.com';
        userB.VRNA__Producer__c = True;
        userB.VRNA__Account_Manager__c = True;
        userB.Id = null;

        // Insert Users
        insert userA;
        insert userB;

        // Create Account
        Account testAccount = new Account(
            Name = 'Test Renegade Insurance Account',
            VRNA__Email__c = 'test@yopmail.com',
            Phone = '7853778796'
        );
        insert testAccount;

        // Create Policy
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy.VRNA__Account_Manager__c = userA.Id;
        policy.VRNA__Primary_Producer__c = userA.Id;
        insert policy;

        // Create Tasks
        Task task1 = RI_TestUtility.createTask(policy.Id);
        task1.Subject = 'Audit Request Task';
        task1.OwnerId = userA.Id;
        task1.Status = 'Not Started';
        task1.WhatId = policy.id;
        insert task1;

        Task task2 = RI_TestUtility.createTask(policy.Id);
        task2.Subject = 'Action Required: Failed Policy Audit';
        task2.OwnerId = userA.Id;
        task2.Status = 'Not Started';
        task2.WhatId = policy.id;
        insert task2;

        Task task3 = RI_TestUtility.createTask(policy.Id);
        task3.Subject = 'Audit Requirement Task';
        task3.OwnerId = userB.Id;
        task3.Status = 'In Progress';
        task3.WhatId = policy.id;
        insert task3;
    }

    @IsTest
    static void testBatchExecution() {
        // Test.startTest();

        // Start the batch process
        RI_OpenedTaskSummaryReport.sendWeeklyReminder();

        // Test.stopTest();

        // Assert that the email messages were sent
        List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
        System.assertEquals(1, Limits.getEmailInvocations(), 'Emails should be sent');
    }
}
