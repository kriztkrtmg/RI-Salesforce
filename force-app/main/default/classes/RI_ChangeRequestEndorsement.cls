/**
 * @description
 * RI_ChangeRequestEndorsement provides business logic for handling Change Request Endorsement trigger events.
 * This class is called by TF_ChangeRequestEndorsementTriggerHandler which uses the factory pattern.
 *
 * Key features include:
 * - Updating Latest_Cancellation_Reason__c, Latest_PCH_Type__c, Ever_Cancelled__c, and
 *   Cancellation_Notice_Received_Date__c fields on related Policy records
 * - Handling application updates for Change Request Endorsements
 *
 * @date
 * 2025-07-23
 */
@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_ChangeRequestEndorsement {
    // Test mode flag to disable DML operations for unit testing
    @TestVisible
    private static Boolean testMode = false;

    // Constant for cancellation type
    private static final String TYPE_CANCELLATION = 'Cancellation';
    // Constant for non-renewal type (stamps Policy.Non_Renewal_Notice_Received_Date__c)
    private static final String TYPE_NON_RENEWAL = 'Non-Renewal';

    /**
     * @description Handles AFTER INSERT trigger logic.
     * @param newRecords List of newly inserted Change Request Endorsement records
     */
    public static void handleAfterInsert(List<VRNA__Change_Request_Endorsement__c> newRecords) {
        if (newRecords == null || newRecords.isEmpty()) {
            return;
        }

        new PolicyUpdater().updatePolicies(newRecords, null);
        if (newRecords.size() == 1) {
            updateApplicationForChangeRequest(newRecords[0], null);
        }
    }

    /**
     * @description Handles AFTER UPDATE trigger logic.
     * @param newRecords List of updated Change Request Endorsement records
     * @param oldRecordsMap Map of old Change Request Endorsement records by ID
     */
    public static void handleAfterUpdate(
        List<VRNA__Change_Request_Endorsement__c> newRecords,
        Map<Id, VRNA__Change_Request_Endorsement__c> oldRecordsMap
    ) {
        if (newRecords == null || newRecords.isEmpty()) {
            return;
        }

        List<VRNA__Change_Request_Endorsement__c> oldRecords = oldRecordsMap != null ? oldRecordsMap.values() : null;
        new PolicyUpdater().updatePolicies(newRecords, oldRecords);
        if (newRecords.size() == 1 && oldRecordsMap != null && oldRecordsMap.size() == 1) {
            updateApplicationForChangeRequest(newRecords[0], oldRecordsMap.values()[0]);
        }
    }

    /**
     * @description Handles AFTER DELETE trigger logic.
     * @param oldRecords List of deleted Change Request Endorsement records
     */
    public static void handleAfterDelete(List<VRNA__Change_Request_Endorsement__c> oldRecords) {
        if (oldRecords == null || oldRecords.isEmpty()) {
            return;
        }

        new PolicyUpdater().updatePolicies(null, oldRecords);
    }

    /**
     * @description Updates application for a single change request endorsement.
     * Processes the record if it meets the criteria for updating the application.
     *
     * @param current Current Change Request Endorsement record
     * @param history Old Change Request Endorsement record (can be null for inserts)
     */
    private static void updateApplicationForChangeRequest(
        VRNA__Change_Request_Endorsement__c current,
        VRNA__Change_Request_Endorsement__c history
    ) {
        try {
            // Determine if update should occur
            Boolean shouldUpdate = shouldUpdateApplication(current, history);

            if (shouldUpdate) {
                VRNA.PushToUpdateApp.premisesToSchedule(current.Id, current.VRNA__Policy__c);
                Logger.info(
                    'Successfully updated application for Change Request Endorsement ' +
                        current.Id +
                        ' | Policy: ' +
                        current.VRNA__Policy__c
                );
            }
        } catch (Exception e) {
            Logger.error(
                'Error updating application for change request ' +
                    current.Id +
                    ': ' +
                    e.getMessage() +
                    ' | Stack Trace: ' +
                    e.getStackTraceString()
            );
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Determines if the application should be updated for a Change Request Endorsement.
     *
     * @param current Current Change Request Endorsement record
     * @param history Old Change Request Endorsement record (null for inserts)
     * @return Boolean True if the application should be updated
     */
    private static Boolean shouldUpdateApplication(
        VRNA__Change_Request_Endorsement__c current,
        VRNA__Change_Request_Endorsement__c history
    ) {
        // Base conditions that must be met
        if (
            current.VRNA__Is_Pushed__c == true ||
            current.Should_Update_App__c != true ||
            current.VRNA__Policy__c == null ||
            current.VRNA__Status__c != 'Finished'
        ) {
            return false;
        }

        // For inserts, always update if base conditions are met
        if (history == null) {
            return true;
        }

        // For updates, only update if Should_Update_App__c changed from false to true
        return history.Should_Update_App__c == false;
    }

    /**
     * @description Data structure to hold policy update information.
     */
    @TestVisible
    private class PolicyUpdateData {
        @TestVisible
        Map<Id, String> policyToLatestCancellationReason;
        @TestVisible
        Map<Id, String> policyToLatestPCHType;
        @TestVisible
        Map<Id, Boolean> policyToEverCancelled;
        @TestVisible
        Map<Id, Date> policyToCancellationNoticeReceivedDate;
        @TestVisible
        Map<Id, Date> policyToNonRenewalNoticeReceivedDate;
        @TestVisible
        Set<Id> affectedPolicyIds;

        @TestVisible
        PolicyUpdateData(Set<Id> policyIds) {
            this.affectedPolicyIds = policyIds;
            this.policyToLatestCancellationReason = new Map<Id, String>();
            this.policyToLatestPCHType = new Map<Id, String>();
            this.policyToEverCancelled = new Map<Id, Boolean>();
            this.policyToCancellationNoticeReceivedDate = new Map<Id, Date>();
            this.policyToNonRenewalNoticeReceivedDate = new Map<Id, Date>();

            // Initialize Ever_Cancelled__c to false for all affected policies
            for (Id policyId : policyIds) {
                this.policyToEverCancelled.put(policyId, false);
            }
        }
    }

    /**
     * @description Inner class responsible for updating Policy records based on Change Request Endorsements.
     * Handles all logic for calculating and updating Latest_Cancellation_Reason__c, Latest_PCH_Type__c,
     * Ever_Cancelled__c, and Cancellation_Notice_Received_Date__c.
     */
    @TestVisible
    @SuppressWarnings('PMD.CyclomaticComplexity')
    private with sharing class PolicyUpdater {
        /**
         * @description Updates Policy fields based on Change Request Endorsements:
         * - Latest_Cancellation_Reason__c: Reason from the most recent Cancellation-type record
         * - Latest_PCH_Type__c: Type of the most recent Change Request Endorsement overall
         * - Ever_Cancelled__c: Boolean indicating if any Cancellation-type Change Request Endorsement exists
         * - Cancellation_Notice_Received_Date__c: CreatedDate of the most recent Cancellation-type record
         *
         * @param newRecords List of new Change Request Endorsement records
         * @param oldRecords List of old Change Request Endorsement records (for updates/deletes)
         */
        @TestVisible
        void updatePolicies(
            VRNA__Change_Request_Endorsement__c[] newRecords,
            VRNA__Change_Request_Endorsement__c[] oldRecords
        ) {
            try {
                Set<Id> affectedPolicyIds = collectAffectedPolicyIds(newRecords, oldRecords);

                if (affectedPolicyIds.isEmpty()) {
                    return;
                }

                PolicyUpdateData updateData = buildPolicyUpdateData(affectedPolicyIds);

                if (!testMode) {
                    executeUpdate(updateData);
                }
            } catch (Exception e) {
                Logger.error(
                    'Error in PolicyUpdater.updatePolicies: ' +
                        e.getMessage() +
                        ' | Stack Trace: ' +
                        e.getStackTraceString()
                );
                Logger.saveLog();
                throw e;
            }
        }

        /**
         * @description Collects all affected Policy IDs from both new and old records.
         * @param newRecords List of new Change Request Endorsement records
         * @param oldRecords List of old Change Request Endorsement records
         * @return Set<Id> Set of affected Policy IDs
         */
        @TestVisible
        private Set<Id> collectAffectedPolicyIds(
            VRNA__Change_Request_Endorsement__c[] newRecords,
            VRNA__Change_Request_Endorsement__c[] oldRecords
        ) {
            Set<Id> affectedPolicyIds = new Set<Id>();

            if (newRecords != null) {
                for (VRNA__Change_Request_Endorsement__c cre : newRecords) {
                    if (cre != null && cre.VRNA__Policy__c != null) {
                        affectedPolicyIds.add(cre.VRNA__Policy__c);
                    }
                }
            }

            if (oldRecords != null) {
                for (VRNA__Change_Request_Endorsement__c cre : oldRecords) {
                    if (cre != null && cre.VRNA__Policy__c != null) {
                        affectedPolicyIds.add(cre.VRNA__Policy__c);
                    }
                }
            }

            return affectedPolicyIds;
        }

        /**
         * @description Builds the policy update data by querying and processing Change Request Endorsements.
         * @param affectedPolicyIds Set of affected Policy IDs
         * @return PolicyUpdateData Data structure containing update information
         */
        @TestVisible
        private PolicyUpdateData buildPolicyUpdateData(Set<Id> affectedPolicyIds) {
            PolicyUpdateData updateData = new PolicyUpdateData(affectedPolicyIds);

            List<VRNA__Change_Request_Endorsement__c> latestRecords = queryLatestChangeRequestEndorsements(
                affectedPolicyIds
            );
            processChangeRequestEndorsements(latestRecords, updateData);

            return updateData;
        }

        /**
         * @description Queries for the latest Change Request Endorsements for affected policies.
         * Optimized to fetch only the most recent record per policy.
         * @param affectedPolicyIds Set of affected Policy IDs
         * @return List<VRNA__Change_Request_Endorsement__c> List of latest Change Request Endorsements
         */
        @TestVisible
        private List<VRNA__Change_Request_Endorsement__c> queryLatestChangeRequestEndorsements(
            Set<Id> affectedPolicyIds
        ) {
            // Validate CRUD permissions before SOQL query
            if (!Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible()) {
                throw new SecurityException('Insufficient permissions to query VRNA__Change_Request_Endorsement__c');
            }

            try {
                // Query all pushed records, then process to get latest per policy
                // This approach is more efficient than subqueries for large datasets
                List<VRNA__Change_Request_Endorsement__c> allRecords = [
                    SELECT Id, VRNA__Policy__c, VRNA__Type__c, VRNA__Cancellation_Reason__c, CreatedDate
                    FROM VRNA__Change_Request_Endorsement__c
                    WHERE VRNA__Policy__c IN :affectedPolicyIds AND VRNA__Is_Pushed__c = TRUE
                    ORDER BY VRNA__Policy__c, CreatedDate DESC
                ];

                // Process to get only the latest record per policy
                Map<Id, VRNA__Change_Request_Endorsement__c> latestByPolicy = new Map<Id, VRNA__Change_Request_Endorsement__c>();
                for (VRNA__Change_Request_Endorsement__c cre : allRecords) {
                    if (!latestByPolicy.containsKey(cre.VRNA__Policy__c)) {
                        latestByPolicy.put(cre.VRNA__Policy__c, cre);
                    }
                }

                return latestByPolicy.values();
            } catch (QueryException e) {
                Logger.error(
                    'QueryException in queryLatestChangeRequestEndorsements: ' +
                        e.getMessage() +
                        ' | Affected Policy IDs: ' +
                        affectedPolicyIds.size()
                );
                Logger.saveLog();
                throw e;
            } catch (Exception e) {
                Logger.error(
                    'Unexpected error in queryLatestChangeRequestEndorsements: ' +
                        e.getMessage() +
                        ' | Stack Trace: ' +
                        e.getStackTraceString()
                );
                Logger.saveLog();
                throw e;
            }
        }

        /**
         * @description Processes Change Request Endorsements to build update data.
         * @param latestRecords List of latest Change Request Endorsements
         * @param updateData PolicyUpdateData to populate
         */
        @TestVisible
        private void processChangeRequestEndorsements(
            List<VRNA__Change_Request_Endorsement__c> latestRecords,
            PolicyUpdateData updateData
        ) {
            for (VRNA__Change_Request_Endorsement__c cre : latestRecords) {
                processLatestPCHType(cre, updateData);
                processCancellationData(cre, updateData);
                processNonRenewalData(cre, updateData);
            }
        }

        /**
         * @description Stamps Policy.Non_Renewal_Notice_Received_Date__c from the CRE's CreatedDate
         *              when its Type is 'Non-Renewal'. Mirrors processCancellationData semantics
         *              so the Lifecycle Automation framework can anchor "Carrier Non-Renewals"
         *              automations to a real date field.
         */
        @TestVisible
        private void processNonRenewalData(VRNA__Change_Request_Endorsement__c cre, PolicyUpdateData updateData) {
            if (cre.VRNA__Type__c != TYPE_NON_RENEWAL) {
                return;
            }
            if (
                !updateData.policyToNonRenewalNoticeReceivedDate.containsKey(cre.VRNA__Policy__c) &&
                cre.CreatedDate != null
            ) {
                updateData.policyToNonRenewalNoticeReceivedDate.put(cre.VRNA__Policy__c, cre.CreatedDate.date());
            }
        }

        /**
         * @description Processes the latest PCH type for a Change Request Endorsement.
         * @param cre Change Request Endorsement record
         * @param updateData PolicyUpdateData to update
         */
        @TestVisible
        private void processLatestPCHType(VRNA__Change_Request_Endorsement__c cre, PolicyUpdateData updateData) {
            if (!updateData.policyToLatestPCHType.containsKey(cre.VRNA__Policy__c)) {
                updateData.policyToLatestPCHType.put(cre.VRNA__Policy__c, cre.VRNA__Type__c);
            }
        }

        /**
         * @description Processes cancellation-related data for a Change Request Endorsement.
         * @param cre Change Request Endorsement record
         * @param updateData PolicyUpdateData to update
         */
        @TestVisible
        private void processCancellationData(VRNA__Change_Request_Endorsement__c cre, PolicyUpdateData updateData) {
            if (cre.VRNA__Type__c == TYPE_CANCELLATION) {
                updateData.policyToEverCancelled.put(cre.VRNA__Policy__c, true);

                if (!updateData.policyToLatestCancellationReason.containsKey(cre.VRNA__Policy__c)) {
                    updateData.policyToLatestCancellationReason.put(
                        cre.VRNA__Policy__c,
                        cre.VRNA__Cancellation_Reason__c
                    );
                }

                if (
                    !updateData.policyToCancellationNoticeReceivedDate.containsKey(cre.VRNA__Policy__c) &&
                    cre.CreatedDate != null
                ) {
                    updateData.policyToCancellationNoticeReceivedDate.put(cre.VRNA__Policy__c, cre.CreatedDate.date());
                }
            }
        }

        /**
         * @description Executes the Policy record updates.
         * @param updateData PolicyUpdateData containing update information
         */
        @TestVisible
        private void executeUpdate(PolicyUpdateData updateData) {
            if (updateData.affectedPolicyIds.isEmpty()) {
                return;
            }

            List<VRNA__Policy__c> policiesToUpdate = buildPolicyUpdateList(updateData);

            if (policiesToUpdate.isEmpty()) {
                return;
            }

            validateUpdatePermissions();

            try {
                Database.SaveResult[] results = Database.update(policiesToUpdate, false);
                processUpdateResults(results, policiesToUpdate);
            } catch (DmlException e) {
                logDmlException(e);
                throw e;
            } catch (Exception e) {
                logUnexpectedException(e);
                throw e;
            } finally {
                Logger.saveLog();
            }
        }

        /**
         * @description Validates CRUD permissions before DML operation.
         */
        @TestVisible
        private void validateUpdatePermissions() {
            if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
                throw new SecurityException('Insufficient permissions to update VRNA__Policy__c records');
            }
        }

        /**
         * @description Processes DML update results and logs errors or success.
         * @param results Database.SaveResult array from the update operation
         * @param policiesToUpdate List of policies that were updated
         */
        @TestVisible
        private void processUpdateResults(Database.SaveResult[] results, List<VRNA__Policy__c> policiesToUpdate) {
            List<String> errorMessages = collectErrorMessages(results, policiesToUpdate);

            if (!errorMessages.isEmpty()) {
                logUpdateErrors(errorMessages, policiesToUpdate.size());
            } else {
                logUpdateSuccess(policiesToUpdate.size());
            }
        }

        /**
         * @description Collects error messages from DML results.
         * @param results Database.SaveResult array
         * @param policiesToUpdate List of policies that were updated
         * @return List<String> List of error messages
         */
        @TestVisible
        private List<String> collectErrorMessages(
            Database.SaveResult[] results,
            List<VRNA__Policy__c> policiesToUpdate
        ) {
            List<String> errorMessages = new List<String>();

            for (Integer i = 0; i < results.size(); i++) {
                Database.SaveResult result = results[i];
                if (!result.isSuccess()) {
                    VRNA__Policy__c policy = policiesToUpdate[i];
                    String policyId = String.valueOf(policy.Id);
                    for (Database.Error err : result.getErrors()) {
                        errorMessages.add(
                            'Policy ' +
                                policyId +
                                ': ' +
                                err.getMessage() +
                                ' (Fields: ' +
                                String.join(err.getFields(), ', ') +
                                ')'
                        );
                    }
                }
            }

            return errorMessages;
        }

        /**
         * @description Logs update errors.
         * @param errorMessages List of error messages
         * @param totalCount Total number of policies attempted
         */
        @TestVisible
        private void logUpdateErrors(List<String> errorMessages, Integer totalCount) {
            Logger.error(
                'Error updating Policy records. Failed ' +
                    errorMessages.size() +
                    ' of ' +
                    totalCount +
                    ' records:\n' +
                    String.join(errorMessages, '\n')
            );
        }

        /**
         * @description Logs successful update.
         * @param count Number of policies successfully updated
         */
        @TestVisible
        private void logUpdateSuccess(Integer count) {
            Logger.info(
                'Successfully updated ' +
                    count +
                    ' Policy record(s) with Latest_Cancellation_Reason__c, Latest_PCH_Type__c, Ever_Cancelled__c, and Cancellation_Notice_Received_Date__c'
            );
        }

        /**
         * @description Logs DML exception.
         * @param e DmlException to log
         */
        @TestVisible
        private void logDmlException(DmlException e) {
            Logger.error(
                'DML Exception updating Policy records: ' +
                    e.getMessage() +
                    ' | Stack Trace: ' +
                    e.getStackTraceString()
            );
        }

        /**
         * @description Logs unexpected exception.
         * @param e Exception to log
         */
        @TestVisible
        private void logUnexpectedException(Exception e) {
            Logger.error(
                'Unexpected error updating Policy records: ' +
                    e.getMessage() +
                    ' | Stack Trace: ' +
                    e.getStackTraceString()
            );
        }

        /**
         * @description Builds the list of Policy records to update.
         * Only includes policies where at least one field value is not null.
         * @param updateData PolicyUpdateData containing update information
         * @return List<VRNA__Policy__c> List of Policy records to update
         */
        @TestVisible
        private List<VRNA__Policy__c> buildPolicyUpdateList(PolicyUpdateData updateData) {
            List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

            for (Id policyId : updateData.affectedPolicyIds) {
                String cancellationReason = updateData.policyToLatestCancellationReason.get(policyId);
                String pchType = updateData.policyToLatestPCHType.get(policyId);
                Boolean everCancelled = updateData.policyToEverCancelled.get(policyId);
                Date cancellationNoticeDate = updateData.policyToCancellationNoticeReceivedDate.get(policyId);
                Date nonRenewalNoticeDate = updateData.policyToNonRenewalNoticeReceivedDate.get(policyId);

                if (cancellationReason != null || pchType != null || everCancelled != null) {
                    VRNA__Policy__c policyToUpdate = new VRNA__Policy__c(
                        Id = policyId,
                        Latest_Cancellation_Reason__c = cancellationReason,
                        Latest_PCH_Type__c = pchType,
                        Ever_Cancelled__c = everCancelled != null ? everCancelled : false,
                        Cancellation_Notice_Received_Date__c = cancellationNoticeDate,
                        Non_Renewal_Notice_Received_Date__c = nonRenewalNoticeDate
                    );
                    policiesToUpdate.add(policyToUpdate);
                }
            }

            return policiesToUpdate;
        }
    }
}
