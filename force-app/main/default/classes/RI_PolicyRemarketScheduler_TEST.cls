@IsTest
private class RI_PolicyRemarketScheduler_TEST {
    @IsTest
    static void dummyTest() {
        User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];
        System.runAs(adminUser) {
            // Verify the admin user record was retrieved successfully
            System.assertNotEquals(null, adminUser.Id, 'Admin user should exist in the test org');
        }
    }
}
