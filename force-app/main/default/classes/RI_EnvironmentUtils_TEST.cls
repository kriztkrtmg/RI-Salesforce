/**
 * @description Test class for RI_EnvUtil
 * @author System
 * @date 2025-01-27
 */
@isTest
private class RI_EnvironmentUtils_TEST {
    @isTest
    static void testGetEnvironmentName() {
        // Create test user using existing utility
        Profile adminProfile = [SELECT Id FROM Profile LIMIT 1];
        User testUser = RI_TestUtility.createUser('Test', 'User', adminProfile.Id, false);
        testUser.Username = 'testuser@veruna.com' + System.currentTimeMillis();
        testUser.Email = 'testuser@veruna.com' + System.currentTimeMillis();
        testUser.IsActive = true;
        insert testUser;

        System.runAs(testUser) {
            Test.startTest();
            String envName = RI_EnvironmentUtils.getEnvironmentName();
            Test.stopTest();

            // Just verify it returns a string
            System.assertNotEquals(null, envName, 'Environment name should not be null');
            System.assert(envName.length() > 0, 'Environment name should not be empty');
        }
    }
}
