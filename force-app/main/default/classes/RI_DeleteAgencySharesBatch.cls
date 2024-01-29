/**
 * Used when an agency is moved to inactive. Deletes all share objects for the members.
 */
@SuppressWarnings( 'PMD.EmptyStatementBlock' )
 public without sharing class RI_DeleteAgencySharesBatch implements Database.Batchable<SObject>, Database.Stateful {
    
    List<Id> agencyIds; 
    final String MANUAL_ROW_CAUSE = 'Manual';
    public RI_DeleteAgencySharesBatch(List<Id> agIds){
        this.agencyIds = agIds;
    }

    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        //Causes a table scan, make exclusive if query is too slow
        return Database.getQueryLocator([
            SELECT Id, User__c
            FROM Agency_Member__c
            WHERE Agency__c IN :agencyIds
            ORDER BY Id
        ]);
    }
    
    public void execute(Database.BatchableContext batchableContext, List<Agency_Member__c> scope) {
        Set<Id> userIds = new Set<Id>();
        for(Agency_Member__c am : scope){
            userIds.add(am.User__c);
        }
        
        List<AccountShare> accShares = [SELECT Id FROM AccountShare WHERE RowCause = :MANUAL_ROW_CAUSE AND
                                                                    UserOrGroupId IN :userIds];
        Logger.info('Account Shares to Delete: ' + accShares.size());

        List<Inbound_Lead_Form__Share> iblfShares = [SELECT Id FROM Inbound_Lead_Form__Share WHERE RowCause = :MANUAL_ROW_CAUSE AND
                                                                UserOrGroupId IN :userIds];
        Logger.info('IBLF Shares to Delete: ' + iblfShares.size());

        List<VRNA__Policy__Share> policyShares = [SELECT Id FROM VRNA__Policy__Share WHERE RowCause = :MANUAL_ROW_CAUSE AND
                                                                UserOrGroupId IN :userIds];
        Logger.info('Policy Shares to Delete: ' + policyShares.size());
        try{
            delete accShares;
            delete iblfShares;
            delete policyShares;
        }catch(Exception e){
            Logger.error('Error occured while deleting shares.');
            Logger.error(e.getMessage());
        }
    }
    public void finish(Database.BatchableContext batchableContext) {

    }
}