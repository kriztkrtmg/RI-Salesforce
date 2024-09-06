@RESTResource(urlMapping='/v1/insured/policies/*')
global with sharing class RI_InsuredPolicyRequestAPI {
	@HttpGet
	global static void doGet() {
		try {
			String requestUri = RestContext.request.requestURI;
			Logger.info('Request URI: ' + requestUri);

			String policyId = requestUri.substringAfter('/v1/insured/policies/').trim();

			if (String.isEmpty(policyId)) {
				sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'No policy id provided.');
				return;
			}

			handlePoliciesRequest(policyId);
		} catch (Exception ex) {
			Logger.error('Exception occurred: ' + ex.getMessage());
			sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
		} finally {
			Logger.saveLog();
		}
	}

	private static void handlePoliciesRequest(String policyId) {
		Logger.debug('Handling policies request for policy id: ' + policyId);

		RI_PolicyDetailsResponse policiesResponse = RI_PolicySelector.getPolicyDetailsByPolicyId(policyId);

		RI_SuccessResponse resp;
		if (policiesResponse == null) {
			resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
			resp.setMessage('No policies found for account ID: ' + policyId);
		} else {
			resp = new RI_SuccessResponse(RI_ResponseCode.OK);
			resp.setMessage('Policies detail found.');
			resp.setData(policiesResponse);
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
