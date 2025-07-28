@RESTResource(urlMapping='/v1/insured/accounts/*')
global with sharing class RI_InsuredAccountRequestAPI {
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

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('Error response: ' + responseCode + ' - ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
