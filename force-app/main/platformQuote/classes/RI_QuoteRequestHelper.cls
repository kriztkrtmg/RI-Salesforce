@SuppressWarnings( 'PMD.NcssMethodCount, PMD.AvoidDeeplyNestedIfStmts, PMD.EmptyStatementBlock, PMD.CognitiveComplexity, PMD.ExcessivePublicCount, PMD.ExcessiveParameterList' )
public without sharing class RI_QuoteRequestHelper {

    @AuraEnabled
    public static void saveQuoteRequestStep(Id quoteRequestId, String step) {
        if (String.isNotBlank(quoteRequestId) && String.isNotBlank(step)) {
            update new Quote_Request__c(Id = quoteRequestId, Last_Stage__c = step);
        }
    }

    @AuraEnabled
    public static void clearActiveAsset(Id quoteRequestId) {
        update new Quote_Request__c(Id = quoteRequestId, Current_Asset__c = '');
    }

    @Future
    public static void updateQuoteRequestWithPropertyId(Id quoteRequestId, String propertyId) {
        update new Quote_Request__c(Id = quoteRequestId, Property__c = propertyId);
    }

    @Future
    public static void updateQuoteRequest(Id quoteRequestId, String jsonPayload, String transactionId, String quoteReqResponse, String status) {
        Quote_Request__c quoteRequest = new Quote_Request__c(Id = quoteRequestId);
        if (String.isNotBlank(jsonPayload)) {
            quoteRequest.JSON_Payload__c = jsonPayload;
        }
        if (String.isNotBlank(transactionId)) {
            quoteRequest.Transaction_Id__c = transactionId;
        }
        if (String.isNotBlank(quoteReqResponse)) {
            quoteRequest.Rating_Response__c = quoteReqResponse;

            List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse> quoteResultFlattenedResponses = getQuoteResultFlattenedResponses(quoteRequest);
            RI_QuoteResponseHelper.saveQuoteResponseFromRnQ(quoteResultFlattenedResponses, quoteRequest.Policy__c);
        }
        if (String.isNotBlank(status)) {
            quoteRequest.Status__c = status;
        }
        update quoteRequest;
    }


    public static List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse> getQuoteResultFlattenedResponses(Quote_Request__c quoteRequest) {
        // Deserialize the JSON string into a List<Object>
        List<Object> deserializedObjects = (List<Object>) JSON.deserialize(
                quoteRequest.Rating_Response__c,
                List<Object>.class
        );

// Create a new list to hold QuoteResultFlattenedResponse objects
        List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse> quoteResultFlattenedResponses = new List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse>();

// Iterate over each deserialized object and cast it to QuoteResultFlattenedResponse
        for (Object obj : deserializedObjects) {
            RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse response = (RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse) obj;
            quoteResultFlattenedResponses.add(response);
        }
        return quoteResultFlattenedResponses;
    }

}