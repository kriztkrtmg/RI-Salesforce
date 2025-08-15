/**
 * @description Apex class for Service Copilot AI assistance.
 */
@SuppressWarnings('PMD.PropertyNamingConventions')
public with sharing class RI_ServiceCopilot {
    /**
     * @description Response object for Service Copilot AI assistance.
     */
    public class ServiceCopilotResponse {
        /**
         * @description The AI generated summary.
         */
        @AuraEnabled
        public String summary { get; set; }

        /**
         * @description The AI suggested next best action.
         */
        @AuraEnabled
        public String next_best_action { get; set; }

        /**
         * @description Constructor for ServiceCopilotResponse.
         * @param summary The AI generated summary.
         * @param nextBestAction The suggested next best action.
         */
        public ServiceCopilotResponse(String summary, String nextBestAction) {
            this.summary = summary;
            this.next_best_action = nextBestAction;
        }
    }

    /**
     * @description Generates AI assistance based on user intent and Salesforce context
     * @param userIntent The user's intent for the assistance (mandatory)
     * @param triggeredFrom The type of record where the copilot was triggered from
     * @param recordId The ID of the current record (Account, Policy, or Task)
     * @return ServiceCopilotResponse The generated AI summary and next best action
     */
    @AuraEnabled
    public static ServiceCopilotResponse generateAssistance(String userIntent, String triggeredFrom, String recordId) {
        ServiceCopilotResponse response = null;
        try {
            RI_ServiceCopilotPayload payload = buildPayload(userIntent, triggeredFrom, recordId);
            RI_ServiceCopilotResponseWrapper responseWrapper = sendRequest(payload);
            response = createResponse(responseWrapper);
        } catch (RI_ServiceCopilotAdapter.ServiceCopilotException e) {
            RI_ExceptionUtils.throwAuraHandledException('Service Copilot service error: ' + e.getMessage());
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error generating AI assistance: ' + e.getMessage());
        }
        return response;
    }

    /**
     * @description Logs user feedback for the Service Copilot
     * @param content The content of the feedback
     * @param feedbackType The feedback type (positive or negative)
     * @param recordId The record ID where the assistance was used
     */
    @AuraEnabled
    public static void logFeedback(Map<String, String> content, String feedbackType, String recordId) {
        try {
            // Create the feedback record
            String recordType = ((Id) recordId).getSobjectType().getDescribe().getName();

            Feedback__c feedbackRecord = new Feedback__c(
                Feature_Type__c = 'Service Copilot',
                User_Intent__c = content.get('intent'),
                Response_Content__c = content.get('response'),
                Feedback_Type__c = feedbackType,
                Record_ID__c = recordId,
                Record_Type__c = recordType,
                Additional_Comments__c = content.get('additionalComments')
            );

            // Insert the record
            if (Schema.sObjectType.Feedback__c.isCreateable()) {
                insert feedbackRecord;
            } else {
                RI_ExceptionUtils.throwAuraHandledException('You do not have permission to create Feedback records.');
            }
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error logging feedback: ' + e.getMessage());
        }
    }

    /**
     * @description Builds the payload for the Service Copilot service
     * @param userIntent The user's intent for the assistance
     * @param triggeredFrom The type of record where the copilot was triggered from
     * @param recordId The ID of the current record
     * @return RI_ServiceCopilotPayload The built payload
     */
    private static RI_ServiceCopilotPayload buildPayload(String userIntent, String triggeredFrom, String recordId) {
        RI_ServiceCopilotPayloadBuilder payloadBuilder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        return payloadBuilder.build();
    }

    /**
     * @description Sends the request to the Service Copilot service
     * @param payload The payload to send
     * @return RI_ServiceCopilotResponseWrapper The response from the service
     */
    private static RI_ServiceCopilotResponseWrapper sendRequest(RI_ServiceCopilotPayload payload) {
        return RI_ServiceCopilotAdapter.sendWebhook(payload);
    }

    /**
     * @description Creates the ServiceCopilotResponse from the service response
     * @param response The response from the Service Copilot service
     * @return ServiceCopilotResponse The formatted response for the UI
     */
    private static ServiceCopilotResponse createResponse(RI_ServiceCopilotResponseWrapper response) {
        ServiceCopilotResponse serviceCopilotResponse = null;
        if (isValidResponse(response)) {
            serviceCopilotResponse = new ServiceCopilotResponse(response.summary, response.next_best_action);
        } else {
            RI_ExceptionUtils.throwAuraHandledException('Invalid response from Service Copilot service.');
        }
        return serviceCopilotResponse;
    }

    /**
     * @description Validates the response from the Service Copilot service
     * @param response The response to validate
     * @return Boolean True if the response is valid
     */
    private static Boolean isValidResponse(RI_ServiceCopilotResponseWrapper response) {
        return response != null && response.isValid();
    }
}
