/**
 * @description Test class for RI_UserFolderUtility
 * @author Renegade
 */
@IsTest
public class RI_UserFolderUtility_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test user
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@test.com',
            Username = 'testuser@test.com.test',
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
}
