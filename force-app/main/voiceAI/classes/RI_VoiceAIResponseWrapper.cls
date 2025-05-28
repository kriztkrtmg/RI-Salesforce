/**
 * @class RI_VoiceAIResponseWrapper
 * @description
 * A simple wrapper class to represent the JSON response structure returned by the Voice AI webhook call.
 * This class enables easy deserialization and access to key response fields such as success flag,
 * message, and unique identifiers.
 *
 * @notes
 * - Suppresses PMD naming convention warning to match JSON field names.
 * - Designed for seamless integration with `System.JSON.deserialize()` operations.
 *
 * @example
 * String jsonResponse = '{ "success": true, "message": "Call accepted", "conversation_id": "abc123", "callSid": "CA12345" }';
 * RI_VoiceAIResponseWrapper resp = RI_VoiceAIResponseWrapper.parse(jsonResponse);
 * System.debug(resp.success); // true
 *
 * @author Ranjan
 */
@SuppressWarnings('PMD.FieldNamingConventions')
public class RI_VoiceAIResponseWrapper {
    /** Indicates whether the webhook operation was successful. */
    public Boolean success;

    /** Message returned by the Voice AI API (e.g., status update, error message). */
    public String message;

    /** Unique identifier for the conversation in the Voice AI system. */
    public String conversation_id;

    /** Unique call SID returned by the Voice AI system (used for tracking call logs). */
    public String callSid;

    /**
     * @method parse
     * @description
     * Deserializes the raw JSON response from the Voice AI webhook into a `RI_VoiceAIResponseWrapper` instance.
     *
     * @param json The raw JSON string received from the webhook response.
     * @return RI_VoiceAIResponseWrapper The populated wrapper object.
     *
     * @example
     * RI_VoiceAIResponseWrapper resp = RI_VoiceAIResponseWrapper.parse(response.getBody());
     */
    public static RI_VoiceAIResponseWrapper parse(String json) {
        if (String.isBlank(json)) {
            return null;
        }
        try {
            return (RI_VoiceAIResponseWrapper) System.JSON.deserialize(json, RI_VoiceAIResponseWrapper.class);
        } catch (JSONException e) {
            System.debug(LoggingLevel.ERROR, 'Failed to parse Voice AI response: ' + e.getMessage());
            return null;
        }
    }
}
