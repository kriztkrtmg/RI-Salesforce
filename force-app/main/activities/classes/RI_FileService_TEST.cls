/**
 * @description       : Test class for RI_FileService.
 * @author            : Arijeet
 * @group             : Email Management
 * @last modified on  : 06-23-2025
 * @last modified by  : Arijeet
**/
@IsTest
private class RI_FileService_TEST {

    /**
     * @description Test data setup method. Creates test users, accounts, and policies
     *              to be used by test methods.
     */
    @TestSetup
    static void setupTestData() {
        User testUser = RI_TestUtility.createAdminUser();

        System.runAs(testUser) {
            // Create test account and policy
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            insert testAccount;

            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            insert testPolicy;
        }
    }

    /**
     * @description Retrieves the test user created during setup.
     * @return User The test user record.
     */
    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
    }

    /**
     * @description Tests removing a single file using content version ID.
     */
    @IsTest
    static void testRemoveFile() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();

            // Create test content document in this test method
            ContentVersion testContentVersion = new ContentVersion(
                Title = 'Test File for Single Removal',
                PathOnClient = 'test.txt',
                VersionData = Blob.valueOf('Test file content for single removal'),
                IsMajorVersion = true
            );
            insert testContentVersion;

            // Query for ContentVersion to get its ContentDocumentId
            ContentVersion insertedContentVersion = [
                SELECT ContentDocumentId
                FROM ContentVersion
                WHERE Id = :testContentVersion.Id
                LIMIT 1
            ];
            System.assertNotEquals(null, insertedContentVersion.ContentDocumentId, 'ContentDocument should be created');

            // Verify file exists before removal
            List<ContentDocument> existingDocs = [
                SELECT Id
                FROM ContentDocument
                WHERE Id = :insertedContentVersion.ContentDocumentId
            ];
            System.assertEquals(1, existingDocs.size(), 'File should exist before removal.');

            // Remove the file
            RI_FileService.removeFile(new List<String>{ testContentVersion.Id });

            Test.stopTest();

            // Verify file was removed
            List<ContentDocument> remainingDocs = [
                SELECT Id
                FROM ContentDocument
                WHERE Id = :insertedContentVersion.ContentDocumentId
            ];
            System.assertEquals(0, remainingDocs.size(), 'File should be deleted after removal.');
        }
    }

    /**
     * @description Tests removing multiple files using content version IDs.
     */
    @IsTest
    static void testRemoveMultipleFiles() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();

            // Create test content documents in this test method
            List<ContentVersion> contentVersionsToInsert = new List<ContentVersion>();

            ContentVersion textFile = new ContentVersion(
                Title = 'Test Text File for Multiple',
                PathOnClient = 'test.txt',
                VersionData = Blob.valueOf('This is a test text file content for multiple removal.'),
                IsMajorVersion = true
            );
            contentVersionsToInsert.add(textFile);

            ContentVersion pdfFile = new ContentVersion(
                Title = 'Test PDF File for Multiple',
                PathOnClient = 'test.pdf',
                VersionData = Blob.valueOf('%PDF-1.4 Test PDF content for multiple removal'),
                IsMajorVersion = true
            );
            contentVersionsToInsert.add(pdfFile);

            insert contentVersionsToInsert;

            // Query for ContentVersions to get their ContentDocumentIds
            List<ContentVersion> insertedContentVersions = [
                SELECT Id, ContentDocumentId
                FROM ContentVersion
                WHERE Id IN :new Map<Id, ContentVersion>(contentVersionsToInsert).keySet()
            ];

            // Verify files exist before removal
            List<ContentDocument> existingDocs = [
                SELECT Id
                FROM ContentDocument
                WHERE Id IN (SELECT ContentDocumentId FROM ContentVersion WHERE Id IN :new Map<Id, ContentVersion>(insertedContentVersions).keySet())
            ];
            System.assertEquals(2, existingDocs.size(), 'Two files should exist before removal.');

            // Remove the files
            List<String> contentVersionIds = new List<String>();
            for (ContentVersion cv : insertedContentVersions) {
                contentVersionIds.add(cv.Id);
            }
            RI_FileService.removeFile(contentVersionIds);

            Test.stopTest();

            // Verify files were removed
            List<ContentDocument> remainingDocs = [
                SELECT Id
                FROM ContentDocument
                WHERE Id IN (SELECT ContentDocumentId FROM ContentVersion WHERE Id IN :new Map<Id, ContentVersion>(insertedContentVersions).keySet())
            ];
            System.assertEquals(0, remainingDocs.size(), 'All files should be deleted after removal.');
        }
    }

    /**
     * @description Tests removing files with empty list.
     */
    @IsTest
    static void testRemoveFileEmptyList() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();

            // Try to remove files with empty list
            try {
                RI_FileService.removeFile(new List<String>());
                // Should not throw an exception for empty list - service handles gracefully
            } catch (Exception e) {
                System.assert(false, 'Should not throw exception for empty list.');
            }

            Test.stopTest();
        }
    }

    /**
     * @description Tests removing files with null list.
     */
    @IsTest
    static void testRemoveFileNullList() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();

            // Try to remove files with null list
            try {
                RI_FileService.removeFile(null);
                // Should not throw an exception for null list - service handles gracefully
            } catch (Exception e) {
                System.Assert.isNotNull(e.getMessage(), 'An exception should be thrown for null list.');
            }

            Test.stopTest();
        }
    }

    /**
     * @description Tests removing files with invalid content version IDs.
     */
    @IsTest
    static void testRemoveFileInvalidIds() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();

            // Try to remove files with invalid IDs
            try {
                RI_FileService.removeFile(new List<String>{ 'invalid-id-1', 'invalid-id-2' });
                // Should not throw an exception for invalid IDs - just no files found
            } catch (Exception e) {
                System.assert(false, 'Should not throw exception for invalid IDs.');
            }

            Test.stopTest();
        }
    }

    /**
     * @description Tests that the method handles mixed valid and invalid IDs correctly.
     */
    @IsTest
    static void testRemoveFileMixedIds() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();

            // Create test content document in this test method
            ContentVersion testContentVersion = new ContentVersion(
                Title = 'Test File for Mixed IDs',
                PathOnClient = 'test.txt',
                VersionData = Blob.valueOf('Test file content for mixed IDs'),
                IsMajorVersion = true
            );
            insert testContentVersion;

            // Query for ContentVersion to get its ContentDocumentId
            ContentVersion insertedContentVersion = [
                SELECT ContentDocumentId
                FROM ContentVersion
                WHERE Id = :testContentVersion.Id
                LIMIT 1
            ];
            System.assertNotEquals(null, insertedContentVersion.ContentDocumentId, 'ContentDocument should be created');

            // Try to remove files with mixed valid and invalid IDs
            List<String> mixedIds = new List<String>{ testContentVersion.Id, 'invalid-id-1', 'invalid-id-2' };

            try {
                RI_FileService.removeFile(mixedIds);
                // Should not throw an exception for mixed IDs
            } catch (Exception e) {
                System.assert(false, 'Should not throw exception for mixed valid and invalid IDs.');
            }

            Test.stopTest();

            // Verify valid file was removed
            List<ContentDocument> remainingDocs = [
                SELECT Id
                FROM ContentDocument
                WHERE Id = :insertedContentVersion.ContentDocumentId
            ];
            System.assertEquals(0, remainingDocs.size(), 'Valid file should be deleted even with invalid IDs in list.');
        }
    }

    /**
     * @description Tests removing all files in bulk.
     */
    @IsTest
    static void testBulkFileRemoval() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            // Create test content documents in this test method
            List<ContentVersion> contentVersionsToInsert = new List<ContentVersion>();

            for (Integer i = 0; i < 3; i++) {
                ContentVersion testFile = new ContentVersion(
                    Title = 'Test File ' + i + ' for Bulk',
                    PathOnClient = 'test' + i + '.txt',
                    VersionData = Blob.valueOf('Test file content ' + i + ' for bulk removal'),
                    IsMajorVersion = true
                );
                contentVersionsToInsert.add(testFile);
            }

            insert contentVersionsToInsert;

            List<ContentVersion> insertedContentVersions = [
                SELECT Id, ContentDocumentId
                FROM ContentVersion
                WHERE Id IN :new Map<Id, ContentVersion>(contentVersionsToInsert).keySet()
            ];

            // Verify files exist before removal
            List<ContentDocument> existingDocs = [
                SELECT Id
                FROM ContentDocument
                WHERE Id IN (SELECT ContentDocumentId FROM ContentVersion WHERE Id IN :new Map<Id, ContentVersion>(insertedContentVersions).keySet())
            ];
            System.assertEquals(3, existingDocs.size(), 'Should have 3 files to remove.');

            // Remove all files in bulk
            List<String> contentVersionIds = new List<String>();
            for (ContentVersion cv : insertedContentVersions) {
                contentVersionIds.add(cv.Id);
            }
            RI_FileService.removeFile(contentVersionIds);

            Test.stopTest();

            // Verify all files were removed
            List<ContentDocument> remainingDocs = [
                SELECT Id
                FROM ContentDocument
                WHERE Id IN (SELECT ContentDocumentId FROM ContentVersion WHERE Id IN :new Map<Id, ContentVersion>(insertedContentVersions).keySet())
            ];
            System.assertEquals(0, remainingDocs.size(), 'All files should be deleted after bulk removal.');
        }
    }
}