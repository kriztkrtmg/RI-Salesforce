public without sharing class RI_AccountSharingBatch {
    private String userId;
    private String originalLogTransactionId;
    public AccountSharingBatch(String uId, String parentLogId) {
        userId = uId;
        originalLogTransactionId = parentLogId;
        Logger.setParentLogTransactionId(originalLogTransactionId);
        Logger.info('Start of Account Sharing Job for: ' + userId);
        Logger.saveLog();
    }

    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        //Causes a table scan, make exclusive if query is too slow
        return Database.getQueryLocator([
            SELECT Id, OwnerId 
            FROM Account
            WHERE OwnerId = :userId
            AND RecordTypeId != :ACCOUNT_BD_RT 
            ORDER BY Id
        ]);
    }

    public void execute(Database.BatchableContext batchableContext, List<Account> scope) {
        Logger.setParentLogTransactionId(originalLogTransactionId);
        Logger.info('Start of chunk: ' + scope[0].Id);
        Logger.info('Size of chunk: ' + scope.size());
        List<SObject> shares = new List<SObject>();
        try{
            shares.addAll(RI_SharingModel.buildAgencyShares(scope, Account.OwnerId, new SharingModel.AccountShareBuilder()));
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
        Logger.info('End of Account Sharing Job for: ' + userId);
        Logger.saveLog();
    }
}