/**
 * @description       : Controller for getting Accounts summarized information
 * @author            : ArijeetC
 * @last modified on  : 02-26-2025
**/
@SuppressWarnings('PMD.ExcessiveParameterList')
@RestResource(urlMapping='/info/account/*')
global with sharing class RI_AccountSummaryInfoController {

	@HttpGet
    global static void doGet() {
        RestRequest req = RestContext.request;
        
        String accountId = req.requestURI.substring(req.requestURI.lastIndexOf('/')+1);
        Logger.debug('RI_AccountSummaryInfoController: getAccountSummaryInfo called for account: ' + accountId);
        
        try {
            RI_AccountInfoResponse response = RI_AccountSummaryInfoService.getAccountSummaryInfo(accountId);
            
            if (response != null && response.account != null) {
                Logger.debug('getAccountSummaryInfo: Account summary retrieved successfully');
                RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
                resp.setMessage('Account details available');
                resp.setData(response);
                RI_ApiResponseHelper.setResponse(resp);
            } else {
                Logger.error('getAccountSummaryInfo: Failed to get account summary. Account not found.');
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Error in getting Account information');
            }
        } catch (Exception e) {
            Logger.error('getAccountSummaryInfo: Exception occurred: ' + e.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, e.getMessage());
        }
        finally{
            Logger.saveLog();
        }
    }

    /**
     * @description       : Sends an error response with the provided response code and message.
     * @author            : Arijeet
     * @last modified on  : 02-26-2025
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
