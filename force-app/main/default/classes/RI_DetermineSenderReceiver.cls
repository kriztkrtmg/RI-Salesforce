public without sharing class RI_DetermineSenderReceiver {
	public class Result {
		public Boolean isReceiverAllowed;
		public User finalSenderUser;
	}

	public Result determineSenderReceiver(Id policyId) {
		if (policyId == null) {
			throw new IllegalArgumentException('PolicyId cannot be null');
		}

		// Fetch Policy Record
		VRNA__Policy__c policyRecord = [
			SELECT
				Id,
				VRNA__House__c,
				VRNA__Account_Manager__c,
				VRNA__Primary_Producer__c,
				VRNA__Account__r.Automated_Insured_Communication__c
			FROM VRNA__Policy__c
			WHERE Id = :policyId
			LIMIT 1
		];

		if (policyRecord == null) {
			throw new IllegalArgumentException('PolicyRecord not found for the given Id');
		}

		Result result = new Result();

		// Fetch the Primary Producer's Employee Account Details
		Account primaryProducerAccount = [
			SELECT Id, Is_Self_Service_Producer__c, Automated_Insured_Communication__c
			FROM Account
			WHERE VRNA__Producers_User_Record__c = :getEmployeeVsUserId(policyRecord) AND Type = 'Employee'
			LIMIT 1
		];

		// Determine Receiver Eligibility
		if (
			primaryProducerAccount.Automated_Insured_Communication__c == true &&
			policyRecord.VRNA__Account__r.Automated_Insured_Communication__c == true
		) {
			result.isReceiverAllowed = true;
		} else {
			result.isReceiverAllowed = false;
			result.finalSenderUser = null;
			return result;
		}

		// Determine Sender
		if (policyRecord.VRNA__House__c) {
			// If House Policy, use Account Manager as sender
			result.finalSenderUser = getUserDetails(policyRecord.VRNA__Account_Manager__c);
		} else if (primaryProducerAccount.Is_Self_Service_Producer__c == true) {
			// If Self-Service Producer, use Primary Producer as sender
			result.finalSenderUser = getUserDetails(policyRecord.VRNA__Primary_Producer__c);
		} else {
			// Default to Account Manager as sender
			result.finalSenderUser = getUserDetails(policyRecord.VRNA__Account_Manager__c);
		}

		return result;
	}

	private Id getEmployeeVsUserId(VRNA__Policy__c policyRecord) {
		if (policyRecord.VRNA__House__c) {
			return policyRecord.VRNA__Account_Manager__c;
		} else {
			return policyRecord.VRNA__Primary_Producer__c;
		}
	}

	private User getUserDetails(Id userId) {
		if (userId == null) {
			return null;
		}

		return [
			SELECT Id, Name, Email
			FROM User
			WHERE Id = :userId
			LIMIT 1
		];
	}
}
