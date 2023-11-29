@SuppressWarnings( 'PMD.ApexSOQLInjection' )
public without sharing class RI_AgencyObjectSharingBatch implements Database.Batchable<SObject>, Database.Stateful {
    private String userId;
    private String originalLogTransactionId;
    private RI_SharingModel.ShareBuilder builder;
    private Id businessDevRecordTypeId;
    private SObjectType objectType;
    public RI_AgencyObjectSharingBatch(String uId, SObjectType objType, String parentLogId) {
        this.userId = uId;
        this.originalLogTransactionId = parentLogId;
        this.objectType = objType;
        this.builder = getBuilder(objectType);
        Logger.setParentLogTransactionId(originalLogTransactionId);
        Logger.info('Start of '+String.valueOf(objectType)+' Agency Sharing Job for: ' + userId);
        Logger.saveLog();
    }

    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        Agency_Member__c newMember = new RI_AgencyMemberSelector()
                                        .getMembersByUserIds(new List<Id>{userId})
                                        .queryData()[0];
        List<Agency_Member__c> agencyMembers = new RI_AgencyMemberSelector()
                                                    .getMembersByAgencyId(newMember.Agency__c)
                                                    .queryData();
        List<Id> siblingOwnerIds = new List<Id>();
        for(Agency_Member__c agm : agencyMembers){
            if(agm.User__c != userId && !siblingOwnerIds.contains(agm.User__c)){
                siblingOwnerIds.add(agm.User__c);
            }
        }
        //Causes a table scan, make exclusive if query is too slow
        String qry = 'SELECT Id, OwnerId FROM ' + String.valueOf(objectType);
        qry += ' WHERE OwnerId != \'' + userId + '\'';
        qry += ' AND OwnerId IN (\'' +String.join(siblingOwnerIds, '\'),(\'')+ '\')';
        qry += ' ORDER BY Id';
        return Database.getQueryLocator(qry);
    }

    public void execute(Database.BatchableContext batchableContext, List<Account> scope) {
        Logger.setParentLogTransactionId(originalLogTransactionId);
        Logger.info('Start of chunk: ' + scope[0].Id);
        Logger.info('Size of chunk: ' + scope.size());
        List<SObject> shares = new List<SObject>();
        try{
            shares.addAll(RI_SharingModel.buildSharesForUser(userId, scope, builder));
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
        Logger.info('End of '+String.valueOf(objectType)+' Agency Sharing Job for: ' + userId);
        Logger.saveLog();
    }

    static RI_SharingModel.ShareBuilder getBuilder(SObjectType objType){
        String oType = String.valueOf(objType);
        switch on oType {
            when  'Account' {
                return new RI_SharingModel.AccountShareBuilder();
            }
        }
        return new RI_SharingModel.IBLFShareBuilder();
    }
}