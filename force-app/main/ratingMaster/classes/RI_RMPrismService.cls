/**
 * Cloned from RI_QuoteSubmissionCalloutService for ratingMaster independence.
 * Business logic for Prism quote submission, status polling, and result parsing.
 * Contains all DTOs for Prism API responses.
 */
@SuppressWarnings('PMD.ExcessivePublicCount, PMD.NcssConstructorCount')
public class RI_RMPrismService {
    static final String QUOTE_RECEIVED = 'QUOTE_RECEIVED';
    static final String INVALID_DATA = 'INVALID_DATA';
    static final String QUOTE_FAILED = 'FAILED';
    static final String INTERNAL_SERVER_ERROR = 'INTERNAL_SERVER_ERROR';
    static final String QUOTE_PENDING = 'PENDING';
    static final String UNKNOWN = 'UNKNOWN';
    static final String INELIGIBLE = 'INELIGIBLE';

    static final Map<String, String> QUOTE_RESULT_TRANSLATED_FIELDS = new Map<String, String>{
        QUOTE_FAILED => 'Failed',
        QUOTE_RECEIVED => 'Quoted',
        INVALID_DATA => 'Invalid Data',
        QUOTE_PENDING => 'Timed Out',
        INTERNAL_SERVER_ERROR => 'Internal Server Error',
        UNKNOWN => 'Failed',
        'SIX_MONTHS' => '6 Months',
        'TWELVE_MONTHS' => '12 Months',
        INELIGIBLE => 'Ineligible'
    };

    /**
     * Submits quote to Prism and returns the transaction ID for polling.
     */
    public static String submitQuote(Quote_Request__c quoteRequest) {
        String response = '';
        try {
            String responseString = RI_RMPrismCalloutHelper.sendQuote(
                quoteRequest.Line_of_Business_Type__c.toLowerCase(),
                quoteRequest.JSON_Payload__c
            );
            QuoteTransactionResponse responseWrapper = (QuoteTransactionResponse) JSON.deserialize(
                responseString,
                QuoteTransactionResponse.class
            );
            response = responseWrapper.ratingTransactionId;
        } catch (Exception ex) {
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
        }
        return response;
    }

    /**
     * Gets full quote results and flattens for LWC display.
     */
    public static List<QuoteResultFlattenedResponse> getQuoteResult(Quote_Request__c quoteRequest) {
        List<QuoteResultFlattenedResponse> flattenedResponses = new List<QuoteResultFlattenedResponse>();
        String response = RI_RMPrismCalloutHelper.getQuoteResult(quoteRequest.Transaction_Id__c);
        List<QuoteResultResponse> quoteResults = (List<QuoteResultResponse>) JSON.deserialize(
            response,
            List<QuoteResultResponse>.class
        );
        for (QuoteResultResponse resultResponse : quoteResults) {
            flattenedResponses.add(new QuoteResultFlattenedResponse(resultResponse));
        }
        return flattenedResponses;
    }

    /**
     * Gets lightweight status check per carrier (for polling).
     */
    public static List<QuoteStatusResponse> getQuoteStatusResults(Quote_Request__c quoteRequest) {
        String response = RI_RMPrismCalloutHelper.getQuoteResultStatus(quoteRequest.Transaction_Id__c);
        return (List<QuoteStatusResponse>) JSON.deserialize(response, List<QuoteStatusResponse>.class);
    }

    // ── DTOs ──

    public class QuoteTransactionResponse {
        public String status;
        public String ratingTransactionId;
    }

    public class QuoteStatusResponse {
        @AuraEnabled
        public String transactionId;
        @AuraEnabled
        public String quoteResultStatus;
        @AuraEnabled
        public CarrierData carrierData;
    }

    public class QuoteResultResponse {
        @AuraEnabled
        public String transactionId;
        @AuraEnabled
        public Double amountPremium;
        @AuraEnabled
        public Double amountPremiumTotal;
        @AuraEnabled
        public String bridgeURL;
        @AuraEnabled
        public String policyTerm;
        @AuraEnabled
        public List<CarrierErrors> quoteResponseCarrierErrors;
        @AuraEnabled
        public CarrierData carrierData;
        @AuraEnabled
        public Boolean bindable;
        @AuraEnabled
        public String rawResponse;
        @AuraEnabled
        public String quoteResultStatus;
        @AuraEnabled
        public String statusText;
        @AuraEnabled
        public List<PaymentPlan> paymentPlans;
    }

    public class QuoteResultFlattenedResponse {
        @AuraEnabled
        public String transactionId;
        @AuraEnabled
        public Double amountPremium;
        @AuraEnabled
        public Double amountPremiumTotal;
        @AuraEnabled
        public String bridgeURL;
        @AuraEnabled
        public String policyTerm;
        @AuraEnabled
        public String carrierName;
        @AuraEnabled
        public String carrierCode;
        @AuraEnabled
        public String carrierId;
        @AuraEnabled
        public Boolean bindable;
        @AuraEnabled
        public String rawResponse;
        @AuraEnabled
        public String quoteResultStatus;
        @AuraEnabled
        public String statusText;
        @AuraEnabled
        public String quoteResultStatusIco;

        public QuoteResultFlattenedResponse(QuoteResultResponse response) {
            this.transactionId = response.transactionId;
            this.amountPremium = response.amountPremium;
            // Clearcover only returns amountPremium on success
            this.amountPremiumTotal = response.amountPremiumTotal == null &&
                response.amountPremium != null
                ? response.amountPremium
                : response.amountPremiumTotal;
            this.bridgeURL = response.bridgeURL;
            this.policyTerm = QUOTE_RESULT_TRANSLATED_FIELDS.containsKey(response.policyTerm)
                ? QUOTE_RESULT_TRANSLATED_FIELDS.get(response.policyTerm)
                : response.policyTerm;
            this.carrierId = response.carrierData?.carrierId;
            this.carrierName = response.carrierData?.carrierName;
            this.carrierCode = response.carrierData?.carrierCode;
            this.bindable = response.bindable;
            this.rawResponse = response.rawResponse;
            this.quoteResultStatusIco = 'action:priority';
            this.statusText = response.statusText;
            this.quoteResultStatus = QUOTE_RESULT_TRANSLATED_FIELDS.containsKey(response.quoteResultStatus)
                ? QUOTE_RESULT_TRANSLATED_FIELDS.get(response.quoteResultStatus)
                : response.quoteResultStatus;

            if (response.quoteResultStatus == QUOTE_FAILED) {
                this.quoteResultStatusIco = 'action:close';
            } else if (response.quoteResultStatus == INVALID_DATA) {
                this.quoteResultStatusIco = 'action:close';
                if (response.statusText != null) {
                    if (response.statusText.contains('System.Exception:')) {
                        this.statusText = response.statusText.substringBetween('System.Exception:', ' --->');
                    } else if (response.statusText.contains('\n')) {
                        this.statusText = response.statusText.substringAfter('\n');
                    }
                }
            } else if (response.quoteResultStatus == QUOTE_PENDING) {
                this.quoteResultStatusIco = 'action:close';
                this.statusText = 'Quote has timed out from Carrier.';
            } else if (response.quoteResultStatus == INTERNAL_SERVER_ERROR) {
                this.quoteResultStatusIco = 'action:close';
                this.statusText = 'Internal Server Error.';
            } else if (response.quoteResultStatus == UNKNOWN) {
                this.quoteResultStatusIco = 'action:close';
                this.statusText = 'Unknown Error Occurred.';
            } else if (response.quoteResultStatus == QUOTE_RECEIVED) {
                this.quoteResultStatusIco = 'action:approval';
                this.statusText = '';
            }
        }
    }

    public class CarrierErrors {
        @AuraEnabled
        public String errorCode;
        @AuraEnabled
        public String errorDescription;
        @AuraEnabled
        public String errorDump;
    }

    public class CarrierData {
        @AuraEnabled
        public String carrierName;
        @AuraEnabled
        public String carrierCode;
        @AuraEnabled
        public String carrierId;
    }

    public class PaymentPlan {
        @AuraEnabled
        public String description;
        @AuraEnabled
        public String paymentTyp;
        @AuraEnabled
        public Double numPayments;
        @AuraEnabled
        public Double totalAmount;
        @AuraEnabled
        public List<Double> payAmount;
    }
}
