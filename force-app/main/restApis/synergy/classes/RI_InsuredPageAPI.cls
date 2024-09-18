@RESTResource(urlMapping='/v1/insured/pages/*')
global with sharing class RI_InsuredPageAPI {
	@HttpGet
	global static void doGet() {
		try {
			String requestUri = RestContext.request.requestURI;
			Logger.info('Request URI: ' + requestUri);

			String encryptedId = requestUri.substringAfter('/v1/insured/pages/').trim();
			
			if (String.isEmpty(encryptedId)) {
				sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'No encrypted ID provided.');
				return;
			}
			handleInsuredAppPageRequest(encryptedId);
		
		} catch (Exception ex) {
			Logger.error('Exception occurred: ' + ex.getMessage());
			sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
		} finally {
			Logger.saveLog();
		}
	}

	private static void handleInsuredAppPageRequest(String encryptedId) {
        
		String accountId = RI_Utils.decryptString(encryptedId);
        
        if(accountId == null || String.isEmpty(accountId)){
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'No account ID found.');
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
