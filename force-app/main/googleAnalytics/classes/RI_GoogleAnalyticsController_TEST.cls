/**
 * @description       : Test class for RI_GoogleAnalyticsController with Measurement Protocol.
 * @author            : Arijeet
 * @group             : Google Analytics
 * @last modified on  : 11-24-2025
 * @last modified by  : Arijeet
 **/
@IsTest
private class RI_GoogleAnalyticsController_TEST {
    @testSetup
    static void setup() {
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
        User user = RI_TestUtility.createUser('Test', 'UserA', profileId);
        user.Username = 'test.user.ga@yopmail.com';
        user.Email = 'test.user.ga@yopmail.com';
        user.Id = null;
        insert user;

        System.runAs(user) {
            // Create org-wide defaults for the hierarchy custom setting
            Google_Analytics__c setting = new Google_Analytics__c(
                SetupOwnerId = UserInfo.getOrganizationId(),
                MeasurementID__c = 'G-TEST123',
                StreamID__c = '1234567890',
                API_Secret__c = 'test_api_secret_123'
            );
            insert setting;
        }
    }

    /**
     * @description Get test user
     * @return User The test user
     */
    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Email = 'test.user.ga@yopmail.com' LIMIT 1];
    }

    /**
     * @description Test method for getMeasurementId
     */
    @IsTest
    static void testGetMeasurementId() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            String result = RI_GoogleAnalyticsController.getMeasurementId();
            Test.stopTest();

            System.assertEquals('G-TEST123', result, 'GA Measurement ID should match the custom setting value');
        }
    }

    /**
     * @description Test method for trackPageView with mock callout
     */
    @IsTest
    static void testTrackPageView() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            // Set mock callout for GA4 Measurement Protocol
            Test.setMock(HttpCalloutMock.class, new GA_MockHttpResponseGenerator());

            Test.startTest();
            // Create PageViewData with core fields
            RI_GoogleAnalyticsController.PageViewData data = new RI_GoogleAnalyticsController.PageViewData();
            data.pageTitle = 'Test Dashboard';
            data.pageLocation = 'https://example.com/test';
            data.pagePath = '/test';
            data.contentGroup = 'Home';
            data.additionalParams = new Map<String, String>{ 'custom_param' => 'test_value' };

            Integer futureCallsBefore = Limits.getFutureCalls();
            RI_GoogleAnalyticsController.trackPageView(data);
            // Verify the @future call was enqueued
            System.assertEquals(
                futureCallsBefore + 1,
                Limits.getFutureCalls(),
                'One @future call should be enqueued for trackPageView'
            );
            Test.stopTest();
        }
    }

    /**
     * @description Test method for trackEvent with mock callout
     */
    @IsTest
    static void testTrackEvent() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new GA_MockHttpResponseGenerator());

            Test.startTest();
            Integer futureCallsBefore = Limits.getFutureCalls();
            RI_GoogleAnalyticsController.trackEvent(
                'button_click',
                new Map<String, Object>{ 'button_name' => 'submit' }
            );
            // Verify the @future call was enqueued
            System.assertEquals(
                futureCallsBefore + 1,
                Limits.getFutureCalls(),
                'One @future call should be enqueued for trackEvent'
            );
            Test.stopTest();
        }
    }

    /**
     * @description Test method for trackEventDebug with mock callout
     */
    @IsTest
    static void testTrackEventDebug() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new GA_MockHttpResponseGenerator());

            Test.startTest();
            Integer futureCallsBefore = Limits.getFutureCalls();
            RI_GoogleAnalyticsController.trackEventDebug(
                'test_event',
                new Map<String, Object>{ 'test_param' => 'test_value' }
            );
            // Verify the @future call was enqueued
            System.assertEquals(
                futureCallsBefore + 1,
                Limits.getFutureCalls(),
                'One @future call should be enqueued for trackEventDebug'
            );
            Test.stopTest();
        }
    }

    /**
     * @description Test error handling when event name is blank
     */
    @IsTest
    static void testTrackEventBlankName() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_GoogleAnalyticsController.trackEvent('', new Map<String, Object>());
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException e) {
                System.Assert.isNotNull(e.getMessage(), 'Should throw event name required error');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Mock HTTP callout class for GA4 Measurement Protocol
     */
    private class GA_MockHttpResponseGenerator implements HttpCalloutMock {
        /**
         * @description Respond to the HTTP request
         * @param req The HTTP request
         * @return HttpResponse The mocked HTTP response
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(204);
            res.setBody('');
            return res;
        }
    }
}
