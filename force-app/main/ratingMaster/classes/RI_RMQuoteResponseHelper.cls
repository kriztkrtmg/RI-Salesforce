/**
 * Cloned from RI_QuoteResponseHelper for ratingMaster independence.
 * Persists one Quote_Response__c per carrier result (success or failure)
 * after Prism-next returns. Dedups by transactionId__c.
 */
public without sharing class RI_RMQuoteResponseHelper {

    public static void saveQuoteResponses(Id quoteRequestId) {
        try {
            Quote_Request__c qr = [
                SELECT Id, Policy__c, Rating_Response__c
                FROM Quote_Request__c
                WHERE Id = :quoteRequestId
            ];
            if (String.isBlank(qr.Rating_Response__c)) {
                return;
            }

            List<RI_RMPrismService.QuoteResultFlattenedResponse> results =
                (List<RI_RMPrismService.QuoteResultFlattenedResponse>) JSON.deserialize(
                    qr.Rating_Response__c,
                    List<RI_RMPrismService.QuoteResultFlattenedResponse>.class
                );

            List<String> transactionIds = new List<String>();
            for (RI_RMPrismService.QuoteResultFlattenedResponse r : results) {
                transactionIds.add(r.transactionId);
            }

            Integer existing = 0;
            List<AggregateResult> agg = [
                SELECT COUNT(Id) c
                FROM Quote_Response__c
                WHERE transactionId__c IN :transactionIds
            ];
            if (!agg.isEmpty()) {
                existing = (Integer) agg[0].get('c');
            }
            if (existing == results.size()) {
                return;
            }

            List<Quote_Response__c> toInsert = new List<Quote_Response__c>();
            for (RI_RMPrismService.QuoteResultFlattenedResponse r : results) {
                toInsert.add(new Quote_Response__c(
                    CarrierCode__c    = r.carrierCode,
                    Carrier_Name__c   = r.carrierName,
                    Failed_Reasons__c = r.statusText,
                    Policy_Id__c      = qr.Policy__c,
                    Success__c        = r.quoteResultStatus == 'Quoted',
                    transactionId__c  = r.transactionId,
                    Source__c         = 'Quoting Tool'
                ));
            }

            if (!toInsert.isEmpty()) {
                insert toInsert;
            }
        } catch (Exception e) {
            System.debug('RI_RMQuoteResponseHelper.saveQuoteResponses error for QR ' + quoteRequestId + ': ' + e.getMessage());
        }
    }
}
