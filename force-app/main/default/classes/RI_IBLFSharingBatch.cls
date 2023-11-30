public with sharing class RI_IBLFSharingBatch implements Database.Batchable<SObject>, Database.Stateful {
    private String userId;
    private String originalLogTransactionId;
    public RI_IBLFSharingBatch(String uId, String parentLogId) {
        userId = uId;
        originalLogTransactionId = parentLogId;
        Logger.setParentLogTransactionId(originalLogTransactionId);
        Logger.info('Start of IBLF Sharing Job for: ' + userId);
        Logger.saveLog();
    }

    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        //Causes a table scan, make exclusive if query is too slow
        return Database.getQueryLocator([
            SELECT Id, OwnerId 
            FROM Inbound_Lead_Form__c
            WHERE OwnerId = :userId 
            ORDER BY Id
        ]);
    }

    public void execute(Database.BatchableContext batchableContext, List<Inbound_Lead_Form__c> scope) {
        Logger.setParentLogTransactionId(originalLogTransactionId);
        Logger.info('Start of chunk: ' + scope[0].Id);
        Logger.info('Size of chunk: ' + scope.size());
        List<SObject> shares = new List<SObject>();
        try{
            shares.addAll(RI_SharingModel.buildAgencyShares(scope, Inbound_Lead_Form__c.OwnerId, new RI_SharingModel.IBLFShareBuilder()));
            Logger.info('Share insert count: ' + shares.size());
            insert shares;
        }catch(Exception e){
            Logger.error('Error occured while building shares.');
            Logger.error(e.getMessage());
        }
        Logger.saveLog();
    }

    public void finish(Database.BatchableContext batchableContext) {
        Logger.setParentLogTransactionId(originalLogTransactionId);
        Logger.info('End of IBLF Sharing Job for: ' + userId);
        Logger.saveLog();
    }
}