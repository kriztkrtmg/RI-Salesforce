@SuppressWarnings('PMD.EmptyStatementBlock')public class RI_PartnerStageScheduler implements Database.Batchable<sObject>, Schedulable{
    public void execute(SchedulableContext sc){
        Database.executeBatch(this);
    }

    public Database.QueryLocator start(Database.BatchableContext batchableContext){
        return Database.getQueryLocator('SELECT Id, Name, Last_Prospect_Created_Date__c FROM Partner__c');
    }

    public void execute(Database.BatchableContext batchableContext, List<Partner__c> partners){
        List<Partner__c> partnersToUpdate = new List<Partner__c>();
        Date ninetyDays = Date.today().addDays(-90);
        Date thirtyDays = Date.today().addDays(-30);

        // Map to Partner Id and lead count within 90 and 30 days
        Map<Id, Integer> activePartnerLeadCountMap = new Map<Id, Integer>();
        Map<Id, Integer> inPlayPartnerLeadCountMap = new Map<Id, Integer>();

        // Count leads for either Active or In-play partner
        for (Account account : [SELECT Partner__c, CreatedDate
                                FROM Account
                                WHERE CreatedDate >= :ninetyDays AND Partner__c != null]){

            if (account.CreatedDate >= thirtyDays){
                if (activePartnerLeadCountMap.containsKey(account.Partner__c)){
                    activePartnerLeadCountMap.put(account.Partner__c, activePartnerLeadCountMap.get(account.Partner__c) + 1);
                } else{
                    activePartnerLeadCountMap.put(account.Partner__c, 1);
                }
            }

            if (inPlayPartnerLeadCountMap.containsKey(account.Partner__c)){
                inPlayPartnerLeadCountMap.put(account.Partner__c, inPlayPartnerLeadCountMap.get(account.Partner__c) + 1);
            } else{
                inPlayPartnerLeadCountMap.put(account.Partner__c, 1);
            }
        }

        // Update partner stage
        updatePartnerStages(partners, activePartnerLeadCountMap, inPlayPartnerLeadCountMap);
    }

    private void updatePartnerStages(List<Partner__c> partners, Map<Id, Integer> activeLeadCountMap, Map<Id, Integer> inPlayLeadCountMap){

        // Check lead counts and set the partner stage
        List<Partner__c> partnersToUpdate = new List<Partner__c>();

        for (Partner__c partner : partners){

            if (activeLeadCountMap.get(partner.Id) >= 4){
                partner.Stage__c = 'Active';
            } else if (inPlayLeadCountMap.get(partner.Id) >= 1){
                partner.Stage__c = 'In-play';
            } else if (partner.Last_Prospect_Created_Date__c < Date.today().addDays(-90)){
                partner.Stage__c = 'Inactive';
            } else{
                continue;
            }

            partnersToUpdate.add(partner);
        }
        update partnersToUpdate;
    }

    public void finish(Database.BatchableContext batchableContext){
    }

}