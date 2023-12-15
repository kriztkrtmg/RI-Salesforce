public class RI_PolicyRemarketScheduler implements Database.Batchable<sObject>, Database.AllowsCallouts, Schedulable{ 

    public Database.QueryLocator start(Database.BatchableContext batchableContext){
        Date expirationStartDate = System.today();
        Date expirationDateThresholdWrittenPC = expirationStartDate.addDays(90);
        Date expirationDateThresholdWrittenPL = expirationStartDate.addDays(45);
        String query = 'SELECT Id, Name, VRNA__Expiration_Date__c, RecordTypeId,VRNA__Effective_Date__c,OwnerId,VRNA__Account__c,VRNA__Account_Manager__c,VRNA__Primary_Producer__c,VRNA__Policy_Type__c,VRNA__Policy_Number__c,VRNA__Policy_Issuing_State_picklist__c,VRNA__Department__c FROM VRNA__Policy__c ' + 
                     'WHERE RecordType.DeveloperName IN (\'Written_P_and_C\', \'Written_PL\') ' + 
                     'AND VRNA__Superseded_By__c = null ' + 
                     'AND Cloned_for_remarketing__c != true ' + 
                     'AND ((RecordType.DeveloperName = \'Written_P_and_C\' AND VRNA__Expiration_Date__c = :expirationDateThresholdWrittenPC) ' + 
                     'OR (RecordType.DeveloperName = \'Written_PL\' AND VRNA__Expiration_Date__c = :expirationDateThresholdWrittenPL)) ' + 
                     'AND VRNA__Expiration_Date__c >= :expirationStartDate';

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies){
        List<VRNA__Policy__c> policiesToClone = new List<VRNA__Policy__c>();
        Map<VRNA__Policy__c, VRNA__Policy__c> originalVsCloned = new Map<VRNA__Policy__c, VRNA__Policy__c>();
        for (VRNA__Policy__c originalPolicy : policies){
            VRNA__Policy__c clonedPolicy = RI_PolicyHelper.getPolicyClonedForRemarket(originalPolicy);
            originalVsCloned.put(originalPolicy, clonedPolicy);
            policiesToClone.add(clonedPolicy);
        }
        if (!policiesToClone.isEmpty()){

            List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
            List<Database.SaveResult> insertResults = Database.insert (policiesToClone, false);
            for (VRNA__Policy__c original : originalVsCloned.keySet()){
                if (originalVsCloned.get(original).Id != null){
                    original.VRNA__Superseded_By__c = originalVsCloned.get(original).Id;
                    original.Cloned_for_remarketing__c = true;
                    policiesToUpdate.add(original);
                }
            }

            List<Database.SaveResult> updateResults = Database.update (policiesToUpdate, false);
            Logger.info('PolicyRemarketBatch Batch');
            Logger.info(JSON.serialize(insertResults));
            Logger.info(JSON.serialize(updateResults));
        }
        Logger.saveLog();
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('PolicyRemarketBatch Batch completed');
        Logger.saveLog();
    }
    
    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this);
    }

}