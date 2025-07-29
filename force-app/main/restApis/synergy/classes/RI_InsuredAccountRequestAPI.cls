/**
 * @description       : REST API class for handling insured account requests
 * @author            : Bisoj
 * @group             : REST APIs
 * @last modified on  : 01-29-2025
 * @last modified by  : Bisoj
 **/
@RESTResource(urlMapping='/v1/insured/accounts/*')
global with sharing class RI_InsuredAccountRequestAPI {
    /**
     * @description Handles HTTP GET requests for insured account endpoints
     * @throws Exception when request processing fails
     */
    @HttpGet
    global static void doGet() {
        try {
            String requestUri = RestContext.request.requestURI;
            Logger.info('Request URI: ' + requestUri);

            String accountId = requestUri.substringAfter('/v1/insured/accounts/').trim();

            if (accountId.contains('/policies')) {
                handlePoliciesRequest(accountId);
            } else if (accountId.contains('email/')) {
                handleAccountForEmailRequest(accountId);
            } else {
                handleAccountRequest(accountId);
            }
        } catch (Exception ex) {
            Logger.error('Exception occurred: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Handles requests to retrieve policies for a specific account
     * @param accountId The account ID with /policies suffix
     */
    private static void handlePoliciesRequest(String accountId) {
        accountId = accountId.substring(0, accountId.indexOf('/policies')).trim();

        if (String.isEmpty(accountId)) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'No account ID provided.');
            return;
        }
        Logger.debug('Handling policies request for account ID: ' + accountId);

        List<VRNA__Policy__c> policiesResponse = RI_PolicySelector.getPoliciesByAccountId(accountId);

        RI_SuccessResponse resp;
        if (policiesResponse == null || policiesResponse.isEmpty()) {
            resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
            resp.setMessage('No policies found for account ID: ' + accountId);
        } else {
            resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage(policiesResponse.size() + ' policies found.');
            resp.setData(policiesResponse);
        }
        RI_ApiResponseHelper.setResponse(resp);
    }

    /**
     * @description Handles requests to retrieve accounts by email address
     * @param accountForEmail The email address with "email/" prefix
     */
    private static void handleAccountForEmailRequest(String accountForEmail) {
        String email = accountForEmail.substringAfter('email/').trim();

        if (String.isEmpty(email)) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'No email adddress provided.');
            return;
        }
        Logger.debug('Handling Accounts request for email address: ' + email);

        List<Account> accountResponse = RI_AccountSelector.getAccountByEmailAddress(new List<String>{ email });

        RI_SuccessResponse resp;
        if (accountResponse == null || accountResponse.isEmpty()) {
            resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
            resp.setMessage('No accounts found for email: ' + email);
        } else {
            resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage(accountResponse.size() + ' accounts found.');
            resp.setData(accountResponse);
        }
        RI_ApiResponseHelper.setResponse(resp);
    }

    /**
     * @description Handles requests to retrieve account by ID
     * @param accountId The Salesforce Account ID
     */
    private static void handleAccountRequest(String accountId) {
        Logger.debug('Handling request by account ID: ' + accountId);

        if (String.isEmpty(accountId)) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'No account ID provided.');
            return;
        }

        List<Account> accountResponse = RI_AccountSelector.getAccountsByAccountIds(new List<Id>{ accountId });

        RI_SuccessResponse resp;
        if (accountResponse == null || accountResponse.isEmpty()) {
            resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
            resp.setMessage('Account not found for ID: ' + accountId);
        } else {
            resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage(accountResponse.size() + ' account(s) found.');
            resp.setData(accountResponse);
        }
        RI_ApiResponseHelper.setResponse(resp);
    }

    /**
     * @description Sends error responses with appropriate HTTP status codes
     * @param responseCode The HTTP response code to return
     * @param message The error message to include in the response
     */
    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('Error response: ' + responseCode + ' - ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
