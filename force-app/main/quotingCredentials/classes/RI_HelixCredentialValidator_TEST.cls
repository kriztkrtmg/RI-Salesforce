@IsTest
private class RI_HelixCredentialValidator_TEST {

    private static final String CARRIER = 'TRAVELERS';
    private static final String CARRIER_URL = 'https://example.travelers.com/login';
    private static final String USERNAME = 'tester';
    private static final String ENC_PWD = 'ZmFrZS1jaXBoZXJ0ZXh0'; // arbitrary base64-ish string; helix is mocked

    @IsTest
    static void successReturnsWithoutThrow() {
        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.success());
        Test.startTest();
        RI_HelixCredentialValidator.validate(CARRIER, CARRIER_URL, USERNAME, ENC_PWD);
        Test.stopTest();
        // Passing this point means no exception was thrown.
        System.assert(true, 'validate should not throw on authenticated=true');
    }

    @IsTest
    static void authFailedSurfacesReason() {
        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.authFailed('Wrong password'));
        Test.startTest();
        try {
            RI_HelixCredentialValidator.validate(CARRIER, CARRIER_URL, USERNAME, ENC_PWD);
            System.assert(false, 'expected CredentialValidationException');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            System.assertEquals('Wrong password', e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void authFailedWithoutReasonFallsBack() {
        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.authFailed(null));
        Test.startTest();
        try {
            RI_HelixCredentialValidator.validate(CARRIER, CARRIER_URL, USERNAME, ENC_PWD);
            System.assert(false, 'expected throw');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            System.assert(e.getMessage().contains('Invalid credentials'),
                'should default to "Invalid credentials"');
        }
        Test.stopTest();
    }

    @IsTest
    static void badRequestSurfacesProblemDetail() {
        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.badRequest('Password ciphertext is too short'));
        Test.startTest();
        try {
            RI_HelixCredentialValidator.validate(CARRIER, CARRIER_URL, USERNAME, ENC_PWD);
            System.assert(false, 'expected throw');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            System.assertEquals('Password ciphertext is too short', e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void unknownCarrier422SurfacesDetail() {
        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.unknownCarrier());
        Test.startTest();
        try {
            RI_HelixCredentialValidator.validate(CARRIER, CARRIER_URL, USERNAME, ENC_PWD);
            System.assert(false, 'expected throw');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            System.assertEquals('carrier_code not configured', e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void serverErrorSurfacesDetail() {
        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.serverError());
        Test.startTest();
        try {
            RI_HelixCredentialValidator.validate(CARRIER, CARRIER_URL, USERNAME, ENC_PWD);
            System.assert(false, 'expected throw');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            // 5xx path uses helix detail when present
            System.assertEquals('portal timeout', e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void badJsonOnSuccessFallsBack() {
        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.badJson());
        Test.startTest();
        try {
            RI_HelixCredentialValidator.validate(CARRIER, CARRIER_URL, USERNAME, ENC_PWD);
            System.assert(false, 'expected throw');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            System.assert(e.getMessage().contains('unrecognized response'),
                'should fall back when JSON cannot be parsed');
        }
        Test.stopTest();
    }

    @IsTest
    static void calloutExceptionSurfacesFriendlyMessage() {
        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.calloutException());
        Test.startTest();
        try {
            RI_HelixCredentialValidator.validate(CARRIER, CARRIER_URL, USERNAME, ENC_PWD);
            System.assert(false, 'expected throw');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            System.assert(e.getMessage().contains('Could not reach the credential validator'),
                'CalloutException should map to the reach-failure message');
        }
        Test.stopTest();
    }
}
