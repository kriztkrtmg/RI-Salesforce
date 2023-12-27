public class RI_PolicyRenewBatch implements Database.Batchable<sObject>, Database.AllowsCallouts{
    List<Id> policyIds = new List<Id>();
    public RI_PolicyRenewBatch(List<Id> policyIds){
        this.policyIds = policyIds;
    }

    public Database.QueryLocator start(Database.BatchableContext batchableContext){
        
        String query = 'SELECT Id, Name, VRNA__Expiration_Date__c, RecordTypeId, VRNA__Effective_Date__c, OwnerId, VRNA__Account__c, VRNA__Account_Manager__c, VRNA__Primary_Producer__c, VRNA__Policy_Type__c, VRNA__Policy_Number__c, VRNA__Policy_Issuing_State_picklist__c ,VRNA__Department__c  FROM VRNA__Policy__c ' +
        'WHERE Id IN :policyIds ' +
        'AND RecordType.DeveloperName IN (\'Written_P_and_C\', \'Written_PL\', \'Written_CL_PL_LOB\', \'Written_PL_LOB\', \'Written_Benefits\') ' +
        'AND VRNA__Superseded_By__c = null ' +
        'AND Cloned_for_remarketing__c != true ' +
        'AND VRNA__Status__c != \'Cancelled\'';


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

}