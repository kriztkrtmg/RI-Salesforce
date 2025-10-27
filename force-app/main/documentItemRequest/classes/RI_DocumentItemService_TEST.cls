/**
 * @description Test class for RI_DocumentItemService
 * @author Arijeet
 * @group Document Management
 * @last modified on 10-26-2025
 */
@isTest
private class RI_DocumentItemService_TEST {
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
        return RI_DocumentItemService.createRequestsFromMappers(new List<Id>{ mapperId });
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
            List<Document_Item__c> items = RI_DocumentItemService.createDocumentItems(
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
            List<Document_Item__c> items = RI_DocumentItemService.createDocumentItems(
                testAccount.Id,
                'Account',
                requests,
                'Customer Portal'
            );
            Test.stopTest();

            System.assertEquals(1, items.size(), 'Should create 1 document item');
            System.assertEquals(String.valueOf(testAccount.Id), items[0].Parent_Record_Id__c, 'Parent should be account');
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
            List<Document_Item__c> items = RI_DocumentItemService.createDocumentItems(
                testSubmission.Id,
                'Submission',
                requests,
                'System - Automation'
            );
            Test.stopTest();

            System.assertEquals(1, items.size(), 'Should create 1 document item');
            System.assertEquals(String.valueOf(testSubmission.Id), items[0].Parent_Record_Id__c, 'Parent should be submission');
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
                RI_DocumentItemService.createDocumentItems(
                    testPolicy.Id,
                    'InvalidType',
                    requests,
                    'Agent - Manual'
                );
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (Exception ex) {
                System.Assert.isNotNull(ex.getMessage(),'Should throw error for invalid parent type');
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
            List<Document_Item__c> items = RI_DocumentItemService.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'Agent - Manual'
            );

            Test.startTest();
            Document_Item__c updatedItem = RI_DocumentItemService.markAsUploaded(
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
            List<Document_Item__c> items = RI_DocumentItemService.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'E-Sign'
            );

            Test.startTest();
            RI_DocumentItemService.markAsESignRequested(items[0].Id, 'ES-TEST-MARK-001');
            Test.stopTest();

            Document_Item__c updatedItem = [
                SELECT Status__c, ESign_Submission_ID__c, Request_Date__c
                FROM Document_Item__c
                WHERE Id = :items[0].Id
            ];
            System.assertEquals('E-Sign Requested', updatedItem.Status__c, 'Status should be E-Sign Requested');
            System.assertEquals('ES-TEST-MARK-001', updatedItem.ESign_Submission_ID__c, 'E-Sign Submission ID should be set');
            System.assertNotEquals(null, updatedItem.Request_Date__c, 'Request date should be set');
        }
    }

    /**
     * @description Test update from e-sign webhook - Completed
     */
    @isTest
    static void testUpdateFromESignWebhookCompleted() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            // Create a document item
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            List<Document_Item__c> items = RI_DocumentItemService.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'E-Sign'
            );

            // Mark as e-sign requested
            RI_DocumentItemService.markAsESignRequested(items[0].Id, 'ES-TEST-123');

            Test.startTest();
            RI_DocumentItemService.updateFromESignWebhook('ES-TEST-123', 'Completed');
            Test.stopTest();

            Document_Item__c updatedItem = [SELECT Status__c, Completed_Date__c FROM Document_Item__c WHERE Id = :items[0].Id];
            System.assertEquals('E-Sign Completed', updatedItem.Status__c, 'Status should be E-Sign Completed');
            System.assertNotEquals(null, updatedItem.Completed_Date__c, 'Completed date should be set');
        }
    }

    /**
     * @description Test update from e-sign webhook - Declined
     */
    @isTest
    static void testUpdateFromESignWebhookDeclined() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            List<Document_Item__c> items = RI_DocumentItemService.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'E-Sign'
            );

            // Mark as e-sign requested
            RI_DocumentItemService.markAsESignRequested(items[0].Id, 'ES-TEST-456');

            Test.startTest();
            RI_DocumentItemService.updateFromESignWebhook('ES-TEST-456', 'Declined');
            Test.stopTest();

            Document_Item__c updatedItem = [SELECT Status__c FROM Document_Item__c WHERE Id = :items[0].Id];
            System.assertEquals('Declined', updatedItem.Status__c, 'Status should be Declined');
        }
    }

    /**
     * @description Test update from e-sign webhook - Cancelled
     */
    @isTest
    static void testUpdateFromESignWebhookCancelled() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            List<Document_Item__c> items = RI_DocumentItemService.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'E-Sign'
            );

            // Mark as e-sign requested
            RI_DocumentItemService.markAsESignRequested(items[0].Id, 'ES-TEST-789');

            Test.startTest();
            RI_DocumentItemService.updateFromESignWebhook('ES-TEST-789', 'Cancelled');
            Test.stopTest();

            Document_Item__c updatedItem = [SELECT Status__c FROM Document_Item__c WHERE Id = :items[0].Id];
            System.assertEquals('Cancelled', updatedItem.Status__c, 'Status should be Cancelled');
        }
    }

    /**
     * @description Test update from e-sign webhook with non-existent ID
     */
    @isTest
    static void testUpdateFromESignWebhookNotFound() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            // Should not throw error, just log and return
            RI_DocumentItemService.updateFromESignWebhook('ES-NONEXISTENT', 'Completed');
            Test.stopTest();

            // No assertion - just ensure no exception thrown
            System.assert(true, 'Should handle non-existent e-sign ID gracefully');
        }
    }

    /**
     * @description Test getting document items for Policy
     */
    @isTest
    static void testGetDocumentItemsForPolicy() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = getTestPolicy();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            // Create some document items
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            RI_DocumentItemService.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'Agent - Manual'
            );

            Test.startTest();
            List<Document_Item__c> items = RI_DocumentItemService.getDocumentItems(
                testPolicy.Id,
                'Policy'
            );
            Test.stopTest();

            System.assertEquals(1, items.size(), 'Should retrieve 1 document item');
            System.assertEquals(String.valueOf(testPolicy.Id), items[0].Parent_Record_Id__c, 'Parent should match');
        }
    }

    /**
     * @description Test getting document items for Account
     */
    @isTest
    static void testGetDocumentItemsForAccount() {
        User testUser = getTestUser();
        Account testAccount = getTestAccount();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            RI_DocumentItemService.createDocumentItems(
                testAccount.Id,
                'Account',
                requests,
                'Agent - Manual'
            );

            Test.startTest();
            List<Document_Item__c> items = RI_DocumentItemService.getDocumentItems(
                testAccount.Id,
                'Account'
            );
            Test.stopTest();

            System.assertEquals(1, items.size(), 'Should retrieve 1 document item');
            System.assertEquals('Account', items[0].Parent_Object_Type__c, 'Parent type should be Account');
        }
    }

    /**
     * @description Test getting document items for Submission
     */
    @isTest
    static void testGetDocumentItemsForSubmission() {
        User testUser = getTestUser();
        Underwriting_Submission__c testSubmission = getTestSubmission();
        Document_Mapper__c mapper = getTestMapper();

        System.runAs(testUser) {
            List<RI_DocumentItemService.DocumentItemRequest> requests = createRequestsFromMapper(mapper.Id);
            RI_DocumentItemService.createDocumentItems(
                testSubmission.Id,
                'Submission',
                requests,
                'Agent - Bulk'
            );

            Test.startTest();
            List<Document_Item__c> items = RI_DocumentItemService.getDocumentItems(
                testSubmission.Id,
                'Submission'
            );
            Test.stopTest();

            System.assertEquals(1, items.size(), 'Should retrieve 1 document item');
            System.assertEquals('Submission', items[0].Parent_Object_Type__c, 'Parent type should be Submission');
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
            List<RI_DocumentItemService.DocumentItemRequest> requests = RI_DocumentItemService.createRequestsFromMappers(mapperIds);
            List<Document_Item__c> items = RI_DocumentItemService.createDocumentItems(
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
            List<RI_DocumentItemService.DocumentItemRequest> requests = RI_DocumentItemService.createRequestsFromMappers(new List<Id>{ mapper.Id });
            List<Document_Item__c> items = RI_DocumentItemService.createDocumentItems(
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
            RI_DocumentItemService.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests,
                'Agent - Manual'
            );

            List<RI_DocumentItemService.DocumentItemRequest> requests2 = createRequestsFromMapper(mapper.Id);
            RI_DocumentItemService.createDocumentItems(
                testPolicy.Id,
                'Policy',
                requests2,
                'E-Sign'
            );

            Test.startTest();
            List<Document_Item__c> items = RI_DocumentItemService.getDocumentItems(
                testPolicy.Id,
                'Policy'
            );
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
                RI_DocumentItemService.markAsUploaded(
                    RI_TestUtility.getFakeId(Document_Item__c.SObjectType),
                    'VD-12345',
                    'test.pdf'
                );
                System.assert(false, 'Should have thrown exception');
            } catch (Exception ex) {
                System.assert(true, 'Should throw exception for invalid ID');
            }
            Test.stopTest();
        }
    }
}

