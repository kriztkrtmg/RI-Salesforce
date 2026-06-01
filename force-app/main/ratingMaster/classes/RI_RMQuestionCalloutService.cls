/**
 * Cloned from RI_QuestionCalloutService for ratingMaster independence.
 * Orchestrates Phoenix question API calls using RI_RMPayloadGenerator for follow-ups.
 * THIS IS WHERE THE FOLLOW-UP BUG IS FIXED — uses PayloadGenerator for deep merge.
 */
public class RI_RMQuestionCalloutService {
    public static RI_RMQuestionApiResponse getFollowUpQuestions(
        Quote_Request__c quoteRequest,
        List<RI_RMQuestionWrapper> answeredQuestions
    ) {
        // The payload for follow-up questions uses PayloadGenerator to deep-merge
        // the triggering question's answer with the stored JSON_Payload__c
        String requestPayload = new RI_RMPayloadGenerator()
            .setQuestions(answeredQuestions)
            .setQuoteRequest(quoteRequest)
            .build();
        requestPayload = ensureFloodDwellLocationIfNeeded(requestPayload, quoteRequest);
        return new RI_RMQuestionApiResponse(
            RI_RMQuestionCalloutHelper.getFollowUpQuestions(quoteRequest.Line_of_Business_Type__c, requestPayload)
        );
    }

    public static RI_RMQuestionApiResponse getQuestionsByCategory(Quote_Request__c quoteRequest, String category) {
        return new RI_RMQuestionApiResponse(
            RI_RMQuestionCalloutHelper.getQuestionsByCategory(
                quoteRequest.Line_of_Business_Type__c,
                category,
                buildJsonPayloadFromRequest(quoteRequest)
            )
        );
    }

    /**
     * Posts the user's latest answers to Phoenix `/validations`. Phoenix evaluates the
     * `validationCondition` rules attached to each question and returns one element per
     * failed answer; empty array = all valid. Builds the body via PayloadGenerator with
     * setUseExistingPolicyData(true) so prior answers carried in JSON_Payload__c are merged
     * with the new ones, then strips agentCredential per the /validations contract.
     */
    public static List<RI_RMValidationFailedMessage> validateAnswers(
        Quote_Request__c quoteRequest,
        List<RI_RMQuestionWrapper> answeredQuestions
    ) {
        String payloadJson = new RI_RMPayloadGenerator()
            .setQuestions(answeredQuestions)
            .setQuoteRequest(quoteRequest)
            .setUseExistingPolicyData(true)
            .build();

        Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(payloadJson);
        payload.remove('_formEntryData');
        payload.remove('_floodCarrierCodes');
        RI_RMPayloadBuilderHelper.stripAgentCredentials(payload);
        if ('FLOOD'.equalsIgnoreCase(quoteRequest.Line_of_Business_Type__c)) {
            RI_RMPayloadBuilderHelper.ensureFloodDwellLocationAddress(payload);
        }

        String response = RI_RMQuestionCalloutHelper.validateAnswers(
            quoteRequest.Line_of_Business_Type__c,
            JSON.serialize(payload)
        );

        if (String.isBlank(response) || response.trim() == '[]') {
            return new List<RI_RMValidationFailedMessage>();
        }
        try {
            return (List<RI_RMValidationFailedMessage>) JSON.deserialize(
                response,
                List<RI_RMValidationFailedMessage>.class
            );
        } catch (Exception e) {
            Logger.error('Failed to deserialize /validations response: ' + e.getMessage(), e);
            Logger.saveLog();
            return new List<RI_RMValidationFailedMessage>();
        }
    }

    private static String ensureFloodDwellLocationIfNeeded(String payloadJson, Quote_Request__c quoteRequest) {
        if (String.isBlank(payloadJson) || !'FLOOD'.equalsIgnoreCase(quoteRequest.Line_of_Business_Type__c)) {
            return payloadJson;
        }
        try {
            Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(payloadJson);
            RI_RMPayloadBuilderHelper.ensureFloodDwellLocationAddress(payload);
            return JSON.serialize(payload);
        } catch (Exception e) {
            return payloadJson;
        }
    }

    private static String buildJsonPayloadFromRequest(Quote_Request__c quoteRequest) {
        Boolean isFlood = 'FLOOD'.equalsIgnoreCase(quoteRequest.Line_of_Business_Type__c);
        if (String.isNotBlank(quoteRequest.JSON_Payload__c)) {
            // Strip internal metadata keys before sending to Phoenix
            Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(quoteRequest.JSON_Payload__c);
            payload.remove('_formEntryData');
            payload.remove('_floodCarrierCodes');
            // Unwrap prism-next shape (LOB-nested policyData, root statusOfTransaction)
            // back to flat policyData so Phoenix accepts the body. Deep-merges with any
            // newer flat policyData written by saveAnswers since the last submit.
            RI_RMPayloadBuilderHelper.unwrapPrismNextShape(payload, quoteRequest.Line_of_Business_Type__c);
            // Repair legacy payloads where multi-select fields are VALUE_STRING.
            RI_RMPayloadBuilderHelper.normalizeKnownMultiSelectPaths(payload);
            // Always rebuild the carriers node with fresh fullQuote flags from the QR.
            // The initial payload created by startQuoting and by updateQuoteRequestCarriers
            // didn't include `fullQuote` per carrier, which makes Phoenix return a reduced
            // question set on the first visit to each header.
            payload.put('carriers', RI_RMCalloutServicesUtil.buildCarrierNode(quoteRequest));
            if (isFlood) {
                RI_RMPayloadBuilderHelper.ensureFloodDwellLocationAddress(payload);
            }
            return JSON.serialize(payload);
        }
        Map<String, Object> baselineNode = new Map<String, Object>();
        baselineNode.put('carriers', RI_RMCalloutServicesUtil.buildCarrierNode(quoteRequest));
        baselineNode.put('address', RI_RMCalloutServicesUtil.buildAddressNode(quoteRequest));
        if (isFlood) {
            RI_RMPayloadBuilderHelper.ensureFloodDwellLocationAddress(baselineNode);
        }
        return JSON.serialize(baselineNode);
    }
}
