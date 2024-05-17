@SuppressWarnings('PMD.EmptyStatementBlock')
public class RI_PartnerStageScheduler implements Database.Batchable<sObject>, Schedulable {

    public void execute(SchedulableContext sc) {
        Database.executeBatch(this);
    }

    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        return Database.getQueryLocator('SELECT Id, Name, CreatedDate FROM Partner__c');
    }

    public void execute(Database.BatchableContext batchableContext, List<Partner__c> partners) {
        List<Partner__c> partnersToUpdate = new List<Partner__c>();
        Date sixtyDaysAgo = Date.today().addDays(-60);
        Date thirtyDaysAgo = Date.today().addDays(-30);

        // Map to store lead count within the last 30 days for each partner
        Map<Id, Integer> partnerLeadCountMap = new Map<Id, Integer>();

        // Count leads for each partner
        for (Account account : [SELECT Partner__c, CreatedDate
                                FROM Account
                                WHERE CreatedDate >= :thirtyDaysAgo AND Partner__c != null]) {
            if (partnerLeadCountMap.containsKey(account.Partner__c)) {
                partnerLeadCountMap.put(account.Partner__c, partnerLeadCountMap.get(account.Partner__c) + 1);
            } else {
                partnerLeadCountMap.put(account.Partner__c, 1);
            }
        }

        // Update partner stages
        updatePartnerStages(partners, partnerLeadCountMap, sixtyDaysAgo);
    }

    private void updatePartnerStages(List<Partner__c> partners, Map<Id, Integer> leadCountMap, Date sixtyDaysAgo) {
        List<Partner__c> partnersToUpdate = new List<Partner__c>();

        for (Partner__c partner : partners) {
            if (partner.CreatedDate >= sixtyDaysAgo) {
                partner.Stage__c = 'Engaging';
            } else {
                Integer leadCount = leadCountMap.get(partner.Id) != null ? leadCountMap.get(partner.Id) : 0;

                if (leadCount == 0) {
                    partner.Stage__c = 'Inactive';
                } else if (leadCount > 0 && leadCount <= 3) {
                    partner.Stage__c = 'In-play';
                } else if (leadCount > 3) {
                    partner.Stage__c = 'Active';
                } else {
                    continue;
                }
            }

            partnersToUpdate.add(partner);
        }

        update partnersToUpdate;
    }

    public void finish(Database.BatchableContext batchableContext) {
    }
}
