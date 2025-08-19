/**
 * @description Test class for RI_ServiceCopilotResponseWrapper
 */
@IsTest
private class RI_ServiceCopilotResponseWrapper_TEST {
    @IsTest
    static void testParseSuccessResponse() {
        // Given
        String json = '[{"summary": "Customer has multiple active policies and recent call activity", "next_best_action": "Schedule follow-up call to discuss policy renewal options"}]';

        // When
        List<RI_ServiceCopilotResponseWrapper> responses = RI_ServiceCopilotResponseWrapper.parse(json);

        // Then
        System.assertEquals(1, responses.size(), 'Should have one response');
        RI_ServiceCopilotResponseWrapper response = responses[0];
        System.assertEquals(
            'Customer has multiple active policies and recent call activity',
            response.summary,
            'Summary should match'
        );
        System.assertEquals(
            'Schedule follow-up call to discuss policy renewal options',
            response.next_best_action,
            'Next best action should match'
        );
        System.assertEquals(true, response.isValid(), 'Response should be valid');
    }

    @IsTest
    static void testParseListResponse() {
        // Given
        String json = '[{"summary": "First response", "next_best_action": "First action"}, {"summary": "Second response", "next_best_action": "Second action"}]';

        // When
        List<RI_ServiceCopilotResponseWrapper> responses = RI_ServiceCopilotResponseWrapper.parse(json);

        // Then
        System.assertEquals(2, responses.size(), 'Should have two responses');

        // First response
        RI_ServiceCopilotResponseWrapper firstResponse = responses[0];
        System.assertEquals('First response', firstResponse.summary, 'First summary should match');
        System.assertEquals('First action', firstResponse.next_best_action, 'First action should match');
        System.assertEquals(true, firstResponse.isValid(), 'First response should be valid');

        // Second response
        RI_ServiceCopilotResponseWrapper secondResponse = responses[1];
        System.assertEquals('Second response', secondResponse.summary, 'Second summary should match');
        System.assertEquals('Second action', secondResponse.next_best_action, 'Second action should match');
        System.assertEquals(true, secondResponse.isValid(), 'Second response should be valid');
    }

    @IsTest
    static void testParsePartialResponse() {
        // Given
        String json = '[{"summary": "Customer analysis", "next_best_action": null}]';

        // When
        List<RI_ServiceCopilotResponseWrapper> responses = RI_ServiceCopilotResponseWrapper.parse(json);

        // Then
        System.assertEquals(1, responses.size(), 'Should have one response');
        RI_ServiceCopilotResponseWrapper response = responses[0];
        System.assertEquals('Customer analysis', response.summary, 'Summary should match');
        System.assertEquals(null, response.next_best_action, 'Next best action should be null');
        System.assertEquals(false, response.isValid(), 'Response should not be valid with null next_best_action');
    }

    @IsTest
    static void testParseInvalidInput() {
        // Given
        String json = '';

        // When/Then
        try {
            RI_ServiceCopilotResponseWrapper.parse(json);
            System.assert(false, 'Expected IllegalArgumentException for empty input');
        } catch (IllegalArgumentException e) {
            System.assert(
                e.getMessage().contains('JSON input cannot be null or blank'),
                'Should throw IllegalArgumentException for empty input. Actual: ' + e.getMessage()
            );
        }
    }

    @IsTest
    static void testParseInvalidJson() {
        // Given
        String json = 'invalid json that will cause parse exception';

        // When/Then
        try {
            RI_ServiceCopilotResponseWrapper.parse(json);
            System.assert(false, 'Expected ServiceCopilotParseException for invalid JSON');
        } catch (RI_ServiceCopilotResponseWrapper.ServiceCopilotParseException e) {
            System.assert(
                e.getMessage().contains('Failed to parse Service Copilot response'),
                'Should throw ServiceCopilotParseException for invalid JSON. Actual: ' + e.getMessage()
            );
        }
    }

    @IsTest
    static void testIsValid() {
        // Given
        List<Map<String, Object>> testCases = new List<Map<String, Object>>{
            new Map<String, Object>{
                'summary' => 'Valid summary',
                'nextBestAction' => 'Valid action',
                'expected' => true
            },
            new Map<String, Object>{ 'summary' => null, 'nextBestAction' => 'Valid action', 'expected' => false },
            new Map<String, Object>{ 'summary' => '', 'nextBestAction' => 'Valid action', 'expected' => false },
            new Map<String, Object>{ 'summary' => '   ', 'nextBestAction' => 'Valid action', 'expected' => false },
            new Map<String, Object>{ 'summary' => 'Valid summary', 'nextBestAction' => null, 'expected' => false },
            new Map<String, Object>{ 'summary' => 'Valid summary', 'nextBestAction' => '', 'expected' => false },
            new Map<String, Object>{ 'summary' => 'Valid summary', 'nextBestAction' => '   ', 'expected' => false },
            new Map<String, Object>{ 'summary' => null, 'nextBestAction' => null, 'expected' => false },
            new Map<String, Object>{ 'summary' => '', 'nextBestAction' => '', 'expected' => false }
        };

        // When/Then - Test each test case
        for (Map<String, Object> testCase : testCases) {
            String summary = (String) testCase.get('summary');
            String nextBestAction = (String) testCase.get('nextBestAction');
            Boolean expected = (Boolean) testCase.get('expected');

            RI_ServiceCopilotResponseWrapper response = new RI_ServiceCopilotResponseWrapper();
            response.summary = summary;
            response.next_best_action = nextBestAction;

            Boolean actual = response.isValid();
            System.assertEquals(
                expected,
                actual,
                'Validation failed for summary="' + summary + '", nextBestAction="' + nextBestAction + '"'
            );
        }
    }

    @IsTest
    static void testParseWithNullInput() {
        // Given
        String json = null;

        // When/Then
        try {
            RI_ServiceCopilotResponseWrapper.parse(json);
            System.assert(false, 'Expected IllegalArgumentException for null input');
        } catch (IllegalArgumentException e) {
            System.assert(
                e.getMessage().contains('JSON input cannot be null or blank'),
                'Should throw IllegalArgumentException for null input. Actual: ' + e.getMessage()
            );
        }
    }

    @IsTest
    static void testParseWithWhitespaceInput() {
        // Given
        String json = '   ';

        // When/Then
        try {
            RI_ServiceCopilotResponseWrapper.parse(json);
            System.assert(false, 'Expected IllegalArgumentException for whitespace input');
        } catch (IllegalArgumentException e) {
            System.assert(
                e.getMessage().contains('JSON input cannot be null or blank'),
                'Should throw IllegalArgumentException for whitespace input. Actual: ' + e.getMessage()
            );
        }
    }

    @IsTest
    static void testParseWithEmptyArray() {
        // Given
        String json = '[]';

        // When
        List<RI_ServiceCopilotResponseWrapper> responses = RI_ServiceCopilotResponseWrapper.parse(json);

        // Then
        System.assertEquals(0, responses.size(), 'Should have zero responses');
    }

    @IsTest
    static void testParseWithComplexJson() {
        // Given
        String json = '[{"summary": "Customer has multiple active policies and recent call activity with special characters: !@#$%^&*()", "next_best_action": "Schedule follow-up call to discuss policy renewal options with detailed analysis"}]';

        // When
        List<RI_ServiceCopilotResponseWrapper> responses = RI_ServiceCopilotResponseWrapper.parse(json);

        // Then
        System.assertEquals(1, responses.size(), 'Should have one response');
        RI_ServiceCopilotResponseWrapper response = responses[0];
        System.assertEquals(
            'Customer has multiple active policies and recent call activity with special characters: !@#$%^&*()',
            response.summary,
            'Summary with special characters should match'
        );
        System.assertEquals(
            'Schedule follow-up call to discuss policy renewal options with detailed analysis',
            response.next_best_action,
            'Next best action with special characters should match'
        );
        System.assertEquals(true, response.isValid(), 'Response should be valid');
    }

    @IsTest
    static void testParseWithNumericValues() {
        // Given
        String json = '[{"summary": "Customer has 5 active policies", "next_best_action": "Call customer within 24 hours"}]';

        // When
        List<RI_ServiceCopilotResponseWrapper> responses = RI_ServiceCopilotResponseWrapper.parse(json);

        // Then
        System.assertEquals(1, responses.size(), 'Should have one response');
        RI_ServiceCopilotResponseWrapper response = responses[0];
        System.assertEquals('Customer has 5 active policies', response.summary, 'Summary with numbers should match');
        System.assertEquals(
            'Call customer within 24 hours',
            response.next_best_action,
            'Next best action with numbers should match'
        );
        System.assertEquals(true, response.isValid(), 'Response should be valid');
    }

    @IsTest
    static void testParseWithUnicodeCharacters() {
        // Given
        String json = '[{"summary": "Customer has multiple active policies and recent call activity - 客户有多个活跃保单", "next_best_action": "Schedule follow-up call to discuss policy renewal options - 安排后续电话讨论保单续期选项"}]';

        // When
        List<RI_ServiceCopilotResponseWrapper> responses = RI_ServiceCopilotResponseWrapper.parse(json);

        // Then
        System.assertEquals(1, responses.size(), 'Should have one response');
        RI_ServiceCopilotResponseWrapper response = responses[0];
        System.assertEquals(
            'Customer has multiple active policies and recent call activity - 客户有多个活跃保单',
            response.summary,
            'Summary with unicode characters should match'
        );
        System.assertEquals(
            'Schedule follow-up call to discuss policy renewal options - 安排后续电话讨论保单续期选项',
            response.next_best_action,
            'Next best action with unicode characters should match'
        );
        System.assertEquals(true, response.isValid(), 'Response should be valid');
    }
}
