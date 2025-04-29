/**
 * @description
 * Controller class that provides entry points to initiate calls
 * through the 8x8 telephony API.
 */

@SuppressWarnings('PMD.ApexCRUDViolation')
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
	 * Retrieves the Policy ID (if the Task is linked to a VRNA__Policy__c record) and Task Type.
	 *
	 * @param taskId The Id of the Task to fetch.
	 * @return A map containing 'policyId' (nullable) and 'taskType'.
	 * @throws AuraHandledException if the Task is not found.
	 */
	@AuraEnabled
	public static Map<String, Object> getTaskInfo(Id taskId) {
		try {
			Task task = [SELECT WhatId, Type FROM Task WHERE Id = :taskId];

			Id policyId = (task.WhatId != null &&
				task.WhatId.getSObjectType() == Schema.VRNA__Policy__c.SObjectType)
				? task.WhatId
				: null;

			return new Map<String, Object>{ 'policyId' => policyId, 'taskType' => task.Type };
		} catch (Exception e) {
			Logger.error('Error fetching task info: ' + e.getMessage());
			Logger.saveLog();

			// Log the error and throw an AuraHandledException
			String msg = 'Error Fetching Task Information. Please contact product support';
			AuraHandledException ahe = new AuraHandledException(msg);
			ahe.setMessage(msg);
			throw ahe;
		}
	}
}
