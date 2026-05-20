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

    public class PrismNextException extends Exception {
    }

    /**
     * Submits quote to prism-next and returns the transaction ID for polling.
     * On non-2xx, parses the prism-next RFC 7807 error envelope and throws a
     * PrismNextException with a readable message so the LWC can show what failed.
     */
    public static String submitQuote(Quote_Request__c quoteRequest) {
        try {
            String responseString = RI_RMPrismCalloutHelper.sendQuote(quoteRequest.JSON_Payload__c);
            QuoteSubmissionEnvelope envelope = (QuoteSubmissionEnvelope) JSON.deserialize(
                responseString,
                QuoteSubmissionEnvelope.class
            );
            if (envelope == null || envelope.data == null || String.isBlank(envelope.data.transaction_id)) {
                throw new PrismNextException('prism-next returned no transaction_id: ' + responseString);
            }
            return envelope.data.transaction_id;
        } catch (Exception ex) {
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
            throw new PrismNextException(formatPrismNextError(ex.getMessage()));
        }
    }

    /**
     * Extracts the JSON body from RI_HttpCalloutUtility's exception message
     * ("...With Response: {...}") and reduces it to a short, actionable string.
     * Falls back to the raw message when the body is missing or unparseable.
     */
    private static String formatPrismNextError(String exMessage) {
        if (String.isBlank(exMessage)) {
            return 'Quote submission failed.';
        }
        Integer markerIdx = exMessage.indexOf('With Response:');
        if (markerIdx < 0) {
            return exMessage;
        }
        String body = exMessage.substring(markerIdx + 'With Response:'.length()).trim();
        try {
            ErrorEnvelope err = (ErrorEnvelope) JSON.deserialize(body, ErrorEnvelope.class);
            if (err == null) {
                return exMessage;
            }
            String summary = String.isNotBlank(err.detail) ? err.detail : err.title;
            if (String.isBlank(summary)) {
                summary = 'prism-next returned ' + err.status;
            }
            if (err.errors != null && !err.errors.isEmpty()) {
                List<String> details = new List<String>();
                for (ErrorEntry entry : err.errors) {
                    String prefix = String.isNotBlank(entry.field) ? entry.field + ': ' : '';
                    details.add(prefix + (entry.message != null ? entry.message : ''));
                }
                summary += ' — ' + String.join(details, '; ');
            }
            return summary;
        } catch (Exception parseEx) {
            return exMessage;
        }
    }

    private class ErrorEnvelope {
        public String type;
        public String title;
        public Integer status;
        public String detail;
        public String code;
        public String trace_id;
        public List<ErrorEntry> errors;
    }

    private class ErrorEntry {
        public String field;
        public String code;
        public String message;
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
        backfillCarrierNamesFromPhoenix(flattenedResponses, quoteRequest);
        return flattenedResponses;
    }

    /**
     * prism-next omits carrierName on some failure modes (e.g. credential decrypt
     * errors return only carrierCode), which leaves the Quotes table row blank.
     * The Quotes table must show the same carrier name source for both success
     * and failure rows — Phoenix is authoritative for display names (prism-next's
     * own carrierName originates there), so resolve blanks via the Phoenix
     * carriers endpoint rather than Carrier_Attribute__c → Account.Name.
     */
    private static void backfillCarrierNamesFromPhoenix(
        List<QuoteResultFlattenedResponse> responses,
        Quote_Request__c quoteRequest
    ) {
        Set<String> codesToResolve = new Set<String>();
        for (QuoteResultFlattenedResponse r : responses) {
            if (String.isNotBlank(r.carrierCode) &&
                    (String.isBlank(r.carrierName) || String.isBlank(r.carrierLogoUrl))) {
                codesToResolve.add(r.carrierCode);
            }
        }
        if (codesToResolve.isEmpty() || quoteRequest == null) {
            return;
        }
        String lobCode = quoteRequest.Line_of_Business_Type__c;
        String stateCode = quoteRequest.Quoting_State__c;
        if (String.isBlank(lobCode) || String.isBlank(stateCode)) {
            return;
        }
        Map<String, String> nameByCode = new Map<String, String>();
        Map<String, String> logoByCode = new Map<String, String>();
        try {
            for (RI_RatingMasterDTO.PhoenixCarrier pc :
                    RI_RatingMasterPhoenixService.getCarriers(lobCode, stateCode)) {
                if (String.isBlank(pc.carrierCode)) {
                    continue;
                }
                if (String.isNotBlank(pc.carrierName)) {
                    nameByCode.put(pc.carrierCode, pc.carrierName);
                }
                if (String.isNotBlank(pc.carrierLogo)) {
                    logoByCode.put(pc.carrierCode, pc.carrierLogo);
                }
            }
        } catch (Exception e) {
            // Non-fatal — leave names/logos blank rather than break the result fetch.
            return;
        }
        for (QuoteResultFlattenedResponse r : responses) {
            if (String.isBlank(r.carrierName) && nameByCode.containsKey(r.carrierCode)) {
                r.carrierName = nameByCode.get(r.carrierCode);
            }
            if (String.isBlank(r.carrierLogoUrl) && logoByCode.containsKey(r.carrierCode)) {
                r.carrierLogoUrl = logoByCode.get(r.carrierCode);
            }
        }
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
        public String carrierLogo;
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
        public String carrierLogoUrl;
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
            this.carrierLogoUrl = carrier.carrierLogo;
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
