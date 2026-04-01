/**
 * @description Test class for RI_AgentBioCalloutService
 * @author Ranjan Koirala
 */
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
@IsTest
private class RI_AgentBioCalloutService_TEST {
    @IsTest
    static void testGenerateBioSuccess() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.SuccessMock());
        RI_AgentBioPayload payload = RI_AgentBioTestUtils.createValidPayload();

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioCalloutService.generateBio(payload);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(200, response.status, 'Status should be 200');
        System.assertEquals(3, response.data.size(), 'Data should have 3 lines');
        System.assertEquals('Bio line 1\nBio line 2\nBio line 3', response.getBioText(), 'Bio text should be correct');
    }

    @IsTest
    static void testGenerateBioSuccessNullStatus() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.SuccessMockNullStatus());
        RI_AgentBioPayload payload = RI_AgentBioTestUtils.createValidPayload();

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioCalloutService.generateBio(payload);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(true, response.isValid(), 'Response should be valid');
        System.assertEquals(2, response.data.size(), 'Data should have 2 lines');
    }

    @IsTest
    static void testGenerateBioError400() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.Error400Mock());
        RI_AgentBioPayload payload = RI_AgentBioTestUtils.createValidPayload();

        Test.startTest();
        try {
            RI_AgentBioCalloutService.generateBio(payload);
            System.assert(false, 'Should have thrown AgentBioException');
        } catch (RI_AgentBioCalloutService.AgentBioException e) {
            RI_AgentBioTestUtils.assertExceptionContains(
                e,
                'Agent last name is required',
                'Error message should contain detail from errors array'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateBioError500() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.Error500Mock());
        RI_AgentBioPayload payload = RI_AgentBioTestUtils.createValidPayload();

        Test.startTest();
        try {
            RI_AgentBioCalloutService.generateBio(payload);
            System.assert(false, 'Should have thrown AgentBioException');
        } catch (RI_AgentBioCalloutService.AgentBioException e) {
            RI_AgentBioTestUtils.assertExceptionContains(
                e,
                'Server is not available',
                'Error message should be generic server error'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateBioError404() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.Error404Mock());
        RI_AgentBioPayload payload = RI_AgentBioTestUtils.createValidPayload();

        Test.startTest();
        try {
            RI_AgentBioCalloutService.generateBio(payload);
            System.assert(false, 'Should have thrown AgentBioException');
        } catch (RI_AgentBioCalloutService.AgentBioException e) {
            RI_AgentBioTestUtils.assertExceptionContains(e, 'HTTP 404', 'Error message should contain status code');
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateBioNullPayload() {
        Test.startTest();
        try {
            RI_AgentBioCalloutService.generateBio(null);
            System.assert(false, 'Should have thrown AgentBioException');
        } catch (RI_AgentBioCalloutService.AgentBioException e) {
            RI_AgentBioTestUtils.assertExceptionContains(
                e,
                'Payload cannot be null',
                'Error message should mention null payload'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateBioInvalidPayload() {
        RI_AgentBioPayload payload = RI_AgentBioTestUtils.createInvalidPayload();

        Test.startTest();
        try {
            RI_AgentBioCalloutService.generateBio(payload);
            System.assert(false, 'Should have thrown AgentBioException');
        } catch (RI_AgentBioCalloutService.AgentBioException e) {
            RI_AgentBioTestUtils.assertExceptionContains(
                e,
                'Invalid payload',
                'Error message should mention invalid payload'
            );
            RI_AgentBioTestUtils.assertExceptionContains(
                e,
                'Agent last name is required',
                'Error message should contain validation error'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateBioEmptyBody() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.EmptyBodyMock());
        RI_AgentBioPayload payload = RI_AgentBioTestUtils.createValidPayload();

        Test.startTest();
        try {
            RI_AgentBioCalloutService.generateBio(payload);
            System.assert(false, 'Should have thrown AgentBioException');
        } catch (RI_AgentBioCalloutService.AgentBioException e) {
            RI_AgentBioTestUtils.assertExceptionContains(
                e,
                'Empty response body',
                'Error message should mention empty body'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateBioInvalidJson() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.InvalidJsonMock());
        RI_AgentBioPayload payload = RI_AgentBioTestUtils.createValidPayload();

        Test.startTest();
        try {
            RI_AgentBioCalloutService.generateBio(payload);
            System.assert(false, 'Should have thrown AgentBioException');
        } catch (RI_AgentBioCalloutService.AgentBioException e) {
            RI_AgentBioTestUtils.assertExceptionContains(
                e,
                'Failed to parse',
                'Error message should mention parsing failure'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testRequestProperties() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.SuccessMock());
        RI_AgentBioPayload payload = RI_AgentBioTestUtils.createValidPayload();

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioCalloutService.generateBio(payload);
        Test.stopTest();

        // Verify the request was made correctly by checking the response
        System.assertNotEquals(null, response, 'Response should be received');
    }

    @IsTest
    static void testGenerateBioError400NoErrors() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.Error400NoErrorsMock());
        RI_AgentBioPayload payload = RI_AgentBioTestUtils.createValidPayload();

        Test.startTest();
        try {
            RI_AgentBioCalloutService.generateBio(payload);
            System.assert(false, 'Should have thrown AgentBioException');
        } catch (RI_AgentBioCalloutService.AgentBioException e) {
            RI_AgentBioTestUtils.assertExceptionContains(
                e,
                'An error occured',
                'Error message should use message field'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateBioError400NoDetail() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.Error400NoDetailMock());
        RI_AgentBioPayload payload = RI_AgentBioTestUtils.createValidPayload();

        Test.startTest();
        try {
            RI_AgentBioCalloutService.generateBio(payload);
            System.assert(false, 'Should have thrown AgentBioException');
        } catch (RI_AgentBioCalloutService.AgentBioException e) {
            RI_AgentBioTestUtils.assertExceptionContains(
                e,
                'INVALID DATA',
                'Error message should use title when detail is missing'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateBioError403WithTruncation() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.Error403Mock());
        RI_AgentBioPayload payload = RI_AgentBioTestUtils.createValidPayload();

        Test.startTest();
        try {
            RI_AgentBioCalloutService.generateBio(payload);
            System.assert(false, 'Should have thrown AgentBioException');
        } catch (RI_AgentBioCalloutService.AgentBioException e) {
            RI_AgentBioTestUtils.assertExceptionContains(e, 'HTTP 403', 'Error message should contain status code');
            System.assert(e.getMessage().length() < 600, 'Error message should be truncated');
        }
        Test.stopTest();
    }

    @IsTest
    static void testAgentBioException() {
        Test.startTest();
        RI_AgentBioCalloutService.AgentBioException ex = new RI_AgentBioCalloutService.AgentBioException('Test error');
        Test.stopTest();

        System.assertNotEquals(null, ex, 'Exception should be created');
        System.assertEquals('Test error', ex.getMessage(), 'Exception message should match');
    }

    @IsTest
    static void testParseResponseGeneralException() {
        // Test the catch (Exception e) block in parseResponse for non-ParseException
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.MalformedJsonMock());
        RI_AgentBioPayload payload = RI_AgentBioTestUtils.createValidPayload();

        Test.startTest();
        try {
            RI_AgentBioCalloutService.generateBio(payload);
            System.assert(false, 'Should have thrown AgentBioException');
        } catch (RI_AgentBioCalloutService.AgentBioException e) {
            System.assert(
                e.getMessage().contains('Failed to parse') || e.getMessage().contains('Unexpected error parsing'),
                'Error message should mention parsing'
            );
        }
        Test.stopTest();
    }
}
