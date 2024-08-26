@RESTResource(urlMapping='/v1/policies/*')
global with sharing class RI_PolicyRequestAPI {
	@HttpGet
	global static void doGet() {
		try {
			String requestUri = RestContext.request.requestURI;
			Logger.info('Request URI: ' + requestUri);

			String pathAfterPolicies = requestUri.substringAfter('/v1/policies/').trim();
			Logger.debug('Path after "/v1/policies/": ' + pathAfterPolicies);

			if (String.isEmpty(pathAfterPolicies)) {
				sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'No policy number, name/zip, or VIN provided.');
				return;
			}

			String[] pathSegments = pathAfterPolicies.split('/');
			Logger.debug('Path segments: ' + String.join(pathSegments, ', '));

			if (pathSegments.size() == 1) {
				String policyNumber = pathSegments[0];
				Logger.debug('Handling request by policy number: ' + policyNumber);
				handlePolicyNumberRequest(policyNumber);
			} else if (pathSegments.size() == 2) {
				String vinNumber = pathSegments[1];
				Logger.debug('Handling request by VIN: ' + vinNumber);
				handleVINRequest(vinNumber);
			} else if (pathSegments.size() == 3) {
				String lastName = pathSegments[0];
				String firstName = pathSegments[1];
				String zip = pathSegments[2];
				Logger.debug(
					'Handling request by name and zip: lastName=' +
						lastName +
						', firstName=' +
						firstName +
						', zip=' +
						zip
				);
				handleNameAndZipRequest(lastName, firstName, zip);
			} else {
				Logger.error('Invalid request format. Path segments size: ' + pathSegments.size());
				sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid request format.');
			}
		} catch (Exception ex) {
			Logger.error('Exception occurred: ' + ex.getMessage());
			sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
		} finally {
			Logger.saveLog();
		}
	}

	private static void handlePolicyNumberRequest(String policyNumber) {
		Logger.info('Policies request for policy number: ' + policyNumber);
		RI_PolicyDetailsResponse policyResponse = RI_PolicySelector.getPoliciesByPolicyNumber(policyNumber);
		Logger.debug(
			'Number of policies found: ' +
			(policyResponse != null && policyResponse.policies != null ? policyResponse.policies.size() : 0)
		);

		RI_SuccessResponse resp;
		if (policyResponse == null || policyResponse.policies.isEmpty()) {
			resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
			resp.setMessage('Policies not found for policy number: ' + policyNumber);
		} else {
			resp = new RI_SuccessResponse(RI_ResponseCode.OK);
			resp.setMessage(policyResponse.policies.size() + ' policies found.');
			resp.setData(policyResponse);
		}
		RI_ApiResponseHelper.setResponse(resp);
	}

	private static void handleNameAndZipRequest(String lastName, String firstName, String zip) {
		Logger.info('Policies request for last name: ' + lastName + ', first name: ' + firstName + ', zip: ' + zip);
		RI_PolicyDetailsResponse policyResponse = RI_PolicySelector.getPoliciesByNameAndZip(lastName, firstName, zip);
		Logger.debug(
			'Number of policies found: ' +
			(policyResponse != null && policyResponse.policies != null ? policyResponse.policies.size() : 0)
		);

		RI_SuccessResponse resp;
		if (policyResponse == null || policyResponse.policies.isEmpty()) {
			resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
			resp.setMessage('Policies not found for name: ' + firstName + ' ' + lastName + ' and zip: ' + zip);
		} else {
			resp = new RI_SuccessResponse(RI_ResponseCode.OK);
			resp.setMessage(policyResponse.policies.size() + ' policies found.');
			resp.setData(policyResponse);
		}
		RI_ApiResponseHelper.setResponse(resp);
	}

	private static void handleVINRequest(String vinNumber) {
		Logger.info('Policies request for VIN number: ' + vinNumber);
		RI_PolicyDetailsResponse policyResponse = RI_PolicySelector.getPoliciesByVINNumber(vinNumber);
		Logger.debug(
			'Number of policies found: ' +
			(policyResponse != null && policyResponse.policies != null ? policyResponse.policies.size() : 0)
		);

		RI_SuccessResponse resp;
		if (policyResponse == null || policyResponse.policies.isEmpty()) {
			resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
			resp.setMessage('Policies not found for VIN number: ' + vinNumber);
		} else {
			resp = new RI_SuccessResponse(RI_ResponseCode.OK);
			resp.setMessage(policyResponse.policies.size() + ' policies found.');
			resp.setData(policyResponse);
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
