/**
 * Cloned from RI_QuoteRequestHelper + RI_QuoteResponseHelper for ratingMaster independence.
 * Handles Quote_Request__c updates and Proposed_Carrier__c creation after Prism results.
 */
public without sharing class RI_RMQuoteResultHelper {
    /**
     * Updates Quote_Request__c after submission with transaction ID and payload.
     * Uses @Future to avoid "uncommitted work pending" callout errors.
     */
    @Future
    public static void updateQuoteRequestAfterSubmit(Id quoteRequestId, String jsonPayload, String transactionId) {
        Quote_Request__c qr = new Quote_Request__c(Id = quoteRequestId);
        if (String.isNotBlank(jsonPayload)) {
            qr.JSON_Payload__c = jsonPayload;
        }
        if (String.isNotBlank(transactionId)) {
            qr.Transaction_Id__c = transactionId;
        }
        qr.Status__c = 'Quote Submitted';
        update qr;
    }

    /**
     * Flood-specific persister. Mirrors updateQuoteRequestAfterSubmit but also stamps
     * Carrier_Codes__c and Quick_Quote__c (from the paired Home QR) on the Flood record.
     */
    @Future
    public static void updateFloodQuoteRequestAfterSubmit(
        Id quoteRequestId,
        String jsonPayload,
        String transactionId,
        String carrierCodes,
        Boolean quickQuote
    ) {
        Quote_Request__c qr = new Quote_Request__c(Id = quoteRequestId);
        if (String.isNotBlank(jsonPayload)) {
            qr.JSON_Payload__c = jsonPayload;
        }
        if (String.isNotBlank(transactionId)) {
            qr.Transaction_Id__c = transactionId;
        }
        if (carrierCodes != null) {
            qr.Carrier_Codes__c = carrierCodes;
        }
        if (quickQuote != null) {
            qr.Quick_Quote__c = quickQuote;
        }
        qr.Status__c = 'Quote Submitted';
        update qr;
    }

    /**
     * Updates Quote_Request__c with rating response after all carriers finish.
     * Uses @Future to avoid mixed DML/callout issues.
     */
    @Future
    public static void updateQuoteRequestWithResults(Id quoteRequestId, String ratingResponse) {
        Quote_Request__c qr = new Quote_Request__c(Id = quoteRequestId);
        if (String.isNotBlank(ratingResponse)) {
            qr.Rating_Response__c = ratingResponse;
            qr.Quote_Finished_Date__c = Datetime.now();
        }
        qr.Status__c = 'Quote Results Received';
        update qr;

        RI_RMQuoteResponseHelper.saveQuoteResponses(quoteRequestId);
    }

    /**
     * Creates Proposed_Carrier__c records from quote results.
     * Maps carrier codes to Account IDs via Carrier_Attribute__c.
     */
    public static void createProposedCarriers(Id quoteRequestId, List<String> selectedCarrierCodes) {
        Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
        if (qr == null || String.isBlank(qr.Rating_Response__c)) {
            return;
        }

        // Deserialize stored results
        List<RI_RMPrismService.QuoteResultFlattenedResponse> allResults = (List<RI_RMPrismService.QuoteResultFlattenedResponse>) JSON.deserialize(
            qr.Rating_Response__c,
            List<RI_RMPrismService.QuoteResultFlattenedResponse>.class
        );

        // Build carrier code → Account ID map
        Set<String> carrierCodeSet = new Set<String>(selectedCarrierCodes);
        Map<String, Id> carrierAccountMap = RI_RatingMasterSelector.queryCarrierAttributesByCode(
            carrierCodeSet,
            qr.Quoting_State__c,
            qr.Line_of_Business_Type__c
        );

        // Create Proposed_Carrier__c for each selected carrier
        List<Proposed_Carrier__c> toInsert = new List<Proposed_Carrier__c>();
        for (RI_RMPrismService.QuoteResultFlattenedResponse result : allResults) {
            if (carrierCodeSet.contains(result.carrierCode)) {
                Proposed_Carrier__c pc = new Proposed_Carrier__c();
                pc.Quote_Request__c = qr.Id;
                pc.Policy__c = qr.Policy__c;
                pc.Quoting_Carrier_Code__c = result.carrierCode;
                pc.Premium__c = result.amountPremiumTotal;
                // Normalize "12 Months" → "12" so the LWC's "/ {term} mo." template
                // doesn't end up as "/ 12 Months mo." on the saved Manual row.
                pc.Policy_Term__c = normalizePolicyTerm(result.policyTerm);
                pc.Source__c = 'Quoting Tool';
                pc.Status__c = 'Received from Carrier';
                // Persist the carrier logo + bridge link straight from the Prism result so
                // the saved quote re-renders under its issuing carrier (logo + Bridge button)
                // on revisit, without depending on the Carrier Account lookup or a live call.
                pc.Carrier_Logo_URL__c = result.carrierLogoUrl;
                pc.Bridge_URL__c = result.bridgeURL;
                if (carrierAccountMap.containsKey(result.carrierCode)) {
                    pc.Carrier_Name__c = carrierAccountMap.get(result.carrierCode);
                }
                toInsert.add(pc);
            }
        }

        if (!toInsert.isEmpty()) {
            insert toInsert;
        }
    }

    private static String normalizePolicyTerm(String raw) {
        if (String.isBlank(raw)) {
            return raw;
        }
        String digits = raw.replaceAll('[^0-9]', '');
        return String.isBlank(digits) ? raw : digits;
    }
}
