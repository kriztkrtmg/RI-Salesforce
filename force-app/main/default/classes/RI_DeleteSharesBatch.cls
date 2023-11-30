public without sharing class RI_DeleteSharesBatch implements Database.Batchable<SObject>, Database.Stateful {
    final String MANUAL_ROW_CAUSE = 'Manual';
    final String RETAIL_AGENCY_TYPE = 'Retail';
    List<User_Sharing_Job__c> finalUsers;
    public RI_DeleteSharesBatch(){
        finalUsers = new List<User_Sharing_Job__c>();
    }

    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        //Causes a table scan, make exclusive if query is too slow
        return Database.getQueryLocator([
            SELECT Id, User_Id__c, Sharing_Type__c 
            FROM User_Sharing_Job__c
            WHERE Status__c = 'New'
            ORDER BY CreatedDate
        ]);
    }

    public void execute(Database.BatchableContext batchableContext, List<User_Sharing_Job__c> scope) {
        Logger.info('Start of Delete Shares Job.');
        Logger.info('Start of chunk: ' + scope[0].Id);
        Logger.info('Size of chunk: ' + scope.size());
        List<User_Sharing_Job__c> jobUpdates = new List<User_Sharing_Job__c>();
        Set<Id> userIds = new Set<Id>();
        for(User_Sharing_Job__c job : scope){
            job.Status__c = 'Error'; //Default it here, change to complete if the job doesn't error.
            jobUpdates.add(job);
            userIds.add(job.User_Id__c);
        }
        
        List<AccountShare> accShares = [SELECT Id FROM AccountShare WHERE RowCause = :MANUAL_ROW_CAUSE AND
                                                                    UserOrGroupId IN :userIds];
        Logger.info('Account Shares to Delete: ' + accShares.size());

        List<Inbound_Lead_Form__Share> iblfShares = [SELECT Id FROM Inbound_Lead_Form__Share WHERE RowCause = :MANUAL_ROW_CAUSE AND
                                                                UserOrGroupId IN :userIds];
        Logger.info('IBLF Shares to Delete: ' + iblfShares.size());

        Boolean exceptionThrown = false;
        try{
            delete accShares;
            delete iblfShares;
        }catch(Exception e){
            exceptionThrown = true;
            Logger.error('Error occured while deleting shares.');
            Logger.error(e.getMessage());
        }
        if(!exceptionThrown){
            for(User_Sharing_Job__c job : jobUpdates){
                job.Status__c = 'Complete';
                job.Log_Id__c = Logger.getTransactionId();
                finalUsers.add(job); //Non-errored users
            }
        }
        update jobUpdates;
        Logger.saveLog();
    }

    public void finish(Database.BatchableContext batchableContext) {
        for(User_Sharing_Job__c job : finalUsers){
            scheduleBatchesFor(job);
        }
    }

    void scheduleBatchesFor(User_Sharing_Job__c job){
        Id userId = job.User_Id__c;
        if(!Test.isRunningTest()){
            /** 
             * These jobs share the users objects with the agency
             * */
            System.scheduleBatch(
                new RI_AccountSharingBatch(userId,  job.Sharing_Type__c), //Job
                'Account Sharing Batch: ' + userId, //Job Name
                2 // Minutes from now. 
            );
            System.scheduleBatch(
                new RI_IBLFSharingBatch(userId,  job.Sharing_Type__c), //Job
                'IBLF Sharing Batch: ' + userId, //Job Name
                2 //Minutes from now.
            );
            /**
             * These share all objects from the agency to the user
             */
            if(job.Sharing_Type__c == RETAIL_AGENCY_TYPE){
                System.scheduleBatch(
                    new RI_AgencyObjectSharingBatch(userId, Inbound_Lead_Form__c.SObjectType), //Job
                    'IBLF Agency Sharing Batch: ' + userId, //Job Name
                    2 //Minutes from now.
                );
                System.scheduleBatch(
                    new RI_AgencyObjectSharingBatch(userId, Account.SObjectType), //Job
                    'Account Agency Sharing Batch: ' + userId, //Job Name
                    2 //Minutes from now.
                );
            }
        }
    }
}