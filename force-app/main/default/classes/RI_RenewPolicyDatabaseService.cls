/**
 * @description Service class for handling database operations with error logging
 */
public with sharing class RI_RenewPolicyDatabaseService {
    /**
     * @description Clones policies and updates the original records with references to the cloned versions
     * @param policiesToClone List of policies to be cloned
     * @param originalVsCloned Map of original policies to their cloned versions
     */
    public void clonePoliciesAndUpdateOriginals(
        List<VRNA__Policy__c> policiesToClone,
        Map<VRNA__Policy__c, VRNA__Policy__c> originalVsCloned
    ) {
        clonePolicies(policiesToClone);

        List<VRNA__Policy__c> policiesToUpdate = buildUpdateList(originalVsCloned);

        if (!policiesToUpdate.isEmpty()) {
            updatePolicies(policiesToUpdate);
        }
    }

    /**
     * @description Builds list of policies to update based on successful clones
     * @param originalVsCloned Map of original to cloned policies
     * @return List<VRNA__Policy__c> policies ready for update
     */
    private List<VRNA__Policy__c> buildUpdateList(Map<VRNA__Policy__c, VRNA__Policy__c> originalVsCloned) {
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

        for (VRNA__Policy__c original : originalVsCloned.keySet()) {
            VRNA__Policy__c cloned = originalVsCloned.get(original);

            if (isValidForUpdate(cloned)) {
                updateOriginalPolicyReferences(original, cloned);
                policiesToUpdate.add(original);
            }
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
     */
    private void clonePolicies(List<VRNA__Policy__c> policiesToClone) {
        List<Database.SaveResult> results = Database.insert(policiesToClone, false);
        logSaveResults(results, 'insert');
    }

    /**
     * @description Updates the original policies with references to their cloned versions
     * @param policiesToUpdate List of policies to be updated
     */
    private void updatePolicies(List<VRNA__Policy__c> policiesToUpdate) {
        List<Database.SaveResult> results = Database.update(policiesToUpdate, false);
        logSaveResults(results, 'update');
    }

    /**
     * @description Logs the results of database operations, handling errors in bulk
     * @param results List of Database.SaveResult objects to process
     * @param operation String describing the operation type
     */
    private void logSaveResults(List<Database.SaveResult> results, String operation) {
        List<String> errorMessages = collectErrorMessages(results, operation);

        if (!errorMessages.isEmpty()) {
            Logger.error(String.join(errorMessages, '\n'));
            Logger.saveLog();
        }
    }

    /**
     * @description Collects error messages from save results
     * @param results List of Database.SaveResult objects
     * @param operation String describing the operation type
     * @return List<String> containing error messages
     */
    private List<String> collectErrorMessages(List<Database.SaveResult> results, String operation) {
        List<String> errorMessages = new List<String>();

        for (Integer i = 0; i < results.size(); i++) {
            Database.SaveResult result = results[i];
            if (!result.isSuccess()) {
                String errorMsg = buildErrorMessage(operation, i, result);
                errorMessages.add(errorMsg);
            }
        }

        return errorMessages;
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
