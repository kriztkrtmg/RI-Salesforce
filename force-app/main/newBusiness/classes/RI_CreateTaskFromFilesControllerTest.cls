/**
 * @description       : Test class for RI_CreateTaskFromFilesController
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 05-22-2025
 * @last modified by  : Sumee
**/
@IsTest
private class RI_CreateTaskFromFilesControllerTest {

    @IsTest
    static void testCreateTaskFromFilesSuccess() {
        // Create Account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create Contact
        Contact testContact = new Contact(
            FirstName = 'Test',
            LastName = 'Contact',
            AccountId = testAccount.Id
        );
        insert testContact;

        // Create Policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            VRNA__Account__c = testAccount.Id
        );
        insert testPolicy;

        String activityDate = String.valueOf(Date.today());
        String description = 'Test description for quote proposal task.';
        String subject = 'Quote Proposal';
        String status = 'Completed';
        String type = 'Proposal';
        String priority = 'Normal';

        // Create Task
        Test.startTest();
        RI_CreateTaskFromFilesController.createTaskFromFiles(
            testPolicy.Id, 
            activityDate, 
            description,
            subject,
            status,
            type,
            priority
        );
        Test.stopTest();

        // Assert
        Task resultTask = [SELECT Id, WhatId, WhoId, Subject, Status, Type, Priority, ActivityDate, Description 
                           FROM Task 
                           WHERE WhatId = :testPolicy.Id 
                           LIMIT 1];

        System.assertEquals('Quote Proposal', resultTask.Subject, 'Task subject should be "Quote Proposal"');
        System.assertEquals('Completed', resultTask.Status, 'Task status should be "Completed"');
        System.assertEquals('Proposal', resultTask.Type, 'Task type should be "Proposal"');
        System.assertEquals('Normal', resultTask.Priority, 'Task priority should be "Normal"');
        System.assertEquals(Date.today(), resultTask.ActivityDate, 'Task activity date should match today date');
        System.assertEquals(testContact.Id, resultTask.WhoId, 'Task WhoId should be set to the contact');
        System.assert(resultTask.Description.contains(description), 'Task description should contain the input');
    }

    @IsTest
    static void testCreateTaskFromFilesMissingPolicyId() {
        Boolean exceptionThrown = false;
        String subject = 'Quote Proposal';
        String status = 'Completed';
        String type = 'Proposal';
        String priority = 'Normal';

        Test.startTest();
        try {
            RI_CreateTaskFromFilesController.createTaskFromFiles(
                null, 
                String.valueOf(Date.today()), 
                'Missing ID Test',
                subject,
                status,
                type,
                priority
            );
        } catch (Exception e) {
            exceptionThrown = true;
            System.debug('Caught expected exception: ' + e.getMessage());
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Exception was expected but was not thrown.');
    }
}