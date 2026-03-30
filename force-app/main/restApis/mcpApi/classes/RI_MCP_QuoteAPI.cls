/**
 * @description MCP REST endpoint for Quote__c operations on a policy. Supports bulk creation
 *              of quotes via POST and retrieval of all quotes for a policy via GET.
 *
 *              POST /api/v2/mcp/policies/quotes             -> add quotes (array body)
 *              GET  /api/v2/mcp/policies/quotes/{policyId}  -> get quotes for a policy
 *
 * @author      MCP Integration
 * @group       MCP API
 * @last modified on  : 03-23-2026
 */
@RESTResource(urlMapping='/api/v2/mcp/policies/quotes/*')
global with sharing class RI_MCP_QuoteAPI {
    private static final String BASE_PATH = '/api/v2/mcp/policies/quotes';
    private static final String DEFAULT_QUOTE_STATUS = 'Draft';

    // ─── Inner DTO ────────────────────────────────────────────────────────────

    /**
     * @description Request payload representing a single quote to be created on a policy.
     */
    public class AddQuoteRequest {
        public String policyId; // Required — Quote__c.Policy__c (lookup to VRNA__Policy__c)
        public String quoteRequestId; // Optional — Quote__c.Quote_Request__c
        public String carrierCode; // Required — Quote__c.Carrier_Code__c
        public String carrierName; // Required — Quote__c.Quoting_with__c
        public Decimal expectedPremium; // Optional — Quote__c.Expected_Premium__c
        public String policyTerm; // Optional — Quote__c.Policy_Term__c
        public String status; // Optional — default: Draft
        public String coverageSummary; // Optional — stored in Quote__c.Carrier_Response__c
        public String transactionId; // Optional — Quote__c.Transaction_Id__c
    }

    // ─── HTTP Handlers ────────────────────────────────────────────────────────

    /**
     * @description Accepts a JSON array of AddQuoteRequest objects, validates each entry,
     *              bulk-inserts Quote__c records, and returns the created records.
     */
    @HttpPost
    global static void doPost() {
        try {
            String requestUri = RestContext.request.requestURI;
            String body = RestContext.request.requestBody != null ? RestContext.request.requestBody.toString() : null;

            Logger.info('MCP Quote POST request URI: ' + requestUri);

            if (String.isBlank(body)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body is required.');
                return;
            }

            String suffix = requestUri.substringAfter(BASE_PATH).trim();

            if (String.isBlank(suffix) || '/'.equals(suffix)) {
                handleAddQuotes(body);
            } else {
                sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'Unknown POST operation: ' + suffix);
            }
        } catch (JSONException ex) {
            Logger.error('MCP Quote JSON parse error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid request body: ' + ex.getMessage());
        } catch (RI_ServiceException ex) {
            Logger.error('MCP Quote service error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ex.getMessage());
        } catch (IllegalArgumentException ex) {
            Logger.error('MCP Quote validation error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ex.getMessage());
        } catch (Exception ex) {
            Logger.error('MCP Quote unexpected error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Returns all Quote__c records for the policy whose Id is the final URL segment.
     *              GET /api/v2/mcp/policies/quotes/{policyId}
     */
    @HttpGet
    global static void doGet() {
        try {
            String requestUri = RestContext.request.requestURI;

            Logger.info('MCP Quote GET request URI: ' + requestUri);

            String suffix = requestUri.substringAfter(BASE_PATH).trim();

            // Strip leading slash if present — e.g. "/a0B..." -> "a0B..."
            if (suffix.startsWith('/')) {
                suffix = suffix.substringAfter('/');
            }

            if (String.isBlank(suffix)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'policyId path parameter is required.');
                return;
            }

            handleGetQuotes(suffix);
        } catch (IllegalArgumentException ex) {
            Logger.error('MCP Quote GET validation error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ex.getMessage());
        } catch (Exception ex) {
            Logger.error('MCP Quote GET unexpected error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    // ─── Private Handlers ─────────────────────────────────────────────────────

    private static void handleAddQuotes(String body) {
        List<AddQuoteRequest> requests = (List<AddQuoteRequest>) JSON.deserialize(body, List<AddQuoteRequest>.class);

        if (requests == null || requests.isEmpty()) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body must be a non-empty array of quote objects.');
            return;
        }

        // Validate all items before any DML — fail fast on first violation
        for (Integer i = 0; i < requests.size(); i++) {
            AddQuoteRequest req = requests[i];
            if (String.isBlank(req.policyId)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'policyId is required (item index ' + i + ').');
                return;
            }
            if (String.isBlank(req.carrierCode)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'carrierCode is required (item index ' + i + ').');
                return;
            }
            if (String.isBlank(req.carrierName)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'carrierName is required (item index ' + i + ').');
                return;
            }
        }

        // Build SObject list — single DML outside the loop
        List<Quote__c> quotesToInsert = new List<Quote__c>();
        for (AddQuoteRequest req : requests) {
            Id policyRecordId = parseId(req.policyId, 'policyId');

            Quote__c quote = new Quote__c();
            quote.Policy__c = policyRecordId;
            quote.Carrier_Code__c = req.carrierCode;
            quote.Quoting_with__c = req.carrierName;
            quote.Status__c = String.isNotBlank(req.status) ? req.status : DEFAULT_QUOTE_STATUS;

            if (String.isNotBlank(req.quoteRequestId)) {
                quote.Quote_Request__c = parseId(req.quoteRequestId, 'quoteRequestId');
            }
            if (req.expectedPremium != null) {
                quote.Expected_Premium__c = req.expectedPremium;
            }
            if (String.isNotBlank(req.policyTerm)) {
                quote.Policy_Term__c = req.policyTerm;
            }
            if (String.isNotBlank(req.coverageSummary)) {
                quote.Carrier_Response__c = req.coverageSummary;
            }
            if (String.isNotBlank(req.transactionId)) {
                quote.Transaction_Id__c = req.transactionId;
            }

            quotesToInsert.add(quote);
        }

        try {
            insert quotesToInsert;
        } catch (DmlException dmlEx) {
            String dmlMsg = '';
            for (Integer i = 0; i < dmlEx.getNumDml(); i++) {
                if (i > 0) {
                    dmlMsg += ' | ';
                }
                dmlMsg += dmlEx.getDmlMessage(i);
            }
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, dmlMsg);
            return;
        }

        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.CREATED);
        resp.setMessage(quotesToInsert.size() + ' quote(s) created successfully.');
        resp.setData(quotesToInsert);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleGetQuotes(String policyId) {
        Id policyRecordId = parseId(policyId, 'policyId');

        List<Quote__c> quotes = [
            SELECT
                Id,
                Policy__c,
                Quote_Request__c,
                Carrier_Code__c,
                Quoting_with__c,
                Quote_Number__c,
                Expected_Premium__c,
                TotalPrice__c,
                Subtotal__c,
                Policy_Term__c,
                Status__c,
                Carrier_Response__c,
                Transaction_Id__c,
                Bridge_URL__c
            FROM Quote__c
            WHERE Policy__c = :policyRecordId
            WITH SECURITY_ENFORCED
            ORDER BY CreatedDate DESC
            LIMIT 200
        ];

        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('Quotes retrieved successfully. Count: ' + quotes.size());
        resp.setData(quotes);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('MCP Quote error response [' + responseCode.getCode() + ']: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }

    /**
     * @description Safely converts a String to a Salesforce Id, surfacing a descriptive
     *              IllegalArgumentException on failure.
     */
    private static Id parseId(String rawId, String fieldName) {
        try {
            return Id.valueOf(rawId);
        } catch (Exception ex) {
            throw new IllegalArgumentException('Invalid Salesforce Id for ' + fieldName + ': ' + rawId);
        }
    }
}
