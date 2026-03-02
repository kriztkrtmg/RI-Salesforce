@IsTest
private class RI_PolicyRemarketScheduler_TEST {
    @IsTest
    static void dummyTest() {
        User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];
        System.runAs(adminUser) {
            System.assertEquals(1, 1, 'Dummy test');
        }
    }
}
