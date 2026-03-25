/**
 * @description Typed wrapper for the Oracle agent bio API response payload.
 *              Parsed from the `data` field of RI_OracleResponseWrapper after re-serialization.
 * @author Niroj Poudel
 */
public with sharing class RI_OracleAgentBioResponseWrapper {
    /** National Producer Number uniquely identifying the agent */
    public String npn { get; set; }

    /** Full name of the agent */
    public String agentName { get; set; }

    /** Generated bio text for the agent */
    public String bio { get; set; }

    /** Indicates whether the response was served from Oracle's cache */
    public Boolean cacheHit { get; set; }

    /** Version number of the generated bio */
    public Integer version { get; set; }

    /**
     * @description Deserializes a JSON string into an RI_OracleAgentBioResponseWrapper instance.
     * @param jsonResponse The JSON string representing the agent bio payload.
     * @return RI_OracleAgentBioResponseWrapper The deserialized wrapper.
     * @throws RI_OracleException If the JSON is malformed or does not match the expected structure.
     */
    public static RI_OracleAgentBioResponseWrapper parse(String jsonResponse) {
        try {
            return (RI_OracleAgentBioResponseWrapper) JSON.deserialize(
                jsonResponse,
                RI_OracleAgentBioResponseWrapper.class
            );
        } catch (JSONException e) {
            throw new RI_OracleException('Failed to parse agent bio response: ' + e.getMessage());
        }
    }

    public String getBio() {
        if (this.bio == null) {
            return '';
        } else {
            return this.bio;
        }
    }
}
