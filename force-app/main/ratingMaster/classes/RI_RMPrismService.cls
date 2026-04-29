/**
 * Service layer over RI_RMPrismCalloutHelper for prism-next.
 *
 * prism-next response envelope: { status, data, meta }. Each helper here unwraps `data`
 * and adapts the new shapes (overallStatus, carrierData[], producerInfo, policyTerm
 * object, etc.) to the existing internal DTO contract consumed by the LWC and
 * RI_RMQuoteResultHelper. That keeps the migration localized to this file + the
 * callout helper + the payload generator; downstream code reads the same DTO shapes
 * it always has.
 *
 * Status mapping (prism-next → internal):
 *   PROCESSING → PENDING          (polling continues)
 *   SUCCEEDED  → QUOTE_RECEIVED   ('Quoted')
 *   FAILED     → FAILED           ('Failed')
 *   TIMEOUT    → PENDING          (flattened to 'Timed Out' in the result path)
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

    static final Map<String, String> CARRIER_STATUS_MAP = new Map<String, String>{
        'PROCESSING' => QUOTE_PENDING,
        'SUCCEEDED' => QUOTE_RECEIVED,
        'FAILED' => QUOTE_FAILED,
        'TIMEOUT' => QUOTE_PENDING
    };

    /**
     * Submits quote to prism-next and returns the transaction ID for polling.
     */
    public static String submitQuote(Quote_Request__c quoteRequest) {
        String transactionId = '';
        try {
            String responseString = RI_RMPrismCalloutHelper.sendQuote(quoteRequest.JSON_Payload__c);
            QuoteSubmissionEnvelope envelope = (QuoteSubmissionEnvelope) JSON.deserialize(
                responseString,
                QuoteSubmissionEnvelope.class
            );
            if (envelope != null && envelope.data != null) {
                transactionId = envelope.data.transaction_id;
            }
        } catch (Exception ex) {
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
        }
        return transactionId;
    }

    /**
     * Gets full quote results and flattens for LWC display.
     */
    public static List<QuoteResultFlattenedResponse> getQuoteResult(Quote_Request__c quoteRequest) {
        List<QuoteResultFlattenedResponse> flattenedResponses = new List<QuoteResultFlattenedResponse>();
        String response = RI_RMPrismCalloutHelper.getQuoteResult(quoteRequest.Transaction_Id__c);
        QuoteResultEnvelope envelope = (QuoteResultEnvelope) JSON.deserialize(response, QuoteResultEnvelope.class);
        if (envelope == null || envelope.data == null || envelope.data.carrierData == null) {
            return flattenedResponses;
        }
        for (CarrierQuote carrier : envelope.data.carrierData) {
            flattenedResponses.add(new QuoteResultFlattenedResponse(envelope.data.transactionId, carrier));
        }
        return flattenedResponses;
    }

    /**
     * Gets lightweight status check per carrier (for polling). Flattens the prism-next
     * single-result envelope into one QuoteStatusResponse per carrier so the polling
     * loop stays unchanged.
     */
    public static List<QuoteStatusResponse> getQuoteStatusResults(Quote_Request__c quoteRequest) {
        List<QuoteStatusResponse> responses = new List<QuoteStatusResponse>();
        String response = RI_RMPrismCalloutHelper.getQuoteResultStatus(quoteRequest.Transaction_Id__c);
        QuoteStatusEnvelope envelope = (QuoteStatusEnvelope) JSON.deserialize(response, QuoteStatusEnvelope.class);
        if (envelope == null || envelope.data == null || envelope.data.carrierData == null) {
            return responses;
        }
        String txId = envelope.data.transactionId;
        for (CarrierStatus carrier : envelope.data.carrierData) {
            QuoteStatusResponse out = new QuoteStatusResponse();
            out.transactionId = txId;
            out.quoteResultStatus = mapCarrierStatus(carrier.status);
            CarrierData cd = new CarrierData();
            cd.carrierCode = carrier.carrierCode;
            cd.carrierName = carrier.carrierName;
            out.carrierData = cd;
            responses.add(out);
        }
        return responses;
    }

    private static String mapCarrierStatus(String prismNextStatus) {
        if (String.isBlank(prismNextStatus)) {
            return QUOTE_PENDING;
        }
        String mapped = CARRIER_STATUS_MAP.get(prismNextStatus.toUpperCase());
        return mapped != null ? mapped : prismNextStatus;
    }

    // ── prism-next response envelopes (private wire shapes) ──

    private class QuoteSubmissionEnvelope {
        public Integer status;
        public SubmissionData data;
    }

    private class SubmissionData {
        public String transaction_id;
    }

    private class QuoteStatusEnvelope {
        public Integer status;
        public StatusData data;
    }

    private class StatusData {
        public String transactionId;
        public String overallStatus;
        public List<CarrierStatus> carrierData;
    }

    private class CarrierStatus {
        public String carrierCode;
        public String carrierName;
        public String status;
    }

    private class QuoteResultEnvelope {
        public Integer status;
        public ResultData data;
    }

    private class ResultData {
        public String transactionId;
        public String overallStatus;
        public List<CarrierQuote> carrierData;
    }

    private class CarrierQuote {
        public String carrierCode;
        public String carrierName;
        public String status;
        public String statusText;
        public Double premium;
        public Double premiumTotal;
        public Boolean bindable;
        public String bridgeUrl;
        public PolicyTerm policyTerm;
        public List<PaymentPlanWire> paymentPlans;
        public List<CarrierErrorWire> errors;
        public String quotedAt;
    }

    private class PolicyTerm {
        public Integer months;
        public String effectiveDate;
        public String expirationDate;
    }

    private class PaymentPlanWire {
        public String planName;
        public Double totalAmount;
        public Double downPayment;
        public Double installmentPayment;
        public Integer numPayments;
        public List<Double> payAmounts;
    }

    private class CarrierErrorWire {
        public String stage;
        public String message;
    }

    // ── Public DTOs preserved for LWC + downstream callers ──

    public class QuoteStatusResponse {
        @AuraEnabled
        public String transactionId;
        @AuraEnabled
        public String quoteResultStatus;
        @AuraEnabled
        public CarrierData carrierData;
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
        @AuraEnabled
        public List<PaymentPlan> paymentPlans;

        public QuoteResultFlattenedResponse() {
        }

        public QuoteResultFlattenedResponse(String txId, CarrierQuote carrier) {
            this.transactionId = txId;
            this.amountPremium = carrier.premium;
            this.amountPremiumTotal = carrier.premiumTotal == null && carrier.premium != null
                ? carrier.premium
                : carrier.premiumTotal;
            this.bridgeURL = carrier.bridgeUrl;
            this.policyTerm = formatPolicyTerm(carrier.policyTerm);
            this.carrierName = carrier.carrierName;
            this.carrierCode = carrier.carrierCode;
            this.bindable = carrier.bindable == true;
            this.rawResponse = null;
            this.paymentPlans = mapPaymentPlans(carrier.paymentPlans);

            String internalStatus = mapCarrierStatus(carrier.status);
            this.quoteResultStatus = QUOTE_RESULT_TRANSLATED_FIELDS.containsKey(internalStatus)
                ? QUOTE_RESULT_TRANSLATED_FIELDS.get(internalStatus)
                : internalStatus;
            this.statusText = carrier.statusText != null ? carrier.statusText : firstErrorMessage(carrier.errors);
            this.quoteResultStatusIco = 'action:priority';

            if (internalStatus == QUOTE_FAILED) {
                this.quoteResultStatusIco = 'action:close';
            } else if (internalStatus == INVALID_DATA) {
                this.quoteResultStatusIco = 'action:close';
                if (this.statusText != null) {
                    if (this.statusText.contains('System.Exception:')) {
                        this.statusText = this.statusText.substringBetween('System.Exception:', ' --->');
                    } else if (this.statusText.contains('\n')) {
                        this.statusText = this.statusText.substringAfter('\n');
                    }
                }
            } else if (internalStatus == QUOTE_PENDING) {
                this.quoteResultStatusIco = 'action:close';
                this.statusText = 'Quote has timed out from Carrier.';
            } else if (internalStatus == INTERNAL_SERVER_ERROR) {
                this.quoteResultStatusIco = 'action:close';
                this.statusText = 'Internal Server Error.';
            } else if (internalStatus == UNKNOWN) {
                this.quoteResultStatusIco = 'action:close';
                this.statusText = 'Unknown Error Occurred.';
            } else if (internalStatus == QUOTE_RECEIVED) {
                this.quoteResultStatusIco = 'action:approval';
                this.statusText = '';
            }
        }

        private String formatPolicyTerm(PolicyTerm term) {
            if (term == null || term.months == null) {
                return null;
            }
            if (term.months == 6) {
                return '6 Months';
            }
            if (term.months == 12) {
                return '12 Months';
            }
            return term.months + ' Months';
        }

        private List<PaymentPlan> mapPaymentPlans(List<PaymentPlanWire> wirePlans) {
            List<PaymentPlan> out = new List<PaymentPlan>();
            if (wirePlans == null) {
                return out;
            }
            for (PaymentPlanWire pp : wirePlans) {
                PaymentPlan dto = new PaymentPlan();
                dto.description = pp.planName;
                dto.numPayments = pp.numPayments;
                dto.totalAmount = pp.totalAmount;
                dto.payAmount = pp.payAmounts;
                out.add(dto);
            }
            return out;
        }

        private String firstErrorMessage(List<CarrierErrorWire> errors) {
            if (errors == null || errors.isEmpty()) {
                return null;
            }
            return errors[0].message;
        }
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
