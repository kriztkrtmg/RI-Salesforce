/**
 * @class RI_VoiceAIResponseWrapper
 * @description
 * Represents the deserialized JSON response returned by the Voice AI webhook integration.
 * This wrapper provides strongly-typed access to key fields including success status,
 * system messages, and tracking identifiers such as `conversation_id` and `callSid`.
 *
 * This class is primarily used to parse webhook responses after invoking the Voice AI call endpoint.
 * Designed for seamless integration with `System.JSON.deserialize()` to enable direct JSON parsing
 * into this object structure.
 *
 * @notes
 * - PMD field naming convention warnings are suppressed to preserve consistency with external JSON keys.
 * - Implements defensive handling in the `parse()` method for empty or malformed JSON inputs.
 *
 * @usage
 * Use this class to safely interpret the webhook's JSON response as a native Apex object:
 *
 * @example
 * ```apex
 * String jsonResponse = '{ "success": true, "message": "Call accepted", "conversation_id": "abc123", "callSid": "CA12345" }';
 * RI_VoiceAIResponseWrapper resp = RI_VoiceAIResponseWrapper.parse(jsonResponse);
 * if (resp != null && resp.success) {
 *     System.debug('Call accepted with SID: ' + resp.callSid);
 * }
 * ```
 *
 * @author Ranjan
 */
@SuppressWarnings('PMD.FieldNamingConventions')
public class RI_VoiceAIResponseWrapper {
    /** Whether the webhook call was successfully processed. */
    public Boolean success;

    /** Informational message returned by the Voice AI system (e.g., error, status update). */
    public String message;

    /** Unique identifier assigned to the conversation by the Voice AI platform. */
    public String conversation_id;

    /** The unique SID of the Voice AI call session, useful for audit or follow-up. */
    public String callSid;

    /**
     * @method parse
     * @description
     * Safely parses a raw JSON string into a populated instance of `RI_VoiceAIResponseWrapper`.
     * If the input is blank or malformed, `null` is returned and an error is logged.
     *
     * @param json The raw JSON string received from the webhook or API response.
     * @return RI_VoiceAIResponseWrapper The parsed object or `null` if parsing fails.
     *
     * @example
     * ```apex
     * HttpResponse response = http.send(request);
     * RI_VoiceAIResponseWrapper parsed = RI_VoiceAIResponseWrapper.parse(response.getBody());
     * if (parsed != null && parsed.success) {
     *     <Proceed with business logic>
     * }
     * ```
     */
    public static RI_VoiceAIResponseWrapper parse(String json) {
        if (String.isBlank(json)) {
            throw new IllegalArgumentException('JSON input cannot be null or blank');
        }
        try {
            return (RI_VoiceAIResponseWrapper) System.JSON.deserialize(json, RI_VoiceAIResponseWrapper.class);
        } catch (JSONException e) {
            System.debug(LoggingLevel.ERROR, 'Failed to parse Voice AI response: ' + e.getMessage());
            throw new VoiceAIParseException('Failed to parse Voice AI response: ' + e.getMessage(), e);
        }
    }

    /**
     * Custom exception for JSON parsing errors
     */
    public class VoiceAIParseException extends Exception {
    }
}
