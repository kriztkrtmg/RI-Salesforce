public class RI_PolicyIssuingBillingBatch implements Database.Batchable<sObject> {
    private Map<Id, List<Id>> policyIssuingBillingMap;

    public RI_PolicyIssuingBillingBatch(Map<Id, List<Id>> policyIcoPpeMap) {
        this.policyIssuingBillingMap = policyIssuingBillingMap;
    }

    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        List<Id> policyIds = new List<Id>();
        for (Id policyId : policyIssuingBillingMap.keySet()) {
            policyIds.add(policyId);
        }

        String query = 'SELECT Id, Name, VRNA__Issuing_Carrier__c, VRNA__Billing_Company__c FROM VRNA__Policy__c WHERE Id IN :policyIds';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext context, List<VRNA__Policy__c> policies) {
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

        for (VRNA__Policy__c policy : policies) {
            if (policyIssuingBillingMap.containsKey(policy.Id)) {
                List<Id> issuingBillingIds = policyIssuingBillingMap.get(policy.Id);
                if (issuingBillingIds.size() == 2) {
                    policy.VRNA__Issuing_Carrier__c = issuingBillingIds[0];
                    policy.VRNA__Billing_Company__c = issuingBillingIds[1];
                }
            }
            policiesToUpdate.add(policy);
        }

        if (!policiesToUpdate.isEmpty()) {
            List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);

            Logger.info('RI_PolicyIssuingBilling Batch');
            Logger.info(JSON.serialize(updateResults));
            Logger.saveLog();
        }
    }

    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('RI_PolicyIssuingBillingBatch Batch Completed');
        Logger.saveLog();
    }
}