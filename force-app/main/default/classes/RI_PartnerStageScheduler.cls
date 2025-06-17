/**
 * @description Batch and Schedulable class to automate Partner stage updates based on lead activity.
 * Stages are managed as follows:
 * - Active: At least 1 lead shared in the last 30 days
 * - Inactive: No leads shared in the last 60 days
 * - Dropped: Manually set by producers (not managed by automation)
 */
@SuppressWarnings('PMD.EmptyStatementBlock')
public class RI_PartnerStageScheduler implements Database.Batchable<sObject>, Schedulable {

    /**
     * @description Executes the batch job when scheduled
     * @param sc The SchedulableContext for the scheduled job
     */
    public void execute(SchedulableContext sc) {
        Database.executeBatch(this);
    }
    
    /**
     * @description Returns the query locator for partners to process
     * @param batchableContext The BatchableContext for the batch job
     * @return Database.QueryLocator Query for non-Dropped partners with required fields
     */
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        // Explicitly exclude Dropped partners from processing
        return Database.getQueryLocator('SELECT Id, Name, CreatedDate, Stage__c FROM Partner__c WHERE Stage__c != \'Dropped\'');
    }

    /**
     * @description Processes partners and updates their stages based on lead activity
     * @param batchableContext The BatchableContext for the batch job
     * @param partners List of partners to process and update
     */
    public void execute(Database.BatchableContext batchableContext, List<Partner__c> partners) {
        if (partners.isEmpty()) {
            return;
        }
        
        Map<Id, Integer> leadsLast30Days = new Map<Id, Integer>();
        Map<Id, Integer> leadsLast60Days = new Map<Id, Integer>();
        
        for (Partner__c partner : partners) {
            leadsLast30Days.put(partner.Id, 0);
            leadsLast60Days.put(partner.Id, 0);
        }

        // Get all leads from last 60 days in one query
        for (Account lead : [
            SELECT Id, Partner__c, CreatedDate 
            FROM Account 
            WHERE CreatedDate >= LAST_N_DAYS:60 
            AND Partner__c IN :partners 
            AND Partner__c != null
        ]) {
            Id partnerId = lead.Partner__c;
            leadsLast60Days.put(partnerId, leadsLast60Days.get(partnerId) + 1);
            
            if (lead.CreatedDate >= Date.today().addDays(-30)) {
                leadsLast30Days.put(partnerId, leadsLast30Days.get(partnerId) + 1);
            }
        }
        updatePartnerStages(partners, leadsLast30Days, leadsLast60Days);
    }

    /**
     * @description Updates partner stages based on lead activity and partner age
     * @param partners List of partners to update
     * @param leadsLast30Days Map of partner IDs to their lead count in last 30 days
     * @param leadsLast60Days Map of partner IDs to their lead count in last 60 days
     */
    private void updatePartnerStages(List<Partner__c> partners, 
                                    Map<Id, Integer> leadsLast30Days,
                                    Map<Id, Integer> leadsLast60Days) {
        List<Partner__c> partnersToUpdate = new List<Partner__c>();

        for (Partner__c partner : partners) {
            // Double-check that partner isn't Dropped 
            if (partner.Stage__c == 'Dropped') {
                continue;
            }

            String newStage = null;
            Integer leadCount30Days = leadsLast30Days.get(partner.Id);
            Integer leadCount60Days = leadsLast60Days.get(partner.Id);
            
            if (partner.Stage__c == null) {
                newStage = 'Nurturing';
            } 
            else if (leadCount30Days >= 1) {
                newStage = 'Active';
            } 
            else if (leadCount60Days == 0) {
                newStage = 'Inactive';
            }
            
            if (newStage != null && newStage != partner.Stage__c) {
                partner.Stage__c = newStage;
                partnersToUpdate.add(partner);
            }
        }
		
        if (!partnersToUpdate.isEmpty()) {
            update partnersToUpdate;
        }
    }

    /**
     * @description Called when the batch job is finished
     * @param batchableContext The BatchableContext for the batch job
     */
    public void finish(Database.BatchableContext batchableContext) {
        
    }
}