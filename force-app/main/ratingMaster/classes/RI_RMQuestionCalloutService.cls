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

    private static String buildJsonPayloadFromRequest(Quote_Request__c quoteRequest) {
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
            return JSON.serialize(payload);
        }
        Map<String, Object> baselineNode = new Map<String, Object>();
        baselineNode.put('carriers', RI_RMCalloutServicesUtil.buildCarrierNode(quoteRequest));
        baselineNode.put('address', RI_RMCalloutServicesUtil.buildAddressNode(quoteRequest));
        return JSON.serialize(baselineNode);
    }
}