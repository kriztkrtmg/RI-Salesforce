public without sharing class RI_DeleteSharesBatch implements Database.Batchable<SObject>, Database.Stateful {
    String logTransactionId;
    final String MANUAL_ROW_CAUSE = 'Manual';
    Set<Id> finalUserIds;
    public DeleteSharesBatch(){
        logTransactionId = Logger.getTransactionId();
        Logger.info('Start of Delete Shares Job.');
        Logger.saveLog();
        finalUserIds = new Set<Id>();
    }

    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        //Causes a table scan, make exclusive if query is too slow
        return Database.getQueryLocator([
            SELECT Id, User_Id__c 
            FROM User_Sharing_Job__c
            WHERE Status__c = 'New'
            ORDER BY CreatedDate
        ]);
    }

    public void execute(Database.BatchableContext batchableContext, List<User_sharing_Job__c> scope) {
        Logger.setParentLogTransactionId(logTransactionId);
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

        List<LeadShare> leadShares = [SELECT Id FROM LeadShare WHERE RowCause = :MANUAL_ROW_CAUSE AND
                                                                UserOrGroupId IN :userIds];
        Logger.info('Lead Shares to Delete: ' + leadShares.size());

        List<OpportunityShare> opportunityShares = [SELECT Id FROM OpportunityShare WHERE RowCause = :MANUAL_ROW_CAUSE AND 
                                                                                    UserOrGroupId IN :userIds];
        Logger.info('Opportunity Shares to Delete: ' + opportunityShares.size());
        Boolean exceptionThrown = false;
        try{
            delete accShares;
            delete leadShares;
            delete opportunityShares;
        }catch(Exception e){
            exceptionThrown = true;
            Logger.error('Error occured while deleting shares.');
            Logger.error(e.getMessage());
        }
        if(!exceptionThrown){
            for(User_Sharing_Job__c job : jobUpdates){
                job.Status__c = 'Complete';
                job.Log_Id__c = logTransactionId;
                finalUserIds.add(job.User_Id__c); //Non-errored users
            }
        }
        update jobUpdates;
        Logger.saveLog();
    }

    public void finish(Database.BatchableContext batchableContext) {
        for(Id job : finalUserIds){
            scheduleBatchesFor(job);
        }
        Logger.setParentLogTransactionId(logTransactionId);
        Logger.info('End of Delete Shares Job');
        Logger.saveLog();
    }

    void scheduleBatchesFor(String userId){
        if(!Test.isRunningTest()){
            //Accounts
            // System.scheduleBatch(
            //     new AccountSharingBatch(userId, logTransactionId), //Job
            //     'Account Sharing Batch: ' + userId, //Job Name
            //     2 // Minutes from now. 
            // );
            // System.scheduleBatch(
            //     new AgencyObjectSharingBatch(userId, Account.SObjectType, logTransactionId), //Job
            //     'Account Agency Sharing Batch: ' + userId, //Job Name
            //     2 //Minutes from now.
            // );

            // //Leads
            // System.scheduleBatch(
            //     new LeadSharingBatch(userId, logTransactionId), //Job
            //     'Lead Sharing Batch: ' + userId, //Job Name
            //     2 //Minutes from now.
            // );
            // System.scheduleBatch(
            //     new AgencyObjectSharingBatch(userId, Lead.SObjectType, logTransactionId), //Job
            //     'Lead Agency Sharing Batch: ' + userId, //Job Name
            //     2 //Minutes from now.
            // );

            // //Opportunities
            // System.scheduleBatch(
            //     new OpportunitySharingBatch(userId, logTransactionId), //Job
            //     'Opportunity Sharing Batch: ' + userId, //Job Name
            //     2 //Minutes from now.
            // );
            // System.scheduleBatch(
            //     new AgencyObjectSharingBatch(userId, Opportunity.SObjectType, logTransactionId), //Job
            //     'Opportunity Agency Sharing Batch: ' + userId, //Job Name
            //     2 //Minutes from now.
            // );
        }
    }
}