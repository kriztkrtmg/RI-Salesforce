/**
 * @description Test class for RI_DocumentUploadController
 * @author Binod Mishra
 * @last modified on 06-12-2025
 */
@isTest
private class RI_DocumentUploadController_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create test event
        Event testEvent = RI_TestUtility.createEvent(testAccount.Id);
        insert testEvent;

        // Create custom setting
        Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c(
            Renegade_Base_URL__c = 'https://test.example.com'
        );
        insert settings;

        // Create Synergy credentials
        RI_Synergy_Creds__c synergyCreds = new RI_Synergy_Creds__c(
            username__c = 'testuser',
            password__c = 'testpass',
            url__c = 'https://test.example.com/auth'
        );
        insert synergyCreds;
    }

    @isTest
    static void testPrepareUploadRequestSuccess() {
        // Arrange
        RI_DocumentUploadRequest request = new RI_DocumentUploadRequest();
        request.fileName = 'test.pdf';
        request.fileExtension = 'pdf';
        request.recordId = [SELECT Id FROM Account LIMIT 1].Id;
        request.documentType = 'TEST';
        request.notes = 'Test notes';
        request.customDocumentTypeName = 'Test Document';

        // Act
        Test.startTest();
        String result = RI_DocumentUploadController.prepareUploadRequest(request);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Upload request should not be null');
    }

    @isTest
    static void testPrepareUploadRequestNullRequest() {
        // Act & Assert
        Test.startTest();
        try {
            RI_DocumentUploadController.prepareUploadRequest(null);
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            System.assertEquals('Script-thrown exception', e.getMessage(), 'Should throw correct error message');
        }
        Test.stopTest();
    }

    @isTest
    static void testSearchDocuments() {
        // Arrange
        Id recordId = [SELECT Id FROM Account LIMIT 1].Id;
        String genCode = 'TEST';
        String keyword = 'test';

        // Create a multi-mock that handles both token and document search requests
        Test.setMock(
            HttpCalloutMock.class,
            new RI_SynergyHttpServiceMock_TEST(
                200,
                'OK',
                new Map<String, String>{
                    'https://test.example.com/auth' => '{"accessToken": "test-token-123", "accessUrl": "https://test.example.com"}',
                    'https://test.example.com/synergy/api/v1/vdocs/file/search' => '[{"fileName": "test.pdf", "description": "Test Document", "addWho": "Test User", "addDate": "2024-03-19", "notes": "Test Notes", "docId": "TEST_DOC_ID"}]'
                }
            )
        );

        // Act
        Test.startTest();
        List<RI_SynergyDocumentSearchResponseDto> result = RI_DocumentUploadController.searchDocuments(
            recordId,
            genCode,
            keyword
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Search results should not be null');
        System.assertEquals(1, result.size(), 'Should return one document');
        System.assertEquals('test.pdf', result[0].fileName, 'File name should match');
    }

    @isTest
    static void testGetSynergyToken() {
        // Mock the HTTP callout
        Map<String, String> responseHeaders = new Map<String, String>{ 'Content-Type' => 'application/json' };
        String mockResponseBody = '{"accessToken": "test-token-123", "accessUrl": "https://test.example.com"}';
        Test.setMock(
            HttpCalloutMock.class,
            new RI_SynergyHttpServiceMock_TEST(200, 'OK', mockResponseBody, responseHeaders)
        );

        // Act
        Test.startTest();
        String token = RI_DocumentUploadController.getSynergyToken();
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, token, 'Token should not be null');
        System.assertEquals('test-token-123', token, 'Token should match expected value');
    }

    @isTest
    static void testGetUploadUrl() {
        // Act
        Test.startTest();
        String url = RI_DocumentUploadController.getUploadUrl();
        Test.stopTest();

        // Assert
        System.assertEquals(
            'https://test.example.com/synergy/api/v1/vdocs/file/upload',
            url,
            'URL should match expected format'
        );
    }

    @isTest
    static void testGetSynergyVDocsBaseUrl() {
        // Act
        Test.startTest();
        String url = RI_DocumentUploadController.getSynergyVDocsBaseUrl();
        Test.stopTest();

        // Assert
        System.assertEquals(
            'https://test.example.com/synergy/api/v1/vdocs/file',
            url,
            'URL should match expected format'
        );
    }

    @isTest
    static void testCreateEvent() {
        // Arrange
        Map<String, Object> eventData = new Map<String, Object>{
            'whatId' => [SELECT Id FROM Account LIMIT 1]
            .Id,
            'subject' => 'Test Event',
            'description' => 'Test Description',
            'documentId' => 'TEST_DOC_ID'
        };

        // Act
        Test.startTest();
        Event result = RI_DocumentUploadController.createEvent(eventData);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Event should not be null');
        System.assertEquals('Test Event', result.Subject, 'Event subject should match');
        System.assertEquals(true, result.Document_E_O_Checked__c, 'Document_E_O_Checked__c should be true');
        System.assertEquals('E&O Notes', result.Type, 'Event type should be E&O Notes');
    }

    @isTest
    static void testIsEAndOEvent() {
        // Arrange
        Id whatId = [SELECT Id FROM Account LIMIT 1].Id;
        String documentId = 'TEST_DOC_ID';

        // Create an E&O event
        Event eAndOEvent = new Event(
            WhatId = whatId,
            Subject = 'Test E&O Event',
            Type = 'E&O Notes',
            Document_E_O_Checked__c = true,
            Veruna_Document_ID__c = documentId,
            StartDateTime = System.now(),
            EndDateTime = System.now().addHours(1)
        );
        insert eAndOEvent;

        // Act
        Test.startTest();
        Boolean result = RI_DocumentUploadController.isEAndOEvent(whatId, documentId);
        Test.stopTest();

        // Assert
        System.assertEquals(true, result, 'Should find existing E&O event');
    }

    @isTest
    static void testGetPrecisBaseUrl() {
        // Act
        Test.startTest();
        String url = RI_DocumentUploadController.getPrecisBaseUrl();
        Test.stopTest();

        // Assert
        System.assertEquals('https://test.example.com/precis/public/api/v1', url, 'URL should match expected format');
    }

    @isTest
    static void testGetUploadedDocuments() {
        // Arrange
        String recordId = [SELECT Id FROM Account LIMIT 1].Id;
        String genCode = 'TEST';
        String keyword = 'test';

        // Create a multi-mock that handles both token and document search requests
        Test.setMock(
            HttpCalloutMock.class,
            new RI_SynergyHttpServiceMock_TEST(
                200,
                'OK',
                new Map<String, String>{
                    'https://test.example.com/auth' => '{"accessToken": "test-token-123", "accessUrl": "https://test.example.com"}',
                    'https://test.example.com/synergy/api/v1/vdocs/file/search' => '[{"fileName": "test.pdf", "description": "Test Document", "addWho": "Test User", "addDate": "2024-03-19", "notes": "Test Notes", "docId": "TEST_DOC_ID"}]'
                }
            )
        );

        // Act
        Test.startTest();
        List<RI_VDocFileResponse> result = RI_DocumentUploadController.getUploadedDocuments(recordId, genCode, keyword);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Uploaded documents should not be null');
        System.assertEquals(1, result.size(), 'Should return one document');
        System.assertEquals('test.pdf', result[0].fileName, 'File name should match');
    }

    @isTest
    static void testGetRemoteUploadUrl() {
        // Act
        Test.startTest();
        String url = RI_DocumentUploadController.getRemoteUploadUrl();
        Test.stopTest();

        // Assert
        System.assertEquals(
            'https://test.example.com/synergy/api/v1/vdocs/file/remoteUpload',
            url,
            'URL should match expected format'
        );
    }

    @isTest
    static void testFetchAndUploadFile() {
        // Arrange
        String fileName = 'test.pdf';
        String fileExtension = 'pdf';
        String fileType = 'QUOTE';
        String fileUrl = 'https://example.com/test.pdf';
        String externalId = 'TEST_EXT_ID';

        // Create a multi-mock that handles both token and remote upload requests
        Test.setMock(
            HttpCalloutMock.class,
            new RI_SynergyHttpServiceMock_TEST(
                200,
                'OK',
                new Map<String, String>{
                    'https://test.example.com/auth' => '{"accessToken": "test-token-123", "accessUrl": "https://test.example.com"}',
                    'https://test.example.com/synergy/api/v1/vdocs/file/remoteUpload' => '{"status": "Success", "docId": "TEST_DOC_ID", "message": "Successfully linked file"}'
                }
            )
        );

        // Create test data
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        RI_DocumentUploadRequest request = new RI_DocumentUploadRequest();
        request.fileName = fileName;
        request.fileExtension = fileExtension;
        request.fileType = fileType;
        request.fileUrl = fileUrl;
        request.externalId = externalId;
        request.recordId = testAccount.Id;
        request.documentType = 'OTH';
        request.customDocumentTypeName = 'Test Document';

        // Act
        Test.startTest();
        HttpResponse result = RI_DocumentUploadController.fetchAndUploadFile(
            fileName,
            fileExtension,
            fileType,
            fileUrl,
            externalId
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertEquals(200, result.getStatusCode(), 'Should return success status code');
        System.assert(
            result.getBody().contains('Successfully linked file'),
            'Response should indicate successful upload'
        );
    }

    @isTest
    static void testFetchAndUploadFileWithNullToken() {
        // Arrange
        String fileName = 'test.pdf';
        String fileExtension = 'pdf';
        String fileType = 'QUOTE';
        String fileUrl = 'https://example.com/test.pdf';
        String externalId = 'TEST_EXT_ID';

        // Create a mock that returns null token
        Test.setMock(
            HttpCalloutMock.class,
            new RI_SynergyHttpServiceMock_TEST(
                401,
                'Unauthorized',
                new Map<String, String>{ 'https://test.example.com/auth' => '{"error": "Invalid credentials"}' }
            )
        );

        // Act
        Test.startTest();
        HttpResponse result = RI_DocumentUploadController.fetchAndUploadFile(
            fileName,
            fileExtension,
            fileType,
            fileUrl,
            externalId
        );
        Test.stopTest();

        // Assert
        System.assertEquals(null, result, 'Should return null when token is not available');
    }

    @isTest
    static void testFetchAndUploadFileWithInvalidUrl() {
        // Arrange
        String fileName = 'test.pdf';
        String fileExtension = 'pdf';
        String fileType = 'QUOTE';
        String fileUrl = 'invalid-url';
        String externalId = 'TEST_EXT_ID';

        // Create a mock that returns token but fails on upload
        Test.setMock(
            HttpCalloutMock.class,
            new RI_SynergyHttpServiceMock_TEST(
                200,
                'OK',
                new Map<String, String>{
                    'https://test.example.com/auth' => '{"accessToken": "test-token-123", "accessUrl": "https://test.example.com"}',
                    'https://test.example.com/synergy/api/v1/vdocs/file/remoteUpload' => '{"error": "Invalid file URL"}'
                }
            )
        );

        // Act
        Test.startTest();
        HttpResponse result = RI_DocumentUploadController.fetchAndUploadFile(
            fileName,
            fileExtension,
            fileType,
            fileUrl,
            externalId
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertNotEquals(200, result.getStatusCode(), 'Should not return success status code');
    }
}
