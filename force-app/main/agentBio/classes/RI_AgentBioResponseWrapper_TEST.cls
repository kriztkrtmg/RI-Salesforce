/**
 * @description Test class for RI_AgentBioResponseWrapper
 * @author Ranjan Koirala
 */
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
@IsTest
private class RI_AgentBioResponseWrapper_TEST {
    @IsTest
    static void testParseSuccessResponse() {
        String jsonResponse = '{"status":200,"httpStatus":"OK","data":["Line 1","Line 2","Line 3"]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should be parsed');
        System.assertEquals(200, response.status, 'Status should match');
        System.assertEquals('OK', response.httpStatus, 'HTTP status should match');
        System.assertEquals(3, response.data.size(), 'Data size should match');
    }

    @IsTest
    static void testParseSuccessResponseWithNullStatus() {
        String jsonResponse = '{"httpStatus":"OK","data":["Line 1","Line 2"]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should be parsed');
        System.assertEquals(null, response.status, 'Status should be null');
        System.assertEquals(2, response.data.size(), 'Data size should match');
    }

    @IsTest
    static void testParseErrorResponse() {
        String jsonResponse = '{"requestd":"123","message":"An error occured","errors":[{"code":"500","title":"INVALID DATA","detail":"Agent last name is required","trace":{"reason":"lastName"}}]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should be parsed');
        System.assertEquals('123', response.requestd, 'Request ID should match');
        System.assertEquals('An error occured', response.message, 'Message should match');
        System.assertEquals(1, response.errors.size(), 'Errors size should match');
        System.assertEquals('500', response.errors[0].code, 'Error code should match');
        System.assertEquals('Agent last name is required', response.errors[0].detail, 'Error detail should match');
    }

    @IsTest
    static void testParseNullJson() {
        Test.startTest();
        try {
            RI_AgentBioResponseWrapper.parse(null);
            System.assert(false, 'Should have thrown IllegalArgumentException');
        } catch (IllegalArgumentException e) {
            System.assert(e.getMessage().contains('cannot be null'), 'Error message should mention null');
        }
        Test.stopTest();
    }

    @IsTest
    static void testParseBlankJson() {
        Test.startTest();
        try {
            RI_AgentBioResponseWrapper.parse('');
            System.assert(false, 'Should have thrown IllegalArgumentException');
        } catch (IllegalArgumentException e) {
            System.assert(e.getMessage().contains('cannot be null'), 'Error message should mention blank');
        }
        Test.stopTest();
    }

    @IsTest
    static void testParseInvalidJson() {
        String invalidJson = '{"invalid": json}';

        Test.startTest();
        try {
            RI_AgentBioResponseWrapper.parse(invalidJson);
            System.assert(false, 'Should have thrown AgentBioParseException');
        } catch (RI_AgentBioResponseWrapper.AgentBioParseException e) {
            System.assert(e.getMessage().contains('Failed to parse'), 'Error message should mention parsing failure');
        }
        Test.stopTest();
    }

    @IsTest
    static void testIsSuccessWithStatus200() {
        String jsonResponse = '{"status":200,"data":["Line 1"]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        Boolean isSuccess = response.isSuccess();
        Test.stopTest();

        System.assertEquals(true, isSuccess, 'Should be successful with status 200');
    }

    @IsTest
    static void testIsSuccessWithNullStatusButData() {
        String jsonResponse = '{"data":["Line 1"]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        Boolean isSuccess = response.isSuccess();
        Test.stopTest();

        System.assertEquals(true, isSuccess, 'Should be successful with data even if status is null');
    }

    @IsTest
    static void testIsSuccessWithErrors() {
        String jsonResponse = '{"errors":[{"detail":"Error message"}]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        Boolean isSuccess = response.isSuccess();
        Test.stopTest();

        System.assertEquals(false, isSuccess, 'Should not be successful with errors');
    }

    @IsTest
    static void testHasErrors() {
        String jsonResponse = '{"errors":[{"detail":"Error"}]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        Boolean hasErrors = response.hasErrors();
        Test.stopTest();

        System.assertEquals(true, hasErrors, 'Should have errors');
    }

    @IsTest
    static void testHasNoErrors() {
        String jsonResponse = '{"status":200,"data":["Line 1"]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        Boolean hasErrors = response.hasErrors();
        Test.stopTest();

        System.assertEquals(false, hasErrors, 'Should not have errors');
    }

    @IsTest
    static void testHasBioContent() {
        String jsonResponse = '{"data":["Line 1","Line 2"]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        Boolean hasContent = response.hasBioContent();
        Test.stopTest();

        System.assertEquals(true, hasContent, 'Should have bio content');
    }

    @IsTest
    static void testHasNoBioContent() {
        String jsonResponse = '{"status":200}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        Boolean hasContent = response.hasBioContent();
        Test.stopTest();

        System.assertEquals(false, hasContent, 'Should not have bio content');
    }

    @IsTest
    static void testGetBioText() {
        String jsonResponse = '{"data":["Line 1","Line 2","Line 3"]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        String bioText = response.getBioText();
        Test.stopTest();

        System.assertEquals('Line 1\nLine 2\nLine 3', bioText, 'Bio text should be joined with newlines');
    }

    @IsTest
    static void testGetBioTextWithCustomSeparator() {
        String jsonResponse = '{"data":["Line 1","Line 2"]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        String bioText = response.getBioText(' | ');
        Test.stopTest();

        System.assertEquals('Line 1 | Line 2', bioText, 'Bio text should use custom separator');
    }

    @IsTest
    static void testGetBioTextEmpty() {
        String jsonResponse = '{"status":200}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        String bioText = response.getBioText();
        Test.stopTest();

        System.assertEquals('', bioText, 'Bio text should be empty string');
    }

    @IsTest
    static void testGetBioLineCount() {
        String jsonResponse = '{"data":["Line 1","Line 2","Line 3"]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        Integer count = response.getBioLineCount();
        Test.stopTest();

        System.assertEquals(3, count, 'Should return correct line count');
    }

    @IsTest
    static void testGetBioLineCountZero() {
        String jsonResponse = '{"status":200}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        Integer count = response.getBioLineCount();
        Test.stopTest();

        System.assertEquals(0, count, 'Should return zero for no data');
    }

    @IsTest
    static void testGetErrorMessageFromErrorsArray() {
        String jsonResponse = '{"errors":[{"detail":"Agent last name is required"},{"detail":"Invalid city"}]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        String errorMsg = response.getErrorMessage();
        Test.stopTest();

        System.assertNotEquals(null, errorMsg, 'Error message should not be null');
        System.assert(errorMsg.contains('Agent last name is required'), 'Should contain first error detail');
        System.assert(errorMsg.contains('Invalid city'), 'Should contain second error detail');
    }

    @IsTest
    static void testGetErrorMessageFromTitle() {
        String jsonResponse = '{"errors":[{"title":"INVALID DATA"}]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        String errorMsg = response.getErrorMessage();
        Test.stopTest();

        System.assertEquals('INVALID DATA', errorMsg, 'Should use title when detail is missing');
    }

    @IsTest
    static void testGetErrorMessageFromMessage() {
        String jsonResponse = '{"message":"An error occured"}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        String errorMsg = response.getErrorMessage();
        Test.stopTest();

        System.assertEquals('An error occured', errorMsg, 'Should use message field');
    }

    @IsTest
    static void testGetErrorMessageFromStatus() {
        String jsonResponse = '{"status":400}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        String errorMsg = response.getErrorMessage();
        Test.stopTest();

        System.assert(errorMsg.contains('400'), 'Should include status code');
    }

    @IsTest
    static void testGetErrorMessageGeneric() {
        String jsonResponse = '{}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        String errorMsg = response.getErrorMessage();
        Test.stopTest();

        System.assert(errorMsg.contains('invalid or missing data'), 'Should return generic message');
    }

    @IsTest
    static void testGetErrorMessageNullForSuccess() {
        String jsonResponse = '{"status":200,"data":["Line 1"]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        String errorMsg = response.getErrorMessage();
        Test.stopTest();

        System.assertEquals(null, errorMsg, 'Error message should be null for success');
    }

    @IsTest
    static void testIsValid() {
        String jsonResponse = '{"status":200,"data":["Line 1"]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        Boolean isValid = response.isValid();
        Test.stopTest();

        System.assertEquals(true, isValid, 'Should be valid');
    }

    @IsTest
    static void testHasValidBioData() {
        String jsonResponse = '{"data":["Line 1"]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        Boolean hasValid = response.hasValidBioData();
        Test.stopTest();

        System.assertEquals(true, hasValid, 'Should have valid bio data');
    }

    @IsTest
    static void testGetErrorMessageWithMultipleErrors() {
        String jsonResponse = '{"errors":[{"detail":"Error 1"},{"detail":"Error 2"},{"title":"Error 3"}]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        String errorMsg = response.getErrorMessage();
        Test.stopTest();

        System.assertNotEquals(null, errorMsg, 'Error message should not be null');
        System.assert(errorMsg.contains('Error 1'), 'Should contain first error');
        System.assert(errorMsg.contains('Error 2'), 'Should contain second error');
        System.assert(errorMsg.contains('Error 3'), 'Should contain third error title');
    }

    @IsTest
    static void testGetErrorMessageWithEmptyErrors() {
        String jsonResponse = '{"errors":[]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        String errorMsg = response.getErrorMessage();
        Test.stopTest();

        System.assertNotEquals(null, errorMsg, 'Error message should not be null');
    }

    @IsTest
    static void testGetBioTextWithNullSeparator() {
        String jsonResponse = '{"data":["Line 1","Line 2"]}';

        Test.startTest();
        RI_AgentBioResponseWrapper response = RI_AgentBioResponseWrapper.parse(jsonResponse);
        String bioText = response.getBioText(null);
        Test.stopTest();

        System.assertEquals('Line 1\nLine 2', bioText, 'Should use default separator when null');
    }

    @IsTest
    static void testAgentBioParseException() {
        Test.startTest();
        RI_AgentBioResponseWrapper.AgentBioParseException ex = new RI_AgentBioResponseWrapper.AgentBioParseException(
            'Test parse error'
        );
        Test.stopTest();

        System.assertNotEquals(null, ex, 'Exception should be created');
        System.assertEquals('Test parse error', ex.getMessage(), 'Exception message should match');
    }
}
