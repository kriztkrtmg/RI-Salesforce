/**
 * @description       : Test class for RI_DocusealWebhookTriggerHandler_TEST
 * @author            : Arijeet
 * @last modified on  : 01-24-2025
**/
@isTest
private class RI_DocusealWebhookTriggerHandler_TEST {
    @isTest
    static void testHandleAfterInsertValidEntries() {
        // Arrange
        List<Docuseal_Webhook_Entry__c> newEntries = new List<Docuseal_Webhook_Entry__c>{
            new Docuseal_Webhook_Entry__c(
                Submission_ID__c = '001x000000ABCDEF',
                Event_Type__c = 'form.viewed',
                Event_At__c = Datetime.now(),
                Status__c = 'Opened'
            ),
            new Docuseal_Webhook_Entry__c(
                Submission_ID__c = '001x000000FEDCBA',
                Event_Type__c = 'form.completed',
                Event_At__c = Datetime.now(),
                Status__c = 'Completed'
            ),
            new Docuseal_Webhook_Entry__c(
                Submission_ID__c = '001x000000FEDCBD',
                Event_Type__c = 'form.declined',
                Event_At__c = Datetime.now(),
                Status__c = 'Declined'
            )
        };

        List<ESign_Submission__c> existingSubmissions = new List<ESign_Submission__c>{
            new ESign_Submission__c(
                Submission_ID__c = '001x000000ABCDEF',
                Status__c = 'Sent',
                Opened_At__c = null,
                Completed_At__c = null,
                Declined_At__c = null,
                Recipient_Email__c = 'abc@yop.com',
                Role__c ='Submitter',
                Submission_URL__c = 'http://xyz.com',
                Template_Name__c = 'Test Template', 
                Document_Type__c = 'Signed Application'
            ),
            new ESign_Submission__c(
                Submission_ID__c = '001x000000FEDCBA',
                Status__c = 'Sent',
                Opened_At__c = null,
                Completed_At__c = null,
                Declined_At__c = null,
                Recipient_Email__c = 'abc@yop.com',
                Role__c ='Submitter',
                Submission_URL__c = 'http://xyz.com',
                Template_Name__c = 'Test Template', 
                Document_Type__c = 'Signed Application'
            )
        };
        insert existingSubmissions;

        // Act
        Test.startTest();
        RI_DocusealWebhookTriggerHandler.handleAfterInsert(newEntries);
        Test.stopTest();

        // Assert
        List<ESign_Submission__c> updatedSubmissions = [
            SELECT ID, Submission_ID__c, Status__c, Opened_At__c, Completed_At__c, Declined_At__c
            FROM ESign_Submission__c
            WHERE Submission_ID__c IN ('001x000000ABCDEF', '001x000000FEDCBA', '001x000000FEDCBD')
        ];

        System.assertEquals(2, updatedSubmissions.size(), 'Two submissions should be updated');

        for (ESign_Submission__c submission : updatedSubmissions) {
            if (submission.Submission_ID__c == '001x000000ABCDEF') {
                System.assertEquals('Opened', submission.Status__c, 'Status should be Opened');
                System.assertNotEquals(null, submission.Opened_At__c, 'Opened At should not be null');
            } else if (submission.Submission_ID__c == '001x000000FEDCBA') {
                System.assertEquals('Completed', submission.Status__c, 'Status should be Completed');
                System.assertNotEquals(null, submission.Completed_At__c, 'Completed At should not be empty');
            } else if (submission.Submission_ID__c == '001x000000FEDCBD') {
                System.assertEquals('Completed', submission.Status__c, 'Status should be Declined');
                System.assertNotEquals(null, submission.Declined_At__c, 'Declined At should not be empty');
            }
        }
    }

    @isTest
    static void testHandleAfterInsertInvalidEntries() {
        // Arrange
        List<Docuseal_Webhook_Entry__c> newEntries = new List<Docuseal_Webhook_Entry__c>{
            new Docuseal_Webhook_Entry__c(
                Submission_ID__c = null,
                Event_Type__c = 'form.viewed',
                Event_At__c = Datetime.now(),
                Status__c = 'Opened'
            ),
            new Docuseal_Webhook_Entry__c(
                Submission_ID__c = '001x000000FEDCBA',
                Event_Type__c = 'form.completed',
                Event_At__c = Datetime.now(),
                Status__c = 'Completed'
            ),
            new Docuseal_Webhook_Entry__c(
                Submission_ID__c = '001x000000FEDCBD',
                Event_Type__c = 'form.declined',
                Event_At__c = Datetime.now(),
                Status__c = 'Declined'
            )
        };

        List<ESign_Submission__c> existingSubmissions = new List<ESign_Submission__c>{
            new ESign_Submission__c(
                Submission_ID__c = '001x000000FEDCBA',
                Status__c = 'Sent',
                Opened_At__c = null,
                Completed_At__c = null,
                Declined_At__c = null,
                Recipient_Email__c = 'abc@yop.com',
                Role__c ='Submitter',
                Submission_URL__c = 'http://xyz.com',
                Template_Name__c = 'Test Template', 
                Document_Type__c = 'Signed Application'
            )
        };
        insert existingSubmissions;

        // Act
        Test.startTest();
        RI_DocusealWebhookTriggerHandler.handleAfterInsert(newEntries);
        Test.stopTest();

        // Assert
        List<ESign_Submission__c> updatedSubmissions = [
            SELECT Id,Submission_ID__c, Status__c, Opened_At__c, Completed_At__c, Declined_At__c
            FROM ESign_Submission__c
            WHERE Submission_ID__c = '001x000000FEDCBA'
        ];

        System.assertEquals(1, updatedSubmissions.size(), 'Only one valid submission should be updated');
        System.assertEquals('Completed', updatedSubmissions[0].Status__c, 'Status should be updated to Completed');
        System.assertNotEquals(null, updatedSubmissions[0].Completed_At__c, 'Completed At should not be empty');
    }
}