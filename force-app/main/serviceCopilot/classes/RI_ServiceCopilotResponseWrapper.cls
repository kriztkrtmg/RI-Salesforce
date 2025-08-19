/**
 * @description Wrapper class for the Service Copilot response.
 */
@SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
public class RI_ServiceCopilotResponseWrapper {
    /**
     * @description The AI generated summary.
     */
    public String summary;

    /**
     * @description The AI suggested next best action.
     */
    public String next_best_action;

    /**
     * @description Parses the JSON response into a list of RI_ServiceCopilotResponseWrapper objects.
     * @param json The JSON response to parse.
     * @return List<RI_ServiceCopilotResponseWrapper> The parsed list of objects.
     * @throws ServiceCopilotParseException If the JSON response is invalid.
     */
    public static List<RI_ServiceCopilotResponseWrapper> parse(String json) {
        if (String.isBlank(json)) {
            throw new IllegalArgumentException('JSON input cannot be null or blank');
        }
        try {
            return (List<RI_ServiceCopilotResponseWrapper>) System.JSON.deserialize(
                json,
                List<RI_ServiceCopilotResponseWrapper>.class
            );
        } catch (JSONException e) {
            throw new ServiceCopilotParseException('Failed to parse Service Copilot response: ' + e.getMessage());
        }
    }

    /**
     * @description Validates that the response contains the required fields for a successful assistance generation.
     * @return Boolean True if the response is valid and contains assistance content.
     */
    public Boolean isValid() {
        return String.isNotBlank(summary) && String.isNotBlank(next_best_action);
    }

    /**
     * @description Custom exception for JSON parsing errors
     */
    public class ServiceCopilotParseException extends Exception {
    }
}
