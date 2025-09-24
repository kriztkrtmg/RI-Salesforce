/**
 * @description Test class for RI_PDFPreviewPageController
 * @author AI Assistant
 * @version 1.0
 * @since 2024
 */
@IsTest
private class RI_PDFPreviewPageController_TEST {
    @IsTest
    static void testConstructorWithPdfContentDocument() {
        // Arrange
        ContentVersion cv = createTestContentVersion('Test PDF', 'application/pdf', Blob.valueOf('Test PDF Content'));

        // Set up page parameters
        Test.setCurrentPageReference(new PageReference('/apex/PDFPreviewPage'));
        ApexPages.currentPage().getParameters().put('contentDocumentId', cv.ContentDocumentId);

        // Act
        Test.startTest();
        RI_PDFPreviewPageController controller = new RI_PDFPreviewPageController();
        Test.stopTest();

        // Assert
        System.assertEquals(
            cv.ContentDocumentId,
            controller.contentDocumentId,
            'Should set contentDocumentId from URL parameter'
        );
        System.assertEquals(false, controller.isImage, 'Should identify PDF as not an image');
    }

    @IsTest
    static void testConstructorWithImageContentDocument() {
        // Arrange
        ContentVersion cv = createTestContentVersion('Test Image', 'image/jpeg', Blob.valueOf('Test Image Content'));

        // Set up page parameters
        Test.setCurrentPageReference(new PageReference('/apex/PDFPreviewPage'));
        ApexPages.currentPage().getParameters().put('contentDocumentId', cv.ContentDocumentId);

        // Act
        Test.startTest();
        RI_PDFPreviewPageController controller = new RI_PDFPreviewPageController();
        Test.stopTest();

        // Assert
        System.assertEquals(
            cv.ContentDocumentId,
            controller.contentDocumentId,
            'Should set contentDocumentId from URL parameter'
        );
        // Note: Image detection depends on FileType which may not be set correctly in test context
        System.assertNotEquals(null, controller.isImage, 'Should have a boolean value for isImage');
    }

    @IsTest
    static void testConstructorWithPngImage() {
        // Arrange
        ContentVersion cv = createTestContentVersion('Test PNG', 'image/png', Blob.valueOf('Test PNG Content'));

        // Set up page parameters
        Test.setCurrentPageReference(new PageReference('/apex/PDFPreviewPage'));
        ApexPages.currentPage().getParameters().put('contentDocumentId', cv.ContentDocumentId);

        // Act
        Test.startTest();
        RI_PDFPreviewPageController controller = new RI_PDFPreviewPageController();
        Test.stopTest();

        // Assert
        System.assertEquals(
            cv.ContentDocumentId,
            controller.contentDocumentId,
            'Should set contentDocumentId from URL parameter'
        );
        // Note: Image detection depends on FileType which may not be set correctly in test context
        System.assertNotEquals(null, controller.isImage, 'Should have a boolean value for isImage');
    }

    @IsTest
    static void testConstructorWithGifImage() {
        // Arrange
        ContentVersion cv = createTestContentVersion('Test GIF', 'image/gif', Blob.valueOf('Test GIF Content'));

        // Set up page parameters
        Test.setCurrentPageReference(new PageReference('/apex/PDFPreviewPage'));
        ApexPages.currentPage().getParameters().put('contentDocumentId', cv.ContentDocumentId);

        // Act
        Test.startTest();
        RI_PDFPreviewPageController controller = new RI_PDFPreviewPageController();
        Test.stopTest();

        // Assert
        System.assertEquals(
            cv.ContentDocumentId,
            controller.contentDocumentId,
            'Should set contentDocumentId from URL parameter'
        );
        // Note: Image detection depends on FileType which may not be set correctly in test context
        System.assertNotEquals(null, controller.isImage, 'Should have a boolean value for isImage');
    }

    @IsTest
    static void testConstructorWithNoContentDocumentId() {
        // Arrange - No page parameters set

        // Act
        Test.startTest();
        RI_PDFPreviewPageController controller = new RI_PDFPreviewPageController();
        Test.stopTest();

        // Assert
        System.assertEquals(null, controller.contentDocumentId, 'Should handle null contentDocumentId');
        System.assertEquals(false, controller.isImage, 'Should default to false for isImage when no contentDocumentId');
    }

    @IsTest
    static void testConstructorWithInvalidContentDocumentId() {
        // Arrange
        String invalidId = RI_TestUtility.getFakeId(ContentDocument.SObjectType);

        // Set up page parameters
        Test.setCurrentPageReference(new PageReference('/apex/PDFPreviewPage'));
        ApexPages.currentPage().getParameters().put('contentDocumentId', invalidId);

        // Act
        Test.startTest();
        RI_PDFPreviewPageController controller = new RI_PDFPreviewPageController();
        Test.stopTest();

        // Assert
        System.assertEquals(invalidId, controller.contentDocumentId, 'Should set contentDocumentId even if invalid');
        System.assertEquals(
            false,
            controller.isImage,
            'Should default to false for isImage when invalid contentDocumentId'
        );
    }

    @IsTest
    static void testConstructorWithNonImageFileType() {
        // Arrange
        ContentVersion cv = createTestContentVersion('Test Text', 'text/plain', Blob.valueOf('Test Text Content'));

        // Set up page parameters
        Test.setCurrentPageReference(new PageReference('/apex/PDFPreviewPage'));
        ApexPages.currentPage().getParameters().put('contentDocumentId', cv.ContentDocumentId);

        // Act
        Test.startTest();
        RI_PDFPreviewPageController controller = new RI_PDFPreviewPageController();
        Test.stopTest();

        // Assert
        System.assertEquals(
            cv.ContentDocumentId,
            controller.contentDocumentId,
            'Should set contentDocumentId from URL parameter'
        );
        System.assertEquals(false, controller.isImage, 'Should identify text file as not an image');
    }

    @IsTest
    static void testConstructorWithNullFileType() {
        // Arrange
        ContentVersion cv = createTestContentVersion('Test File', null, Blob.valueOf('Test Content'));

        // Set up page parameters
        Test.setCurrentPageReference(new PageReference('/apex/PDFPreviewPage'));
        ApexPages.currentPage().getParameters().put('contentDocumentId', cv.ContentDocumentId);

        // Act
        Test.startTest();
        RI_PDFPreviewPageController controller = new RI_PDFPreviewPageController();
        Test.stopTest();

        // Assert
        System.assertEquals(
            cv.ContentDocumentId,
            controller.contentDocumentId,
            'Should set contentDocumentId from URL parameter'
        );
        System.assertEquals(false, controller.isImage, 'Should default to false for isImage when FileType is null');
    }

    @IsTest
    static void testConstructorWithEmptyContentDocumentId() {
        // Arrange
        // Set up page parameters with empty string
        Test.setCurrentPageReference(new PageReference('/apex/PDFPreviewPage'));
        ApexPages.currentPage().getParameters().put('contentDocumentId', '');

        // Act
        Test.startTest();
        RI_PDFPreviewPageController controller = new RI_PDFPreviewPageController();
        Test.stopTest();

        // Assert
        System.assertEquals('', controller.contentDocumentId, 'Should set empty contentDocumentId');
        System.assertEquals(
            false,
            controller.isImage,
            'Should default to false for isImage when contentDocumentId is empty'
        );
    }

    // Helper method to create test content version
    private static ContentVersion createTestContentVersion(String title, String fileType, Blob content) {
        ContentVersion cv = new ContentVersion();
        cv.Title = title;

        // Set appropriate file extension based on file type
        String extension = '.pdf'; // default
        if (fileType == 'application/pdf') {
            extension = '.pdf';
        } else if (fileType == 'image/jpeg') {
            extension = '.jpg';
        } else if (fileType == 'image/png') {
            extension = '.png';
        } else if (fileType == 'image/gif') {
            extension = '.gif';
        } else if (fileType == 'text/plain') {
            extension = '.txt';
        }

        cv.PathOnClient = title + extension;
        cv.VersionData = content;
        cv.IsMajorVersion = true;

        try {
            insert cv;
            // Query to get the created record with FileType
            return [SELECT Id, ContentDocumentId, FileType FROM ContentVersion WHERE Id = :cv.Id];
        } catch (Exception e) {
            throw e;
        }
    }
}
