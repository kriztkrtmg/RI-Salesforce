@SuppressWarnings( 'PMD.CognitiveComplexity' )
public class RI_QuestionCalloutService {
    
    public static RI_QuestionApiResponse getFollowUpQuestions(
            Quote_Request__c quoteRequest, 
            List<RI_QuestionWrapper> answeredQuestions
        ){
            //The payload for follow-up questions is the same as quote submission
        String requestPayload = new RI_QuoteSubmissionPayloadGenerator()
                                            .setQuestions(answeredQuestions)
                                            .setQuoteRequest(quoteRequest)
                                            .build();
        return new RI_QuestionApiResponse(
            RI_QuestionCalloutServiceHelper.getFollowUpQuestions(
                quoteRequest.Line_of_Business_Type__c, 
                requestPayload
            )
        );
    }

    public static RI_QuestionApiResponse getQuestionsByCategory(Quote_Request__c quoteRequest, String category){
        return new RI_QuestionApiResponse(
            RI_QuestionCalloutServiceHelper.getQuestionsByCategory(
                quoteRequest.Line_of_Business_Type__c, 
                category,
                buildJsonPayloadFromRequest(quoteRequest)
            )
        );
    }

    public static List<RI_ValidationFailedMessage> validateAnswers(Quote_Request__c quoteRequest, String category){

        Object validationResponse = RI_QuestionCalloutServiceHelper.validateAnswers(
            quoteRequest.Line_of_Business_Type__c, 
            category,
            buildJsonPayloadFromRequest(quoteRequest));
        try{
            return (List<RI_ValidationFailedMessage>) JSON.deserialize(
                                        (String) validationResponse, 
                                        List<RI_ValidationFailedMessage>.class
                                    );
        }catch(Exception e){
            System.debug('Exception Occurred during validating Answer'+ e.getMessage());
            return null;
        }
        
    }

    static String buildJsonPayloadFromRequest(Quote_Request__c quoteRequest){
        if(String.isNotBlank(quoteRequest.JSON_Payload__c)){
            //If we have already built the payload use it.
            return quoteRequest.JSON_Payload__c;
        }
        Map<String, Object> baselineNode = new Map<String, Object>();
        baselineNode.put('carriers', RI_CalloutServicesUtil.buildCarrierNode(quoteRequest));
        baselineNode.put('address', RI_CalloutServicesUtil.buildAddressNode(quoteRequest));
        return JSON.serialize(baselineNode);
    }
}