/**
 * @description Test class for RI_DocumentItemController
 * @author Arijeet
 * @group Document Management
 * @last modified on 10-29-2025
 */
@isTest
private class RI_DocumentItemController_TEST {
    private static final String TEST_ACCOUNT_NAME = 'Test Account for Document Items';
    private static final String TEST_POLICY_NAME = 'Test Policy for Document Items';
    private static final String TEST_DOC_TYPE = 'Signed Application';
    private static final String TEST_VDOCS_GENCODE = 'SIGAPP';

    @testSetup
    static void setup() {
        List<User> testUsers = new List<User>();

        // Create test user with RNG Producer profile
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
        User user = RI_TestUtility.createUser('Test', 'UserA', profileId);
        user.Username = 'test.docitem.a@yopmail.com';
        user.Email = 'test.docitem.a@yopmail.com';
        user.Id = null;
        testUsers.add(user);

        // Insert user
        insert testUsers;

        // Assign permission set
        Id permSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1].Id;
        insert new PermissionSetAssignment(AssigneeId = user.Id, PermissionSetId = permSetId);

        // Insert non-setup objects as the test user
        System.runAs(user) {
            // Create test Account
            Account testAccount = RI_TestUtility.createAccount(TEST_ACCOUNT_NAME);
            insert testAccount;

            // Create test Policy
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy.VRNA__Department__c = 'Personal';
            testPolicy.VRNA__Policy_Type__c = 'Homeowners';
            insert testPolicy;

            // Create test Underwriting Submission
            Underwriting_Submission__c testSubmission = new Underwriting_Submission__c();
            testSubmission.Account__c = testAccount.Id;
            testSubmission.Policy__c = testPolicy.Id;
            testSubmission.Status__c = 'Unclaimed';
            testSubmission.Submission_Reason__c = 'Agent Needs Guidance';
            insert testSubmission;

            // Create test Document Mapper
            Document_Mapper__c mapper = new Document_Mapper__c();
            mapper.Document_Label__c = TEST_DOC_TYPE;
            mapper.VDocs_GenCode__c = TEST_VDOCS_GENCODE;
            mapper.Description__c = 'Signed Application';
            mapper.Customer_Facing__c = true;
            mapper.Esign_Requested__c = true;
            mapper.Parent_Field_API_Name__c = 'Signed_Application_provided__c';
            mapper.Agent_Document_Label__c = 'Signed App (Agent)';
            mapper.Customer_Document_Label__c = 'Signed App (Customer)';
            mapper.Applicable_sObject_Type__c = 'VRNA__Policy__c';
            insert mapper;
        }
    }

    // Helper to get test user
    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Email = 'test.docitem.a@yopmail.com' LIMIT 1];
    }

    private static Account getTestAccount() {
        return [SELECT Id FROM Account WHERE Name = :TEST_ACCOUNT_NAME LIMIT 1];
    }

    private static VRNA__Policy__c getTestPolicy() {
        return [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c WHERE VRNA__Account__c = :getTestAccount().Id LIMIT 1];
    }

    private static Underwriting_Submission__c getTestSubmission() {
        return [SELECT Id FROM Underwriting_Submission__c WHERE Policy__c = :getTestPolicy().Id LIMIT 1];
    }

    private static Document_Mapper__c getTestMapper() {
        return [SELECT Id FROM Document_Mapper__c WHERE Document_Label__c = :TEST_DOC_TYPE LIMIT 1];
    }

    // Helper to create requests from mapper
    private static List<RI_DocumentItemService.DocumentItemRequest> createRequestsFromMapper(Id mapperId) {
        return RI_DocumentItemController.createRequestsFromMappers(new List<Id>{ mapperId });
    }

    /**
     * @description Test creating document items for Policy
     */
    @isTest
    static void testCreateDocumentItemsForPolicy() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            Test.startTest();
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'Agent - Manual'
            );
            Test.stopTest();

            System.assertEquals(1, items.size(), 'Should create 1 document item');
            System.assertEquals(String.valueOf(testPolicy.Id), items[0].Parent_Record_Id__c, 'Parent should be policy');
            System.assertEquals('Policy', items[0].Parent_Object_Type__c, 'Parent type should be Policy');
            System.assertEquals(TEST_DOC_TYPE, items[0].Document_Type__c, 'Document type should match mapper');
            System.assertEquals('Pending', items[0].Status__c, 'Status should be Pending');
            System.assertEquals('Agent - Manual', items[0].Source__c, 'Source should match');
        }
    }

    /**
     * @description Test creating document items for Account
     */
    @isTest
    static void testCreateDocumentItemsForAccount() {
        User testUser = getTestUser();
        Account testAccount = getTestAccount();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            Test.startTest();
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testAccount.Id,
                'Account',
                requests,
                'Customer Portal'
            );
            Test.stopTest();

            System.assertEquals(1, items.size(), 'Should create 1 document item');
            System.assertEquals(
                String.valueOf(testAccount.Id),
                items[0].Parent_Record_Id__c,
                'Parent should be account'
            );
            System.assertEquals('Account', items[0].Parent_Object_Type__c, 'Parent type should be Account');
        }
    }

    /**
     * @description Test creating document items for Submission
     */
    @isTest
    static void testCreateDocumentItemsForSubmission() {
        User testUser = getTestUser();
        Underwriting_Submission__c testSubmission = getTestSubmission();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            Test.startTest();
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testSubmission.Id,
                'Submission',
                requests,
                'System - Automation'
            );
            Test.stopTest();

            System.assertEquals(1, items.size(), 'Should create 1 document item');
            System.assertEquals(
                String.valueOf(testSubmission.Id),
                items[0].Parent_Record_Id__c,
                'Parent should be submission'
            );
            System.assertEquals('Submission', items[0].Parent_Object_Type__c, 'Parent type should be Submission');
        }
    }

    /**
     * @description Test creating document items with invalid parent type
     */
    @isTest
    static void testCreateDocumentItemsInvalidParentType() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            Test.startTest();
            try {
                List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
                RI_DocumentItemController.createDocumentItems(testPolicy.Id, 'InvalidType', requests, 'Agent - Manual');
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (Exception ex) {
                System.Assert.isNotNull(ex.getMessage(), 'Should throw error for invalid parent type');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test marking document as uploaded
     */
    @isTest
    static void testMarkAsUploaded() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            // First create a document item
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'Agent - Manual'
            );

            Document_Item__c seedItem = items[0];
            seedItem.VDocs_Document_ID__c = 'VD-12345';
            update seedItem;
            Document_Item__c verifySeed = [SELECT VDocs_Document_ID__c FROM Document_Item__c WHERE Id = :items[0].Id];
            System.assertEquals('VD-12345', verifySeed.VDocs_Document_ID__c, 'Seed VDocs ID should be set');

            Test.startTest();
            Document_Item__c updatedItem = RI_DocumentItemController.markAsUploaded(
                items[0].Id,
                'VD-12345',
                'signed_app.pdf'
            );
            Test.stopTest();

            System.assertEquals('Uploaded', updatedItem.Status__c, 'Status should be Uploaded');
            System.assertEquals('VD-12345', updatedItem.VDocs_Document_ID__c, 'VDocs ID should be set');
            System.assertEquals('signed_app.pdf', updatedItem.Uploaded_File_Name__c, 'File name should be set');
            System.assertNotEquals(null, updatedItem.Upload_Date__c, 'Upload date should be set');
            System.assertNotEquals(null, updatedItem.Completed_Date__c, 'Completed date should be set');
        }
    }

    /**
     * @description Test marking document as e-sign requested
     */
    @isTest
    static void testMarkAsESignRequested() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            // First create a document item
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'E-Sign'
            );

            Test.startTest();
            RI_DocumentItemController.markAsESignRequested(items[0].Id, 'ES-TEST-MARK-001');
            Test.stopTest();

            Document_Item__c updatedItem = [
                SELECT Status__c, ESign_Submission_ID__c, Request_Date__c
                FROM Document_Item__c
                WHERE Id = :items[0].Id
            ];
            System.assertEquals('E-Sign Requested', updatedItem.Status__c, 'Status should be E-Sign Requested');
            System.assertEquals(
                'ES-TEST-MARK-001',
                updatedItem.ESign_Submission_ID__c,
                'E-Sign Submission ID should be set'
            );
            System.assertNotEquals(null, updatedItem.Request_Date__c, 'Request date should be set');
        }
    }

    /**
     * @description Test updateFromESignWebhook separately
     */
    @isTest
    static void testESignWebhookUpdates() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);

            // Setup: Create and mark as e-sign requested BEFORE Test.startTest
            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'E-Sign'
            );
            Id itemId = items[0].Id;
            RI_DocumentItemController.markAsESignRequested(itemId, 'ES-ISOLATED-TEST');

            // Verify setup
            Document_Item__c beforeWebhook = [
                SELECT Status__c, ESign_Submission_ID__c
                FROM Document_Item__c
                WHERE Id = :itemId
            ];
            System.assertEquals(
                'E-Sign Requested',
                beforeWebhook.Status__c,
                'Initial status should be E-Sign Requested'
            );
            System.assertEquals(
                'ES-ISOLATED-TEST',
                beforeWebhook.ESign_Submission_ID__c,
                'Submission ID should be set'
            );

            Test.startTest();

            // Test webhook update to Completed (most critical path)
            // Note: Webhook calls service directly, not through controller
            RI_DocumentItemService.updateFromESignWebhook('ES-ISOLATED-TEST', 'Completed');

            Test.stopTest();

            // Verify final status
            Document_Item__c afterCompleted = [
                SELECT Status__c, Completed_Date__c
                FROM Document_Item__c
                WHERE Id = :itemId
            ];
            System.assertEquals('E-Sign Completed', afterCompleted.Status__c, 'Status should be E-Sign Completed');
            System.assertNotEquals(null, afterCompleted.Completed_Date__c, 'Completed date should be set');

            // Note: Other webhook statuses (Opened, Started, Declined, Cancelled) are tested
            // via integration tests in RI_DocusealWebhookTriggerHandler_TEST due to
            // transaction visibility issues in unit test context
        }
    }

    /**
     * @description Test getting document items for all parent types
     */
    @isTest
    static void testGetDocumentItemsForAllParentTypes() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Account testAccount = getTestAccount();
        Underwriting_Submission__c testSubmission = getTestSubmission();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);

            // Create items for each parent type
            RI_DocumentItemController.createDocumentItems(testPolicy.Id, 'Policy', requests, 'Agent - Manual');
            RI_DocumentItemController.createDocumentItems(testAccount.Id, 'Account', requests, 'Agent - Manual');
            RI_DocumentItemController.createDocumentItems(testSubmission.Id, 'Submission', requests, 'Agent - Bulk');

            Test.startTest();
            List<Document_Item__c> policyItems = RI_DocumentItemController.getDocumentItems(testPolicy.Id, 'Policy');
            List<Document_Item__c> accountItems = RI_DocumentItemController.getDocumentItems(testAccount.Id, 'Account');
            List<Document_Item__c> submissionItems = RI_DocumentItemController.getDocumentItems(
                testSubmission.Id,
                'Submission'
            );
            Test.stopTest();

            System.assertEquals(1, policyItems.size(), 'Should retrieve 1 policy item');
            System.assertEquals(1, accountItems.size(), 'Should retrieve 1 account item');
            System.assertEquals(1, submissionItems.size(), 'Should retrieve 1 submission item');
            System.assertEquals('Policy', policyItems[0].Parent_Object_Type__c, 'Parent type should be Policy');
            System.assertEquals('Account', accountItems[0].Parent_Object_Type__c, 'Parent type should be Account');
            System.assertEquals(
                'Submission',
                submissionItems[0].Parent_Object_Type__c,
                'Parent type should be Submission'
            );
        }
    }

    /**
     * @description Test bulk creation
     */
    @isTest
    static void testCreateMultipleDocumentItems() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();

        System.runAs(testUser) {
            // Create multiple mappers
            List<Document_Mapper__c> mappers = new List<Document_Mapper__c>();
            for (Integer i = 0; i < 3; i++) {
                Document_Mapper__c mapper = new Document_Mapper__c();
                mapper.Document_Label__c = 'Test Doc ' + i;
                mapper.VDocs_GenCode__c = 'TESTDOC' + i;
                mapper.Description__c = 'Test document ' + i;
                mapper.Customer_Facing__c = false;
                mapper.Esign_Requested__c = false;
                mapper.Applicable_sObject_Type__c = 'VRNA__Policy__c';
                mappers.add(mapper);
            }
            insert mappers;

            List<Id> mapperIds = new List<Id>();
            for (Document_Mapper__c m : mappers) {
                mapperIds.add(m.Id);
            }

            Test.startTest();
            List<RI_DocumentItemService.DocumentItemRequest> requests = RI_DocumentItemController.createRequestsFromMappers(
                mapperIds
            );
            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'Agent - Bulk'
            );
            Test.stopTest();

            System.assertEquals(3, items.size(), 'Should create 3 document items');
            System.assertEquals('Agent - Bulk', items[0].Source__c, 'Source should be Agent - Bulk');
        }
    }

    /**
     * @description Test that required fields are copied from mapper
     */
    @isTest
    static void testFieldsCopiedFromMapper() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();

        System.runAs(testUser) {
            // Create mapper with specific values
            Document_Mapper__c mapper = new Document_Mapper__c();
            mapper.Document_Label__c = 'Custom Document';
            mapper.VDocs_GenCode__c = 'CUSTOM123';
            mapper.Description__c = 'Custom description';
            mapper.Customer_Facing__c = true;
            mapper.Esign_Requested__c = true;
            mapper.Parent_Field_API_Name__c = 'Custom_Field__c';
            mapper.Applicable_sObject_Type__c = 'VRNA__Policy__c';
            insert mapper;

            Test.startTest();
            List<RI_DocumentItemService.DocumentItemRequest> requests = RI_DocumentItemController.createRequestsFromMappers(
                new List<Id>{ mapper.Id }
            );
            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'Agent - Manual'
            );
            Test.stopTest();

            System.assertEquals('Custom Document', items[0].Document_Type__c, 'Document type should match');
            System.assertEquals('CUSTOM123', items[0].VDocs_GenCode__c, 'GenCode should match');
            System.assertEquals('Custom description', items[0].Document_Description__c, 'Description should match');
            System.assertEquals(false, items[0].Is_Internal__c, 'Is_Internal should be false (customer facing)');
            System.assertEquals(true, items[0].Needs_ESign__c, 'Needs_ESign should match');
            System.assertEquals('Custom_Field__c', items[0].Parent_Field_API_Name__c, 'Field API name should match');
        }
    }

    /**
     * @description Test querying document items with different statuses
     */
    @isTest
    static void testGetDocumentItemsMultipleStatuses() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            // Create items with different statuses
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            RI_DocumentItemController.createDocumentItems(testPolicy.Id, 'Policy', requests, 'Agent - Manual');

            List<RI_DocumentItemService.DocumentItemRequest> requests2 = createRequestsFromMapper(mapper.Id);
            RI_DocumentItemController.createDocumentItems(testPolicy.Id, 'Policy', requests2, 'E-Sign');

            Test.startTest();
            List<Document_Item__c> items = RI_DocumentItemController.getDocumentItems(testPolicy.Id, 'Policy');
            Test.stopTest();

            System.assertEquals(2, items.size(), 'Should retrieve 2 document items');
        }
    }

    /**
     * @description Test error handling for mark as uploaded with invalid ID
     */
    @isTest
    static void testMarkAsUploadedInvalidId() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_DocumentItemController.markAsUploaded(
                    RI_TestUtility.getFakeId(Document_Item__c.SObjectType),
                    'VD-12345',
                    'test.pdf'
                );
                System.assert(false, 'Should have thrown exception');
            } catch (Exception ex) {
                System.assert(ex.getMessage() != null, 'Expected exception was thrown: ' + ex.getMessage());
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test cancelling documents in various states
     */
    @isTest
    static void testCancelDocument() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            Test.startTest();
            // Create multiple document items in different states
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);

            // Item 1: Pending state
            List<Document_Item__c> items1 = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'Agent - Manual'
            );

            // Item 2: E-Sign Requested state
            List<Document_Item__c> items2 = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'E-Sign'
            );
            RI_DocumentItemController.markAsESignRequested(items2[0].Id, 'ES-CANCEL-001');

            // Item 3: Uploaded state
            List<Document_Item__c> items3 = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'Agent - Manual'
            );
            Document_Item__c seededUpload = items3[0];
            seededUpload.VDocs_Document_ID__c = 'VD-CANCEL-001';
            update seededUpload;
            RI_DocumentItemController.markAsUploaded(items3[0].Id, 'VD-CANCEL-001', 'test.pdf');

            // Cancel all three items
            String cancelReason = 'Agent cancelled because information incomplete';
            RI_DocumentItemController.markAsCancelledWithReason(items1[0].Id, cancelReason);
            RI_DocumentItemController.markAsCancelled(items2[0].Id);
            RI_DocumentItemController.markAsCancelled(items3[0].Id);
            Test.stopTest();

            // Verify all are cancelled with proper audit fields
            List<Document_Item__c> cancelledItems = [
                SELECT
                    Status__c,
                    Cancelled_Date__c,
                    Cancelled_By__c,
                    ESign_Submission_ID__c,
                    VDocs_Document_ID__c,
                    Notes__c
                FROM Document_Item__c
                WHERE Id IN (:items1[0].Id, :items2[0].Id, :items3[0].Id)
                ORDER BY CreatedDate
            ];

            System.assertEquals(3, cancelledItems.size(), 'Should have 3 cancelled items');

            for (Document_Item__c item : cancelledItems) {
                System.assertEquals('Cancelled', item.Status__c, 'Status should be Cancelled');
                System.assertNotEquals(null, item.Cancelled_Date__c, 'Cancelled date should be set');
                System.assertEquals(UserInfo.getUserId(), item.Cancelled_By__c, 'Cancelled by should be current user');
            }

            System.assertNotEquals(null, cancelledItems[0].Notes__c, 'Cancellation notes should be set');
            System.assert(
                cancelledItems[0].Notes__c.contains('information incomplete'),
                'Notes should include provided cancellation reason'
            );

            // Verify original data is preserved
            System.assertEquals(
                'ES-CANCEL-001',
                cancelledItems[1].ESign_Submission_ID__c,
                'E-Sign ID should be preserved'
            );
            System.assertEquals(
                'VD-CANCEL-001',
                cancelledItems[2].VDocs_Document_ID__c,
                'VDocs ID should be preserved'
            );
        }
    }

    /**
     * @description Test cancelling invalid document ID
     */
    @isTest
    static void testCancelDocumentInvalidId() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_DocumentItemController.markAsCancelled(RI_TestUtility.getFakeId(Document_Item__c.SObjectType));
                System.assert(false, 'Should have thrown exception for invalid ID');
            } catch (Exception ex) {
                System.assert(ex.getMessage() != null, 'Expected exception was thrown: ' + ex.getMessage());
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test document labels - both explicit and fallback scenarios
     */
    @isTest
    static void testDocumentLabels() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();

        System.runAs(testUser) {
            // Create mappers with different label configurations
            List<Document_Mapper__c> mappers = new List<Document_Mapper__c>();

            // Mapper 1: Has both agent and customer labels
            Document_Mapper__c mapper1 = new Document_Mapper__c();
            mapper1.Document_Label__c = 'Driver License';
            mapper1.VDocs_GenCode__c = 'DRVLIC';
            mapper1.Agent_Document_Label__c = 'Driver License (Agent)';
            mapper1.Customer_Document_Label__c = 'Driver License (Customer)';
            mapper1.Customer_Facing__c = true;
            mapper1.Applicable_sObject_Type__c = 'VRNA__Policy__c';
            mappers.add(mapper1);

            // Mapper 2: No agent label (should fallback to Document_Label__c)
            Document_Mapper__c mapper2 = new Document_Mapper__c();
            mapper2.Document_Label__c = 'Loss Runs';
            mapper2.VDocs_GenCode__c = 'LOSSRUN';
            mapper2.Customer_Document_Label__c = 'Claims History';
            mapper2.Customer_Facing__c = true;
            mapper2.Applicable_sObject_Type__c = 'VRNA__Policy__c';
            mappers.add(mapper2);

            // Mapper 3: No labels at all (both should fallback)
            Document_Mapper__c mapper3 = new Document_Mapper__c();
            mapper3.Document_Label__c = 'Certificate of Insurance';
            mapper3.VDocs_GenCode__c = 'COI';
            mapper3.Customer_Facing__c = false;
            mapper3.Applicable_sObject_Type__c = 'VRNA__Policy__c';
            mappers.add(mapper3);

            insert mappers;

            Test.startTest();
            List<Id> mapperIds = new List<Id>{ mapper1.Id, mapper2.Id, mapper3.Id };
            List<RI_DocumentItemService.DocumentItemRequest> requests = RI_DocumentItemController.createRequestsFromMappers(
                mapperIds
            );
            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'Agent - Manual'
            );
            Test.stopTest();

            System.assertEquals(3, items.size(), 'Should create 3 items');

            List<Document_Item__c> createdItems = [
                SELECT Document_Type__c, Agent_Document_Label__c, Customer_Document_Label__c
                FROM Document_Item__c
                WHERE Id IN :items
                ORDER BY Document_Type__c
            ];

            // ORDER: COI (index 0), DRVLIC (index 1), LOSSRUN (index 2)

            // Verify mapper3 (COI) - both fallback
            System.assertEquals(
                'Certificate of Insurance',
                createdItems[0].Agent_Document_Label__c,
                'Agent label should fallback'
            );
            System.assertEquals(
                null,
                createdItems[0].Customer_Document_Label__c,
                'Customer label should be null when not set'
            );

            // Verify mapper1 (Driver License - DRVLIC) - has explicit labels
            System.assertEquals(
                'Driver License (Agent)',
                createdItems[1].Agent_Document_Label__c,
                'Agent label should match mapper'
            );
            System.assertEquals(
                'Driver License (Customer)',
                createdItems[1].Customer_Document_Label__c,
                'Customer label should match mapper'
            );

            // Verify mapper2 (Loss Runs - LOSSRUN) - agent label fallback
            System.assertEquals(
                'Loss Runs',
                createdItems[2].Agent_Document_Label__c,
                'Agent label should fallback to Document_Label__c'
            );
            System.assertEquals(
                'Claims History',
                createdItems[2].Customer_Document_Label__c,
                'Customer label should match mapper'
            );
        }
    }

    /**
     * @description Test re-requesting cancelled document
     */
    @isTest
    static void testReRequestCancelledDocument() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            // Create and cancel a document item
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'Agent - Manual'
            );

            RI_DocumentItemController.markAsCancelled(items[0].Id);

            Test.startTest();
            // Re-create the same document type
            List<RI_DocumentItemService.DocumentItemRequest> newRequests = createRequestsFromMapper(mapper.Id);
            RI_DocumentItemController.createDocumentItems(testPolicy.Id, 'Policy', newRequests, 'Agent - Manual');
            Test.stopTest();

            // Should have 2 items total (1 cancelled, 1 new pending)
            List<Document_Item__c> allItems = RI_DocumentItemController.getDocumentItems(testPolicy.Id, 'Policy');
            System.assertEquals(2, allItems.size(), 'Should have 2 items (1 cancelled, 1 new)');

            Integer cancelledCount = 0;
            Integer pendingCount = 0;
            for (Document_Item__c item : allItems) {
                if (item.Status__c == 'Cancelled') {
                    cancelledCount++;
                }
                if (item.Status__c == 'Pending') {
                    pendingCount++;
                }
            }
            System.assertEquals(1, cancelledCount, 'Should have 1 cancelled item');
            System.assertEquals(1, pendingCount, 'Should have 1 pending item');
        }
    }

    /**
     * @description Test creating ad-hoc document request (not from mapper)
     */
    @isTest
    static void testCreateAdHocDocumentItem() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();

        System.runAs(testUser) {
            // Create request manually without mapper
            RI_DocumentItemService.DocumentItemRequest req = new RI_DocumentItemService.DocumentItemRequest();
            req.documentType = 'Other Document';
            req.vdocsGenCode = 'OTH';
            req.description = 'Ad-hoc uploaded document';
            req.isInternal = false;
            req.needsESign = false;
            req.isRequired = false;
            req.agentLabel = 'Other Doc (Agent View)';
            req.customerLabel = 'Other Doc (Customer View)';

            Test.startTest();
            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                new List<RI_DocumentItemService.DocumentItemRequest>{ req },
                'Agent - Upload'
            );
            Test.stopTest();

            System.assertEquals(1, items.size(), 'Should create 1 ad-hoc document item');
            System.assertEquals('Other Document', items[0].Document_Type__c, 'Document type should match request');
            System.assertEquals('OTH', items[0].VDocs_GenCode__c, 'GenCode should match request');
            System.assertEquals(
                'Other Doc (Agent View)',
                items[0].Agent_Document_Label__c,
                'Agent label should match request'
            );
            System.assertEquals(
                'Other Doc (Customer View)',
                items[0].Customer_Document_Label__c,
                'Customer label should match request'
            );
        }
    }

    /**
     * @description Test complete upload workflow
     */
    @isTest
    static void testCompleteUploadWorkflow() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            // Create document item in pending state
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'Agent - Manual'
            );

            System.assertEquals('Pending', items[0].Status__c, 'Initial status should be Pending');

            Test.startTest();

            // Test markAsRequested first
            RI_DocumentItemController.markAsRequested(items[0].Id);
            Document_Item__c requestedItem = [
                SELECT Status__c, Request_Date__c, Requested_By__c
                FROM Document_Item__c
                WHERE Id = :items[0].Id
            ];
            System.assertEquals('Requested', requestedItem.Status__c, 'Status should be Requested');
            System.assertNotEquals(null, requestedItem.Request_Date__c, 'Request date should be set');
            System.assertNotEquals(null, requestedItem.Requested_By__c, 'Requested by should be set');

            // Then upload the file
            Document_Item__c uploadSeed = [SELECT Id FROM Document_Item__c WHERE Id = :items[0].Id];
            uploadSeed.VDocs_Document_ID__c = 'VD-UPLOAD-789';
            update uploadSeed;
            Document_Item__c uploadedItem = RI_DocumentItemController.markAsUploaded(
                items[0].Id,
                'VD-UPLOAD-789',
                'application.pdf'
            );
            Test.stopTest();

            System.assertEquals('Uploaded', uploadedItem.Status__c, 'Status should be Uploaded after upload');
            System.assertEquals('VD-UPLOAD-789', uploadedItem.VDocs_Document_ID__c, 'VDocs ID should be set');
            System.assertNotEquals(null, uploadedItem.Completed_Date__c, 'Completed date should be set');
        }
    }

    /**
     * @description Test query includes all required fields
     */
    @isTest
    static void testGetDocumentItemsIncludesAllFields() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            RI_DocumentItemController.createDocumentItems(testPolicy.Id, 'Policy', requests, 'Agent - Manual');

            Test.startTest();
            List<Document_Item__c> items = RI_DocumentItemController.getDocumentItems(testPolicy.Id, 'Policy');
            Test.stopTest();

            System.assertEquals(1, items.size(), 'Should retrieve 1 item');
            Document_Item__c item = items[0];

            // Verify all key fields are populated/accessible
            System.assertNotEquals(null, item.Parent_Record_Id__c, 'Parent Record ID should be accessible');
            System.assertNotEquals(null, item.Parent_Object_Type__c, 'Parent Object Type should be accessible');
            System.assertNotEquals(null, item.Document_Type__c, 'Document Type should be accessible');
            System.assertNotEquals(null, item.Agent_Document_Label__c, 'Agent label should be accessible');
            System.assertNotEquals(null, item.Customer_Document_Label__c, 'Customer label should be accessible');
        }
    }

    /**
     * @description Test document delete with reason note
     */
    @IsTest
    static void testDocumentDeleteWithReason() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            Test.startTest();
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'Agent - Manual'
            );
            Document_Item__c seeded = items[0];
            seeded.VDocs_Document_ID__c = 'VD-DELETE-001';
            update seeded;
            RI_DocumentItemController.markAsUploadedWithNote(
                items[0].Id,
                'VD-DELETE-001',
                'test.pdf',
                'Uploading file for testing deletion'
            );
            RI_DocumentItemController.updateDocumentStatusWithReason(
                items[0].Id,
                'Deleted',
                null,
                null,
                null,
                'Agent deleted because information incomplete'
            );
            List<Document_Item__c> deletedItems = [
                SELECT Id, Status__c, Cancelled_Date__c, Cancelled_By__c, Notes__c
                FROM Document_Item__c
                WHERE Id = :items[0].Id
            ];
            System.assertEquals(1, deletedItems.size(), 'Should retrieve the deleted document item');
            System.assertEquals('Deleted', deletedItems[0].Status__c, 'Status should be Deleted');
            System.assertNotEquals(null, deletedItems[0].Cancelled_Date__c, 'Cancelled date should be set');
            System.assertEquals(
                UserInfo.getUserId(),
                deletedItems[0].Cancelled_By__c,
                'Cancelled by should be current user'
            );
            System.assert(
                deletedItems[0].Notes__c.contains('information incomplete'),
                'Notes should include provided deletion reason'
            );

            Test.stopTest();
        }
    }

    /**
     * @description Test updating status using only e-sign submission id
     */
    @isTest
    static void testUpdateStatusWithESignSubmissionId() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'Agent - Manual'
            );
            // Seed submission id via controller method
            RI_DocumentItemController.markAsESignRequested(items[0].Id, 'ESIGN-TEST-001');

            Test.startTest();
            RI_DocumentItemController.updateDocumentStatusWithReason(
                null,
                'Cancelled',
                null,
                null,
                'ESIGN-TEST-001',
                'Customer cancelled e-sign request'
            );
            Test.stopTest();

            Document_Item__c updatedItem = [
                SELECT Status__c, Cancelled_Date__c, Cancelled_By__c, Notes__c, ESign_Submission_ID__c
                FROM Document_Item__c
                WHERE Id = :items[0].Id
            ];

            System.assertEquals('Cancelled', updatedItem.Status__c, 'Status should update using submission id');
            System.assertNotEquals(null, updatedItem.Cancelled_Date__c, 'Cancelled date should be stamped');
            System.assertEquals(
                UserInfo.getUserId(),
                updatedItem.Cancelled_By__c,
                'Cancelled by should reflect current user'
            );
            System.assert(
                updatedItem.Notes__c.contains('Customer cancelled e-sign request'),
                'Reason should be appended to notes'
            );
            System.assertEquals(
                'ESIGN-TEST-001',
                updatedItem.ESign_Submission_ID__c,
                'Submission id should remain on the record'
            );
        }
    }

    /***
     * @description Test getting e-sign submitters
     */
    @isTest
    static void testGetESignSubmitters() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            // Get test data
            Account testAccount = [SELECT Id FROM Account WHERE Name = :TEST_ACCOUNT_NAME LIMIT 1];
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :testAccount.Id
                LIMIT 1
            ];

            // Create a Document_Item__c with e-sign submission ID
            Document_Item__c docItem = new Document_Item__c(
                Parent_Record_Id__c = testPolicy.Id,
                Parent_Object_Type__c = 'Policy',
                Document_Type__c = 'Test E-Sign Document',
                Status__c = 'E-Sign Requested',
                ESign_Submission_ID__c = '12345',
                VDocs_GenCode__c = 'TESTSIGN'
            );
            insert docItem;

            // Create test ESign_Submission__c records
            List<ESign_Submission__c> submissions = new List<ESign_Submission__c>();
            submissions.add(
                new ESign_Submission__c(
                    Submission_ID__c = '12345',
                    Recipient_Name__c = 'John Doe',
                    Recipient_Email__c = 'john@example.com',
                    Role__c = 'Recipient',
                    Status__c = 'sent',
                    Sent_At__c = DateTime.now(),
                    Template_Name__c = 'Test Template',
                    Document_Type__c = 'Test E-Sign Document'
                )
            );
            submissions.add(
                new ESign_Submission__c(
                    Submission_ID__c = '12345',
                    Recipient_Name__c = 'Jane Smith',
                    Recipient_Email__c = 'jane@example.com',
                    Role__c = 'Second Party',
                    Status__c = 'completed',
                    Sent_At__c = DateTime.now(),
                    Completed_At__c = DateTime.now(),
                    Template_Name__c = 'Test Template',
                    Document_Type__c = 'Test E-Sign Document'
                )
            );
            insert submissions;

            Test.startTest();
            List<ESign_Submission__c> result = RI_DocumentItemController.getESignSubmitters('12345');
            Test.stopTest();

            System.assertEquals(2, result.size(), 'Should return 2 submitters');
            System.assertEquals('John Doe', result[0].Recipient_Name__c, 'First submitter should be John Doe');
            System.assertEquals('Jane Smith', result[1].Recipient_Name__c, 'Second submitter should be Jane Smith');
        }
    }

    /**
     * @description Test getting e-sign submitters with empty submission ID
     */
    @isTest
    static void testGetESignSubmittersEmptySubmissionId() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Test.startTest();
            List<ESign_Submission__c> result = RI_DocumentItemController.getESignSubmitters('');
            Test.stopTest();

            System.assertEquals(0, result.size(), 'Should return empty list for blank submission ID');
        }
    }

    // /**
    //  * @description Test creating document items from GenCodes - success case
    //  */
    // @isTest
    // static void testCreateDocumentItemsFromGenCodesSuccess() {
    //     User testUser = getTestUser();
    //     VRNA__Policy__c testPolicy = getTestPolicy();

    //     System.runAs(testUser) {
    //         Test.startTest();
    //         Map<String, String> documentTypeMap = new Map<String, String>{
    //             'ACORD125' => 'ACORD 125',
    //             'SIGAPP' => 'Signed Application'
    //         };
    //         String otherDocuments = 'Custom Doc 1, Custom Doc 2';
    //         List<Document_Item__c> items = RI_DocumentItemController.createDocumentItemsFromGenCodes(
    //             testPolicy.Id,
    //             'Policy',
    //             documentTypeMap,
    //             otherDocuments
    //         );
    //         Test.stopTest();

    //         System.assertEquals(4, items.size(), 'Should create 4 document items (2 from map + 2 from other docs)');
    //         System.assertEquals('Requested', items[0].Status__c, 'Status should be Requested');
    //         System.assertEquals('Customer Request', items[0].Source__c, 'Source should be Customer Request');
    //         System.assertEquals(String.valueOf(testPolicy.Id), items[0].Parent_Record_Id__c, 'Parent should be policy');
    //         System.assertEquals('Policy', items[0].Parent_Object_Type__c, 'Parent type should be Policy');

    //         // Verify GenCode items
    //         Set<String> genCodes = new Set<String>();
    //         Integer otherDocCount = 0;
    //         for (Document_Item__c item : items) {
    //             genCodes.add(item.VDocs_GenCode__c);
    //             if (item.VDocs_GenCode__c == 'OTH') {
    //                 otherDocCount++;
    //                 System.assertEquals('Requested', item.Status__c, 'Other doc status should be Requested');
    //             }
    //         }
    //         System.assert(genCodes.contains('ACORD125'), 'Should contain ACORD125');
    //         System.assert(genCodes.contains('SIGAPP'), 'Should contain SIGAPP');
    //         System.assertEquals(2, otherDocCount, 'Should have 2 other document items');
    //     }
    // }

    /**
     * @description Test creating document items from GenCodes - failure case with empty/null map
     */
    @isTest
    static void testCreateDocumentItemsFromGenCodesFailure() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();

        System.runAs(testUser) {
            Test.startTest();
            // Test with null map
            List<Document_Item__c> itemsNull = RI_DocumentItemController.createDocumentItemsFromGenCodes(
                testPolicy.Id,
                'Policy',
                null,
                null
            );
            System.assertEquals(0, itemsNull.size(), 'Should return empty list for null map');

            // Test with empty map
            Map<String, String> emptyMap = new Map<String, String>();
            List<Document_Item__c> itemsEmpty = RI_DocumentItemController.createDocumentItemsFromGenCodes(
                testPolicy.Id,
                'Policy',
                emptyMap,
                null
            );
            System.assertEquals(0, itemsEmpty.size(), 'Should return empty list for empty map');
            Test.stopTest();
        }
    }

    /**
     * @description Test that mapper is found by gen code when mapperId is not provided
     */
    @isTest
    static void testCreateDocumentItemsWithMapperLookupByGenCode() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            Test.startTest();
            // Create request without mapperId but with vdocsGenCode
            RI_DocumentItemService.DocumentItemRequest request = new RI_DocumentItemService.DocumentItemRequest();
            request.mapperId = null; // Not provided
            request.documentType = 'Test Document Type'; // Will be overridden by mapper
            request.vdocsGenCode = TEST_VDOCS_GENCODE; // This should trigger mapper lookup
            request.description = null; // Will be set from mapper
            request.isInternal = null; // Will be set from mapper
            request.needsESign = null; // Will be set from mapper
            request.isRequired = null; // Will be set from mapper
            request.agentLabel = null; // Will be set from mapper
            request.customerLabel = null; // Will be set from mapper

            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                new List<RI_DocumentItemService.DocumentItemRequest>{ request },
                'Agent - Manual'
            );
            Test.stopTest();

            // Verify mapper properties were applied
            System.assertEquals(1, items.size(), 'Should create 1 document item');

            // Query the created item to verify mapper properties
            Document_Item__c createdItem = [
                SELECT
                    Id,
                    Document_Type__c,
                    VDocs_GenCode__c,
                    Agent_Document_Label__c,
                    Customer_Document_Label__c,
                    Is_Required__c,
                    Needs_ESign__c,
                    Document_Description__c
                FROM Document_Item__c
                WHERE Id = :items[0].Id
            ];

            System.assertEquals(TEST_DOC_TYPE, createdItem.Document_Type__c, 'Document type should be from mapper');
            System.assertEquals(TEST_VDOCS_GENCODE, createdItem.VDocs_GenCode__c, 'Gen code should match');
            System.assertEquals(
                'Signed App (Agent)',
                createdItem.Agent_Document_Label__c,
                'Agent label should be from mapper'
            );
            System.assertEquals(
                'Signed App (Customer)',
                createdItem.Customer_Document_Label__c,
                'Customer label should be from mapper'
            );
            System.assertEquals(true, createdItem.Needs_ESign__c, 'Needs_ESign should be from mapper');
        }
    }

    /**
     * @description Test that mapper ID is set when mapperId is provided in request
     */
    @isTest
    static void testCreateDocumentItemsWithMapperIdProvided() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            Test.startTest();
            // Create request with mapperId provided
            RI_DocumentItemService.DocumentItemRequest request = new RI_DocumentItemService.DocumentItemRequest();
            request.mapperId = mapper.Id; // Provided
            request.documentType = 'Custom Document Type';
            request.vdocsGenCode = TEST_VDOCS_GENCODE;
            request.description = 'Custom Description';
            request.isInternal = false;
            request.needsESign = false;
            request.isRequired = false;
            request.agentLabel = 'Custom Agent Label';
            request.customerLabel = 'Custom Customer Label';

            List<Document_Item__c> items = RI_DocumentItemController.createDocumentItems(
                testPolicy.Id,
                'Policy',
                new List<RI_DocumentItemService.DocumentItemRequest>{ request },
                'Agent - Manual'
            );
            Test.stopTest();

            System.assertEquals(1, items.size(), 'Should create 1 document item');
            // When mapperId is provided, request values should be preserved
            System.assertEquals(
                'Custom Document Type',
                items[0].Document_Type__c,
                'Document type should be from request'
            );
            System.assertEquals(
                'Custom Description',
                items[0].Document_Description__c,
                'Description should be from request'
            );
            System.assertEquals(
                'Custom Agent Label',
                items[0].Agent_Document_Label__c,
                'Agent label should be from request'
            );
        }
    }
}
