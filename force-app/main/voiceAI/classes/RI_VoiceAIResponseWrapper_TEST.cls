@IsTest
private class RI_VoiceAIResponseWrapper_TEST {
    @IsTest
    static void testParseSuccessResponse() {
        // Given a valid JSON with all fields
        String jsonResponse =
            '{' +
            '"success": true,' +
            '"message": "Call accepted",' +
            '"conversation_id": "abc123",' +
            '"callSid": "CA12345"' +
            '}';

        // When
        RI_VoiceAIResponseWrapper result = RI_VoiceAIResponseWrapper.parse(jsonResponse);

        // Then
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.success, 'Success flag should be true');
        System.assertEquals('Call accepted', result.message, 'Message should match');
        System.assertEquals('abc123', result.conversation_id, 'Conversation ID should match');
        System.assertEquals('CA12345', result.callSid, 'Call SID should match');
    }

    @IsTest
    static void testParseErrorResponse() {
        // Given a JSON response with error information
        String jsonResponse =
            '{' +
            '"success": false,' +
            '"message": "Invalid request",' +
            '"conversation_id": null,' +
            '"callSid": null' +
            '}';

        // When
        RI_VoiceAIResponseWrapper result = RI_VoiceAIResponseWrapper.parse(jsonResponse);

        // Then
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(false, result.success, 'Success flag should be false');
        System.assertEquals('Invalid request', result.message, 'Error message should match');
        System.assertEquals(null, result.conversation_id, 'Conversation ID should be null');
        System.assertEquals(null, result.callSid, 'Call SID should be null');
    }

    @IsTest
    static void testParsePartialResponse() {
        // Given a partial JSON (missing conversation_id and callSid)
        String jsonResponse = '{' + '"success": true,' + '"message": "Processing"' + '}';

        // When
        RI_VoiceAIResponseWrapper result = RI_VoiceAIResponseWrapper.parse(jsonResponse);

        // Then
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.success, 'Success flag should be true');
        System.assertEquals('Processing', result.message, 'Message should match');
        System.assertEquals(null, result.conversation_id, 'Conversation ID should be null');
        System.assertEquals(null, result.callSid, 'Call SID should be null');
    }

    @IsTest
    static void testParseNullResponse() {
        // Given null input
        String jsonResponse = null;

        // When/Then
        try {
            RI_VoiceAIResponseWrapper.parse(jsonResponse);
            System.assert(false, 'Should have thrown IllegalArgumentException');
        } catch (IllegalArgumentException e) {
            System.assertEquals(
                'JSON input cannot be null or blank',
                e.getMessage(),
                'Should throw correct error message'
            );
        }
    }

    @IsTest
    static void testParseEmptyResponse() {
        // Given empty input
        String jsonResponse = '';

        // When/Then
        try {
            RI_VoiceAIResponseWrapper.parse(jsonResponse);
            System.assert(false, 'Should have thrown IllegalArgumentException');
        } catch (IllegalArgumentException e) {
            System.assertEquals(
                'JSON input cannot be null or blank',
                e.getMessage(),
                'Should throw correct error message'
            );
        }
    }

    @IsTest
    static void testParseInvalidJson() {
        // Given invalid JSON string
        String invalidJson = 'invalid json';

        // When/Then
        try {
            RI_VoiceAIResponseWrapper.parse(invalidJson);
            System.assert(false, 'Should have thrown VoiceAIParseException');
        } catch (RI_VoiceAIResponseWrapper.VoiceAIParseException e) {
            System.assert(
                e.getMessage().startsWith('Failed to parse Voice AI response:'),
                'Should throw correct error message'
            );
        }
    }
}
