/**
 * @description Test class for RI_DocumentPreviewController
 * @author AI Assistant
 * @version 1.0
 * @since 2024
 */
@IsTest
private class RI_DocumentPreviewController_TEST {
    @IsTest
    static void testGetFileContentFromContentVersionSuccess() {
        // Arrange - Create a test ContentVersion
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Document';
        cv.PathOnClient = 'test-document.pdf';
        cv.VersionData = Blob.valueOf('Test PDF content');
        cv.ContentLocation = 'S';
        insert cv;

        // Query to get the ContentDocumentId
        ContentVersion cvWithDocId = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];

        // Act
        Test.startTest();
        String base64Content = RI_DocumentPreviewController.getFileContentFromContentVersion(
            cvWithDocId.ContentDocumentId
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, base64Content, 'Should return base64 content');
        System.assert(base64Content.length() > 0, 'Base64 content should not be empty');

        // Verify the content is valid base64
        try {
            Blob decodedBlob = EncodingUtil.base64Decode(base64Content);
            System.assertEquals('Test PDF content', decodedBlob.toString(), 'Decoded content should match original');
        } catch (Exception e) {
            System.assert(false, 'Base64 content should be valid: ' + e.getMessage());
        }
    }

    @IsTest
    static void testGetFileContentFromContentVersionWithInvalidDocumentId() {
        // Arrange - Use a non-existent ContentDocument ID
        // Create a fake ID that follows the proper format but doesn't exist
        String invalidDocumentId = '069' + String.valueOf(Math.abs(Crypto.getRandomInteger())).leftPad(15, '0');

        // Act & Assert
        Test.startTest();
        try {
            RI_DocumentPreviewController.getFileContentFromContentVersion(invalidDocumentId);
            System.assert(false, 'Should have thrown an exception for invalid ContentDocument ID');
        } catch (Exception e) {
            System.assert(true, 'Exception thrown as expected for invalid ContentDocument ID: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testGetFileContentFromContentVersionWithNullDocumentId() {
        // Arrange
        String nullDocumentId = null;

        // Act & Assert
        Test.startTest();
        try {
            RI_DocumentPreviewController.getFileContentFromContentVersion(nullDocumentId);
            System.assert(false, 'Should have thrown an exception for null ContentDocument ID');
        } catch (Exception e) {
            System.assert(true, 'Exception thrown as expected for null ContentDocument ID: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testGetOrgDomainSuccess() {
        // Act
        Test.startTest();
        String orgDomain = RI_DocumentPreviewController.getOrgDomain();
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, orgDomain, 'Should return org domain');
        System.assert(orgDomain.length() > 0, 'Org domain should not be empty');
        System.assert(orgDomain.contains('salesforce.com'), 'Org domain should contain salesforce.com');
    }

    @IsTest
    static void testGetFileContentFromContentVersionWithImage() {
        // Arrange - Create a test ContentVersion with image data
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Image';
        cv.PathOnClient = 'test-image.jpg';
        cv.VersionData = Blob.valueOf('Test image content');
        cv.ContentLocation = 'S';
        insert cv;

        // Query to get the ContentDocumentId
        ContentVersion cvWithDocId = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];

        // Act
        Test.startTest();
        String base64Content = RI_DocumentPreviewController.getFileContentFromContentVersion(
            cvWithDocId.ContentDocumentId
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, base64Content, 'Should return base64 content for image');
        System.assert(base64Content.length() > 0, 'Base64 content should not be empty');

        // Verify the content is valid base64
        try {
            Blob decodedBlob = EncodingUtil.base64Decode(base64Content);
            System.assertEquals(
                'Test image content',
                decodedBlob.toString(),
                'Decoded image content should match original'
            );
        } catch (Exception e) {
            System.assert(false, 'Base64 content should be valid: ' + e.getMessage());
        }
    }
}
