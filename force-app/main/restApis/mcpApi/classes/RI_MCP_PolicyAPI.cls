/**
 * @description REST endpoint for policy retrieval and search in the MCP API.
 */
@RESTResource(urlMapping='/api/v2/mcp/policies/*')
global with sharing class RI_MCP_PolicyAPI {
    private static final String BASE_PATH = '/api/v2/mcp/policies/';

    /** @description Request body for policy search operations. */
    public class SearchRequest {
        public String searchType;
        public String phone;
        public String email;
        public String firstName;
        public String lastName;
        public String zipCode;
        public String policyNumber;
        public String vin;
    }

    /** @description Handles GET requests to retrieve a policy by ID. */
    @HttpGet
    global static void doGet() {
        try {
            String requestUri = RestContext.request.requestURI;
            String pathSuffix = requestUri.substringAfter(BASE_PATH).trim();

            if (String.isEmpty(pathSuffix)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Policy ID is required.');
                return;
            }

            handleGetPolicyById(pathSuffix);
        } catch (Exception ex) {
            Logger.error('RI_MCP_PolicyAPI.doGet error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /** @description Handles POST requests for policy search operations. */
    @HttpPost
    global static void doPost() {
        try {
            String requestUri = RestContext.request.requestURI;
            String pathSuffix = requestUri.substringAfter(BASE_PATH).trim();

            if (!'search'.equals(pathSuffix)) {
                sendErrorResponse(
                    RI_ResponseCode.BAD_REQUEST,
                    'Only /api/v2/mcp/policies/search is supported for POST.'
                );
                return;
            }

            if (RestContext.request.requestBody == null) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body is required.');
                return;
            }

            SearchRequest searchReq = (SearchRequest) JSON.deserialize(
                RestContext.request.requestBody.toString(),
                SearchRequest.class
            );

            handleSearch(searchReq);
        } catch (Exception ex) {
            Logger.error('RI_MCP_PolicyAPI.doPost error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleGetPolicyById(String policyId) {
        RI_PolicyDetailsResponse policyDetails;
        try {
            policyDetails = RI_PolicySelector.getPolicyDetailsByPolicyId(policyId);
        } catch (Exception ex) {
            Logger.warn('Policy lookup failed for ID: ' + policyId + ' - ' + ex.getMessage());
            policyDetails = null;
        }

        RI_SuccessResponse resp;
        if (policyDetails == null || policyDetails.policy == null) {
            resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
            resp.setMessage('No policy found for ID: ' + policyId);
        } else {
            resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('Policy details found for ID: ' + policyId);
            resp.setData(policyDetails);
        }
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleSearch(SearchRequest searchReq) {
        if (searchReq == null || String.isEmpty(searchReq.searchType)) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'searchType is required.');
            return;
        }

        RI_MCPSearchService.SearchResult searchResult;

        switch on searchReq.searchType {
            when 'phone' {
                if (String.isEmpty(searchReq.phone)) {
                    sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'phone is required for searchType "phone".');
                    return;
                }
                searchResult = RI_MCPSearchService.searchByPhone(searchReq.phone);
            }
            when 'email' {
                if (String.isEmpty(searchReq.email)) {
                    sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'email is required for searchType "email".');
                    return;
                }
                searchResult = RI_MCPSearchService.searchByEmail(searchReq.email);
            }
            when 'name_zip' {
                if (String.isEmpty(searchReq.lastName) || String.isEmpty(searchReq.zipCode)) {
                    sendErrorResponse(
                        RI_ResponseCode.BAD_REQUEST,
                        'lastName and zipCode are required for searchType "name_zip".'
                    );
                    return;
                }
                searchResult = RI_MCPSearchService.searchByNameAndZip(
                    searchReq.lastName,
                    searchReq.firstName,
                    searchReq.zipCode
                );
            }
            when 'policy_number' {
                if (String.isEmpty(searchReq.policyNumber)) {
                    sendErrorResponse(
                        RI_ResponseCode.BAD_REQUEST,
                        'policyNumber is required for searchType "policy_number".'
                    );
                    return;
                }
                searchResult = RI_MCPSearchService.searchByPolicyNumber(searchReq.policyNumber);
            }
            when 'vin' {
                if (String.isEmpty(searchReq.vin)) {
                    sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'vin is required for searchType "vin".');
                    return;
                }
                searchResult = RI_MCPSearchService.searchByVIN(searchReq.vin);
            }
            when else {
                sendErrorResponse(
                    RI_ResponseCode.BAD_REQUEST,
                    'Unsupported searchType: ' +
                        searchReq.searchType +
                        '. Valid values: phone, email, name_zip, policy_number, vin.'
                );
                return;
            }
        }

        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('Search completed for searchType: ' + searchReq.searchType);
        resp.setData(searchResult != null ? searchResult.policyResults : null);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('RI_MCP_PolicyAPI error: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
