/**
 * @description       : Batch and Schedulable class to automate Partner stage updates based on lead activity.
 * @author            : Sushant Babu Luitel
 * @group             :
 * @last modified on  : 08-20-2025
 * @last modified by  : Sushant Babu Luitel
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
        if (
            partners == null ||
            partners.isEmpty() ||
            !Schema.sObjectType.Partner__c.isAccessible() ||
            !Schema.sObjectType.Partner__c.isUpdateable()
        ) {
            return;
        }

        List<Partner__c> partnersToUpdate = getPartnersToUpdate(partners);
        if (Schema.sObjectType.Partner__c.isUpdateable()) {
            update partnersToUpdate;
        }
    }

    private List<Partner__c> getPartnersToUpdate(List<Partner__c> partners) {
        List<Partner__c> partnersToUpdate = new List<Partner__c>();
        for (Partner__c partner : partners) {
            Partner__c updatedPartner = getUpdatedPartner(partner);
            partnersToUpdate.add(updatedPartner);
        }
        return partnersToUpdate;
    }

    private Partner__c getUpdatedPartner(Partner__c partner) {
        if (Schema.sObjectType.Account.isAccessible()) {
            // Set the total accounts referred
            List<Account> totalAccountsReferred = [SELECT Id FROM Account WHERE Partner__c = :partner.Id];
            partner.Total_Accounts_Referred__c = totalAccountsReferred.size();

            // Set the total policies bound
            if (totalAccountsReferred.size() > 0 && Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                Integer totalPoliciesBound = getTotalPoliciesBound(totalAccountsReferred);
                partner.Total_Referred_Policies_Bound__c = totalPoliciesBound;
            }

            // Set the total activities done
            Integer totalEventsAssociated = getTotalEventsAssociated(totalAccountsReferred);
            Integer totalTasksAssociated = getTotalTasksAssociated(totalAccountsReferred);
            partner.Total_Activities_Done__c = totalEventsAssociated + totalTasksAssociated;
        }
        return partner;
    }

    private Integer getTotalPoliciesBound(List<Account> totalAccountsReferred) {
        if (totalAccountsReferred.isEmpty() || !Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return 0;
        }
        List<VRNA__Policy__c> totalPoliciesBound = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c IN :totalAccountsReferred
        ];
        return totalPoliciesBound.size();
    }

    private Integer getTotalEventsAssociated(List<Account> totalAccountsReferred) {
        if (Schema.sObjectType.Event.isAccessible()) {
            return [SELECT COUNT() FROM Event WHERE AccountId IN :totalAccountsReferred];
        }
        return 0;
    }

    private Integer getTotalTasksAssociated(List<Account> totalAccountsReferred) {
        if (Schema.sObjectType.Task.isAccessible()) {
            return [SELECT COUNT() FROM Task WHERE WhatId IN :totalAccountsReferred];
        }
        return 0;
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
