@SuppressWarnings( 'PMD.CognitiveComplexity' )
public class QuestionCalloutService {
    
    public static QuestionApiResponse getFollowUpQuestions(
            Quote_Request__c quoteRequest, 
            List<QuestionWrapper> answeredQuestions
        ){
            //The payload for follow-up questions is the same as quote submission
        String requestPayload = new QuoteSubmissionPayloadGenerator()
                                            .setQuestions(answeredQuestions)
                                            .setQuoteRequest(quoteRequest)
                                            .build();
        return new QuestionApiResponse(
            QuestionCalloutServiceHelper.getFollowUpQuestions(
                quoteRequest.Line_of_Business_Type__c, 
                requestPayload
            )
        );
    }

    public static QuestionApiResponse getQuestionsByCategory(Quote_Request__c quoteRequest, String category){
        return new QuestionApiResponse(
            QuestionCalloutServiceHelper.getQuestionsByCategory(
                quoteRequest.Line_of_Business_Type__c, 
                category,
                buildJsonPayloadFromRequest(quoteRequest)
            )
        );
    }

    static String buildJsonPayloadFromRequest(Quote_Request__c quoteRequest){
        if(String.isNotBlank(quoteRequest.JSON_Payload__c)){
            //If we have already built the payload use it.
            return quoteRequest.JSON_Payload__c;
        }
        Map<String, Object> baselineNode = new Map<String, Object>();
        baselineNode.put('carriers', CalloutServicesUtil.buildCarrierNode(quoteRequest));
        baselineNode.put('address', CalloutServicesUtil.buildAddressNode(quoteRequest));
        return JSON.serialize(baselineNode);
    }
}