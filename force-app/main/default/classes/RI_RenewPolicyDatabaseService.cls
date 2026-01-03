/**
 * @description Service class for handling database operations with error logging
 */
public with sharing class RI_RenewPolicyDatabaseService {
    /**
     * @description Clones policies and updates the original records with references to the cloned versions
     * @param policiesToClone List of policies to be cloned
     * @param originalVsCloned Map of original policies to their cloned versions
     * @return Map<Id, String> Map of original policy IDs to error messages for failed operations
     */
    public Map<Id, String> clonePoliciesAndUpdateOriginals(
        List<VRNA__Policy__c> policiesToClone,
        Map<VRNA__Policy__c, VRNA__Policy__c> originalVsCloned
    ) {
        Map<Id, String> failures = new Map<Id, String>();
        try {
            Logger.info(
                'RI_RenewPolicyDatabaseService.clonePoliciesAndUpdateOriginals() - Starting. Policies to clone: ' +
                (policiesToClone != null ? policiesToClone.size() : 0)
            );

            if (policiesToClone == null || policiesToClone.isEmpty()) {
                Logger.info('RI_RenewPolicyDatabaseService.clonePoliciesAndUpdateOriginals() - No policies to clone');
                return failures;
            }

            // Track DML failures during cloning
            Map<Integer, String> cloneFailuresByIndex = clonePolicies(policiesToClone, originalVsCloned);
            // Convert index-based failures to policy ID-based failures
            Map<VRNA__Policy__c, VRNA__Policy__c> clonedToOriginal = new Map<VRNA__Policy__c, VRNA__Policy__c>();
            for (VRNA__Policy__c original : originalVsCloned.keySet()) {
                clonedToOriginal.put(originalVsCloned.get(original), original);
            }
            for (Integer i = 0; i < policiesToClone.size(); i++) {
                if (cloneFailuresByIndex.containsKey(i)) {
                    VRNA__Policy__c clonedPolicy = policiesToClone[i];
                    VRNA__Policy__c originalPolicy = clonedToOriginal.get(clonedPolicy);
                    if (originalPolicy != null) {
                        failures.put(originalPolicy.Id, cloneFailuresByIndex.get(i));
                    }
                }
            }

            List<VRNA__Policy__c> policiesToUpdate = buildUpdateList(originalVsCloned);
            Logger.info(
                'RI_RenewPolicyDatabaseService.clonePoliciesAndUpdateOriginals() - Policies to update: ' +
                policiesToUpdate.size()
            );

            if (!policiesToUpdate.isEmpty()) {
                Map<Id, String> updateFailures = updatePolicies(policiesToUpdate);
                failures.putAll(updateFailures);
            }

            Logger.info('RI_RenewPolicyDatabaseService.clonePoliciesAndUpdateOriginals() - Completed successfully');
            return failures;
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyDatabaseService.clonePoliciesAndUpdateOriginals() - Failed. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            // Return any failures collected before the exception
            return failures;
        }
    }

    /**
     * @description Builds list of policies to update based on successful clones
     * @param originalVsCloned Map of original to cloned policies
     * @return List<VRNA__Policy__c> policies ready for update
     */
    private List<VRNA__Policy__c> buildUpdateList(Map<VRNA__Policy__c, VRNA__Policy__c> originalVsCloned) {
        try {
            Logger.info(
                'RI_RenewPolicyDatabaseService.buildUpdateList() - Building update list from ' +
                    originalVsCloned.size() +
                    ' original/cloned pairs'
            );
            List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
            Integer validCount = 0;
            Integer invalidCount = 0;

            for (VRNA__Policy__c original : originalVsCloned.keySet()) {
                VRNA__Policy__c cloned = originalVsCloned.get(original);

                if (isValidForUpdate(cloned)) {
                    validCount++;
                    updateOriginalPolicyReferences(original, cloned);
                    policiesToUpdate.add(original);
                    Logger.debug(
                        'RI_RenewPolicyDatabaseService.buildUpdateList() - Added policy to update list. Original: ' +
                            original.Id +
                            ', Cloned: ' +
                            cloned.Id
                    );
                } else {
                    invalidCount++;
                    Logger.warn(
                        'RI_RenewPolicyDatabaseService.buildUpdateList() - Cloned policy is invalid for update. Original: ' +
                            original.Id +
                            ', Cloned: ' +
                            (cloned != null ? cloned.Id : 'null')
                    );
                }
            }

            Logger.info(
                'RI_RenewPolicyDatabaseService.buildUpdateList() - Update list built. Valid: ' +
                    validCount +
                    ', Invalid: ' +
                    invalidCount
            );
            return policiesToUpdate;
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyDatabaseService.buildUpdateList() - Failed to build update list. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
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
     * @param originalVsCloned Map of original policies to their cloned versions
     * @return Map<Integer, String> Map of index to error message for failed inserts
     */
    private Map<Integer, String> clonePolicies(
        List<VRNA__Policy__c> policiesToClone,
        Map<VRNA__Policy__c, VRNA__Policy__c> originalVsCloned
    ) {
        Map<Integer, String> failures = new Map<Integer, String>();
        try {
            Logger.info(
                'RI_RenewPolicyDatabaseService.clonePolicies() - Inserting ' +
                    policiesToClone.size() +
                    ' cloned policies'
            );
            List<Database.SaveResult> results = Database.insert(policiesToClone, false);

            Integer successCount = 0;
            Integer failureCount = 0;

            // Create reverse map: cloned policy to original policy
            Map<VRNA__Policy__c, VRNA__Policy__c> clonedToOriginal = new Map<VRNA__Policy__c, VRNA__Policy__c>();
            for (VRNA__Policy__c original : originalVsCloned.keySet()) {
                clonedToOriginal.put(originalVsCloned.get(original), original);
            }

            for (Integer i = 0; i < results.size(); i++) {
                Database.SaveResult result = results[i];
                if (result.isSuccess()) {
                    successCount++;
                } else {
                    failureCount++;
                    // Build error message
                    List<String> errorDetails = new List<String>();
                    for (Database.Error err : result.getErrors()) {
                        errorDetails.add(
                            '[' +
                                err.getStatusCode() +
                                '] ' +
                                err.getMessage() +
                                ' (Fields: ' +
                                String.join(err.getFields(), ', ') +
                                ')'
                        );
                    }
                    String errorMsg = 'DML Insert Error: ' + String.join(errorDetails, '; ');
                    failures.put(i, errorMsg);
                }
            }
            Logger.info(
                'RI_RenewPolicyDatabaseService.clonePolicies() - Insert results. Success: ' +
                    successCount +
                    ', Failed: ' +
                    failureCount
            );

            logSaveResults(results, 'insert');
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyDatabaseService.clonePolicies() - Failed to insert cloned policies. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
        return failures;
    }

    /**
     * @description Updates the original policies with references to their cloned versions
     * @param policiesToUpdate List of policies to be updated
     * @return Map<Id, String> Map of policy IDs to error messages for failed updates
     */
    private Map<Id, String> updatePolicies(List<VRNA__Policy__c> policiesToUpdate) {
        Map<Id, String> failures = new Map<Id, String>();
        try {
            Logger.info(
                'RI_RenewPolicyDatabaseService.updatePolicies() - Updating ' +
                    policiesToUpdate.size() +
                    ' original policies'
            );
            List<Database.SaveResult> results = Database.update(policiesToUpdate, false);

            Integer successCount = 0;
            Integer failureCount = 0;
            for (Integer i = 0; i < results.size(); i++) {
                Database.SaveResult result = results[i];
                VRNA__Policy__c policy = policiesToUpdate[i];
                if (result.isSuccess()) {
                    successCount++;
                } else {
                    failureCount++;
                    // Build error message
                    List<String> errorDetails = new List<String>();
                    for (Database.Error err : result.getErrors()) {
                        errorDetails.add(
                            '[' +
                                err.getStatusCode() +
                                '] ' +
                                err.getMessage() +
                                ' (Fields: ' +
                                String.join(err.getFields(), ', ') +
                                ')'
                        );
                    }
                    String errorMsg = 'DML Update Error: ' + String.join(errorDetails, '; ');
                    failures.put(policy.Id, errorMsg);
                }
            }
            Logger.info(
                'RI_RenewPolicyDatabaseService.updatePolicies() - Update results. Success: ' +
                    successCount +
                    ', Failed: ' +
                    failureCount
            );

            logSaveResults(results, 'update');
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyDatabaseService.updatePolicies() - Failed to update policies. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
        return failures;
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
        List<String> errorDetails = new List<String>();
        for (Database.Error err : result.getErrors()) {
            errorDetails.add(
                '[' +
                    err.getStatusCode() +
                    '] ' +
                    err.getMessage() +
                    ' (Fields: ' +
                    String.join(err.getFields(), ', ') +
                    ')'
            );
        }
        return 'RI_RenewPolicyDatabaseService - Failed to ' +
            operation +
            ' record at index ' +
            index +
            '. Errors: ' +
            String.join(errorDetails, '; ');
    }
}
