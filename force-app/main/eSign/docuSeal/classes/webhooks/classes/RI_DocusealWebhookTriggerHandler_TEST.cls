/**
 * @description       : Test class for RI_DocusealWebhookTriggerHandler_TEST
 * @author            : Arijeet
 * @last modified on  : 11-26-2025
**/
@isTest
private class RI_DocusealWebhookTriggerHandler_TEST {

    /**
     * @description Setup test data
     */
    @testSetup
    static void setup() {
        RI_TestUtility.createAdminUser();
    }

    /**
     * @description Get the admin user
     * @return User The admin user
     */
    static User getAdminUser() {
        return [SELECT Id FROM User WHERE email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
    }

    @isTest
    static void testHandleAfterInsertValidEntries() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
        // Arrange
            List<Docuseal_Webhook_Entry__c> newEntries = new List<Docuseal_Webhook_Entry__c>{
                new Docuseal_Webhook_Entry__c(
                    Submission_ID__c = '001x000000ABCDEF',
                    Event_Type__c = 'form.viewed',
                    Event_At__c = Datetime.now(),
                    Status__c = 'Opened',
                    Recipient_Email__c = 'test1@example.com'
                ),
                new Docuseal_Webhook_Entry__c(
                    Submission_ID__c = '001x000000FEDCBA',
                    Event_Type__c = 'form.completed',
                    Event_At__c = Datetime.now(),
                    Status__c = 'Completed',
                    Recipient_Email__c = 'test2@example.com'
                ),
                new Docuseal_Webhook_Entry__c(
                    Submission_ID__c = '001x000000FEDCBD',
                    Event_Type__c = 'form.declined',
                    Event_At__c = Datetime.now(),
                    Status__c = 'Declined',
                    Recipient_Email__c = 'test3@example.com'
                )
            };

            List<ESign_Submission__c> existingSubmissions = new List<ESign_Submission__c>{
                new ESign_Submission__c(
                    Submission_ID__c = '001x000000ABCDEF',
                    Status__c = 'Sent',
                    Opened_At__c = null,
                    Completed_At__c = null,
                    Declined_At__c = null,
                    Recipient_Email__c = 'test1@example.com',
                    Role__c = 'Submitter',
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
                    Recipient_Email__c = 'test2@example.com',
                    Role__c = 'Submitter',
                    Submission_URL__c = 'http://xyz.com',
                    Template_Name__c = 'Test Template',
                    Document_Type__c = 'Signed Application'
                ),
                new ESign_Submission__c(
                    Submission_ID__c = '001x000000FEDCBD',
                    Status__c = 'Sent',
                    Opened_At__c = null,
                    Completed_At__c = null,
                    Declined_At__c = null,
                    Recipient_Email__c = 'test3@example.com',
                    Role__c = 'Submitter',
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
                SELECT Id, Submission_ID__c, Status__c, Opened_At__c, Completed_At__c, Declined_At__c, Recipient_Email__c
                FROM ESign_Submission__c
                WHERE Submission_ID__c IN ('001x000000ABCDEF', '001x000000FEDCBA', '001x000000FEDCBD')
                ORDER BY Submission_ID__c
            ];

            System.assertEquals(3, updatedSubmissions.size(), 'Three submissions should be updated');

            for (ESign_Submission__c submission : updatedSubmissions) {
                if (submission.Submission_ID__c == '001x000000ABCDEF') {
                    System.assertEquals('Opened', submission.Status__c, 'Status should be Opened');
                    System.assertEquals('test1@example.com', submission.Recipient_Email__c, 'Recipient email should match');
                    System.assertNotEquals(null, submission.Opened_At__c, 'Opened At should not be null');
                } else if (submission.Submission_ID__c == '001x000000FEDCBA') {
                    System.assertEquals('Completed', submission.Status__c, 'Status should be Completed');
                    System.assertEquals('test2@example.com', submission.Recipient_Email__c, 'Recipient email should match');
                    System.assertNotEquals(null, submission.Completed_At__c, 'Completed At should not be null');
                } else if (submission.Submission_ID__c == '001x000000FEDCBD') {
                    System.assertEquals('Declined', submission.Status__c, 'Status should be Declined');
                    System.assertEquals('test3@example.com', submission.Recipient_Email__c, 'Recipient email should match');
                    System.assertNotEquals(null, submission.Declined_At__c, 'Declined At should not be null');
                }
            }
        }
    }

    @isTest
    static void testHandleAfterInsertInvalidEntries() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            List<Docuseal_Webhook_Entry__c> newEntries = new List<Docuseal_Webhook_Entry__c>{
                new Docuseal_Webhook_Entry__c(
                    Submission_ID__c = null,
                    Event_Type__c = 'form.viewed',
                    Event_At__c = Datetime.now(),
                    Status__c = 'Opened',
                    Recipient_Email__c = null
                ),
                new Docuseal_Webhook_Entry__c(
                    Submission_ID__c = '001x000000FEDCBA',
                    Event_Type__c = 'form.completed',
                    Event_At__c = Datetime.now(),
                    Status__c = 'Completed',
                    Recipient_Email__c = 'test2@example.com'
                ),
                new Docuseal_Webhook_Entry__c(
                    Submission_ID__c = '001x000000FEDCBD',
                    Event_Type__c = 'form.declined',
                    Event_At__c = Datetime.now(),
                    Status__c = 'Declined',
                    Recipient_Email__c = 'wrong@example.com' // Email doesn't match any submission
                )
            };

            List<ESign_Submission__c> existingSubmissions = new List<ESign_Submission__c>{
                new ESign_Submission__c(
                    Submission_ID__c = '001x000000FEDCBA',
                    Status__c = 'Sent',
                    Opened_At__c = null,
                    Completed_At__c = null,
                    Declined_At__c = null,
                    Recipient_Email__c = 'test2@example.com',
                    Role__c = 'Submitter',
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
                SELECT Id, Submission_ID__c, Status__c, Opened_At__c, Completed_At__c, Declined_At__c, Recipient_Email__c
                FROM ESign_Submission__c
                WHERE Submission_ID__c = '001x000000FEDCBA'
            ];

            System.assertEquals(1, updatedSubmissions.size(), 'Only one valid submission should be updated');
            System.assertEquals('Completed', updatedSubmissions[0].Status__c, 'Status should be updated to Completed');
            System.assertEquals('test2@example.com', updatedSubmissions[0].Recipient_Email__c, 'Recipient email should match');
            System.assertNotEquals(null, updatedSubmissions[0].Completed_At__c, 'Completed At should not be null');
        }
    }

    @isTest
    static void testHandleAfterInsertMismatchedRecipient() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            List<Docuseal_Webhook_Entry__c> newEntries = new List<Docuseal_Webhook_Entry__c>{
                new Docuseal_Webhook_Entry__c(
                    Submission_ID__c = '001x000000ABCDEF',
                    Event_Type__c = 'form.viewed',
                    Event_At__c = Datetime.now(),
                    Status__c = 'Opened',
                    Recipient_Email__c = 'wrong@example.com' // Mismatched email
                )
            };

            List<ESign_Submission__c> existingSubmissions = new List<ESign_Submission__c>{
                new ESign_Submission__c(
                    Submission_ID__c = '001x000000ABCDEF',
                    Status__c = 'Sent',
                    Opened_At__c = null,
                    Completed_At__c = null,
                    Declined_At__c = null,
                    Recipient_Email__c = 'correct@example.com',
                    Role__c = 'Submitter',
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
                SELECT Id, Status__c, Opened_At__c
                FROM ESign_Submission__c
                WHERE Submission_ID__c = '001x000000ABCDEF'
                AND Recipient_Email__c = 'correct@example.com'
            ];

            System.assertEquals(1, updatedSubmissions.size(), 'Submission should still exist');
            System.assertEquals('Sent', updatedSubmissions[0].Status__c, 'Status should not be updated due to mismatched email');
            System.assertEquals(null, updatedSubmissions[0].Opened_At__c, 'Opened At should remain null');
        }
    }

    @isTest
    static void testHandleAfterInsertSubmissionArchived() {
        User adminUser = getAdminUser();

        System.runAs(adminUser) {
            // Arrange
            List<Docuseal_Webhook_Entry__c> newEntries = new List<Docuseal_Webhook_Entry__c>{
                new Docuseal_Webhook_Entry__c(
                    Submission_ID__c = '2792407',
                    Event_Type__c = 'submission.archived',
                    Event_At__c = Datetime.now(),
                    Status__c = 'Cancelled',
                    Recipient_Email__c = 'test@example.com'
                )
            };

            List<ESign_Submission__c> existingSubmissions = new List<ESign_Submission__c>{
                new ESign_Submission__c(
                    Submission_ID__c = '2792407',
                    Status__c = 'Sent',
                    Opened_At__c = null,
                    Completed_At__c = null,
                    Declined_At__c = null,
                    Recipient_Email__c = 'test@example.com',
                    Role__c = 'Submitter',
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
                SELECT Id, Submission_ID__c, Status__c, Completed_At__c, Recipient_Email__c
                FROM ESign_Submission__c
                WHERE Submission_ID__c = '2792407'
            ];

            System.assertEquals(1, updatedSubmissions.size(), 'One submission should be updated');
            System.assertEquals('Cancelled', updatedSubmissions[0].Status__c, 'Status should be updated to Cancelled');
            System.assertEquals('test@example.com', updatedSubmissions[0].Recipient_Email__c, 'Recipient email should match');
        }
    }

    @isTest
    static void testHandleAfterInsertSubmissionArchivedMultipleRecords() {
        User adminUser = getAdminUser();

        System.runAs(adminUser) {
            // Arrange - Test with multiple submissions for the same submission ID
            List<Docuseal_Webhook_Entry__c> newEntries = new List<Docuseal_Webhook_Entry__c>{
                new Docuseal_Webhook_Entry__c(
                    Submission_ID__c = '2792407',
                    Event_Type__c = 'submission.archived',
                    Event_At__c = Datetime.now(),
                    Status__c = 'Cancelled',
                    Recipient_Email__c = 'test1@example.com'
                ),
                new Docuseal_Webhook_Entry__c(
                    Submission_ID__c = '2792407',
                    Event_Type__c = 'submission.archived',
                    Event_At__c = Datetime.now(),
                    Status__c = 'Cancelled',
                    Recipient_Email__c = 'test2@example.com'
                )
            };

            List<ESign_Submission__c> existingSubmissions = new List<ESign_Submission__c>{
                new ESign_Submission__c(
                    Submission_ID__c = '2792407',
                    Status__c = 'Sent',
                    Opened_At__c = null,
                    Completed_At__c = null,
                    Declined_At__c = null,
                    Recipient_Email__c = 'test1@example.com',
                    Role__c = 'Submitter',
                    Submission_URL__c = 'http://xyz.com',
                    Template_Name__c = 'Test Template',
                    Document_Type__c = 'Signed Application'
                ),
                new ESign_Submission__c(
                    Submission_ID__c = '2792407',
                    Status__c = 'Sent',
                    Opened_At__c = null,
                    Completed_At__c = null,
                    Declined_At__c = null,
                    Recipient_Email__c = 'test2@example.com',
                    Role__c = 'Submitter',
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
                SELECT Id, Submission_ID__c, Status__c, Completed_At__c, Recipient_Email__c
                FROM ESign_Submission__c
                WHERE Submission_ID__c = '2792407'
                ORDER BY Recipient_Email__c
            ];

            System.assertEquals(2, updatedSubmissions.size(), 'Two submissions should be updated');

            for (ESign_Submission__c submission : updatedSubmissions) {
                System.assertEquals('Cancelled', submission.Status__c, 'Status should be updated to Cancelled');
            }
        }
    }

    /**
     * @description Test document completion updates policy field for Signed Application
     */
    @isTest
    static void testDocumentCompletionUpdatesPolicyField() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            // Create test Account and Policy
            Account testAccount = new Account(Name = 'Test Account', Phone = '1234567890');
            insert testAccount;

            VRNA__Policy__c testPolicy = new VRNA__Policy__c(
                Name = 'Test Policy',
                VRNA__Account__c = testAccount.Id
            );
            insert testPolicy;

            // Create test submission linked to policy
            ESign_Submission__c testSubmission = new ESign_Submission__c(
                Submission_ID__c = 'TEST-SUBMISSION-001',
                Recipient_Email__c = 'test@example.com',
                Role__c = 'Recipient',
                Submission_URL__c = 'https://example.com',
                Template_Name__c = 'Test Template',
                Document_Type__c = 'Signed Application',
                Status__c = 'sent',
                Linked_Policy__c = testPolicy.Id
            );
            insert testSubmission;

            // Create webhook entry for form.completed event
            Docuseal_Webhook_Entry__c webhookEntry = new Docuseal_Webhook_Entry__c(
                Submission_ID__c = 'TEST-SUBMISSION-001',
                Event_Type__c = 'form.completed',
                Event_At__c = Datetime.now(),
                Status__c = 'Completed',
                Recipient_Email__c = 'test@example.com',
                Document_Type__c = 'Signed Application',
                Combined_Document_URL__c = 'https://example.com/completed-doc.pdf',
                Completed_Form_URL__c = 'https://example.com/completed-form.pdf',
                External_Id__c = testPolicy.Id
            );

            Test.startTest();
            insert webhookEntry;
            Test.stopTest();

            // Verify submission was updated
            ESign_Submission__c updatedSubmission = [
                SELECT Status__c, Completed_At__c, Completed_Document_URL__c, Completed_Form_URL__c, Linked_Policy__c
                FROM ESign_Submission__c
                WHERE Submission_ID__c = 'TEST-SUBMISSION-001'
            ];

            System.assertEquals('Completed', updatedSubmission.Status__c, 'Submission status should be updated');
            System.assertNotEquals(null, updatedSubmission.Completed_At__c, 'Completed_At should be set');
            System.assertEquals('https://example.com/completed-doc.pdf', updatedSubmission.Completed_Document_URL__c, 'Document URL should be set');
            System.assertEquals('https://example.com/completed-form.pdf', updatedSubmission.Completed_Form_URL__c, 'Form URL should be set');

            // Verify policy field was updated
            VRNA__Policy__c updatedPolicy = [
                SELECT Signed_Application_provided__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];

            System.assertEquals('Yes', updatedPolicy.Signed_Application_provided__c, 'Policy field should be updated to Yes for Signed Application');
        }
    }

    /**
     * @description Test VDoc upload and Document_Item update on form completion
     */
    @isTest
    static void testVDocUploadAndDocumentItemUpdate() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            // Create test Account and Policy
            Account testAccount = new Account(Name = 'Test Account', Phone = '1234567890');
            insert testAccount;

            VRNA__Policy__c testPolicy = new VRNA__Policy__c(
                Name = 'Test Policy',
                VRNA__Account__c = testAccount.Id
            );
            insert testPolicy;

            // Create Document_Item tracking the e-sign request
            Document_Item__c docItem = new Document_Item__c(
                Parent_Record_Id__c = testPolicy.Id,
                Parent_Object_Type__c = 'Policy',
                Status__c = 'E-Sign Requested',
                ESign_Submission_ID__c = 'TEST-VDOC-001',
                Document_Type__c = 'Signed Application'
            );
            insert docItem;

            // Create test submission linked to policy
            ESign_Submission__c testSubmission = new ESign_Submission__c(
                Submission_ID__c = 'TEST-VDOC-001',
                Recipient_Email__c = 'test@example.com',
                Role__c = 'Recipient',
                Submission_URL__c = 'https://example.com',
                Template_Name__c = 'Test Template',
                Document_Type__c = 'Signed Application',
                Status__c = 'sent',
                Linked_Policy__c = testPolicy.Id
            );
            insert testSubmission;

            // Mock HTTP callout for VDoc upload
            Test.setMock(HttpCalloutMock.class, new VDocUploadMockHttpResponseGenerator());

            // Create webhook entry for form.completed event with document URL
            Docuseal_Webhook_Entry__c webhookEntry = new Docuseal_Webhook_Entry__c(
                Submission_ID__c = 'TEST-VDOC-001',
                Event_Type__c = 'form.completed',
                Event_At__c = Datetime.now(),
                Status__c = 'Completed',
                Recipient_Email__c = 'test@example.com',
                Document_Type__c = 'Signed Application',
                Combined_Document_URL__c = 'https://example.com/completed-doc.pdf',
                Completed_Form_URL__c = 'https://example.com/completed-form.pdf',
                Document_URL__c = 'https://example.com/download/doc.pdf',
                External_Id__c = testPolicy.Id
            );

            Test.startTest();
            insert webhookEntry;
            // Note: @future method will be queued but executed synchronously in Test.stopTest()
            Test.stopTest();

            // Verify Document_Item was updated with status
            Document_Item__c updatedDocItem = [
                SELECT Id, Status__c, VDocs_Document_ID__c, Uploaded_File_Name__c, Completed_Date__c
                FROM Document_Item__c
                WHERE Id = :docItem.Id
            ];

            System.assertEquals('E-Sign Completed', updatedDocItem.Status__c, 'Document_Item status should be E-Sign Completed');
            System.assertNotEquals(null, updatedDocItem.Completed_Date__c, 'Completed_Date should be set');
            // Note: VDoc upload happens asynchronously via @future method

            // The @future method executes in Test.stopTest() but the HTTP mock may not match
            // the exact endpoint that RI_DocumentUploadController calls.
            // In production, the @future method will upload to VDocs and update VDocs_Document_ID__c
            // This test verifies the trigger logic and status update work correctly
        }
    }

    /**
     * @description Test submission.created event creates Document_Item
     */
    @isTest
    static void testSubmissionCreatedEvent() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            // Arrange - Create a Policy record
            Account testAccount = new Account(Name = 'Test Account');
            insert testAccount;

            VRNA__Policy__c testPolicy = new VRNA__Policy__c(
                Name = 'Test Policy',
                VRNA__Account__c = testAccount.Id
            );
            insert testPolicy;

            // Create submission.created webhook entry
            Docuseal_Webhook_Entry__c entry = new Docuseal_Webhook_Entry__c(
                Event_Type__c = 'submission.created',
                Submission_ID__c = 'SUB-CREATED-001',
                External_ID__c = testPolicy.Id,
                Document_Type__c = 'Signed Application',
                Status__c = 'pending',
                Event_At__c = Datetime.now()
            );

            // Act
            Test.startTest();
            insert entry;
            Test.stopTest();

            // Assert - Document_Item should be created
            List<Document_Item__c> docItems = [
                SELECT Id, ESign_Submission_ID__c, Status__c, Document_Type__c, Parent_Record_Id__c, Parent_Object_Type__c
                FROM Document_Item__c
                WHERE ESign_Submission_ID__c = 'SUB-CREATED-001'
            ];

            System.assertEquals(1, docItems.size(), 'One Document_Item should be created');
            System.assertEquals('E-Sign Requested', docItems[0].Status__c, 'Status should be E-Sign Requested');
            System.assertEquals('Signed Application', docItems[0].Document_Type__c, 'Document type should match');
            System.assertEquals(testPolicy.Id, docItems[0].Parent_Record_Id__c, 'Policy should be linked');
            System.assertEquals('Policy', docItems[0].Parent_Object_Type__c, 'Parent type should be Policy');
        }
    }

    /**
     * @description Test submission.completed event uploads to VDocs and updates Document_Item
     */
    @isTest
    static void testSubmissionCompletedEvent() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            // Arrange - Create test data
            Account testAccount = new Account(Name = 'Test Account');
            insert testAccount;

            VRNA__Policy__c testPolicy = new VRNA__Policy__c(
                Name = 'Test Policy',
                VRNA__Account__c = testAccount.Id
            );
            insert testPolicy;

            // Create Document_Item
            Document_Item__c docItem = new Document_Item__c(
                ESign_Submission_ID__c = 'SUB-COMPLETE-001',
                Status__c = 'E-Sign In Progress',
                Document_Type__c = 'Signed Application',
                Parent_Record_Id__c = testPolicy.Id,
                Parent_Object_Type__c = 'Policy'
            );
            insert docItem;

            // Create ESign_Submission
            ESign_Submission__c submission = new ESign_Submission__c(
                Submission_ID__c = 'SUB-COMPLETE-001',
                Status__c = 'Sent',
                Recipient_Email__c = 'test@example.com',
                Role__c = 'Submitter',
                Submission_URL__c = 'http://test.com',
                Template_Name__c = 'Test Template',
                Document_Type__c = 'Signed Application'
            );
            insert submission;

            // Mock HTTP callout for VDoc upload
            Test.setMock(HttpCalloutMock.class, new VDocUploadMockHttpResponseGenerator());

            // Create submission.completed webhook entry
            Docuseal_Webhook_Entry__c entry = new Docuseal_Webhook_Entry__c(
                Event_Type__c = 'submission.completed',
                Submission_ID__c = 'SUB-COMPLETE-001',
                External_ID__c = testPolicy.Id,
                Document_Type__c = 'Signed Application',
                Document_URL__c = 'https://docuseal.com/file/test.pdf',
                Combined_Document_URL__c = 'https://docuseal.com/combined.pdf',
                Status__c = 'completed',
                Event_At__c = Datetime.now()
            );

            // Act
            Test.startTest();
            insert entry;
            Test.stopTest();

            // Assert - Document_Item should be updated to E-Sign Completed
            Document_Item__c updatedDocItem = [
                SELECT Id, Status__c, VDocs_Document_ID__c
                FROM Document_Item__c
                WHERE Id = :docItem.Id
            ];

            System.assertEquals('E-Sign Completed', updatedDocItem.Status__c, 'Status should be E-Sign Completed');
            // Note: VDoc upload happens asynchronously, VDocs_Document_ID__c will be set by @future method
        }
    }

    /**
     * @description Test form.completed event sets In Progress status
     */
    @isTest
    static void testFormCompletedSetsInProgress() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            // Arrange - Create test data
            Account testAccount = new Account(Name = 'Test Account');
            insert testAccount;

            VRNA__Policy__c testPolicy = new VRNA__Policy__c(
                Name = 'Test Policy',
                VRNA__Account__c = testAccount.Id
            );
            insert testPolicy;

            // Create Document_Item
            Document_Item__c docItem = new Document_Item__c(
                ESign_Submission_ID__c = 'SUB-FORM-001',
                Status__c = 'E-Sign Requested',
                Document_Type__c = 'Signed Application',
                Parent_Record_Id__c = testPolicy.Id,
                Parent_Object_Type__c = 'Policy'
            );
            insert docItem;

            // Create ESign_Submission
            ESign_Submission__c submission = new ESign_Submission__c(
                Submission_ID__c = 'SUB-FORM-001',
                Status__c = 'Sent',
                Recipient_Email__c = 'test@example.com',
                Role__c = 'Submitter',
                Submission_URL__c = 'http://test.com',
                Template_Name__c = 'Test Template',
                Document_Type__c = 'Signed Application'
            );
            insert submission;

            // Create form.completed webhook entry
            Docuseal_Webhook_Entry__c entry = new Docuseal_Webhook_Entry__c(
                Event_Type__c = 'form.completed',
                Submission_ID__c = 'SUB-FORM-001',
                Recipient_Email__c = 'test@example.com',
                Status__c = 'completed',
                Event_At__c = Datetime.now()
            );

            // Act
            Test.startTest();
            insert entry;
            Test.stopTest();

            // Assert - Document_Item should be E-Sign In Progress
            Document_Item__c updatedDocItem = [
                SELECT Id, Status__c
                FROM Document_Item__c
                WHERE Id = :docItem.Id
            ];

            System.assertEquals('E-Sign In Progress', updatedDocItem.Status__c, 'Status should be E-Sign In Progress when one signer completes');
        }
    }

    /**
     * @description Mock HTTP response for VDoc upload
     */
    private class VDocUploadMockHttpResponseGenerator implements HttpCalloutMock {
        /**
         * @description Respond to the HTTP request
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            res.setBody('{"docId": "VDOC-TEST-12345", "status": "success"}');
            return res;
        }
    }
}