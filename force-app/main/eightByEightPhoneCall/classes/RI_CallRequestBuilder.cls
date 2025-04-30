/**
 * @description
 * Builder class that constructs call request objects with all necessary data.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_CallRequestBuilder {
	/**
	 * @description
	 * Map of branch names to their corresponding 8x8 queue IDs.
	 */
	private static final Map<String, String> BRANCH_TO_QUEUE_MAP = new Map<String, String>{
		'Active Auto Insurance' => '236',
		'All-Star Insurance' => '236',
		'Charleston' => '111',
		'Durbin Creek Insurance' => '111',
		'First Avenue Insurance' => '238',
		'Florida United Insurance' => '238',
		'Gary L Harrington Insurance' => '239',
		'Golden Insurance' => '238',
		'HIG Insurance' => '237',
		'Insurance Holding Co.' => '250',
		'Janus Insurance Group' => '111',
		'JSI & Associates, LLC' => '241',
		'Leon Insurance' => '238',
		'Mckenzie Insurance Services LLC' => '243',
		'Peacock Insurance Agency' => '243',
		'Platform' => '111',
		'Savannah' => '243'
	};

	/**
	 * @description
	 * Builds a call request DTO with all necessary information.
	 *
	 * @param recordId - ID of the Policy or Task record
	 * @param callSource - Source/purpose of the call
	 * @return RI_CallRequestDTO - Populated call request object
	 *
	 * @throws AuraHandledException - if required data is missing
	 */
	public static RI_CallRequestDTO buildCallRequest(Id recordId, String callSource) {
		RI_CallRequestDTO request = new RI_CallRequestDTO();

		// Get agent ID for current user
		User currentUser = [SELECT Eightx8_Agent_ID__c FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
		if (String.isBlank(currentUser.Eightx8_Agent_ID__c)) {
			String msg = 'Agent ID not found. Please contact Product Support Team.';
			AuraHandledException e = new AuraHandledException(msg);
			e.setMessage(msg);
			throw e;
		}
		request.agentId = currentUser.Eightx8_Agent_ID__c;

		// Determine if this is a Task-based call or directly from Policy
		if (recordId.getSObjectType() == Schema.Task.SObjectType) {
			request.taskId = recordId;

			// Retrieve WhatId from Task
			Task taskRecord = [SELECT WhatId FROM Task WHERE Id = :recordId LIMIT 1];

			if (taskRecord.WhatId != null && taskRecord.WhatId.getSObjectType() == Schema.VRNA__Policy__c.SObjectType) {
				request.policyId = taskRecord.WhatId;
			} else {
				String msg = 'Call initiation failed: the selected task is not related to a policy.';
				AuraHandledException e = new AuraHandledException(msg);
				e.setMessage(msg);
				throw e;
			}
		} else {
			request.policyId = recordId;
		}

		// Retrieve policy and account details in a single query to reduce SOQL usage
		VRNA__Policy__c policy = [
			SELECT
				Id,
				VRNA__Account__c,
				Agency_Phones__c,
				VRNA__Branch__c,
				VRNA__Account__r.Name,
				VRNA__Account__r.Normalized_Phone_Number__c
			FROM VRNA__Policy__c
			WHERE Id = :request.policyId
			LIMIT 1
		];

		request.accountId = policy.VRNA__Account__c;
		request.callerId = '1' + policy.Agency_Phones__c;
		request.callSource = callSource;

		if (String.isBlank(policy.VRNA__Account__r.Normalized_Phone_Number__c)) {
			String msg = 'Phone number not found for the account. Call cannot be initiated.';
			AuraHandledException e = new AuraHandledException(msg);
			e.setMessage(msg);
			throw e;
		}
		request.contactNumber = policy.VRNA__Account__r.Normalized_Phone_Number__c;
		request.accountName = policy.VRNA__Account__r.Name;

		// Get queue ID based on branch
		String queueId = BRANCH_TO_QUEUE_MAP.get(policy.VRNA__Branch__c);
		if (String.isBlank(queueId)) {
			String msg = 'This functionality is only available for users on the 8x8 platform.';
			AuraHandledException e = new AuraHandledException(msg);
			e.setMessage(msg);
			throw e;
		}
		request.queueId = queueId;

		return request;
	}
}
