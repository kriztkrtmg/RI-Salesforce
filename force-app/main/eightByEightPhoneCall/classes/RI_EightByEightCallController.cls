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
		try {
			Logger.info('Initiating Phone Call To Customer for Record ID: ' + recordId);
			Logger.info('Purpose Of The Phone Call: ' + callPurpose);

			// Build the call request
			RI_CallRequestDTO callRequest = RI_CallRequestBuilder.buildCallRequest(recordId, callPurpose);

			// Make the callout to 8x8
			RI_EightByEightCallService.makeCallout(callRequest);

			Logger.saveLog();
		} catch (AuraHandledException e) {
			Logger.error('Call to customer initiation failed: ' + e.getMessage());
			Logger.saveLog();
			throw e;
		} catch (Exception e) {
			Logger.error(
				'Unexpected error while initiating call to the customer: ' +
					e.getMessage() +
					'\n' +
					e.getStackTraceString()
			);
			Logger.saveLog();
			throw new AuraHandledException('An unexpected error occurred. Please contact support.');
		}
	}
}
