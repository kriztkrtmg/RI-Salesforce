/**
 * @description Generic envelope wrapper for all Oracle API responses.
 *              The `data` field holds the endpoint-specific payload as an untyped Object,
 *              which must be re-serialized and parsed into a typed wrapper before use.
 * @author Niroj Poudel
 */
public with sharing class RI_OracleResponseWrapper {
    /** Indicates whether the API call was successful */
    public Boolean success { get; set; }

    /**
     * Endpoint-specific response payload.
     * Deserialized as Map<String, Object> — use JSON.serialize(data)
     * before passing to a typed wrapper's parse() method.
     */
    public Map<String, Object> data { get; set; }

    /** Populated when success is false; contains error code, message, and details */
    public Error error { get; set; }

    /**
     * @description Deserializes a JSON string into an RI_OracleResponseWrapper instance.
     *              Uses deserializeUntyped to avoid inner-class resolution issues with JSON.deserialize.
     * @param jsonResponse The raw JSON response string from the Oracle API.
     * @return RI_OracleResponseWrapper The deserialized wrapper.
     */
    public static RI_OracleResponseWrapper parse(String jsonResponse) {
        try {
            Map<String, Object> jsonMap = (Map<String, Object>) JSON.deserializeUntyped(jsonResponse);
            RI_OracleResponseWrapper wrapper = new RI_OracleResponseWrapper();
            wrapper.success = (Boolean) jsonMap.get('success');
            wrapper.data = (Map<String, Object>) jsonMap.get('data');
            Map<String, Object> errorMap = (Map<String, Object>) jsonMap.get('error');
            if (errorMap != null) {
                Error errorPayload = new Error();
                errorPayload.code = (String) errorMap.get('code');
                errorPayload.message = (String) errorMap.get('message');
                errorPayload.details = (String) errorMap.get('details');
                wrapper.error = errorPayload;
            }
            return wrapper;
        } catch (Exception e) {
            throw new RI_OracleException('Failed to parse oracle response: ' + e.getMessage());
        }
    }

    /**
     * @description Returns true only if success is true and no error is present.
     * @return Boolean
     */
    public Boolean isSuccess() {
        return success == true && error == null;
    }

    /** @description Represents an error returned by the Oracle API */
    public class Error {
        /** Machine-readable error code */
        public String code { get; set; }
        /** Human-readable error message */
        public String message { get; set; }
        /** Additional error context or stack details */
        public String details { get; set; }
    }
}
