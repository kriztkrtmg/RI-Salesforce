public without sharing class RI_QuoteResponseHelper {
    public static void saveQuoteResponseFromRnQ(Quote_Request__c quoteRequest) {
        try {
            List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse> quoteResultFlattenedResponses = getQuoteResultFlattenedResponses(
                quoteRequest
            );
            Id associatedPolicyId = [SELECT Id, Policy__c FROM Quote_Request__c WHERE Id = :quoteRequest.Id].Policy__c;

            List<String> transactionIds = new List<String>();
            for (
                RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse quoteResultFromRNQ : quoteResultFlattenedResponses
            ) {
                transactionIds.add(quoteResultFromRNQ.transactionId);
            }

            List<AggregateResult> result = [
                SELECT count(id)
                FROM Quote_Response__c
                WHERE transactionId__c IN :transactionIds
            ];
            Integer recordCountForTransactionIds = 0;
            if (!result.isEmpty()) {
                recordCountForTransactionIds = (Integer) result[0].get('expr0');
            }

            boolean recordDoesnotExistForTransactionIds =
                recordCountForTransactionIds != quoteResultFlattenedResponses.size();

            if (recordDoesnotExistForTransactionIds) {
                List<Quote_Response__c> quoteResponsesToStore = new List<Quote_Response__c>();

                for (
                    RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse quoteResultFromRNQ : quoteResultFlattenedResponses
                ) {
                    Quote_Response__c quoteResponse = new Quote_Response__c(
                        CarrierCode__c = quoteResultFromRNQ.carrierCode,
                        Carrier_Name__c = quoteResultFromRNQ.carrierName,
                        Failed_Reasons__c = quoteResultFromRNQ.statusText,
                        Policy_Id__c = associatedPolicyId,
                        Success__c = determineSuccess(quoteResultFromRNQ),
                        transactionId__c = quoteResultFromRNQ.transactionId
                    );
                    quoteResponsesToStore.add(quoteResponse);
                }
                insert quoteResponsesToStore;
            }
        } catch (Exception e) {
            Logger.error(
                'Error Occurred during storing Quote_Response__c for policy Id = ' + quoteRequest.Policy__r.id
            );
            Logger.error('Exception message is ' + e.getMessage());
        }
    }

    public static boolean determineSuccess(
        RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse quoteResultFromRNQ
    ) {
        return quoteResultFromRNQ.amountPremium > 0 || quoteResultFromRNQ.amountPremiumTotal > 0;
    }

    public static List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse> getQuoteResultFlattenedResponses(
        Quote_Request__c quoteRequest
    ) {
        return (List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse>) JSON.deserialize(
            quoteRequest.Rating_Response__c,
            List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse>.class
        );
    }
}
