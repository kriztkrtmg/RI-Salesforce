/**
 * @description
 * RI_CallService is a utility class to initiate outbound "Risk Review Calls" using the 8x8 telephony API.
 * This class performs the necessary callout to the 8x8 system with contextual data (policy, agent, account, etc.).
 *
 * It includes:
 * - Building the request payload.
 * - Mapping branch names to 8x8 queue IDs.
 * - Handling exceptions for missing configuration.
 *
 * @modifiers
 * - Suppresses PMD ApexCRUDViolation warnings due to direct SOQL queries.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_CallService {
	// Endpoint for 8x8 callout integration
	private static final String EIGHT_X8_ENDPOINT = 'callout:Eightx8_API/api/v1/tenants/renegadeinsurance01/calls';

	// Default country code prefix (e.g., '1' for US)
	private static final String DEFAULT_PREFIX = '1';

	// Dial plan ID required by 8x8
	private static final String DIALPLAN_ID = '11';

	// Call source identifier for tracking in 8x8 system
	private static final String CALL_SOURCE = 'Risk Review Call';

	/**
	 * @description
	 * Inner class to structure the call request payload.
	 */
	public class CallInitiationRequest {
		public String accountId;
		public String agentId;
		public String callerId;
		public String accountName;
		public String contactNumber;
		public String policyId;
		public String queueId;
		public String callSource;
	}

	/**
	 * @description
	 * Initiates a Risk Review Call through 8x8 by making a callout with account, policy, and agent info.
	 *
	 * @param policyId - ID of the Policy record triggering the call
	 *
	 * @throws AuraHandledException - if required data (e.g., phone number, agent ID, or queue ID) is missing or else something fails
	 * @throws CalloutException - if the HTTP callout fails
	 */
	@AuraEnabled
	public static void initiateRiskReviewCall(Id policyId) {
		Logger.info('Initiating Risk Review Call for Policy ID: ' + policyId);
		Logger.saveLog();

		CallInitiationRequest callRequest = getCallInitiationRequest(policyId);

		// Prepare HTTP request
		HttpRequest req = new HttpRequest();
		req.setEndpoint(EIGHT_X8_ENDPOINT);
		req.setMethod('POST');
		req.setHeader('Content-Type', 'application/json');

		// Construct JSON body
		Map<String, Object> body = new Map<String, Object>{
			'agentId' => callRequest.agentId,
			'prefix' => DEFAULT_PREFIX,
			'number' => callRequest.contactNumber,
			'callerId' => callRequest.callerId,
			'queueId' => callRequest.queueId,
			'forceCall' => true,
			'dialplanId' => DIALPLAN_ID,
			'extTransactionData' => new List<Object>{
				new Map<String, String>{ 'name' => 'AccountID', 'value' => callRequest.accountId },
				new Map<String, String>{ 'name' => 'PolicyID', 'value' => callRequest.policyId },
				new Map<String, String>{ 'name' => 'Name', 'value' => callRequest.accountName },
				new Map<String, String>{ 'name' => 'Source', 'value' => callRequest.callSource }
			}
		};

		String jsonBody = JSON.serialize(body);
		req.setBody(jsonBody);
		Http http = new Http();
		try {
			HttpResponse res = http.send(req);
			Logger.info('8x8 API Request: ' + jsonBody);
			Logger.info('8x8 API Response: ' + res.getBody());
			Logger.saveLog();

			// Handle response
			if (res.getStatusCode() == 200 || res.getStatusCode() == 201) {
				Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
				if (responseMap.containsKey('interactionGuid') && responseMap.get('interactionGuid') != null) {
					createCallInteraction(responseMap, callRequest);
					updateCallStatusOnPolicy(callRequest.policyId, true);
				} else {
					updateCallStatusOnPolicy(callRequest.policyId, false);
					Logger.error('Failed to initiate call. Response: ' + res.getBody());
					Logger.saveLog();
					throw new AuraHandledException(
						'Please mark yourself available on 8x8 Contact Center and try again.'
					);
				}
			} else {
				Logger.error(
					'Callout failed with status code: ' + res.getStatusCode() + ' - Response: ' + res.getBody()
				);
				Logger.saveLog();
				throw new AuraHandledException('Please mark yourself available on 8x8 Contact Center and try again.');
			}
		} catch (System.CalloutException e) {
			Logger.error('Callout failed: ' + e.getMessage());
			Logger.saveLog();
			throw new AuraHandledException('Something went wrong while initiating the call. Please try again later.');
		}
	}

	/**
	 * @description
	 * Gathers and prepares all the required data to construct the 8x8 call request.
	 *
	 * @param policyId - ID of the Policy record
	 * @return CallInitiationRequest - Fully populated object used for callout
	 *
	 * @throws AuraHandledException - if Agent ID, phone number, or queue ID is missing
	 */
	private static CallInitiationRequest getCallInitiationRequest(Id policyId) {
		CallInitiationRequest request = new CallInitiationRequest();

		// Get agent ID for current user
		String agentId = [SELECT Eightx8_Agent_ID__c FROM User WHERE Id = :UserInfo.getUserId()].Eightx8_Agent_ID__c;
		if (String.isBlank(agentId)) {
			throw new AuraHandledException('Agent ID not found for the current user.');
		}
		request.agentId = agentId;

		// Retrieve policy details
		VRNA__Policy__c policy = [
			SELECT Id, VRNA__Account__c, Agency_Phones__c, VRNA__Branch__c
			FROM VRNA__Policy__c
			WHERE Id = :policyId
		];
		request.policyId = policy.Id;
		request.accountId = policy.VRNA__Account__c;
		request.callerId = '1' + policy.Agency_Phones__c;
		request.callSource = CALL_SOURCE;

		// Get account contact number
		Account account = [SELECT Name, Normalized_Phone_Number__c FROM Account WHERE Id = :policy.VRNA__Account__c];
		if (String.isBlank(account.Normalized_Phone_Number__c)) {
			throw new AuraHandledException('Phone number not found for the account. Call cannot be initiated.');
		}
		request.contactNumber = account.Normalized_Phone_Number__c;
		request.accountName = account.Name;

		// Get queue ID based on branch
		String queueId = getQueueId(policy.VRNA__Branch__c);
		if (String.isBlank(queueId)) {
			throw new AuraHandledException('This functionality is only available for users on the 8x8 platform.');
		}
		request.queueId = queueId;

		return request;
	}

	/**
	 * @description
	 * Maps branch names to the corresponding 8x8 queue IDs.
	 *
	 * @param branch - Name of the insurance branch
	 * @return queueId - Mapped 8x8 queue ID or null if branch not configured
	 */
	private static String getQueueId(String branch) {
		// TODO: This will go to the Branch level configuration once Branch object is created in the future
		// For now, we are using a static map for the branches and their corresponding queue IDs
		Map<String, String> queueMap = new Map<String, String>{
			'Platform' => '111',
			'All-Star Insurance' => '236',
			'Florida United Insurance' => '238',
			'Gary L Harrington Insurance' => '239',
			'HIG Insurance' => '237',
			'Insurance Holding Co.' => '250',
			'JSI & Associates, LLC' => '241',
			'Mckenzie Insurance Services LLC' => '243',
			'Active Auto Insurance' => '236',
			'Charleston' => '111',
			'Durbin Creek Insurance' => '111',
			'First Avenue Insurance' => '238',
			'Golden Insurance' => '238',
			'Janus Insurance Group' => '111',
			'Leon Insurance' => '238',
			'Peacock Insurance Agency' => '243',
			'Savannah' => '243'
		};
		return queueMap.get(branch);
	}

	/**
	 * @description
	 * Creates a call interaction record in Salesforce after a successful call initiation.
	 *
	 * @param responseMap - Response from the 8x8 API containing interaction GUID
	 * @param callRequest - The original call request object
	 */
	private static void createCallInteraction(Map<String, Object> responseMap, CallInitiationRequest callRequest) {
		Call_Interaction__c callInteraction = new Call_Interaction__c();
		callInteraction.Call_Outcome__c = JSON.serialize(responseMap);
		callInteraction.Call_Source__c = callRequest.callSource;
		callInteraction.Call_Timestamp__c = System.now();
		callInteraction.Caller__c = UserInfo.getUserId();
		callInteraction.Caller_ID__c = callRequest.callerId;
		callInteraction.Customer_Account__c = callRequest.accountId;
		callInteraction.Customer_Phone__c = callRequest.contactNumber;
		callInteraction.Interaction_ID__c = (String) responseMap.get('interactionGuid');
		callInteraction.Policy__c = callRequest.policyId;
		callInteraction.Queue_ID__c = callRequest.queueId;

		insert callInteraction;
		Logger.info('Call Initiated Successfully for Policy ID: ' + callRequest.policyId);
		Logger.info('Call Interaction created with ID: ' + callInteraction.Id);
		Logger.saveLog();
	}

	/**
	 * @description
	 * Updates the call status on the policy record based on the interaction made.
	 *
	 * @param policyId - ID of the Policy record
	 * @param interactionMade - Boolean indicating if the interaction was made
	 */
	private static void updateCallStatusOnPolicy(Id policyId, Boolean interactionMade) {
		VRNA__Policy__c policyToUpdate = [
			SELECT Id, Risk_Review_Contact_Attempted__c, Risk_Review_Call_Outcome_Logged__c
			FROM VRNA__Policy__c
			WHERE Id = :policyId
		];
		if (interactionMade) {
			policyToUpdate.Risk_Review_Contact_Attempted__c = true;
			policyToUpdate.Risk_Review_Call_Outcome_Logged__c = 'Connected';
		} else {
			policyToUpdate.Risk_Review_Contact_Attempted__c = true;
		}
		update policyToUpdate;

		Logger.info('Call Status updated for Policy ID: ' + policyId);
		Logger.saveLog();
	}
}
