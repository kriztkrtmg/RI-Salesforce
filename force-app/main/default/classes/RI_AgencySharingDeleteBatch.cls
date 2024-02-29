@SuppressWarnings('PMD.EmptyStatementBlock')
public without sharing class RI_AgencySharingDeleteBatch implements Database.Batchable<SObject>, Database.Stateful {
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
			WHERE UserOrGroupId IN :userIds AND RowCause = :'Manual'
		];
		List<Inbound_Lead_Form__Share> leadFormSharesToDelete = [
			SELECT Id
			FROM Inbound_Lead_Form__Share
			WHERE UserOrGroupId IN :userIds AND RowCause = :'Manual'
		];
		List<VRNA__Policy__Share> policySharesToDelete = [
			SELECT Id
			FROM VRNA__Policy__Share
			WHERE UserOrGroupId IN :userIds AND RowCause = :'Manual'
		];

		// Set sharing settings so that only the removed members can see their own records
		List<Account> accountsToUpdate = [SELECT Id FROM Account WHERE OwnerId IN :userIds];
		System.debug(accountsToUpdate);
		List<Inbound_Lead_Form__c> leadFormsToUpdate = [SELECT Id FROM Inbound_Lead_Form__c WHERE OwnerId IN :userIds];
		List<VRNA__Policy__c> policiesToUpdate = [SELECT Id FROM VRNA__Policy__c WHERE OwnerId IN :userIds];

		accountSharesToDelete.addAll(
			[
				SELECT Id
				FROM AccountShare
				WHERE AccountId IN :accountsToUpdate AND RowCause = :'Manual'
			]
		);
		leadFormSharesToDelete.addAll(
			[
				SELECT Id
				FROM Inbound_Lead_Form__Share
				WHERE ParentId IN :leadFormsToUpdate AND RowCause = :'Manual'
			]
		);
		policySharesToDelete.addAll(
			[
				SELECT Id
				FROM VRNA__Policy__Share
				WHERE ParentId IN :policiesToUpdate AND RowCause = :'Manual'
			]
		);

		delete accountSharesToDelete;
		delete leadFormSharesToDelete;
		delete policySharesToDelete;
	}
    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('RI_AgencySharingDeleteBatch Batch completed');
		Logger.saveLog();
    }
}