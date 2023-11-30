public with sharing class RI_IBLFSharingBatch implements Database.Batchable<SObject>, Database.Stateful {
    private String userId;
    private String originalLogTransactionId;
    private String sharingType;
    public RI_IBLFSharingBatch(String uId, String parentLogId, String shareType) {
        this.userId = uId;
        this.originalLogTransactionId = parentLogId;
        this.sharingType = shareType;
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
        if(sharingType == HIVE_PLATFORM_TYPE){
            Agency_Member__c ownerMember  = new RI_AgencyMemberSelector()
                                                .getMembersByUserIds(new List<Id>{userId})
                                                .queryData()[0];
            List<Agency_Member__c> hiveManager = new RI_AgencyMemberSelector()
                                                .getHiveManagersByAgencyIds(new List<Id>{ownerMember.Agency__c})
                                                .queryData();
            if(!hiveManager.isEmpty()){
                //No matter what the records get shared with the hive manager
                shares.addAll(RI_SharingModel.buildSharesForUser(hiveManager[0].User__c, scope, new RI_SharingModel.AccountShareBuilder()));
            }
            if(ownerMember.Agency_Member_Role__c == SUBPRODUCER_ROLE){
                //If you are subproducer share your records with your primary as well. 
                shares.addAll(RI_SharingModel.buildSharesForUser(ownerMember.Primary_Producer__c, scope, new RI_SharingModel.AccountShareBuilder()));
            }
        }else{
            shares.addAll(RI_SharingModel.buildRetailShares(scope, Inbound_Lead_Form__c.OwnerId, new RI_SharingModel.IBLFShareBuilder()));
        }
        try{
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