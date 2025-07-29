/**
 * @description Apex class for generating AI content for email.
 */
public with sharing class RI_AIEmailComposer {
    /**
     * @description Response object for AI content generation.
     */
    public class AIContentResponse {
        /**
         * @description The AI composed email content.
         */
        @AuraEnabled
        public String aiContent { get; set; }

        /**
         * @description The AI composed email subject.
         */
        @AuraEnabled
        public String subject { get; set; }

        /**
         * @description Constructor for AIContentResponse.
         * @param aiContent The AI content.
         * @param subject The subject of the email.
         */
        public AIContentResponse(String aiContent, String subject) {
            this.aiContent = aiContent;
            this.subject = subject;
        }
    }

    /**
     * @description Generates AI content for email based on user intent and policy information
     * @param userIntent The user's intent for the email (mandatory)
     * @param policyId The ID of the policy to generate content for
     * @param currentEmailDraft Current email draft content (optional)
     * @return AIContentResponse The generated AI content and subject
     */
    @AuraEnabled
    public static AIContentResponse generateAIContent(String userIntent, String policyId, String currentEmailDraft) {
        AIContentResponse aiContentResponse = null;
        try {
            RI_AIEmailComposerPayload payload = buildPayload(userIntent, policyId, currentEmailDraft);
            RI_AIEmailComposerResponseWrapper response = sendRequest(payload);
            aiContentResponse = createResponse(response);
        } catch (RI_AIEmailComposerAdapter.AIEmailComposerException e) {
            RI_ExceptionUtils.throwAuraHandledException('AI Email Composer service error: ' + e.getMessage());
        } catch (RI_AIEmailComposerResponseWrapper.AIEmailComposerParseException e) {
            RI_ExceptionUtils.throwAuraHandledException('Error parsing AI Email Composer response: ' + e.getMessage());
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error generating AI content: ' + e.getMessage());
        }
        return aiContentResponse;
    }

    /**
     * @description Builds the payload for the AI Email Composer service
     * @param userIntent The user's intent for the email
     * @param policyId The ID of the policy to generate content for
     * @param currentEmailDraft Current email draft content
     * @return RI_AIEmailComposerPayload The built payload
     */
    private static RI_AIEmailComposerPayload buildPayload(
        String userIntent,
        String policyId,
        String currentEmailDraft
    ) {
        RI_AIEmailComposerPayloadBuilder payloadBuilder = new RI_AIEmailComposerPayloadBuilder(
            userIntent,
            policyId,
            currentEmailDraft
        );
        return payloadBuilder.build();
    }

    /**
     * @description Sends the request to the AI Email Composer service
     * @param payload The payload to send
     * @return RI_AIEmailComposerResponseWrapper The response from the service
     */
    private static RI_AIEmailComposerResponseWrapper sendRequest(RI_AIEmailComposerPayload payload) {
        return RI_AIEmailComposerAdapter.sendWebhook(payload);
    }

    /**
     * @description Creates the AIContentResponse from the service response
     * @param response The response from the AI Email Composer service
     * @return AIContentResponse The formatted response for the UI
     */
    private static AIContentResponse createResponse(RI_AIEmailComposerResponseWrapper response) {
        AIContentResponse aiContentResponse = null;
        if (isValidResponse(response)) {
            aiContentResponse = new AIContentResponse(response.body, response.subject);
        } else {
            RI_ExceptionUtils.throwAuraHandledException(
                'Invalid response from AI Email Composer service: ' + getResponseErrorMessage(response)
            );
        }
        return aiContentResponse;
    }

    /**
     * @description Validates the response from the AI Email Composer service
     * @param response The response to validate
     * @return Boolean True if the response is valid
     */
    private static Boolean isValidResponse(RI_AIEmailComposerResponseWrapper response) {
        return response != null && response.isValid();
    }

    /**
     * @description Gets the error message from the response
     * @param response The response to extract the error message from
     * @return String The error message
     */
    private static String getResponseErrorMessage(RI_AIEmailComposerResponseWrapper response) {
        if (response == null) {
            return 'No response received';
        }
        if (!response.isValid()) {
            return 'Response missing required fields (subject or body)';
        }
        return 'Unknown error';
    }
}
