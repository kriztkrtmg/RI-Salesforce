/**
 * @description Payload class for AI email composition requests.
 */
@SuppressWarnings('PMD.PropertyNamingConventions, PMD.VariableNamingConventions')
public with sharing class RI_AIEmailComposerPayload {
    /**
     * @description The user's intent for the email (mandatory).
     */
    public String user_intent { get; set; }

    /**
     * @description The user's role in the organization (mandatory).
     */
    public String user_role { get; set; }

    /**
     * @description Current email draft content if user has already typed something.
     */
    public String current_email_draft { get; set; }

    /**
     * @description Context object containing various Salesforce objects for personalization.
     */
    public Map<String, Object> context { get; set; }

    /**
     * @description Default constructor.
     */
    public RI_AIEmailComposerPayload() {
        this.context = new Map<String, Object>();
    }

    /**
     * @description Constructor with all fields.
     * @param userIntent The user's intent for the email.
     * @param userRole The user's role in the organization.
     * @param currentEmailDraft Current email draft content.
     */
    public RI_AIEmailComposerPayload(String userIntent, String userRole, String currentEmailDraft) {
        this();
        this.user_intent = userIntent;
        this.user_role = userRole;
        this.current_email_draft = currentEmailDraft != null ? currentEmailDraft : '';
    }

    /**
     * @description Adds a context object to the payload.
     * @param contextKey The key for the context object (e.g., 'policy', 'account', 'task').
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
        return String.isNotBlank(this.user_intent) && String.isNotBlank(this.user_role);
    }
}
