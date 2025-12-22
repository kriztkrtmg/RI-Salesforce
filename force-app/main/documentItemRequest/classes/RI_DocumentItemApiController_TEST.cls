/**
 * @description Test class for RI_DocumentItemApiController
 * @author Sankalpa KC
 * @group Document Management
 * @last modified on 11-21-2025
 */
@isTest
private class RI_DocumentItemApiController_TEST {
    private static final String TEST_ACCOUNT_NAME = 'Test Account for API';
    private static final String TEST_DOC_TYPE = 'Test Document';
    private static final String TEST_VDOCS_DOC_ID = 'VDOCS123456';
    private static final String TEST_FILE_NAME = 'test-document.pdf';
    private static final String TEST_NOTE = 'Test note for document upload';

    @testSetup
    static void setup() {
        List<User> testUsers = new List<User>();

        // Create test user with RNG Producer profile
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
        User user = RI_TestUtility.createUser('Test', 'UserAPI', profileId);
        user.Username = 'test.docitem.api@yopmail.com';
        user.Email = 'test.docitem.api@yopmail.com';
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

            // Create test Document_Item__c
            Document_Item__c docItem = new Document_Item__c();
            docItem.Parent_Record_Id__c = String.valueOf(testPolicy.Id);
            docItem.Parent_Object_Type__c = 'Policy';
            docItem.Document_Type__c = TEST_DOC_TYPE;
            docItem.VDocs_GenCode__c = 'TEST';
            docItem.Status__c = 'Pending';
            docItem.Is_Required__c = true;
            docItem.Is_Internal__c = false;
            docItem.Needs_ESign__c = false;
            docItem.Source__c = 'Test';
            insert docItem;
        }
    }

    // Helper to get test user
    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Email = 'test.docitem.api@yopmail.com' LIMIT 1];
    }

    // Helper to get test Document_Item__c
    private static Document_Item__c getTestDocumentItem() {
        return [
            SELECT Id, Status__c, VDocs_Document_ID__c, Uploaded_File_Name__c, Notes__c
            FROM Document_Item__c
            WHERE Document_Type__c = :TEST_DOC_TYPE
            LIMIT 1
        ];
    }

    /**
     * @description Test successful markAsUploadedWithNote
     */
    @isTest
    static void testMarkAsUploadedWithNoteSuccess() {
        User testUser = getTestUser();
        Document_Item__c docItem = getTestDocumentItem();

        System.runAs(testUser) {
            // Prepare request
            RI_DocumentItemApiController.DocumentItemMarkerRequestWithNote request = new RI_DocumentItemApiController.DocumentItemMarkerRequestWithNote();
            request.itemId = docItem.Id;
            request.vdocsDocId = TEST_VDOCS_DOC_ID;
            request.fileName = TEST_FILE_NAME;
            request.note = TEST_NOTE;

            // Setup REST context
            RestRequest req = new RestRequest();
            req.requestURI = URL.getOrgDomainUrl() + '/services/apexrest/public/api/v1/document/item/marker';
            req.httpMethod = 'POST';
            req.requestBody = Blob.valueOf(JSON.serialize(request));
            RestContext.request = req;
            RestContext.response = new RestResponse();

            Test.startTest();
            RI_DocumentItemApiController.markAsUploadedWithNote();
            Test.stopTest();

            // Assert response
            System.assertEquals(200, RestContext.response.statusCode, 'Status code should be 200');

            // Verify response body
            String responseBody = RestContext.response.responseBody.toString();
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
            System.assertEquals(200, responseMap.get('statusCode'), 'Response status code should be 200');

            // Verify document item was updated
            Document_Item__c updatedItem = [
                SELECT Id, Status__c, VDocs_Document_ID__c, Uploaded_File_Name__c, Notes__c
                FROM Document_Item__c
                WHERE Id = :docItem.Id
            ];
            System.assertEquals('Received', updatedItem.Status__c, 'Status should be Received');
            System.assertEquals(TEST_VDOCS_DOC_ID, updatedItem.VDocs_Document_ID__c, 'VDocs Doc ID should match');
            System.assertEquals(TEST_FILE_NAME, updatedItem.Uploaded_File_Name__c, 'File name should match');
            System.assert(updatedItem.Notes__c.contains(TEST_NOTE), 'Notes should contain the test note');
        }
    }

    /**
     * @description Test markAsUploadedWithNote with null request body
     */
    @isTest
    static void testMarkAsUploadedWithNoteNullRequestBody() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            // Setup REST context with null request body
            RestRequest req = new RestRequest();
            req.requestURI = URL.getOrgDomainUrl() + '/services/apexrest/public/api/v1/document/item/marker';
            req.httpMethod = 'POST';
            req.requestBody = null;
            RestContext.request = req;
            RestContext.response = new RestResponse();

            Test.startTest();
            RI_DocumentItemApiController.markAsUploadedWithNote();
            Test.stopTest();

            // Assert error response
            System.assertEquals(400, RestContext.response.statusCode, 'Status code should be 400');

            // Verify response body contains error
            String responseBody = RestContext.response.responseBody.toString();
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
            System.assertEquals(400, responseMap.get('statusCode'), 'Response status code should be 400');
        }
    }

    /**
     * @description Test markAsUploadedWithNote with empty request body
     */
    @isTest
    static void testMarkAsUploadedWithNoteEmptyRequestBody() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            // Setup REST context with empty request body
            RestRequest req = new RestRequest();
            req.requestURI = URL.getOrgDomainUrl() + '/services/apexrest/public/api/v1/document/item/marker';
            req.httpMethod = 'POST';
            req.requestBody = Blob.valueOf('');
            RestContext.request = req;
            RestContext.response = new RestResponse();

            Test.startTest();
            RI_DocumentItemApiController.markAsUploadedWithNote();
            Test.stopTest();

            // Assert error response
            System.assertEquals(400, RestContext.response.statusCode, 'Status code should be 400');

            // Verify response body contains error
            String responseBody = RestContext.response.responseBody.toString();
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
            System.assertEquals(400, responseMap.get('statusCode'), 'Response status code should be 400');
        }
    }

    /**
     * @description Test markAsUploadedWithNote with invalid JSON
     */
    @isTest
    static void testMarkAsUploadedWithNoteInvalidJSON() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            // Setup REST context with invalid JSON
            RestRequest req = new RestRequest();
            req.requestURI = URL.getOrgDomainUrl() + '/services/apexrest/public/api/v1/document/item/marker';
            req.httpMethod = 'POST';
            req.requestBody = Blob.valueOf('{ invalid json }');
            RestContext.request = req;
            RestContext.response = new RestResponse();

            Test.startTest();
            RI_DocumentItemApiController.markAsUploadedWithNote();
            Test.stopTest();

            // Assert error response
            System.assertEquals(500, RestContext.response.statusCode, 'Status code should be 500');

            // Verify response body contains error
            String responseBody = RestContext.response.responseBody.toString();
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
            System.assertEquals(500, responseMap.get('statusCode'), 'Response status code should be 500');
        }
    }

    /**
     * @description Test markAsUploadedWithNote with missing required fields
     */
    @isTest
    static void testMarkAsUploadedWithNoteMissingFields() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            // Prepare request with missing itemId
            Map<String, Object> requestMap = new Map<String, Object>();
            requestMap.put('vdocsDocId', TEST_VDOCS_DOC_ID);
            requestMap.put('fileName', TEST_FILE_NAME);

            // Setup REST context
            RestRequest req = new RestRequest();
            req.requestURI = URL.getOrgDomainUrl() + '/services/apexrest/public/api/v1/document/item/marker';
            req.httpMethod = 'POST';
            req.requestBody = Blob.valueOf(JSON.serialize(requestMap));
            RestContext.request = req;
            RestContext.response = new RestResponse();

            Test.startTest();
            RI_DocumentItemApiController.markAsUploadedWithNote();
            Test.stopTest();

            // Assert error response (will fail when trying to call service with null itemId)
            System.assertNotEquals(200, RestContext.response.statusCode, 'Status code should not be 200');
        }
    }

    /**
     * @description Test markAsUploadedWithNote with invalid document item ID
     */
    @isTest
    static void testMarkAsUploadedWithNoteInvalidItemId() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            // Prepare request with invalid itemId (non-existent ID)
            RI_DocumentItemApiController.DocumentItemMarkerRequestWithNote request = new RI_DocumentItemApiController.DocumentItemMarkerRequestWithNote();
            request.itemId = RI_TestUtility.getFakeId(Document_Item__c.SObjectType); // Fake ID that doesn't exist
            request.vdocsDocId = TEST_VDOCS_DOC_ID;
            request.fileName = TEST_FILE_NAME;
            request.note = TEST_NOTE;

            // Setup REST context
            RestRequest req = new RestRequest();
            req.requestURI = URL.getOrgDomainUrl() + '/services/apexrest/public/api/v1/document/item/marker';
            req.httpMethod = 'POST';
            req.requestBody = Blob.valueOf(JSON.serialize(request));
            RestContext.request = req;
            RestContext.response = new RestResponse();

            Test.startTest();
            RI_DocumentItemApiController.markAsUploadedWithNote();
            Test.stopTest();

            // Assert error response
            System.assertNotEquals(200, RestContext.response.statusCode, 'Status code should not be 200');
        }
    }

    /**
     * @description Test markAsUploadedWithNote without note (note is optional)
     */
    @isTest
    static void testMarkAsUploadedWithNoteWithoutNote() {
        User testUser = getTestUser();
        Document_Item__c docItem = getTestDocumentItem();

        System.runAs(testUser) {
            // Prepare request without note
            RI_DocumentItemApiController.DocumentItemMarkerRequestWithNote request = new RI_DocumentItemApiController.DocumentItemMarkerRequestWithNote();
            request.itemId = docItem.Id;
            request.vdocsDocId = TEST_VDOCS_DOC_ID;
            request.fileName = TEST_FILE_NAME;
            request.note = null;

            // Setup REST context
            RestRequest req = new RestRequest();
            req.requestURI = URL.getOrgDomainUrl() + '/services/apexrest/public/api/v1/document/item/marker';
            req.httpMethod = 'POST';
            req.requestBody = Blob.valueOf(JSON.serialize(request));
            RestContext.request = req;
            RestContext.response = new RestResponse();

            Test.startTest();
            RI_DocumentItemApiController.markAsUploadedWithNote();
            Test.stopTest();

            // Assert response
            System.assertEquals(200, RestContext.response.statusCode, 'Status code should be 200');

            // Verify document item was updated
            Document_Item__c updatedItem = [
                SELECT Id, Status__c, VDocs_Document_ID__c, Uploaded_File_Name__c
                FROM Document_Item__c
                WHERE Id = :docItem.Id
            ];
            System.assertEquals('Received', updatedItem.Status__c, 'Status should be Received');
            System.assertEquals(TEST_VDOCS_DOC_ID, updatedItem.VDocs_Document_ID__c, 'VDocs Doc ID should match');
            System.assertEquals(TEST_FILE_NAME, updatedItem.Uploaded_File_Name__c, 'File name should match');
        }
    }
}
