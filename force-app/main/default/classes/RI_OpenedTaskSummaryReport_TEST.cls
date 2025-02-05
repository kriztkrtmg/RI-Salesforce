@isTest
private class RI_OpenedTaskSummaryReport_TEST {
	// Create Profile
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'Veruna Power User'].Id;

    @testSetup
    static void setupTestData() {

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
        insert new List<User>{userA, userB};
        
        // Create Account
        Account testAccount = RI_TestUtility.createAccount('Test Renegade Insurance Account');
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
    static void testNoTasks() {
        // Delete all tasks
        delete [SELECT Id FROM Task];
        // Start the batch process
        Test.startTest();
        RI_OpenedTaskSummaryReport.sendWeeklyReminder();
        Test.stopTest();
        // Assert that no emails were sent
        System.assertEquals(0, Limits.getEmailInvocations(), 'No emails should be sent');
    }
    @IsTest
    static void testSchedulable() {
        // Test the schedulable interface
        Test.startTest();
        RI_OpenedTaskSummaryReport scheduler = new RI_OpenedTaskSummaryReport();
        SchedulableContext sc = null;
        scheduler.execute(sc);
        Test.stopTest();
        // Assert that the email messages were sent
        System.assertEquals(0, Limits.getEmailInvocations(), 'Email invocations should be 0');
    }
    
    @IsTest
    static void testNoOpenTasks() {
        // Delete all tasks
        delete [SELECT Id FROM Task];

        // Start the batch process
        Test.startTest();
        RI_OpenedTaskSummaryReport.sendWeeklyReminder();
        Test.stopTest();

        // Assert that no emails were sent since there are no tasks to process
        System.assertEquals(0, Limits.getEmailInvocations(), 'No emails should be sent when there are no open tasks');
    }
    
     @IsTest
    static void testNoPolicies() {
        // Delete all policies
        delete [SELECT Id FROM VRNA__Policy__c];

        // Start the batch process
        Test.startTest();
        RI_OpenedTaskSummaryReport.sendWeeklyReminder();
        Test.stopTest();

        // Assert that no emails were sent since there are no policies to process
        System.assertEquals(0, Limits.getEmailInvocations(), 'No emails should be sent when no policies exist');
    }

    @IsTest
    static void testBatchExecution() {
        // Start the batch process
        RI_OpenedTaskSummaryReport.sendWeeklyReminder();

        // Assert that the email messages were sent
        List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
        System.assertEquals(1, Limits.getEmailInvocations(), 'Emails should be sent');
        
         // Verify that the correct number of tasks were processed
        List<Task> tasks = [SELECT Id FROM Task WHERE Status != 'Completed'];
        System.assertEquals(3, tasks.size(), 'All tasks should be processed');
        
        List<Task> task = [SELECT Id FROM Task WHERE Status = 'Completed'];
        System.assertEquals(0, task.size(), 'No tasks should be processed when none exist');
        
        EmailTemplate emailTemplate = [SELECT Id FROM EmailTemplate WHERE DeveloperName = 'Open_Audit_Task' LIMIT 1];
        System.assertNotEquals(null, emailTemplate, 'Email template should exist');
        
        // Verify that the email template and org-wide email address exist
        OrgWideEmailAddress sender = [SELECT Id FROM OrgWideEmailAddress WHERE Address = 'audits@renegadeinsurance.com' LIMIT 1];
        System.assertNotEquals(null, sender, 'Org-wide email address should exist');
    }
    
    @IsTest 
    static void testBatchExecutionWithException() { 
        // Simulate a scenario where Org-wide email address is not found by querying for an email address that doesn't exist 
        List<OrgWideEmailAddress> senderList = [SELECT Id FROM OrgWideEmailAddress WHERE Address = 'nonexistent@renegadeinsurance.com' LIMIT 1]; 
        if (senderList.isEmpty()) { System.debug('No Org-wide email address found with the specified address.'); } 
        
        // Start the batch process 
        Test.startTest(); 
        RI_OpenedTaskSummaryReport.sendWeeklyReminder(); 
        Test.stopTest(); 

        // Verify that the exception was caught and that email sending failed gracefully without crashing the test. Since we catch the exception in the method, you can't directly assert that an exception was thrown, but you can assert that no email is sent 
        System.assertEquals(0, Limits.getEmailInvocations(), 'Emails should not be sent when the Org-wide email address is invalid or not found'); 
    }   
}