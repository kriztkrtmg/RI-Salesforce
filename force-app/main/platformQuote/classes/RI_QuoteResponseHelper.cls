public without sharing class RI_QuoteResponseHelper {

    public static void saveQuoteResponseFromRnQ(List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse> quoteResultFlattenedResponses, Id policyId) {
        try{
        List<Quote_Response__c> quoteResponsesToStore = new List<Quote_Response__c>();
        for (RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse quoteResultFromRNQ : quoteResultFlattenedResponses) {
            Quote_Response__c quoteResponse = new Quote_Response__c(
                    CarrierCode__c = quoteResultFromRNQ.carrierCode,
                    Carrier_Name__c = quoteResultFromRNQ.carrierName,
                    Failed_Reasons__c = quoteResultFromRNQ.statusText,
                    Policy_Id__c = policyId,
                    Success__c = determineSuccess(quoteResultFromRNQ)
            );
            quoteResponsesToStore.add(quoteResponse);
        }
        insert quoteResponsesToStore;
        }catch(Exception e){
            System.debug('Error Occurred during storing Quote_Response__c for policy Id = ' + policyId);
            System.debug('Exception is '+ e.getMessage());
        }

    }

    public static boolean determineSuccess(RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse quoteResultFromRNQ) {
        return quoteResultFromRNQ.amountPremium > 0 || quoteResultFromRNQ.amountPremiumTotal > 0;
    }

}