/**
 * This class implements a batch job and schedulable job to identify and flag unresolved issues in call logs.
 *
 * NOTE — DISABLED: 'Unresolved_Issue' was removed from the Engagement_Related_Risk__c
 * picklist (per the current Smart Filters spec it belongs on Service_Related_Risks__c,
 * which doesn't yet exist on master). Running this batch as-is would throw DML errors
 * trying to write a value that the picklist no longer accepts.
 *
 * The original logic is preserved below as a comment block. Re-enable (and retarget the
 * write to Service_Related_Risks__c) once that field is created.
 *
 * Original behavior:
 * 1. Retrieves all Call_Log__c records with a customer number.
 * 2. Calculates resolution rates per customer number.
 * 3. Flags customer numbers with ≤ 25% resolution rate.
 * 4. Identifies associated accounts via Call_Log_Junction__c.
 * 5. Updates related VRNA__Policy__c records by adding the 'Unresolved_Issue' flag.
 **/
@SuppressWarnings('PMD.ApexCRUDViolation')
public class RI_UnresolvedIssueRiskFlagging implements Database.Batchable<sObject>, Schedulable {
    /**
     * Starts the batch job. Returns an empty query so the batch processes nothing
     * while still allowing the class to be scheduled / invoked without errors.
     **/
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        Logger.info('RI_UnresolvedIssueRiskFlagging Batch Started (no-op)');
        Logger.saveLog();
        return Database.getQueryLocator('SELECT Id FROM Call_Log__c WHERE Id = NULL');
    }

    /**
     * No-op execute. Original logic preserved in the comment block at the bottom of this file.
     **/
    public void execute(Database.BatchableContext batchableContext, List<Call_Log__c> callLogs) {
        // Disabled until Service_Related_Risks__c field exists and the write is retargeted.
    }

    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('RI_UnresolvedIssueRiskFlagging Batch Completed (no-op)');
        Logger.saveLog();
    }

    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this);
    }

    /*
     * --------------------------------------------------------------------------
     * Original implementation preserved below. Re-enable once Service_Related_Risks__c
     * exists and rewrite the policy update to target that field instead of
     * Engagement_Related_Risk__c.
     * --------------------------------------------------------------------------
     *
     * public Database.QueryLocator startLegacy(Database.BatchableContext batchableContext) {
     *     Logger.info('RI_UnresolvedIssueRiskFlagging Batch Started');
     *     Logger.saveLog();
     *     return Database.getQueryLocator(
     *         'SELECT Id, Resolution__c, Customer_Number__c FROM Call_Log__c WHERE Customer_Number__c != null'
     *     );
     * }
     *
     * public void executeLegacy(Database.BatchableContext batchableContext, List<Call_Log__c> callLogs) {
     *     Map<String, Map<String, Integer>> callCounts = countCallLogs(callLogs);
     *     Set<String> flaggedPhoneNumbers = getFlaggedPhoneNumbers(callCounts);
     *     if (flaggedPhoneNumbers.isEmpty()) return;
     *     Set<Id> flaggedAccounts = getFlaggedAccounts(flaggedPhoneNumbers);
     *     if (flaggedAccounts.isEmpty()) return;
     *
     *     List<VRNA__Policy__c> policyList = new List<VRNA__Policy__c>();
     *
     *     for (VRNA__Policy__c policy : [
     *         SELECT Id, Engagement_Related_Risk__c
     *         FROM VRNA__Policy__c
     *         WHERE VRNA__Account__c IN :flaggedAccounts
     *     ]) {
     *         Set<String> riskSet = (!String.isBlank(policy.Engagement_Related_Risk__c))
     *             ? new Set<String>(policy.Engagement_Related_Risk__c.split(';'))
     *             : new Set<String>();
     *
     *         if (!riskSet.contains('Unresolved_Issue')) {
     *             riskSet.add('Unresolved_Issue');
     *             policy.Engagement_Related_Risk__c = String.join(new List<String>(riskSet), ';');
     *             policyList.add(policy);
     *         }
     *     }
     *
     *     if (!policyList.isEmpty()) {
     *         List<Database.SaveResult> results = Database.update(policyList, false);
     *         logSaveResults(results);
     *     }
     * }
     *
     * private static Map<String, Map<String, Integer>> countCallLogs(List<Call_Log__c> callLogs) {
     *     Map<String, Map<String, Integer>> callCounts = new Map<String, Map<String, Integer>>();
     *     for (Call_Log__c call : callLogs) {
     *         String customerNumber = call.Customer_Number__c;
     *         if (!callCounts.containsKey(customerNumber)) {
     *             callCounts.put(customerNumber, new Map<String, Integer>{ 'total' => 0, 'resolved' => 0 });
     *         }
     *         callCounts.get(customerNumber).put('total', callCounts.get(customerNumber).get('total') + 1);
     *         if (call.Resolution__c == 'Resolved') {
     *             callCounts.get(customerNumber).put('resolved', callCounts.get(customerNumber).get('resolved') + 1);
     *         }
     *     }
     *     return callCounts;
     * }
     *
     * private static Set<String> getFlaggedPhoneNumbers(Map<String, Map<String, Integer>> callCounts) {
     *     Set<String> flaggedPhoneNumbers = new Set<String>();
     *     for (String phoneNumber : callCounts.keySet()) {
     *         Map<String, Integer> counts = callCounts.get(phoneNumber);
     *         Integer totalCalls = counts.get('total');
     *         Integer resolvedCalls = counts.get('resolved');
     *         if (totalCalls > 0) {
     *             Decimal resolutionPercentage = (Decimal.valueOf(resolvedCalls) / Decimal.valueOf(totalCalls)) * 100;
     *             if (resolutionPercentage <= 25) flaggedPhoneNumbers.add(phoneNumber);
     *         }
     *     }
     *     return flaggedPhoneNumbers;
     * }
     *
     * private static Set<Id> getFlaggedAccounts(Set<String> flaggedPhoneNumbers) {
     *     Set<Id> accountIds = new Set<Id>();
     *     for (Call_Log_Junction__c junction : [
     *         SELECT Account__c
     *         FROM Call_Log_Junction__c
     *         WHERE Customer_Number__c IN :flaggedPhoneNumbers
     *     ]) {
     *         if (junction.Account__c != null) accountIds.add(junction.Account__c);
     *     }
     *     return accountIds;
     * }
     *
     * private void logSaveResults(List<Database.SaveResult> results) {
     *     List<String> errorMessages = new List<String>();
     *     for (Database.SaveResult result : results) {
     *         if (!result.isSuccess()) {
     *             errorMessages.add('Failed to save record. Errors: ' + result.getErrors());
     *         }
     *     }
     *     if (!errorMessages.isEmpty()) {
     *         Logger.error(String.join(errorMessages, '\n'));
     *         Logger.saveLog();
     *     }
     * }
     */
}
