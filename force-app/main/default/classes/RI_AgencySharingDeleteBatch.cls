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

		// // Set sharing settings so that only the removed members can see their own records
		// List<Account> accountsToUpdate = [SELECT Id FROM Account WHERE OwnerId IN :userIds];
		// List<Inbound_Lead_Form__c> inboundLeadFormsToUpdate = [
		// 	SELECT Id
		// 	FROM Inbound_Lead_Form__c
		// 	WHERE OwnerId IN :userIds
		// ];
		// List<VRNA__Policy__c> policiesToUpdate = [SELECT Id FROM VRNA__Policy__c WHERE OwnerId IN :userIds];

		// accountSharesToDelete.addAll(
		// 	[
		// 		SELECT Id
		// 		FROM AccountShare
		// 		WHERE AccountId IN :accountsToUpdate AND RowCause = :ROW_CAUSE_MANUAL
		// 	]
		// );
		// inboundLeadFormSharesToDelete.addAll(
		// 	[
		// 		SELECT Id
		// 		FROM Inbound_Lead_Form__Share
		// 		WHERE ParentId IN :inboundLeadFormsToUpdate AND RowCause = :ROW_CAUSE_MANUAL
		// 	]
		// );
		// policySharesToDelete.addAll(
		// 	[
		// 		SELECT Id
		// 		FROM VRNA__Policy__Share
		// 		WHERE ParentId IN :policiesToUpdate AND RowCause = :ROW_CAUSE_MANUAL
		// 	]
		// );

		if (!accountSharesToDelete.isEmpty()) {
			List<Database.DeleteResult> deleteResults = Database.delete(accountSharesToDelete, false);
			Logger.info('RI_AgencySharingDeleteBatch');
			Logger.info(JSON.serialize(deleteResults));
		}

		if (!inboundLeadFormSharesToDelete.isEmpty()) {
			List<Database.DeleteResult> deleteResults = Database.delete(inboundLeadFormSharesToDelete, false);
			Logger.info('RI_AgencySharingDeleteBatch');
			Logger.info(JSON.serialize(deleteResults));
		}

		if (!policySharesToDelete.isEmpty()) {
			List<Database.DeleteResult> deleteResults = Database.delete(policySharesToDelete, false);
			Logger.info('RI_AgencySharingDeleteBatch');
			Logger.info(JSON.serialize(deleteResults));
		}
	}
	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_AgencySharingDeleteBatch Batch completed');
		Logger.saveLog();
	}
}