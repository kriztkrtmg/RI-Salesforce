/**
 * This class implements a batch job and schedulable job to identify and flag unresolved issues in call logs.
 *
 * It works in the following steps:
 * 1. Retrieves all Call_Log__c records with a customer number.
 * 2. Calculates resolution rates per customer number.
 * 3. Flags customer numbers with ≤ 25% resolution rate.
 * 4. Identifies associated accounts via Call_Log_Junction__c.
 * 5. Updates related VRNA__Policy__c records by adding the 'Unresolved_Issue' flag under Engagement_Related_Risk__c.
 *
 * This job can be run as a batch process or scheduled for periodic execution.
 **/
@SuppressWarnings('PMD.ApexCRUDViolation')
public class RI_UnresolvedIssueRiskFlagging implements Database.Batchable<sObject>, Schedulable {
    /**
     * Starts the batch job. Retrieves Call_Log__c records that have a Customer Number.
     * This serves as the entry point for the batch process.
     *
     * @param batchableContext The batchable context passed by the system.
     * @return QueryLocator of Call_Log__c records with non-null Customer_Number__c.
     **/
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        Logger.info('RI_UnresolvedIssueRiskFlagging Batch Started');
        Logger.saveLog();
        return Database.getQueryLocator(
            'SELECT Id, Resolution__c, Customer_Number__c FROM Call_Log__c WHERE Customer_Number__c != null'
        );
    }

    /**
     * Processes a batch of Call_Log__c records:
     * - Computes resolution statistics per customer number.
     * - Flags phone numbers with ≤ 25% resolution rate.
     * - Identifies and updates related policies with an 'Unresolved_Issue' risk tag.
     *
     * @param batchableContext The batchable context passed by the system.
     * @param callLogs List of Call_Log__c records to process in this batch.
     **/
    public void execute(Database.BatchableContext batchableContext, List<Call_Log__c> callLogs) {
        // Map to store count of total and resolved calls per customer number
        Map<String, Map<String, Integer>> callCounts = countCallLogs(callLogs);

        // Identify phone numbers with ≤ 25% resolution rate
        Set<String> flaggedPhoneNumbers = getFlaggedPhoneNumbers(callCounts);

        if (flaggedPhoneNumbers.isEmpty()) {
            return; // No flagged phone numbers, exit early
        }

        // Get flagged accounts
        Set<Id> flaggedAccounts = getFlaggedAccounts(flaggedPhoneNumbers);

        if (flaggedAccounts.isEmpty()) {
            return; // No accounts, exit early
        }

        // Fetch Policies related to flagged Accounts
        List<VRNA__Policy__c> policyList = new List<VRNA__Policy__c>();

        for (VRNA__Policy__c policy : [
            SELECT Id, Engagement_Related_Risk__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c IN :flaggedAccounts
        ]) {
            Set<String> riskSet = (!String.isBlank(policy.Engagement_Related_Risk__c))
                ? new Set<String>(policy.Engagement_Related_Risk__c.split(';'))
                : new Set<String>();

            if (!riskSet.contains('Unresolved_Issue')) {
                riskSet.add('Unresolved_Issue');
                policy.Engagement_Related_Risk__c = String.join(new List<String>(riskSet), ';');
                policyList.add(policy);
            }
        }

        // Update policies if there are changes
        if (!policyList.isEmpty()) {
            List<Database.SaveResult> results = Database.update(policyList, false);
            logSaveResults(results);
        }
    }

    /**
     * Called once after all batch chunks are processed.
     * Logs the completion of the batch process.
     *
     * @param batchableContext The batchable context passed by the system.
     **/
    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('RI_UnresolvedIssueRiskFlagging Batch Completed');
        Logger.saveLog();
    }

    /**
     * Schedulable entry point. Triggers the batch job when scheduled.
     *
     * @param schedulableContext The context passed by the system when scheduled.
     **/
    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this); // Execute batch with defined size
    }

    /**
     * Counts total and resolved calls per customer number.
     *
     * @param callLogs List of Call_Log__c records to analyze.
     * @return Map of customer number → Map with 'total' and 'resolved' counts.
     **/
    private static Map<String, Map<String, Integer>> countCallLogs(List<Call_Log__c> callLogs) {
        Map<String, Map<String, Integer>> callCounts = new Map<String, Map<String, Integer>>();

        for (Call_Log__c call : callLogs) {
            String customerNumber = call.Customer_Number__c;

            // Initialize map if not present
            if (!callCounts.containsKey(customerNumber)) {
                callCounts.put(customerNumber, new Map<String, Integer>{ 'total' => 0, 'resolved' => 0 });
            }

            // Increment total calls
            callCounts.get(customerNumber).put('total', callCounts.get(customerNumber).get('total') + 1);

            // Increment resolved calls if applicable
            if (call.Resolution__c == 'Resolved') {
                callCounts.get(customerNumber).put('resolved', callCounts.get(customerNumber).get('resolved') + 1);
            }
        }
        return callCounts;
    }

    /**
     * Identifies phone numbers with resolution rate ≤ 25%.
     *
     * @param callCounts Map of customer number → Map with 'total' and 'resolved' call counts.
     * @return Set of customer numbers flagged as unresolved.
     **/
    private static Set<String> getFlaggedPhoneNumbers(Map<String, Map<String, Integer>> callCounts) {
        Set<String> flaggedPhoneNumbers = new Set<String>();

        for (String phoneNumber : callCounts.keySet()) {
            Map<String, Integer> counts = callCounts.get(phoneNumber);
            Integer totalCalls = counts.get('total');
            Integer resolvedCalls = counts.get('resolved');

            // Ensure totalCalls > 0 before calculating percentage
            if (totalCalls > 0) {
                Decimal resolutionPercentage = (Decimal.valueOf(resolvedCalls) / Decimal.valueOf(totalCalls)) * 100;
                if (resolutionPercentage <= 25) {
                    flaggedPhoneNumbers.add(phoneNumber);
                }
            }
        }
        return flaggedPhoneNumbers;
    }

    /**
     * Retrieves account IDs linked to flagged customer numbers from the junction object.
     *
     * @param flaggedPhoneNumbers Set of customer numbers with low resolution rate.
     * @return Set of related Account IDs.
     **/
    private static Set<Id> getFlaggedAccounts(Set<String> flaggedPhoneNumbers) {
        Set<Id> accountIds = new Set<Id>();

        for (Call_Log_Junction__c junction : [
            SELECT Account__c
            FROM Call_Log_Junction__c
            WHERE Customer_Number__c IN :flaggedPhoneNumbers
        ]) {
            if (junction.Account__c != null) {
                accountIds.add(junction.Account__c);
            }
        }
        return accountIds;
    }

    /**
     * Logs failed DML operations during policy updates.
     *
     * @param results List of SaveResult from the DML update operation.
     **/
    private void logSaveResults(List<Database.SaveResult> results) {
        List<String> errorMessages = new List<String>();
        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                errorMessages.add('Failed to save record. Errors: ' + result.getErrors());
            }
        }
        if (!errorMessages.isEmpty()) {
            Logger.error(String.join(errorMessages, '\n'));
            Logger.saveLog();
        }
    }
}
