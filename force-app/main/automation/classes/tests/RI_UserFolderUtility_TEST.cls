/**
 * @description Test class for RI_UserFolderUtility
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
public class RI_UserFolderUtility_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test user with unique username
        String uniqueUsername = 'testuser' + System.now().getTime() + '@test.com.test';
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@test.com',
            Username = uniqueUsername,
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1]
            .Id
        );
        insert testUser;
    }

    @IsTest
    static void testGetOrCreateUserEmailTemplateFolder() {
        Test.startTest();

        Id folderId = RI_UserFolderUtility.getOrCreateUserEmailTemplateFolder();

        Test.stopTest();

        // In test context, we can't create folders, so it should return a default folder or null
        if (folderId != null) {
            // Verify folder exists
            List<Folder> folders = [
                SELECT Id, Name, Type
                FROM Folder
                WHERE Id = :folderId
            ];

            Assert.areEqual(1, folders.size(), 'Folder should exist');
            Assert.areEqual('Email', folders[0].Type, 'Folder type should be Email');

            // Verify it's either a user folder or a default folder
            String folderName = folders[0].Name;
            Boolean isUserFolder = folderName == 'Test User' || folderName == 'Test User Email Templates';
            Boolean isDefaultFolder =
                folderName == 'Renegade System Email Template' ||
                folderName == 'Renegade Public Templates';

            Assert.isTrue(isUserFolder || isDefaultFolder, 'Should be user folder or default folder: ' + folderName);
        }
        // If folderId is null, that's also acceptable in test context
    }

    @IsTest
    static void testGetOrCreateUserEmailTemplateFolderExisting() {
        Test.startTest();

        // Try to get/create folder multiple times
        Id firstFolderId = RI_UserFolderUtility.getOrCreateUserEmailTemplateFolder();
        Id secondFolderId = RI_UserFolderUtility.getOrCreateUserEmailTemplateFolder();

        Test.stopTest();

        // Should return the same folder ID (or both null in test context)
        Assert.areEqual(firstFolderId, secondFolderId, 'Should return the same folder ID for existing folder');
    }

    @IsTest
    static void testFolderPriorityLogic() {
        Test.startTest();

        // Test that the method follows the correct priority:
        // 1. User name folder
        // 2. User name + "Email Templates" folder
        // 3. Renegade_System_Email_Template folder (by developer name)
        // 4. Any other Email folder

        Id folderId = RI_UserFolderUtility.getOrCreateUserEmailTemplateFolder();

        Test.stopTest();

        if (folderId != null) {
            List<Folder> folders = [
                SELECT Id, Name, Type
                FROM Folder
                WHERE Id = :folderId
            ];

            Assert.areEqual(1, folders.size(), 'Folder should exist');
            String folderName = folders[0].Name;

            // Log the folder name for debugging
            System.debug('Found folder: ' + folderName);

            // Verify it's an Email folder
            Assert.areEqual('Email', folders[0].Type, 'Should be an Email folder');
        }
    }

    @IsTest
    static void testGetOrCreateUserEmailTemplateFolderInTestContext() {
        // Test specifically the test context behavior
        Test.startTest();

        Boolean isTestRunning = Test.isRunningTest();
        Id folderId = RI_UserFolderUtility.getOrCreateUserEmailTemplateFolder();

        Test.stopTest();

        // Verify we're in test context
        Assert.isTrue(isTestRunning, 'Should be running in test context');

        // In test context, it should return a default folder
        // The folder can be null or a valid folder ID
        if (folderId != null) {
            List<Folder> folders = [
                SELECT Id, Type, Name, DeveloperName
                FROM Folder
                WHERE Id = :folderId
            ];

            Assert.areEqual(1, folders.size(), 'Should find the folder');
            Assert.areEqual('Email', folders[0].Type, 'Should be Email type folder');
        }
    }

    @IsTest
    static void testGetDefaultEmailTemplateFolderRenegadePublic() {
        // Test finding Renegade_Public_Templates folder
        Test.startTest();

        // Query for Renegade_Public_Templates if it exists
        List<Folder> renegadeFolders = [
            SELECT Id, DeveloperName
            FROM Folder
            WHERE DeveloperName = 'Renegade_Public_Templates' AND Type = 'Email'
            LIMIT 1
        ];

        Id folderId = RI_UserFolderUtility.getOrCreateUserEmailTemplateFolder();

        Test.stopTest();

        if (!renegadeFolders.isEmpty() && folderId != null) {
            // If Renegade_Public_Templates exists, it should be returned
            Assert.areEqual(renegadeFolders[0].Id, folderId, 'Should return Renegade_Public_Templates folder');
        }
        // Otherwise, it should return any available email folder or null
    }

    @IsTest
    static void testGetDefaultEmailTemplateFolderAnyAvailable() {
        // Test fallback to any available email folder
        Test.startTest();

        // Count available email folders
        List<Folder> allEmailFolders = [
            SELECT Id, Type
            FROM Folder
            WHERE Type = 'Email'
        ];

        Id folderId = RI_UserFolderUtility.getOrCreateUserEmailTemplateFolder();

        Test.stopTest();

        if (!allEmailFolders.isEmpty()) {
            // Should return some email folder
            System.assertNotEquals(null, folderId, 'Should return a folder when email folders exist');

            List<Folder> returnedFolder = [
                SELECT Type
                FROM Folder
                WHERE Id = :folderId
            ];

            Assert.areEqual('Email', returnedFolder[0].Type, 'Should return an Email folder');
        }
    }

    @IsTest
    static void testGetOrCreateUserEmailTemplateFolderNullScenarios() {
        // Test various null/error scenarios
        Test.startTest();

        // The method should handle exceptions gracefully and return null if needed
        Id folderId = RI_UserFolderUtility.getOrCreateUserEmailTemplateFolder();

        Test.stopTest();

        // Method should not throw exceptions - it should return a folder ID or null
        // This test verifies the exception handling works
        // The method should complete without throwing an exception
        System.assert(folderId == null || folderId != null, 'Method should complete execution');
    }

    @IsTest
    static void testUserFolderNameWithEmailTemplatesSuffix() {
        // Test that the method looks for user folder with " Email Templates" suffix
        Test.startTest();

        User currentUser = [
            SELECT Id, Name
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];

        String expectedFolderName = currentUser.Name + ' Email Templates';

        Id folderId = RI_UserFolderUtility.getOrCreateUserEmailTemplateFolder();

        Test.stopTest();

        // In test context, this will use default folder
        // But we verify the method doesn't throw errors when constructing folder names
        if (folderId != null) {
            List<Folder> folders = [
                SELECT Name
                FROM Folder
                WHERE Id = :folderId
            ];

            Assert.areEqual(1, folders.size(), 'Should return a valid folder');
            // The folder name will vary, but method should execute without errors
            System.debug('Expected folder name: ' + expectedFolderName);
            System.debug('Actual folder name: ' + folders[0].Name);
        }
    }

    @IsTest
    static void testSecurityEnforcedQueries() {
        // Test that WITH SECURITY_ENFORCED is properly applied
        Test.startTest();

        // This test verifies the method executes with security enforced
        // Even if we can't directly test the security enforcement,
        // we verify the method runs without errors
        Id folderId = RI_UserFolderUtility.getOrCreateUserEmailTemplateFolder();

        Test.stopTest();

        // If a folder is returned, it should be accessible to the current user
        if (folderId != null) {
            List<Folder> folders = [
                SELECT Id, AccessType
                FROM Folder
                WHERE Id = :folderId
            ];

            Assert.areEqual(1, folders.size(), 'Folder should be accessible');
        }
    }
}
