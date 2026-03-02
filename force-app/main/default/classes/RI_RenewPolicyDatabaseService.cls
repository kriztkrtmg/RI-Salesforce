/**
 * @description Service class for handling database operations with error logging.
 * This class manages the DML operations for policy cloning and tracks failures
 * for reporting purposes.
 *
 * Key Features:
 * - Bulkified insert and update operations
 * - Partial success handling (allOrNone = false)
 * - Error collection and logging
 * - Returns failure map for upstream tracking
 *
 * @author Ranjan
 * @LastModifiedBy: Ranjan
 * @date 2025-06-02
 */
public with sharing class RI_RenewPolicyDatabaseService {
    /**
     * @description Clones policies and updates the original records with references to the cloned versions
     * @param policiesToClone List of policies to be cloned
     * @param originalVsCloned Map of original policies to their cloned versions
     * @return Map<Id, String> Map of original policy IDs to error messages for failures
     */
    public Map<Id, String> clonePoliciesAndUpdateOriginals(
        List<VRNA__Policy__c> policiesToClone,
        Map<VRNA__Policy__c, VRNA__Policy__c> originalVsCloned
    ) {
        Map<Id, String> failures = new Map<Id, String>();

        // Clone policies (insert) and collect failures
        Map<Integer, String> insertFailures = clonePolicies(policiesToClone);

        // Build update list and track insert failures against original policy IDs
        List<VRNA__Policy__c> policiesToUpdate = buildUpdateList(
            originalVsCloned,
            policiesToClone,
            insertFailures,
            failures
        );

        if (!policiesToUpdate.isEmpty()) {
            Map<Id, String> updateFailures = updatePolicies(policiesToUpdate);
            failures.putAll(updateFailures);
        }

        return failures;
    }

    /**
     * @description Builds list of policies to update based on successful clones
     * @param originalVsCloned Map of original to cloned policies
     * @param policiesToClone List of cloned policies (to get index)
     * @param insertFailures Map of index to error message for failed inserts
     * @param failures Map to populate with original policy ID to error message
     * @return List<VRNA__Policy__c> policies ready for update
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private List<VRNA__Policy__c> buildUpdateList(
        Map<VRNA__Policy__c, VRNA__Policy__c> originalVsCloned,
        List<VRNA__Policy__c> policiesToClone,
        Map<Integer, String> insertFailures,
        Map<Id, String> failures
    ) {
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

        // Create a reverse lookup: cloned policy index -> original policy
        Map<Integer, VRNA__Policy__c> indexToOriginal = new Map<Integer, VRNA__Policy__c>();
        Integer index = 0;
        for (VRNA__Policy__c original : originalVsCloned.keySet()) {
            indexToOriginal.put(index, original);
            index++;
        }

        // Track failed inserts against original policy IDs
        for (Integer failedIndex : insertFailures.keySet()) {
            VRNA__Policy__c original = indexToOriginal.get(failedIndex);
            if (original != null) {
                failures.put(original.Id, 'Insert failed: ' + insertFailures.get(failedIndex));
            }
        }

        // Build update list for successful inserts only
        index = 0;
        for (VRNA__Policy__c original : originalVsCloned.keySet()) {
            VRNA__Policy__c cloned = originalVsCloned.get(original);

            if (isValidForUpdate(cloned) && !insertFailures.containsKey(index)) {
                updateOriginalPolicyReferences(original, cloned);
                policiesToUpdate.add(original);
            }
            index++;
        }

        return policiesToUpdate;
    }

    /**
     * @description Checks if cloned policy is valid for updating original
     * @param cloned The cloned policy
     * @return Boolean true if valid
     */
    private Boolean isValidForUpdate(VRNA__Policy__c cloned) {
        return cloned != null && cloned.Id != null;
    }

    /**
     * @description Updates original policy with clone references
     * @param original The original policy
     * @param cloned The cloned policy
     */
    private void updateOriginalPolicyReferences(VRNA__Policy__c original, VRNA__Policy__c cloned) {
        original.VRNA__Superseded_By__c = cloned.Id;
        original.Cloned_for_remarketing__c = true;
    }

    /**
     * @description Inserts cloned policies into the database
     * @param policiesToClone List of policies to be cloned
     * @return Map<Integer, String> Map of index to error message for failed inserts
     */
    private Map<Integer, String> clonePolicies(List<VRNA__Policy__c> policiesToClone) {
        List<Database.SaveResult> results = Database.insert(policiesToClone, false);
        return collectIndexedErrors(results, 'insert');
    }

    /**
     * @description Updates the original policies with references to their cloned versions
     * @param policiesToUpdate List of policies to be updated
     * @return Map<Id, String> Map of policy ID to error message for failed updates
     */
    private Map<Id, String> updatePolicies(List<VRNA__Policy__c> policiesToUpdate) {
        List<Database.SaveResult> results = Database.update(policiesToUpdate, false);
        return collectIdBasedErrors(results, policiesToUpdate, 'update');
    }

    /**
     * @description Collects errors indexed by position in the list
     * @param results List of Database.SaveResult objects to process
     * @param operation String describing the operation type
     * @return Map<Integer, String> Map of index to error message
     */
    private Map<Integer, String> collectIndexedErrors(List<Database.SaveResult> results, String operation) {
        Map<Integer, String> errorsByIndex = new Map<Integer, String>();
        List<String> errorMessages = new List<String>();

        for (Integer i = 0; i < results.size(); i++) {
            Database.SaveResult result = results[i];
            if (!result.isSuccess()) {
                String errorMsg = buildErrorMessage(operation, i, result);
                errorsByIndex.put(i, formatErrors(result.getErrors()));
                errorMessages.add(errorMsg);
            }
        }

        if (!errorMessages.isEmpty()) {
            Logger.error(String.join(errorMessages, '\n'));
            Logger.saveLog();
        }

        return errorsByIndex;
    }

    /**
     * @description Collects errors keyed by record ID
     * @param results List of Database.SaveResult objects to process
     * @param records List of records that were operated on
     * @param operation String describing the operation type
     * @return Map<Id, String> Map of record ID to error message
     */
    private Map<Id, String> collectIdBasedErrors(
        List<Database.SaveResult> results,
        List<VRNA__Policy__c> records,
        String operation
    ) {
        Map<Id, String> errorsById = new Map<Id, String>();
        List<String> errorMessages = new List<String>();

        for (Integer i = 0; i < results.size(); i++) {
            Database.SaveResult result = results[i];
            if (!result.isSuccess()) {
                String errorMsg = buildErrorMessage(operation, i, result);
                errorsById.put(records[i].Id, 'Update failed: ' + formatErrors(result.getErrors()));
                errorMessages.add(errorMsg);
            }
        }

        if (!errorMessages.isEmpty()) {
            Logger.error(String.join(errorMessages, '\n'));
            Logger.saveLog();
        }

        return errorsById;
    }

    /**
     * @description Formats a list of Database.Error objects into a single string
     * @param errors List of Database.Error objects
     * @return String formatted error message
     */
    private String formatErrors(List<Database.Error> errors) {
        List<String> messages = new List<String>();
        for (Database.Error error : errors) {
            messages.add(error.getStatusCode() + ': ' + error.getMessage());
        }
        return String.join(messages, '; ');
    }

    /**
     * @description Builds detailed error message for failed operations
     * @param operation String describing the operation type
     * @param index Integer index of the failed record
     * @param result Database.SaveResult containing error details
     * @return String formatted error message
     */
    private String buildErrorMessage(String operation, Integer index, Database.SaveResult result) {
        return 'Failed to ' + operation + ' record at index ' + index + '. Errors: ' + result.getErrors();
    }
}
