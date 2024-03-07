public without sharing class RI_AgencySharingDeleteBatch implements Database.Batchable<SObject>, Database.Stateful {
	private static final String ROW_CAUSE_MANUAL = 'Manual';

	List<Agency_Member__c> agencyMembers = new List<Agency_Member__c>();
	List<Id> userIds = new List<Id>();

	public RI_AgencySharingDeleteBatch(List<Agency_Member__c> agencyMembers) {
		this.agencyMembers = agencyMembers;
	}

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		for (Agency_Member__c member : agencyMembers) {
			userIds.add(member.User__c);
		}

		String query = 'SELECT Id FROM User WHERE Id IN :userIds';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<User> scope) {
		List<AccountShare> accountSharesToDelete = [
			SELECT Id
			FROM AccountShare
			WHERE UserOrGroupId IN :userIds AND RowCause = :ROW_CAUSE_MANUAL
		];
		List<Inbound_Lead_Form__Share> inboundLeadFormSharesToDelete = [
			SELECT Id
			FROM Inbound_Lead_Form__Share
			WHERE UserOrGroupId IN :userIds AND RowCause = :ROW_CAUSE_MANUAL
		];
		List<VRNA__Policy__Share> policySharesToDelete = [
			SELECT Id
			FROM VRNA__Policy__Share
			WHERE UserOrGroupId IN :userIds AND RowCause = :ROW_CAUSE_MANUAL
		];
	}
	
	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_AgencySharingDeleteBatch Batch completed');
		Logger.saveLog();
	}
}