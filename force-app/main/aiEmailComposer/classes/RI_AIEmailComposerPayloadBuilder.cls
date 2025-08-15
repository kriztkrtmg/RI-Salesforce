/**
 * @description Builder class for creating payloads for AI email composition.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class RI_AIEmailComposerPayloadBuilder {
    private String userIntent;
    private String currentEmailDraft;
    private String recordId;
    private RI_ContextBuilder contextBuilder;

    /**
     * @description Constructor for RI_AIEmailComposerPayloadBuilder.
     * @param userIntent The user's intent for the email.
     * @param recordId The ID of the record to generate content for.
     */
    public RI_AIEmailComposerPayloadBuilder(String userIntent, String recordId) {
        this.userIntent = userIntent;
        this.recordId = recordId;
        this.currentEmailDraft = '';
        this.contextBuilder = new RI_ContextBuilder(recordId);
        this.contextBuilder.buildContext();
    }

    /**
     * @description Constructor with current email draft.
     * @param userIntent The user's intent for the email.
     * @param recordId The ID of the record to generate content for.
     * @param currentEmailDraft Current email draft content.
     */
    public RI_AIEmailComposerPayloadBuilder(String userIntent, String recordId, String currentEmailDraft) {
        this(userIntent, recordId);
        this.currentEmailDraft = currentEmailDraft != null ? currentEmailDraft : '';
    }

    /**
     * @description Builds the payload for AI email composition.
     * @return RI_AIEmailComposerPayload The constructed payload.
     */
    public RI_AIEmailComposerPayload build() {
        // Create a new payload with the mandatory fields
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload(
            this.userIntent,
            contextBuilder.getUserRole(),
            this.currentEmailDraft
        );

        // Add context objects if available
        if (String.isNotBlank(this.recordId)) {
            addPolicyContext(payload);
            addAccountContext(payload);
            addOpenTasksContext(payload);
            addCallLogContext(payload);
            addEmailContext(payload);
            addSMSContext(payload);
        }

        return payload;
    }

    /**
     * @description Adds policy context to the payload.
     * @param payload The payload to add context to.
     */
    private void addPolicyContext(RI_AIEmailComposerPayload payload) {
        if (contextBuilder.hasPolicyData()) {
            payload.addContextObject('policy', contextBuilder.getPolicyData()[0]);
        }
    }

    /**
     * @description Adds account context to the payload.
     * @param payload The payload to add context to.
     */
    private void addAccountContext(RI_AIEmailComposerPayload payload) {
        if (contextBuilder.hasAccountData()) {
            payload.addContextObject('account', contextBuilder.getAccountData()[0]);
        }
    }

    /**
     * @description Adds open tasks context to the payload.
     * @param payload The payload to add context to.
     */
    private void addOpenTasksContext(RI_AIEmailComposerPayload payload) {
        if (contextBuilder.hasTaskData()) {
            payload.addContextObject('tasks', contextBuilder.getTaskData());
        }
    }

    /**
     * @description Adds call log context to the payload.
     * @param payload The payload to add context to.
     */
    private void addCallLogContext(RI_AIEmailComposerPayload payload) {
        if (contextBuilder.hasCallLogData()) {
            payload.addContextObject('call_logs', contextBuilder.getCallLogData());
        }
    }

    /**
     * @description Adds email context to the payload.
     * @param payload The payload to add context to.
     */
    private void addEmailContext(RI_AIEmailComposerPayload payload) {
        if (contextBuilder.hasEmailData()) {
            payload.addContextObject('emails', contextBuilder.getEmailData());
        }
    }

    /**
     * @description Adds SMS context to the payload.
     * @param payload The payload to add context to.
     */
    private void addSMSContext(RI_AIEmailComposerPayload payload) {
        if (contextBuilder.hasSMSData()) {
            payload.addContextObject('sms_events', contextBuilder.getSMSData());
        }
    }
}
