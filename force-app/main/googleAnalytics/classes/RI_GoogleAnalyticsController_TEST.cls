/**
 * @description       : Test class for RI_GoogleAnalyticsController.
 * @author            : Arijeet
 * @group             : Google Analytics
 * @last modified on  : 11-20-2025
 * @last modified by  : Arijeet
**/
@IsTest
private class RI_GoogleAnalyticsController_TEST {

    @testSetup
    static void setup() {
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
        User user = RI_TestUtility.createUser('Test', 'UserA', profileId);
        user.Username = 'test.user.a@yopmail.com';
        user.Email = 'test.user.a@yopmail.com';
        user.Id = null;
        insert user;

        System.runAs(user) {
            // Create org-wide defaults for the hierarchy custom setting
            Google_Analytics__c setting = new Google_Analytics__c(
                SetupOwnerId = UserInfo.getOrganizationId(),
                MeasurementID__c = 'G-TEST123',
                StreamID__c = '1234567890'
            );
            insert setting;
        }
    }

    /**
     * @description Get test user
     * @return User The test user
     */
    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Email = 'test.user.a@yopmail.com' LIMIT 1];
    }

    /**
     * @description Test method for getMeasurementId
     */
    @IsTest
    static void testGetMeasurementId() {
        // Create org-wide defaults for the hierarchy custom setting
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            String result = RI_GoogleAnalyticsController.getMeasurementId();
            Test.stopTest();

            System.assertEquals('G-TEST123', result, '@@GA Measurement ID should match the custom setting value');
        }
    }
}


