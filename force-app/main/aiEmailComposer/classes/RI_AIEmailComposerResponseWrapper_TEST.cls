@IsTest
private class RI_AIEmailComposerResponseWrapper_TEST {
    @IsTest
    static void testParseSuccessResponse() {
        // Given a valid JSON with all fields (wrapped in array)
        String jsonResponse =
            '[{' +
            '"subject": "Important Policy Update",' +
            '"body": "<p>Dear valued customer,</p><p>We are writing to inform you about important updates to your policy.</p>"' +
            '}]';

        // When
        List<RI_AIEmailComposerResponseWrapper> results = RI_AIEmailComposerResponseWrapper.parse(jsonResponse);

        // Then
        System.assertNotEquals(null, results, 'Results should not be null');
        System.assertEquals(1, results.size(), 'Should have 1 result');
        RI_AIEmailComposerResponseWrapper result = results[0];
        System.assertEquals('Important Policy Update', result.subject, 'Subject should match');
        System.assertEquals(
            '<p>Dear valued customer,</p><p>We are writing to inform you about important updates to your policy.</p>',
            result.body,
            'Body should match'
        );
        System.assertEquals(true, result.isValid(), 'Response should be valid');
    }

    @IsTest
    static void testParseListResponse() {
        // Given a valid JSON array with multiple email responses
        String jsonResponse =
            '[' +
            '{' +
            '"subject": "First Email Subject",' +
            '"body": "<p>First email body</p>"' +
            '},' +
            '{' +
            '"subject": "Second Email Subject",' +
            '"body": "<p>Second email body</p>"' +
            '}' +
            ']';

        // When
        List<RI_AIEmailComposerResponseWrapper> results = RI_AIEmailComposerResponseWrapper.parse(jsonResponse);

        // Then
        System.assertNotEquals(null, results, 'Results should not be null');
        System.assertEquals(2, results.size(), 'Should have 2 results');
        System.assertEquals('First Email Subject', results[0].subject, 'First subject should match');
        System.assertEquals('<p>First email body</p>', results[0].body, 'First body should match');
        System.assertEquals('Second Email Subject', results[1].subject, 'Second subject should match');
        System.assertEquals('<p>Second email body</p>', results[1].body, 'Second body should match');
        System.assertEquals(true, results[0].isValid(), 'First response should be valid');
        System.assertEquals(true, results[1].isValid(), 'Second response should be valid');
    }

    @IsTest
    static void testParsePartialResponse() {
        // Given a partial JSON (missing body) wrapped in array
        String jsonResponse = '[{' + '"subject": "Partial Email Subject"' + '}]';

        // When
        List<RI_AIEmailComposerResponseWrapper> results = RI_AIEmailComposerResponseWrapper.parse(jsonResponse);

        // Then
        System.assertNotEquals(null, results, 'Results should not be null');
        System.assertEquals(1, results.size(), 'Should have 1 result');
        RI_AIEmailComposerResponseWrapper result = results[0];
        System.assertEquals('Partial Email Subject', result.subject, 'Subject should match');
        System.assertEquals(null, result.body, 'Body should be null');
        System.assertEquals(false, result.isValid(), 'Response should not be valid');
    }

    @IsTest
    static void testParseInvalidInput() {
        // Test null, empty, and blank inputs
        List<String> invalidInputs = new List<String>{ null, '', '   ' };

        for (String invalidInput : invalidInputs) {
            try {
                RI_AIEmailComposerResponseWrapper.parse(invalidInput);
                System.assert(false, 'Should have thrown IllegalArgumentException for: ' + invalidInput);
            } catch (IllegalArgumentException e) {
                System.assertEquals(
                    'JSON input cannot be null or blank',
                    e.getMessage(),
                    'Should throw correct error message for: ' + invalidInput
                );
            }
        }
    }

    @IsTest
    static void testParseInvalidJson() {
        // Given invalid JSON strings
        List<String> invalidJsons = new List<String>{
            'invalid json',
            '[{"subject": "Test", "body": "Test body"', // Missing closing bracket
            '[{"subject": "Test"}' // Missing closing bracket
        };

        for (String invalidJson : invalidJsons) {
            try {
                RI_AIEmailComposerResponseWrapper.parse(invalidJson);
                System.assert(false, 'Should have thrown AIEmailComposerParseException for: ' + invalidJson);
            } catch (RI_AIEmailComposerResponseWrapper.AIEmailComposerParseException e) {
                System.assert(
                    e.getMessage().startsWith('Failed to parse AI Email Composer response:'),
                    'Should throw correct error message for: ' + invalidJson
                );
            }
        }
    }

    @IsTest
    static void testIsValid() {
        // Test valid response
        RI_AIEmailComposerResponseWrapper validResponse = new RI_AIEmailComposerResponseWrapper();
        validResponse.subject = 'Valid Subject';
        validResponse.body = '<p>Valid body content</p>';
        System.assertEquals(true, validResponse.isValid(), 'Response with valid subject and body should be valid');

        // Test invalid responses
        List<RI_AIEmailComposerResponseWrapper> invalidResponses = new List<RI_AIEmailComposerResponseWrapper>();

        // Null subject
        RI_AIEmailComposerResponseWrapper nullSubject = new RI_AIEmailComposerResponseWrapper();
        nullSubject.subject = null;
        nullSubject.body = '<p>Valid body content</p>';
        invalidResponses.add(nullSubject);

        // Null body
        RI_AIEmailComposerResponseWrapper nullBody = new RI_AIEmailComposerResponseWrapper();
        nullBody.subject = 'Valid Subject';
        nullBody.body = null;
        invalidResponses.add(nullBody);

        // Empty subject
        RI_AIEmailComposerResponseWrapper emptySubject = new RI_AIEmailComposerResponseWrapper();
        emptySubject.subject = '';
        emptySubject.body = '<p>Valid body content</p>';
        invalidResponses.add(emptySubject);

        // Empty body
        RI_AIEmailComposerResponseWrapper emptyBody = new RI_AIEmailComposerResponseWrapper();
        emptyBody.subject = 'Valid Subject';
        emptyBody.body = '';
        invalidResponses.add(emptyBody);

        // Whitespace only
        RI_AIEmailComposerResponseWrapper whitespaceOnly = new RI_AIEmailComposerResponseWrapper();
        whitespaceOnly.subject = '   ';
        whitespaceOnly.body = '  ';
        invalidResponses.add(whitespaceOnly);

        // Verify all invalid responses return false
        for (RI_AIEmailComposerResponseWrapper invalidResponse : invalidResponses) {
            System.assertEquals(false, invalidResponse.isValid(), 'Invalid response should not be valid');
        }
    }
}
