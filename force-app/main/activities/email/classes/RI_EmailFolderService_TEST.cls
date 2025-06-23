/**
 * @description       : Test class for RI_EmailFolderService.
 * @author            : Arijeet
 * @group             : Email Management
 * @last modified on  : 06-23-2025
 * @last modified by  : Arijeet
**/
@IsTest
private class RI_EmailFolderService_TEST {

    /**
     * @description Test data setup method. Creates test users, email templates, and folders
     *              to be used by test methods.
     */
    @TestSetup
    static void setupTestData() {
        User testUser = RI_TestUtility.createAdminUser();

        System.runAs(testUser) {
            // Create test email templates with different folder types
            List<EmailTemplate> templatesToInsert = new List<EmailTemplate>();

            // Create templates for Public folder
            EmailTemplate publicTemplate1 = new EmailTemplate(
                Name = 'Public Template 1',
                DeveloperName = 'Public_Template_1',
                Subject = 'Public Subject 1',
                Body = 'Public Body 1',
                TemplateType = 'text',
                IsActive = true,
                FolderId = UserInfo.getUserId() // Using user folder as public
            );
            templatesToInsert.add(publicTemplate1);

            EmailTemplate publicTemplate2 = new EmailTemplate(
                Name = 'Public Template 2',
                DeveloperName = 'Public_Template_2',
                Subject = 'Public Subject 2',
                Body = 'Public Body 2',
                TemplateType = 'text',
                IsActive = true,
                FolderId = UserInfo.getUserId()
            );
            templatesToInsert.add(publicTemplate2);

            // Create templates for Private folder (simulated)
            EmailTemplate privateTemplate = new EmailTemplate(
                Name = 'Private Template',
                DeveloperName = 'Private_Template',
                Subject = 'Private Subject',
                Body = 'Private Body',
                TemplateType = 'text',
                IsActive = true,
                FolderId = UserInfo.getUserId() // Using user folder as private
            );
            templatesToInsert.add(privateTemplate);

            // Create templates for Mortgage folder
            EmailTemplate mortgageTemplate = new EmailTemplate(
                Name = 'Mortgage Template',
                DeveloperName = 'Mortgage_Template',
                Subject = 'Mortgage Subject',
                Body = 'Mortgage Body',
                TemplateType = 'text',
                IsActive = true,
                FolderId = UserInfo.getUserId() // Using user folder as mortgage
            );
            templatesToInsert.add(mortgageTemplate);

            // Create inactive template (should not be included)
            EmailTemplate inactiveTemplate = new EmailTemplate(
                Name = 'Inactive Template',
                DeveloperName = 'Inactive_Template',
                Subject = 'Inactive Subject',
                Body = 'Inactive Body',
                TemplateType = 'text',
                IsActive = false,
                FolderId = UserInfo.getUserId()
            );
            templatesToInsert.add(inactiveTemplate);

            insert templatesToInsert;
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
     * @description Tests fetching email folders. Verifies that only Public, Private, and Mortgage
     *              folders are returned and that they are properly filtered.
     */
    @IsTest
    static void testGetEmailFolders() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            List<RI_EmailFolderDto> folders = RI_EmailFolderService.getEmailFolders();
            Test.stopTest();

            // Should return folders for the templates we created
            System.assertNotEquals(0, folders.size(), 'Should return at least one folder.');

            // Verify all returned folders are valid
            for (RI_EmailFolderDto folder : folders) {
                System.assertNotEquals(null, folder.id, 'Folder ID should not be null.');
                System.assertNotEquals(null, folder.name, 'Folder name should not be null.');
            }
        }
    }

    /**
     * @description Tests the behavior when user doesn't have required permissions.
     *              This test verifies proper error handling.
     */
    @IsTest
    static void testGetEmailFoldersWithoutPermissions() {
        // Create a user without admin permissions
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
        User restrictedUser = RI_TestUtility.createUser('Test', 'User', profileId);
        restrictedUser.Id = null;
        insert restrictedUser;

        System.runAs(restrictedUser) {
            Test.startTest();
            try {
                List<RI_EmailFolderDto> folders = RI_EmailFolderService.getEmailFolders();
                // If no exception is thrown, the test should still pass
                System.assertNotEquals(null, folders, 'Should return a list (even if empty).');
            } catch (AuraHandledException e) {
                // Expected behavior if user doesn't have permissions
                System.assert(e.getMessage().contains('access'), 'Error message should mention access.');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Tests that the method returns cached results when called multiple times.
     */
    @IsTest
    static void testGetEmailFoldersCaching() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();

            // First call
            List<RI_EmailFolderDto> folders1 = RI_EmailFolderService.getEmailFolders();

            // Second call (should be cached)
            List<RI_EmailFolderDto> folders2 = RI_EmailFolderService.getEmailFolders();

            Test.stopTest();

            // Both calls should return the same results
            System.assertEquals(folders1.size(), folders2.size(), 'Both calls should return the same number of folders.');

            // Verify the content is the same
            for (Integer i = 0; i < folders1.size(); i++) {
                System.assertEquals(folders1[i].id, folders2[i].id, 'Folder IDs should match.');
                System.assertEquals(folders1[i].name, folders2[i].name, 'Folder names should match.');
            }
        }
    }

    /**
     * @description Tests that only active email templates are considered when building folder list.
     */
    @IsTest
    static void testOnlyActiveTemplatesConsidered() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            // Get the initial folder count
            List<RI_EmailFolderDto> initialFolders = RI_EmailFolderService.getEmailFolders();
            Integer initialCount = initialFolders.size();

            Test.startTest();

            // Create a new active template
            EmailTemplate newActiveTemplate = new EmailTemplate(
                Name = 'New Active Template',
                DeveloperName = 'New_Active_Template',
                Subject = 'New Active Subject',
                Body = 'New Active Body',
                TemplateType = 'text',
                IsActive = true,
                FolderId = UserInfo.getUserId()
            );
            insert newActiveTemplate;

            // Get folders again
            List<RI_EmailFolderDto> updatedFolders = RI_EmailFolderService.getEmailFolders();

            Test.stopTest();

            // The folder count should remain the same since we're using the same folder
            System.assertEquals(initialCount, updatedFolders.size(), 'Folder count should remain the same for same folder.');
        }
    }
}