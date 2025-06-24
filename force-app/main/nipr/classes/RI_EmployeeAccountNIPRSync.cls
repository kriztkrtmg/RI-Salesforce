/**
 * @class RI_EmployeeAccountNIPRSync
 * @description Utility class that handles the synchronization of employee account data with NIPR (National Insurance Producer Registry).
 * This class provides functionality to asynchronously sync agent records with NIPR when their National Producer Number is updated
 * or when new employee accounts are created.
 *
 * @author Binod Mishra
 * @created 2024
 */
public with sharing class RI_EmployeeAccountNIPRSync {
    /**
     * @description Asynchronously synchronizes agent records with NIPR (National Insurance Producer Registry).
     *
     * <p>This method performs a callout and is executed in a future context to avoid blocking the main transaction.
     * It filters `Account` records based on the provided set of IDs and only processes accounts that:
     * - Have a non-null National Producer Number,
     * - Are marked as active employees,
     * - Belong to the 'Employee' record type.</p>
     *
     * <p>For each eligible account, a `RI_AgentSyncEntityRequest` is created and added to a list.
     * If the list is not empty, the batch scheduler sends a serialized JSON payload for synchronization.</p>
     *
     * @param accountIds A set of Account record IDs to be checked and synchronized with NIPR.
     * @throws AuraHandledException If there are any issues during the synchronization process.
     */
    @future(callout=true)
    public static void syncNIPR(Set<Id> accountIds) {
        logger.info('Sync NIPR requested for accounts: ' + accountIds);

        if (!Schema.sObjectType.Account.isAccessible()) {
            return;
        }
        List<Account> accounts = [
            SELECT Id, National_Producer_Number__c, VRNA__Active_Employee__c, RecordTypeId
            FROM Account
            WHERE Id IN :accountIds
        ];

        List<RI_AgentSyncEntityRequest> agentSyncEntityRequests = new List<RI_AgentSyncEntityRequest>();
        Id employeeRTId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('Employee')
            .getRecordTypeId();

        for (Account account : accounts) {
            if (
                account.National_Producer_Number__c == null ||
                account.VRNA__Active_Employee__c == false ||
                account.RecordTypeId != employeeRTId
            ) {
                continue;
            }

            RI_AgentSyncEntityRequest req = new RI_AgentSyncEntityRequest();
            req.agentId = account.Id;
            req.npm = account.National_Producer_Number__c;
            agentSyncEntityRequests.add(req);
        }

        if (!agentSyncEntityRequests.isEmpty()) {
            logger.info('SYNC NIPR Callout for accounts: ' + agentSyncEntityRequests);

            RI_AgentSyncBatchScheduler.sendAgentSyncRequest(JSON.serialize(agentSyncEntityRequests));
        } else {
            logger.info('SYNC NIPR Callout skipped for accounts: ' + accountIds);
        }

        Logger.saveLog();
    }
}
