@RESTResource(urlMapping='/v1/details/policies/*')
global with sharing class RI_PolicyDetailsRequestAPI {
	@HttpGet
	global static void doGet() {
		try {
			String requestUri = RestContext.request.requestURI;
			Logger.info('Request URI: ' + requestUri);

			String policyNumber = requestUri.substringAfter('/v1/details/policies/').trim();
			Logger.debug('Handling request by policy number: ' + policyNumber);

			if (String.isEmpty(policyNumber)) {
				sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'No policy number provided.');
				return;
			}

			handlePolicyNumberRequest(policyNumber);
		} catch (Exception ex) {
			Logger.error('Exception occurred: ' + ex.getMessage());
			sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
		} finally {
			Logger.saveLog();
		}
	}

	private static void handlePolicyNumberRequest(String policyNumber) {
		Logger.info('Policy details request for policy number: ' + policyNumber);
		RI_PolicyDetailsResponse policyDetailsResponse = RI_PolicySelector.getPolicyDetailsByPolicyNumber(policyNumber);

		RI_SuccessResponse resp;
		if (policyDetailsResponse == null) {
			resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
			resp.setMessage('Policy not found for policy number: ' + policyNumber);
		} else {
			resp = new RI_SuccessResponse(RI_ResponseCode.OK);
			resp.setMessage('Policy details found for policy number: ' + policyNumber);
			resp.setData(policyDetailsResponse);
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
