/**
 * @description REST endpoint for account operations in the MCP API.
 */
@RESTResource(urlMapping='/api/v2/mcp/accounts/*')
global with sharing class RI_MCP_AccountAPI {
    private static final String BASE_PATH = '/api/v2/mcp/accounts/';

    /** @description Request body for account search operations. */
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

    /** @description Handles GET requests for account retrieval and sub-resources. */
    @HttpGet
    global static void doGet() {
        try {
            String requestUri = RestContext.request.requestURI;
            String pathSuffix = requestUri.substringAfter(BASE_PATH).trim();

            if (String.isEmpty(pathSuffix)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Account ID is required.');
                return;
            }

            List<String> segments = pathSuffix.split('/');
            String accountId = segments[0];
            String subResource = segments.size() > 1 ? segments[1] : null;

            if ('policies'.equals(subResource)) {
                handleGetPoliciesForAccount(accountId);
            } else {
                handleGetAccountById(accountId);
            }
        } catch (Exception ex) {
            Logger.error('RI_MCP_AccountAPI.doGet error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /** @description Handles POST requests for account search operations. */
    @HttpPost
    global static void doPost() {
        try {
            String requestUri = RestContext.request.requestURI;
            String pathSuffix = requestUri.substringAfter(BASE_PATH).trim();

            if (!'search'.equals(pathSuffix)) {
                sendErrorResponse(
                    RI_ResponseCode.BAD_REQUEST,
                    'Only /api/v2/mcp/accounts/search is supported for POST.'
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
            Logger.error('RI_MCP_AccountAPI.doPost error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleGetAccountById(String accountId) {
        if (String.isEmpty(accountId)) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Account ID is required.');
            return;
        }

        List<Account> accounts;
        try {
            accounts = RI_AccountSelector.getAccountsByAccountIds(new List<Id>{ (Id) accountId });
        } catch (Exception ex) {
            Logger.warn('Account lookup failed for ID: ' + accountId + ' - ' + ex.getMessage());
            accounts = null;
        }

        RI_SuccessResponse resp;
        if (accounts == null || accounts.isEmpty()) {
            resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
            resp.setMessage('No account found for ID: ' + accountId);
        } else {
            resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('Account found.');
            resp.setData(accounts[0]);
        }
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleGetPoliciesForAccount(String accountId) {
        if (String.isEmpty(accountId)) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Account ID is required.');
            return;
        }

        List<VRNA__Policy__c> policies = RI_PolicySelector.getPoliciesByAccountId((Id) accountId);

        RI_SuccessResponse resp;
        if (policies == null || policies.isEmpty()) {
            resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
            resp.setMessage('No policies found for account ID: ' + accountId);
        } else {
            resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('Policies found for account ID: ' + accountId);
            resp.setData(policies);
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
        resp.setData(searchResult);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('RI_MCP_AccountAPI error: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
