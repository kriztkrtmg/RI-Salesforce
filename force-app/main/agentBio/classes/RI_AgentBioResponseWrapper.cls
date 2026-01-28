/**
 * @description Response wrapper for the Agent Bio API.
 *              Encapsulates the JSON response structure and provides utility methods
 *              for accessing and validating the response data.
 * @author Ranjan Koirala
 */
@SuppressWarnings('PMD.PropertyNamingConventions')
public with sharing class RI_AgentBioResponseWrapper {
    /** @description Default line separator for joining bio text. */
    private static final String LINE_SEPARATOR = '\n';

    /** @description API status code. A value of 0 or 200 indicates successful bio generation. */
    public Integer status { get; private set; }

    /** @description HTTP status string from the response (e.g., "200 OK"). */
    public String httpStatus { get; private set; }

    /** @description Human-readable message describing the response or error. */
    public String message { get; private set; }

    /** @description Array of strings containing the generated or improved bio content. */
    public List<String> data { get; private set; }

    /** @description Request ID from error responses. */
    public String requestd { get; private set; }

    /** @description Array of error objects from error responses. */
    public List<ErrorDetail> errors { get; private set; }

    /**
     * @description Inner class for error detail structure.
     */
    public class ErrorDetail {
        /** @description Error code. */
        public String code { get; set; }
        /** @description Error title. */
        public String title { get; set; }
        /** @description Error detail message. */
        public String detail { get; set; }
        /** @description Error trace information. */
        public TraceInfo trace { get; set; }
    }

    /**
     * @description Inner class for trace information in errors.
     */
    public class TraceInfo {
        /** @description Reason for the error. */
        public String reason { get; set; }
    }

    /**
     * @description Parses a JSON string into a RI_AgentBioResponseWrapper instance.
     *              Implements the Static Factory pattern for controlled instantiation.
     *
     * @param jsonString The JSON response string from the Agent Bio API.
     * @return RI_AgentBioResponseWrapper The parsed response wrapper instance.
     * @throws IllegalArgumentException If the JSON input is null or blank.
     * @throws AgentBioParseException If the JSON cannot be parsed into the expected structure.
     */
    public static RI_AgentBioResponseWrapper parse(String jsonString) {
        if (String.isBlank(jsonString)) {
            throw new IllegalArgumentException('JSON input cannot be null or blank');
        }

        try {
            return (RI_AgentBioResponseWrapper) System.JSON.deserialize(jsonString, RI_AgentBioResponseWrapper.class);
        } catch (JSONException e) {
            throw new AgentBioParseException('Failed to parse Agent Bio response: ' + e.getMessage());
        }
    }

    /**
     * @description Determines if the response represents a successful bio generation.
     *              A response is considered successful when:
     *              - status is 200, OR
     *              - status is null/absent but data is present (HTTP 200 + data = success)
     *              - No errors array is present
     *
     * @return Boolean True if the response indicates success.
     */
    public Boolean isSuccess() {
        // If errors array exists, it's an error response
        if (this.hasErrors()) {
            return false;
        }
        // If status is explicitly set to 200, it's success
        if (this.status != null) {
            return this.status == 200;
        }
        // If status is null/absent, consider it success if we have data
        // (HTTP 200 was already validated, so data presence = success)
        return this.hasBioContent();
    }

    /**
     * @description Checks if the response contains errors.
     * @return Boolean True if errors array exists and is not empty.
     */
    public Boolean hasErrors() {
        return this.errors != null && !this.errors.isEmpty();
    }

    /**
     * @description Checks if the response contains valid bio data.
     *              A response is valid if it has bio content, regardless of status field
     *              (since HTTP 200 is already validated by the callout service).
     *
     * @return Boolean True if the response contains bio text.
     */
    public Boolean hasValidBioData() {
        return this.hasBioContent();
    }

    /**
     * @description Legacy method for backward compatibility. Use hasValidBioData() instead.
     *              Returns true if response has bio content (HTTP 200 already validated).
     * @return Boolean True if the response contains bio content.
     */
    public Boolean isValid() {
        return this.hasValidBioData();
    }

    /**
     * @description Checks if the data array contains any bio content.
     * @return Boolean True if data is non-null and contains at least one element.
     */
    public Boolean hasBioContent() {
        return this.data != null && !this.data.isEmpty();
    }

    /**
     * @description Assembles the bio text from the data array, joining elements with newlines.
     *              Returns an empty string if no bio data is present.
     *
     * @return String The complete bio text with lines separated by newlines.
     */
    public String getBioText() {
        if (!this.hasBioContent()) {
            return '';
        }
        return String.join(this.data, LINE_SEPARATOR);
    }

    /**
     * @description Returns the bio text with a custom separator between lines.
     * @param separator The string to use between bio lines.
     * @return String The complete bio text with lines separated by the specified separator.
     */
    public String getBioText(String separator) {
        if (!this.hasBioContent()) {
            return '';
        }
        return String.join(this.data, separator != null ? separator : LINE_SEPARATOR);
    }

    /**
     * @description Returns the number of bio lines in the response.
     * @return Integer The count of bio lines, or 0 if no data.
     */
    public Integer getBioLineCount() {
        return this.hasBioContent() ? this.data.size() : 0;
    }

    /**
     * @description Returns an error message if the response indicates failure.
     *              Extracts error details from the errors array if present.
     * @return String The error message, or null if the response was successful.
     */
    public String getErrorMessage() {
        if (this.isSuccess()) {
            return null;
        }

        // Extract error details from errors array (for 400/500 responses)
        if (this.hasErrors()) {
            List<String> errorMessages = new List<String>();
            for (ErrorDetail error : this.errors) {
                if (String.isNotBlank(error.detail)) {
                    errorMessages.add(error.detail);
                } else if (String.isNotBlank(error.title)) {
                    errorMessages.add(error.title);
                }
            }
            if (!errorMessages.isEmpty()) {
                return String.join(errorMessages, '; ');
            }
        }

        // Fallback to message field
        if (String.isNotBlank(this.message)) {
            return this.message;
        }

        // Fallback to status code
        if (this.status != null) {
            return 'Agent Bio API returned status: ' + this.status;
        }

        return 'Agent Bio API response is invalid or missing data';
    }

    /**
     * @description Custom exception for JSON parsing errors specific to Agent Bio responses.
     */
    public class AgentBioParseException extends Exception {
    }
}
