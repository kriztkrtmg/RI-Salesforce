/**
 * @description       : Batch and Schedulable class to automate Partner stage updates based on lead activity.
 * @author            : Sushant Babu Luitel
 * @group             :
 * @last modified on  : 07-01-2025
 * @last modified by  : Sushant Babu Luitel
 **/
public class RI_PartnerBankScheduler implements Database.Batchable<sObject>, Schedulable {
    /**
     * @description Executes the batch job when scheduled
     * @param sc The SchedulableContext for the scheduled job
     */
    public void execute(SchedulableContext sc) {
        Database.executeBatch(this);
    }

    /**
     * @description Returns the query locator for partners to process
     * @param bc The BatchableContext for the batch job
     * @return Database.QueryLocator Query for claimed Partner Bank partners in Nurturing or Inactive stages
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        if (!Schema.sObjectType.Partner__c.isAccessible()) {
            return Database.getQueryLocator('SELECT Id FROM Partner__c WHERE Id = null');
        }
        return Database.getQueryLocator(
            'SELECT Id, Name, Stage__c, Claim_Status__c, Partner_Bank__c, OwnerId, LastModifiedDate, Last_Claimed_Date__c ' +
                'FROM Partner__c ' +
                'WHERE Claim_Status__c = \'Claimed\' ' +
                'AND Partner_Bank__c = true ' +
                'AND (Stage__c = \'Nurturing\' OR Stage__c = \'Inactive\' OR Stage__c = \'Active\')'
        );
    }

    /**
     * @description Processes partners and updates their claim status to return them to Bank based on lead activity
     * @param bc The BatchableContext for the batch job
     * @param partners List of partners to process and potentially return to Bank
     */
    public void execute(Database.BatchableContext bc, List<Partner__c> partners) {
        if (
            partners.isEmpty() ||
            !Schema.sObjectType.Partner__c.isAccessible() ||
            !Schema.sObjectType.Partner__c.isUpdateable()
        ) {
            return;
        }

        List<Partner__c> partnersToReturnToBank = getPartnersToReturnToBank(partners);

        if (!partnersToReturnToBank.isEmpty()) {
            updatePartnersToBank(partnersToReturnToBank);
        }
    }

    /**
     * @description Gets the partners to return to bank
     * @param partners List of partners to process and potentially return to Bank
     * @return List<Partner__c> List of partners to return to bank
     */
    private List<Partner__c> getPartnersToReturnToBank(List<Partner__c> partners) {
        Date thirtyDaysAgo = Date.today().addDays(-30);
        Set<Id> partnerIds = new Map<Id, Partner__c>(partners).keySet();

        Set<Id> partnersWithRecentActivity = getPartnersWithRecentActivity(thirtyDaysAgo, partnerIds);
        User systemUser = getSystemUser();

        List<Partner__c> partnersToReturnToBank = new List<Partner__c>();

        for (Partner__c partner : partners) {
            if (shouldReturnPartnerToBank(partner, partnersWithRecentActivity, thirtyDaysAgo)) {
                preparePartnerForBank(partner, systemUser);
                partnersToReturnToBank.add(partner);
            }
        }

        return partnersToReturnToBank;
    }

    /**
     * @description Gets partners with recent activity
     * @param thirtyDaysAgo Date threshold for recent activity
     * @param partnerIds Set of partner IDs to check
     * @return Set<Id> Set of partner IDs with recent activity
     */
    private Set<Id> getPartnersWithRecentActivity(Date thirtyDaysAgo, Set<Id> partnerIds) {
        Set<Id> partnersWithRecentActivity = new Set<Id>();
        for (Account lead : [
            SELECT Id, Partner__c, CreatedDate
            FROM Account
            WHERE CreatedDate >= :thirtyDaysAgo AND Partner__c IN :partnerIds AND Partner__c != NULL
        ]) {
            partnersWithRecentActivity.add(lead.Partner__c);
        }
        return partnersWithRecentActivity;
    }

    /**
     * @description Gets the system user
     * @return User System administrator user
     */
    private User getSystemUser() {
        return [
            SELECT Id, ProfileId, Profile.Name, Name
            FROM User
            WHERE Profile.Name = 'System Administrator' AND Name = 'Renegade System'
            LIMIT 1
        ];
    }

    /**
     * @description Determines if a partner should be returned to bank
     * @param partner The partner to evaluate
     * @param partnersWithRecentActivity Set of partner IDs with recent activity
     * @param thirtyDaysAgo Date threshold for evaluation
     * @return Boolean true if partner should be returned to bank
     */
    private Boolean shouldReturnPartnerToBank(
        Partner__c partner,
        Set<Id> partnersWithRecentActivity,
        Date thirtyDaysAgo
    ) {
        return !partnersWithRecentActivity.contains(partner.Id) &&
            isValidStageForReturn(partner.Stage__c) &&
            partner.Partner_Bank__c == true &&
            partner.Claim_Status__c == 'Claimed' &&
            partner.Last_Claimed_Date__c <= thirtyDaysAgo;
    }

    /**
     * @description Checks if the partner stage is valid for returning to bank
     * @param stage The partner stage to check
     * @return Boolean true if stage is valid for return
     */
    private Boolean isValidStageForReturn(String stage) {
        return stage == 'Nurturing' || stage == 'Inactive' || stage == 'Active';
    }

    /**
     * @description Prepares partner for return to bank by setting appropriate field values
     * @param partner The partner to prepare
     * @param systemUser The system user to assign as owner
     */
    private void preparePartnerForBank(Partner__c partner, User systemUser) {
        partner.Claim_Status__c = 'Unclaimed';
        partner.OwnerId = systemUser.Id;
        partner.Stage__c = 'Nurturing';
        partner.Last_Claimed_Date__c = null;
        partner.Reason__c = null;
    }

    private void updatePartnersToBank(List<Partner__c> partnersToReturnToBank) {
        try {
            update partnersToReturnToBank;
        } catch (Exception e) {
            Logger.error('Error updating partners: ' + e.getMessage());
            Logger.saveLog();
        }
    }

    /**
     * @description Called when the batch job is finished
     * @param bc The BatchableContext for the batch job
     */
    public void finish(Database.BatchableContext bc) {
        Logger.info('RI_PartnerBankScheduler batch job completed');
        Logger.saveLog();
    }
}
