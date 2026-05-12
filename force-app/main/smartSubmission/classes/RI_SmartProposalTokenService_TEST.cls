/**
 * @description Test class for RI_SmartProposalTokenService
 * @author AI Assistant
 * @version 1.0
 * @since 2024
 */
@IsTest
private class RI_SmartProposalTokenService_TEST {
    private static final String TOKEN_RESPONSE_BODY = '{"status":200,"message":"ok","timestamp":"2025-01-01T00:00:00Z","data":{"access_token":"happy_path_token","token_type":"bearer"}}';

    /** Returns 200 + a valid token body for any /auth/token request. */
    private class TokenSuccessMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(TOKEN_RESPONSE_BODY);
            return res;
        }
    }

    private static void insertValidCreds() {
        RI_Kaleidoscope_Creds__c creds = new RI_Kaleidoscope_Creds__c(
            url__c = 'https://test-api.kaleidoscope.com/',
            username__c = 'testuser',
            password__c = 'testpass'
        );
        insert creds;
    }

    @IsTest
    static void testGetBearerTokenMissingSettings() {
        // Act & Assert
        Test.startTest();
        try {
            RI_SmartProposalTokenService.getBearerToken();
            System.assert(false, 'Should have thrown an exception for missing settings');
        } catch (Exception e) {
            // Any exception is acceptable for missing settings
            System.assert(true, 'Exception thrown as expected');
        }
        Test.stopTest();
    }

    @IsTest
    static void testGetBearerTokenMissingUrl() {
        // Arrange - Create custom setting with blank URL
        RI_Kaleidoscope_Creds__c testSettings = new RI_Kaleidoscope_Creds__c();
        testSettings.url__c = '';
        testSettings.username__c = 'testuser';
        testSettings.password__c = 'testpass';
        insert testSettings;

        // Act & Assert
        Test.startTest();
        try {
            RI_SmartProposalTokenService.getBearerToken();
            System.assert(false, 'Should have thrown an exception for missing URL');
        } catch (Exception e) {
            // Any exception is acceptable for missing URL
            System.assert(true, 'Exception thrown as expected');
        }
        Test.stopTest();
    }

    @IsTest
    static void testGetBearerTokenWithValidSettings() {
        // Arrange - Create custom setting with valid URL
        RI_Kaleidoscope_Creds__c testSettings = new RI_Kaleidoscope_Creds__c();
        testSettings.url__c = 'https://test-api.kaleidoscope.com/';
        testSettings.username__c = 'testuser';
        testSettings.password__c = 'testpass';
        insert testSettings;

        // Act & Assert
        Test.startTest();
        try {
            RI_SmartProposalTokenService.getBearerToken();
            System.assert(false, 'Should have thrown an exception for HTTP callout');
        } catch (Exception e) {
            System.assert(
                e.getMessage().contains('Token') ||
                    e.getMessage().contains('generated') ||
                    e.getMessage().contains('callout'),
                'Should throw exception related to token generation or callout'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testRefreshBearerTokenMissingSettings() {
        Test.startTest();
        try {
            RI_SmartProposalTokenService.refreshBearerToken();
            System.assert(false, 'Should have thrown an exception for missing settings');
        } catch (Exception e) {
            System.assert(true, 'Exception thrown as expected');
        }
        Test.stopTest();
    }

    @IsTest
    static void testRefreshBearerTokenWithValidSettings() {
        RI_Kaleidoscope_Creds__c testSettings = new RI_Kaleidoscope_Creds__c();
        testSettings.url__c = 'https://test-api.kaleidoscope.com/';
        testSettings.username__c = 'testuser';
        testSettings.password__c = 'testpass';
        insert testSettings;

        Test.startTest();
        try {
            RI_SmartProposalTokenService.refreshBearerToken();
            System.assert(false, 'Should have thrown an exception for HTTP callout');
        } catch (Exception e) {
            System.assert(
                e.getMessage().contains('Token') ||
                    e.getMessage().contains('generated') ||
                    e.getMessage().contains('callout'),
                'Should throw exception related to token generation or callout'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGetBearerTokenSuccessPath() {
        insertValidCreds();
        Test.setMock(HttpCalloutMock.class, new TokenSuccessMock());

        Test.startTest();
        String token = RI_SmartProposalTokenService.getBearerToken();
        Test.stopTest();

        System.assertEquals('happy_path_token', token, 'Should return the access_token from the auth response');
    }

    @IsTest
    static void testRefreshBearerTokenSuccessPath() {
        insertValidCreds();
        Test.setMock(HttpCalloutMock.class, new TokenSuccessMock());

        Test.startTest();
        String token = RI_SmartProposalTokenService.refreshBearerToken();
        Test.stopTest();

        System.assertEquals('happy_path_token', token, 'Should return the freshly issued access_token');
    }

    @IsTest
    static void testGetBaseUrlReturnsConfiguredUrl() {
        insertValidCreds();

        Test.startTest();
        String baseUrl = RI_SmartProposalTokenService.getBaseUrl();
        Test.stopTest();

        System.assertEquals('https://test-api.kaleidoscope.com/', baseUrl, 'Should return the URL from custom setting');
    }

    @IsTest
    static void testGetBaseUrlMissingSettings() {
        Test.startTest();
        try {
            RI_SmartProposalTokenService.getBaseUrl();
            System.assert(false, 'Should have thrown an exception for missing settings');
        } catch (Exception e) {
            System.assert(true, 'Exception thrown as expected');
        }
        Test.stopTest();
    }
}
