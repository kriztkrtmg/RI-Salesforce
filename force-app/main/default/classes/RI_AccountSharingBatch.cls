@SuppressWarnings( 'PMD.EmptyStatementBlock' )
public without sharing class RI_AccountSharingBatch implements Database.Batchable<SObject>, Database.Stateful {
    final String HIVE_PLATFORM_TYPE = 'Hive/Platform';
    final String SUBPRODUCER_ROLE = 'Subproducer';
    private String userId;
    private String sharingType;
    public RI_AccountSharingBatch(String uId,  String shareType) {
        this.userId = uId;
        this.sharingType = shareType;
    }

    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        return Database.getQueryLocator([
            SELECT Id, OwnerId 
            FROM Account
            WHERE OwnerId = :userId
            ORDER BY Id
        ]);
    }

    public void execute(Database.BatchableContext batchableContext, List<Account> scope) {
        Logger.info('Start of Account Sharing Job for: ' + userId);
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
            shares.addAll(RI_SharingModel.buildRetailShares(scope, Account.OwnerId, new RI_SharingModel.AccountShareBuilder()));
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
    }
}