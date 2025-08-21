/**
 * @description       : Batch and Schedulable class to automate Partner stage updates based on lead activity.
 * @author            : Sushant Babu Luitel
 * @group             :
 * @last modified on  : 08-20-2025
 * @last modified by  : Ranjan Koirala
 **/
public class RI_PartnerScheduler implements Database.Batchable<sObject>, Schedulable {
    /**
     * @description Executes the batch job
     * @param sc The SchedulableContext for the batch job
     */
    public void execute(SchedulableContext sc) {
        Database.executeBatch(this);
    }

    /**
     * @description Starts the batch job
     * @param bc The BatchableContext for the batch job
     * @return Database.QueryLocator The query locator for the batch job
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        if (!Schema.sObjectType.Partner__c.isAccessible()) {
            return Database.getQueryLocator('SELECT Id FROM Partner__c WHERE Id = null');
        }
        return Database.getQueryLocator(
            'SELECT Id, Stage__c, Total_Accounts_Referred__c, Total_Activities_Done__c, Total_Referred_Policies_Bound__c FROM Partner__c WHERE (Stage__c = \'Active\' OR Stage__c = \'Nurturing\')'
        );
    }

    /**
     * @description Executes the batch job
     * @param bc The BatchableContext for the batch job
     * @param partners The list of partners to update
     */
    public void execute(Database.BatchableContext bc, List<Partner__c> partners) {
        if (!isValidPartnersList(partners)) {
            return;
        }

        List<Partner__c> partnersToUpdate = getPartnersToUpdate(partners);
        update partnersToUpdate;
    }

    /**
     * @description Validates if the partners list is valid for processing
     * @param partners List of partners to validate
     * @return Boolean True if valid, false otherwise
     */
    private Boolean isValidPartnersList(List<Partner__c> partners) {
        return partners != null &&
            !partners.isEmpty() &&
            Schema.sObjectType.Partner__c.isAccessible() &&
            Schema.sObjectType.Partner__c.isUpdateable();
    }

    /**
     * @description Gets the list of partners to update with calculated statistics
     * @param partners List of partners to process
     * @return List<Partner__c> List of updated partners
     */
    private List<Partner__c> getPartnersToUpdate(List<Partner__c> partners) {
        Set<Id> partnerIds = extractPartnerIds(partners);
        RI_PartnerSchedulerHelper.PartnerStatistics stats = RI_PartnerSchedulerHelper.buildPartnerStatistics(
            partnerIds
        );

        List<Partner__c> partnersToUpdate = new List<Partner__c>();
        for (Partner__c partner : partners) {
            Partner__c updatedPartner = RI_PartnerSchedulerHelper.updatePartnerWithStatistics(
                partner,
                stats,
                partner.Id
            );
            partnersToUpdate.add(updatedPartner);
        }

        return partnersToUpdate;
    }

    /**
     * @description Extracts partner IDs from the list of partners
     * @param partners List of partners
     * @return Set<Id> Set of partner IDs
     */
    private Set<Id> extractPartnerIds(List<Partner__c> partners) {
        Set<Id> partnerIds = new Set<Id>();
        for (Partner__c partner : partners) {
            partnerIds.add(partner.Id);
        }
        return partnerIds;
    }

    /**
     * @description : Save the log for the batch job
     * @param bc The BatchableContext for the batch job
     */
    public void finish(Database.BatchableContext bc) {
        Logger.info('RI_PartnerScheduler batch job completed');
        Logger.saveLog();
    }
}
