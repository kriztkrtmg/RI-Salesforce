/**
 * @description Wrapper class for the AI Email Composer response.
 */
public class RI_AIEmailComposerResponseWrapper {
    /**
     * @description The generated email subject line.
     */
    public String subject;

    /**
     * @description The generated email content in HTML format.
     */
    public String body;

    /**
     * @description Parses the JSON response into a list of RI_AIEmailComposerResponseWrapper objects.
     * @param json The JSON response to parse.
     * @return List<RI_AIEmailComposerResponseWrapper> The parsed list of objects.
     * @throws AIEmailComposerParseException If the JSON response is invalid.
     */
    public static List<RI_AIEmailComposerResponseWrapper> parse(String json) {
        if (String.isBlank(json)) {
            throw new IllegalArgumentException('JSON input cannot be null or blank');
        }
        try {
            return (List<RI_AIEmailComposerResponseWrapper>) System.JSON.deserialize(
                json,
                List<RI_AIEmailComposerResponseWrapper>.class
            );
        } catch (JSONException e) {
            throw new AIEmailComposerParseException('Failed to parse AI Email Composer response: ' + e.getMessage());
        }
    }

    /**
     * @description Validates that the response contains the required fields for a successful email generation.
     * @return Boolean True if the response is valid and contains email content.
     */
    public Boolean isValid() {
        return String.isNotBlank(subject) && String.isNotBlank(body);
    }

    /**
     * @description Custom exception for JSON parsing errors
     */
    public class AIEmailComposerParseException extends Exception {
    }
}
