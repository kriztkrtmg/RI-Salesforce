/**
 * @description Builder class for Service Copilot payload that gathers Salesforce context data.
 */
public with sharing class RI_ServiceCopilotPayloadBuilder {
    private String userIntent;
    private String triggeredFrom;
    private String recordId;
    private RI_ContextBuilder contextBuilder;

    /**
     * @description Constructor for the payload builder.
     * @param userIntent The user's intent for the assistance.
     * @param triggeredFrom The type of record (Account, Policy, or Task).
     * @param recordId The ID of the current record.
     */
    public RI_ServiceCopilotPayloadBuilder(String userIntent, String triggeredFrom, String recordId) {
        this.userIntent = userIntent;
        this.triggeredFrom = String.isNotBlank(triggeredFrom) ? triggeredFrom + '-' + recordId : triggeredFrom;
        this.recordId = recordId;
        this.contextBuilder = new RI_ContextBuilder(recordId);
        this.contextBuilder.buildContext();
    }

    /**
     * @description Builds the complete payload with all context data.
     * @return RI_ServiceCopilotPayload The built payload.
     */
    public RI_ServiceCopilotPayload build() {
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload(this.userIntent, this.triggeredFrom);

        // Add context data using the context builder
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
    private void addPolicyContext(RI_ServiceCopilotPayload payload) {
        if (contextBuilder.hasPolicyData()) {
            payload.addContextObject('policy', contextBuilder.getPolicyData());
        }
    }

    /**
     * @description Adds account context to the payload.
     * @param payload The payload to add context to.
     */
    private void addAccountContext(RI_ServiceCopilotPayload payload) {
        if (contextBuilder.hasAccountData()) {
            payload.addContextObject('account', contextBuilder.getAccountData());
        }
    }

    /**
     * @description Adds open tasks context to the payload.
     * @param payload The payload to add context to.
     */
    private void addOpenTasksContext(RI_ServiceCopilotPayload payload) {
        if (contextBuilder.hasTaskData()) {
            payload.addContextObject('tasks', contextBuilder.getOpenTasksData());
        }
    }

    /**
     * @description Adds call log context to the payload.
     * @param payload The payload to add context to.
     */
    private void addCallLogContext(RI_ServiceCopilotPayload payload) {
        if (contextBuilder.hasCallLogData()) {
            payload.addContextObject('call_logs', contextBuilder.getCallLogData());
        }
    }

    /**
     * @description Adds email context to the payload.
     * @param payload The payload to add context to.
     */
    private void addEmailContext(RI_ServiceCopilotPayload payload) {
        if (contextBuilder.hasEmailData()) {
            payload.addContextObject('emails', contextBuilder.getEmailData());
        }
    }

    /**
     * @description Adds SMS context to the payload.
     * @param payload The payload to add context to.
     */
    private void addSMSContext(RI_ServiceCopilotPayload payload) {
        if (contextBuilder.hasSMSData()) {
            payload.addContextObject('sms_events', contextBuilder.getSMSData());
        }
    }
}
