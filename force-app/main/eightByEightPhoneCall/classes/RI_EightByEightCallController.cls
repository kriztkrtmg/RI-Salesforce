/**
 * @description
 * Controller class that provides entry points to initiate calls
 * through the 8x8 telephony API.
 */
public with sharing class RI_EightByEightCallController {
	/**
	 * @description
	 * Initiates an outbound call to the customer based on the purpose of the call.
	 *
	 * @param recordId - ID of the Policy or Task record triggering the call
	 * @param callPurpose - Purpose of the call
	 *
	 * @throws AuraHandledException - if required data is missing or callout fails
	 */
	@AuraEnabled
	public static void initiatePhoneCallToCustomer(Id recordId, String callPurpose) {
		Logger.info('Initiating Phone Call To Customer for Record ID: ' + recordId);
		Logger.info('Purpose Of The Phone Call: ' + callPurpose);

		// Build the call request
		RI_CallRequestDTO callRequest = RI_CallRequestBuilder.buildCallRequest(recordId, callPurpose);

		// Make the callout to 8x8
		RI_EightByEightCallService.makeCallout(callRequest);

		Logger.saveLog();
	}

	/**
	 * Retrieves the Policy record Id associated with a given Task's WhatId.
	 *
	 * @param taskId The Id of the Task whose related Policy Id is to be retrieved.
	 * @return The WhatId of the Task if available; otherwise, null.
	 * @throws QueryException if the Task record is not found.
	 */
	@AuraEnabled
	public static Id getPolicyIdFromTaskId(Id taskId) {
		return [SELECT Id, WhatId FROM Task WHERE Id = :taskId].WhatId;
	}
}
