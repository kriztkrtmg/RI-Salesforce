@SuppressWarnings('PMD.EmptyStatementBlock')
public class RI_PartnerStageScheduler implements Database.Batchable<sObject>, Schedulable {

    public void execute(SchedulableContext sc) {
        Database.executeBatch(this);
    }
    
	List<AggregateResult> results = [ SELECT Partner__c, COUNT(Id) leadCount FROM Account WHERE CreatedDate >= LAST_N_DAYS:30 AND Partner__c != null GROUP BY Partner__c ];
    
    
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        return Database.getQueryLocator('SELECT Id, Name, CreatedDate FROM Partner__c');
    }

    public void execute(Database.BatchableContext batchableContext, List<Partner__c> partners) {
        
        // Map to store lead count within the last 30 days for each partner
        Map<Id, Integer> partnerLeadCountMap = new Map<Id, Integer>();
        
        List<AggregateResult> results = [ SELECT Partner__c, COUNT(Id) leadCount 
                                         FROM Account 
                                         WHERE CreatedDate >= LAST_N_DAYS:30 
                                         AND Partner__c != null 
                                         GROUP BY Partner__c ];

        // Count leads for each partner
        for (AggregateResult result : results) {
            partnerLeadCountMap.put((Id)result.get('Partner__c'), (Integer)result.get('leadCount'));
        }

        // Update partner stages
        updatePartnerStages(partners, partnerLeadCountMap);
    }

    private void updatePartnerStages(List<Partner__c> partners, Map<Id, Integer> leadCountMap) {
       	Date sixtyDaysAgo = Date.today().addDays(-60);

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
