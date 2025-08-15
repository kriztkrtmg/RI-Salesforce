/**
 * @description Payload class for Service Copilot AI assistance requests.
 */
@SuppressWarnings('PMD.PropertyNamingConventions, PMD.VariableNamingConventions')
public with sharing class RI_ServiceCopilotPayload {
    /**
     * @description The user's intent for the assistance (mandatory).
     */
    public String user_intent { get; set; }

    /**
     * @description The user's role in the organization (mandatory).
     */
    public String user_role { get; set; }

    /**
     * @description The record type where the copilot was triggered from (Account, Policy, or Task).
     */
    public String triggered_from { get; set; }

    /**
     * @description Context object containing various Salesforce objects for personalization.
     */
    public Map<String, Object> context { get; set; }

    /**
     * @description Default constructor.
     */
    public RI_ServiceCopilotPayload() {
        this.context = new Map<String, Object>();
    }

    /**
     * @description Constructor with all fields.
     * @param userIntent The user's intent for the assistance.
     * @param userRole The user's role in the organization.
     * @param triggeredFrom The record type where the copilot was triggered from.
     */
    public RI_ServiceCopilotPayload(String userIntent, String userRole, String triggeredFrom) {
        this();
        this.user_intent = userIntent;
        this.user_role = userRole;
        this.triggered_from = triggeredFrom;
    }

    /**
     * @description Adds a context object to the payload.
     * @param contextKey The key for the context object (e.g., 'account', 'policy', 'call_log').
     * @param contextObject The object to add to the context.
     */
    public void addContextObject(String contextKey, Object contextObject) {
        if (String.isNotBlank(contextKey) && contextObject != null) {
            this.context.put(contextKey, contextObject);
        }
    }

    /**
     * @description Validates the payload for required fields.
     * @return Boolean True if the payload is valid.
     */
    public Boolean isValid() {
        return String.isNotBlank(this.user_intent) &&
            String.isNotBlank(this.user_role) &&
            String.isNotBlank(this.triggered_from);
    }
}
