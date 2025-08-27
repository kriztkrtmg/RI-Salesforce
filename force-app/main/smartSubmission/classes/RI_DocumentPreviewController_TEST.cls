/**
 * @description Test class for RI_DocumentPreviewController
 * @author AI Assistant
 * @version 1.0
 * @since 2024
 */
@IsTest
private class RI_DocumentPreviewController_TEST {
    @IsTest
    static void testUploadFileToContentVersionSuccess() {
        // Arrange
        String fileName = 'test-document.pdf';
        String base64Data = EncodingUtil.base64Encode(Blob.valueOf('Test PDF content'));
        String contentType = 'application/pdf';

        // Act
        Test.startTest();
        String contentVersionId = RI_DocumentPreviewController.uploadFileToContentVersion(
            fileName,
            base64Data,
            contentType
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, contentVersionId, 'Should return a valid ContentVersion ID');
        System.assert(contentVersionId.length() > 0, 'ContentVersion ID should not be empty');

        // Verify the ContentVersion was created
        ContentVersion cv = [
            SELECT Id, Title, PathOnClient, ContentLocation
            FROM ContentVersion
            WHERE Id = :contentVersionId
        ];
        System.assertEquals(fileName, cv.Title, 'Title should match the provided fileName');
        System.assertEquals(fileName, cv.PathOnClient, 'PathOnClient should match the provided fileName');
        System.assertEquals('S', cv.ContentLocation, 'ContentLocation should be Salesforce');
    }

    @IsTest
    static void testUploadFileToContentVersionWithImage() {
        // Arrange
        String fileName = 'test-image.jpg';
        String base64Data = EncodingUtil.base64Encode(Blob.valueOf('Test image content'));
        String contentType = 'image/jpeg';

        // Act
        Test.startTest();
        String contentVersionId = RI_DocumentPreviewController.uploadFileToContentVersion(
            fileName,
            base64Data,
            contentType
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, contentVersionId, 'Should return a valid ContentVersion ID');

        // Verify the ContentVersion was created
        ContentVersion cv = [SELECT Id, Title, PathOnClient FROM ContentVersion WHERE Id = :contentVersionId];
        System.assertEquals(fileName, cv.Title, 'Title should match the provided fileName');
        System.assertEquals(fileName, cv.PathOnClient, 'PathOnClient should match the provided fileName');
    }

    @IsTest
    static void testUploadFileToContentVersionWithTextFile() {
        // Arrange
        String fileName = 'test-document.txt';
        String base64Data = EncodingUtil.base64Encode(Blob.valueOf('This is a test text file content'));
        String contentType = 'text/plain';

        // Act
        Test.startTest();
        String contentVersionId = RI_DocumentPreviewController.uploadFileToContentVersion(
            fileName,
            base64Data,
            contentType
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, contentVersionId, 'Should return a valid ContentVersion ID');

        // Verify the ContentVersion was created
        ContentVersion cv = [SELECT Id, Title, PathOnClient FROM ContentVersion WHERE Id = :contentVersionId];
        System.assertEquals(fileName, cv.Title, 'Title should match the provided fileName');
        System.assertEquals(fileName, cv.PathOnClient, 'PathOnClient should match the provided fileName');
    }

    @IsTest
    static void testUploadFileToContentVersionMissingFileName() {
        // Arrange
        String fileName = '';
        String base64Data = EncodingUtil.base64Encode(Blob.valueOf('Test content'));
        String contentType = 'application/pdf';

        // Act & Assert
        Test.startTest();
        try {
            RI_DocumentPreviewController.uploadFileToContentVersion(fileName, base64Data, contentType);
            System.assert(false, 'Should have thrown an exception for missing fileName');
        } catch (Exception e) {
            // Any exception is acceptable for missing fileName
            System.assert(true, 'Exception thrown as expected for missing fileName');
        }
        Test.stopTest();
    }

    @IsTest
    static void testUploadFileToContentVersionNullFileName() {
        // Arrange
        String fileName = null;
        String base64Data = EncodingUtil.base64Encode(Blob.valueOf('Test content'));
        String contentType = 'application/pdf';

        // Act & Assert
        Test.startTest();
        try {
            RI_DocumentPreviewController.uploadFileToContentVersion(fileName, base64Data, contentType);
            System.assert(false, 'Should have thrown an exception for null fileName');
        } catch (Exception e) {
            // Any exception is acceptable for null fileName
            System.assert(true, 'Exception thrown as expected for null fileName');
        }
        Test.stopTest();
    }

    @IsTest
    static void testUploadFileToContentVersionMissingBase64Data() {
        // Arrange
        String fileName = 'test-document.pdf';
        String base64Data = '';
        String contentType = 'application/pdf';

        // Act & Assert
        Test.startTest();
        try {
            RI_DocumentPreviewController.uploadFileToContentVersion(fileName, base64Data, contentType);
            System.assert(false, 'Should have thrown an exception for missing base64Data');
        } catch (Exception e) {
            // Any exception is acceptable for missing base64Data
            System.assert(true, 'Exception thrown as expected for missing base64Data');
        }
        Test.stopTest();
    }

    @IsTest
    static void testUploadFileToContentVersionNullBase64Data() {
        // Arrange
        String fileName = 'test-document.pdf';
        String base64Data = null;
        String contentType = 'application/pdf';

        // Act & Assert
        Test.startTest();
        try {
            RI_DocumentPreviewController.uploadFileToContentVersion(fileName, base64Data, contentType);
            System.assert(false, 'Should have thrown an exception for null base64Data');
        } catch (Exception e) {
            // Any exception is acceptable for null base64Data
            System.assert(true, 'Exception thrown as expected for null base64Data');
        }
        Test.stopTest();
    }

    @IsTest
    static void testGetPreviewUrlSuccess() {
        // Arrange - Create a test ContentVersion
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Document';
        cv.PathOnClient = 'test-document.pdf';
        cv.VersionData = Blob.valueOf('Test content');
        cv.ContentLocation = 'S';
        insert cv;

        // Query to get the ContentDocumentId
        ContentVersion cvWithDocId = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];

        // Act
        Test.startTest();
        String previewUrl = RI_DocumentPreviewController.getPreviewUrl(cvWithDocId.Id);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, previewUrl, 'Should return a valid preview URL');
        System.assert(previewUrl.contains('/apex/PDFPreviewPage'), 'URL should contain the PDFPreviewPage path');
        System.assert(previewUrl.contains('contentDocumentId='), 'URL should contain contentDocumentId parameter');
        System.assert(
            previewUrl.contains(cvWithDocId.ContentDocumentId),
            'URL should contain the correct ContentDocumentId'
        );
    }

    @IsTest
    static void testGetPreviewUrlWithInvalidContentVersionId() {
        // Arrange
        String invalidContentVersionId = RI_TestUtility.getFakeId(ContentVersion.SObjectType);

        // Act & Assert
        Test.startTest();
        try {
            RI_DocumentPreviewController.getPreviewUrl(invalidContentVersionId);
            System.assert(false, 'Should have thrown an exception for invalid ContentVersion ID');
        } catch (Exception e) {
            // Any exception is acceptable for invalid ContentVersion ID
            System.assert(true, 'Exception thrown as expected for invalid ContentVersion ID');
        }
        Test.stopTest();
    }

    @IsTest
    static void testGetPreviewUrlWithNullContentVersionId() {
        // Arrange
        String nullContentVersionId = null;

        // Act & Assert
        Test.startTest();
        try {
            RI_DocumentPreviewController.getPreviewUrl(nullContentVersionId);
            System.assert(false, 'Should have thrown an exception for null ContentVersion ID');
        } catch (Exception e) {
            // Any exception is acceptable for null ContentVersion ID
            System.assert(true, 'Exception thrown as expected for null ContentVersion ID');
        }
        Test.stopTest();
    }

    @IsTest
    static void testUploadFileToContentVersionWithSpecialCharacters() {
        // Arrange
        String fileName = 'test-document (1).pdf';
        String base64Data = EncodingUtil.base64Encode(Blob.valueOf('Test content with special chars'));
        String contentType = 'application/pdf';

        // Act
        Test.startTest();
        String contentVersionId = RI_DocumentPreviewController.uploadFileToContentVersion(
            fileName,
            base64Data,
            contentType
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, contentVersionId, 'Should return a valid ContentVersion ID');

        // Verify the ContentVersion was created
        ContentVersion cv = [SELECT Id, Title, PathOnClient FROM ContentVersion WHERE Id = :contentVersionId];
        System.assertEquals(fileName, cv.Title, 'Title should match the provided fileName with special characters');
        System.assertEquals(
            fileName,
            cv.PathOnClient,
            'PathOnClient should match the provided fileName with special characters'
        );
    }

    @IsTest
    static void testUploadFileToContentVersionWithLongFileName() {
        // Arrange
        String fileName = 'very-long-file-name-that-exceeds-normal-length-limits-and-tests-the-system-behavior.pdf';
        String base64Data = EncodingUtil.base64Encode(Blob.valueOf('Test content for long filename'));
        String contentType = 'application/pdf';

        // Act
        Test.startTest();
        String contentVersionId = RI_DocumentPreviewController.uploadFileToContentVersion(
            fileName,
            base64Data,
            contentType
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, contentVersionId, 'Should return a valid ContentVersion ID');

        // Verify the ContentVersion was created
        ContentVersion cv = [SELECT Id, Title, PathOnClient FROM ContentVersion WHERE Id = :contentVersionId];
        System.assertEquals(fileName, cv.Title, 'Title should match the provided long fileName');
        System.assertEquals(fileName, cv.PathOnClient, 'PathOnClient should match the provided long fileName');
    }
}
