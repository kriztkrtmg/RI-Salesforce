@IsTest
private class RI_VoiceAIResponseWrapper_TEST {
    @IsTest
    static void testParseSuccessResponse() {
        // Given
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
        System.assertEquals(true, result.success, 'Success flag should be true');
        System.assertEquals('Call accepted', result.message, 'Message should match');
        System.assertEquals('abc123', result.conversation_id, 'Conversation ID should match');
        System.assertEquals('CA12345', result.callSid, 'Call SID should match');
    }

    @IsTest
    static void testParseErrorResponse() {
        // Given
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
        System.assertEquals(false, result.success, 'Success flag should be false');
        System.assertEquals('Invalid request', result.message, 'Error message should match');
        System.assertEquals(null, result.conversation_id, 'Conversation ID should be null');
        System.assertEquals(null, result.callSid, 'Call SID should be null');
    }

    @IsTest
    static void testParsePartialResponse() {
        // Given
        String jsonResponse = '{' + '"success": true,' + '"message": "Processing"' + '}';

        // When
        RI_VoiceAIResponseWrapper result = RI_VoiceAIResponseWrapper.parse(jsonResponse);

        // Then
        System.assertEquals(true, result.success, 'Success flag should be true');
        System.assertEquals('Processing', result.message, 'Message should match');
        System.assertEquals(null, result.conversation_id, 'Conversation ID should be null');
        System.assertEquals(null, result.callSid, 'Call SID should be null');
    }

    @IsTest
    static void testParseNullResponse() {
        // When
        RI_VoiceAIResponseWrapper result = RI_VoiceAIResponseWrapper.parse(null);

        // Then
        System.assertEquals(null, result, 'Result should be null');
    }

    @IsTest
    static void testJSONException() {
        Test.startTest();
        try {
            RI_VoiceAIResponseWrapper.parse('invalid json');
        } catch (JSONException e) {
            System.assert(
                e.getMessage().contains('Failed to parse Voice AI response'),
                'Expected error message in exception'
            );
        }
        Test.stopTest();
    }
}
