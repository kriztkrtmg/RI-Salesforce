/**
 * @description       : This class handles REST API requests for retrieving account information based on phone number.
 * @author            : Arijeet
 * @last modified on  : 11-06-2024
**/
@RESTResource(urlMapping='/v1/accounts/phone/*')
global with sharing class RI_AccountRequestAPI {
    /**
     * @description       : Handles HTTP GET requests for retrieving account information based on phone number.
     * @author            : Arijeet
     * @last modified on  : 11-06-2024
     * @return            : void
     */
    @HttpGet
    global static void doGet() {
        try {
            String requestUri = RestContext.request.requestURI;
            Logger.info('Request URI: ' + requestUri);

            String pathAfterAccounts = requestUri.substringAfter('/v1/accounts/phone/').trim();
            Logger.debug('Path after "/v1/accounts/phone/": ' + pathAfterAccounts);

            if (String.isEmpty(pathAfterAccounts)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'No phone number provided.');
                return;
            }

            String phoneNumber = pathAfterAccounts;
            Logger.debug('Handling request by phone number: ' + phoneNumber);
            handlePolicySearchByPhone(phoneNumber);
        } catch (Exception ex) {
            Logger.error('Exception occurred: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description       : Performs a policy search based on the provided phone number.
     * @author            : Arijeet
     * @last modified on  : 11-06-2024
     * @param phoneNumber : The phone number to search for.
     * @return            : void
     */
    private static void handlePolicySearchByPhone(String phoneNumber) {
        Logger.info('Policy search request for phone number: ' + phoneNumber);
        RI_PolicyDetailsResponse policyResponse = RI_PolicySelector.getPoliciesByPhoneNumber(phoneNumber);
        Logger.debug(
            'Number of policies found: ' +
            (policyResponse != null && policyResponse.policies != null ? policyResponse.policies.size() : 0)
        );

        RI_SuccessResponse resp;
        if (policyResponse == null || policyResponse.policies.isEmpty()) {
            resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
            resp.setMessage('Policies not found for phone number: ' + phoneNumber);
        } else {
            resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage(policyResponse.policies.size() + ' policies found.');
            resp.setData(policyResponse);
        }
        RI_ApiResponseHelper.setResponse(resp);
    }

    /**
     * @description       : Sends an error response with the provided response code and message.
     * @author            : Arijeet
     * @last modified on  : 11-06-2024
     * @param responseCode : The response code to send.
     * @param message     : The error message to send.
     * @return            : void
     */
    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('Error response: ' + responseCode + ' - ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}