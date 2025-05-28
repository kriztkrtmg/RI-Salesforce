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

        // When
        RI_VoiceAIResponseWrapper result = RI_VoiceAIResponseWrapper.parse(jsonResponse);

        // Then
        System.assertEquals(null, result, 'Result should be null for null input');
    }

    @IsTest
    static void testParseInvalidJson() {
        // Given invalid JSON string
        String invalidJson = 'invalid json';

        // When
        RI_VoiceAIResponseWrapper result = RI_VoiceAIResponseWrapper.parse(invalidJson);

        // Then
        System.assertEquals(null, result, 'Result should be null for invalid JSON input');
        // No exception should be thrown due to internal try-catch
    }
}
