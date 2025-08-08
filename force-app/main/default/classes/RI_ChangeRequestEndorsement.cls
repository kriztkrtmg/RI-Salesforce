/**
 * @description
 * RI_ChangeRequestEndorsement is a trigger handler framework for the VRNA__Change_Request_Endorsement__c object.
 * It supports AFTER_INSERT, AFTER_UPDATE, and AFTER_DELETE trigger events.
 *
 * The class follows a modular, maintainable design using an interface-based strategy pattern for each trigger context.
 *
 * Key features include:
 * - Updating the Latest_Cancellation_Reason__c field on related Policy records
 * - Handling cancellation-type Change Request Endorsements
 *
 * @date
 * 2025-07-23
 */
public with sharing class RI_ChangeRequestEndorsement {
    // Test mode flag to disable DML operations for unit testing
    @TestVisible
    private static Boolean testMode = false;

    /**
     * @description Interface for defining trigger logic handlers for different trigger contexts.
     */
    interface HandleTrigger {
        /**
         * @description Handles the trigger logic for the given trigger context.
         *
         * @param history List of old records (only applicable in update triggers)
         * @param current List of new/current records
         */
        void handle(VRNA__Change_Request_Endorsement__c[] history, VRNA__Change_Request_Endorsement__c[] current);
    }

    /**
     * @description Maps trigger context (e.g., 'AFTER_INSERT') to the appropriate handler class.
     */
    static Map<String, Type> handlerMap = new Map<String, Type>{
        'AFTER_INSERT' => AfterInsert.class,
        'AFTER_UPDATE' => AfterUpdate.class,
        'AFTER_DELETE' => AfterDelete.class
    };

    /**
     * @description Entrypoint method to route execution to the correct trigger handler based on Trigger context.
     *
     * @param history List of old records (only applicable in update triggers)
     * @param current List of new/current records
     */
    public static void execute(
        VRNA__Change_Request_Endorsement__c[] history,
        VRNA__Change_Request_Endorsement__c[] current
    ) {
        String key = buildTriggerKey();

        if (handlerMap.containsKey(key)) {
            ((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
        }
    }

    /**
     * @description Builds the trigger context key based on current trigger state.
     * @return String The trigger context key
     */
    private static String buildTriggerKey() {
        String triggerType = Trigger.isBefore ? 'BEFORE_' : 'AFTER_';
        String operation = Trigger.isInsert
            ? 'INSERT'
            : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE';
        return triggerType + operation;
    }

    /**
     * @description AFTER INSERT handler for VRNA__Change_Request_Endorsement__c.
     * Updates Latest_Cancellation_Reason__c on related Policy records when cancellation-type
     * Change Request Endorsements are created.
     */
    public with sharing class AfterInsert implements HandleTrigger {
        /**
         * @description Handles the AFTER INSERT trigger for VRNA__Change_Request_Endorsement__c.
         *
         * @param history List of old records (not used in insert triggers)
         * @param current List of new records
         */
        public void handle(
            VRNA__Change_Request_Endorsement__c[] history,
            VRNA__Change_Request_Endorsement__c[] current
        ) {
            updatePolicyLatestCancellationReason(current, null);
        }
    }

    /**
     * @description AFTER UPDATE handler for VRNA__Change_Request_Endorsement__c.
     * Updates Latest_Cancellation_Reason__c on related Policy records when cancellation-type
     * Change Request Endorsements are updated.
     */
    public with sharing class AfterUpdate implements HandleTrigger {
        /**
         * @description Handles the AFTER UPDATE trigger for VRNA__Change_Request_Endorsement__c.
         *
         * @param history List of old records
         * @param current List of updated records
         */
        public void handle(
            VRNA__Change_Request_Endorsement__c[] history,
            VRNA__Change_Request_Endorsement__c[] current
        ) {
            updatePolicyLatestCancellationReason(current, history);
        }
    }

    /**
     * @description AFTER DELETE handler for VRNA__Change_Request_Endorsement__c.
     * Updates Latest_Cancellation_Reason__c on related Policy records when cancellation-type
     * Change Request Endorsements are deleted.
     */
    public with sharing class AfterDelete implements HandleTrigger {
        /**
         * @description Handles the AFTER DELETE trigger for VRNA__Change_Request_Endorsement__c.
         *
         * @param history List of deleted records
         * @param current List of new records (not used in delete triggers)
         */
        public void handle(
            VRNA__Change_Request_Endorsement__c[] history,
            VRNA__Change_Request_Endorsement__c[] current
        ) {
            updatePolicyLatestCancellationReason(null, history);
        }
    }

    /**
     * @description Updates the Latest_Cancellation_Reason__c, Latest_PCH_Type__c, and Ever_Cancelled__c fields
     * on related Policy records based on Change Request Endorsements.
     * - Latest_Cancellation_Reason__c: Populated with the reason from the most recent Cancellation-type record
     * - Latest_PCH_Type__c: Populated with the type of the most recent Change Request Endorsement overall
     * - Ever_Cancelled__c: Boolean indicating if any Cancellation-type Change Request Endorsement exists
     *
     * @param newRecords List of new Change Request Endorsement records
     * @param oldRecords List of old Change Request Endorsement records (for updates/deletes)
     */
    @TestVisible
    private static void updatePolicyLatestCancellationReason(
        VRNA__Change_Request_Endorsement__c[] newRecords,
        VRNA__Change_Request_Endorsement__c[] oldRecords
    ) {
        Set<Id> affectedPolicyIds = collectAffectedPolicyIds(newRecords, oldRecords);

        if (affectedPolicyIds.isEmpty()) {
            return;
        }

        PolicyUpdateData updateData = buildPolicyUpdateData(affectedPolicyIds);

        if (!testMode) {
            updatePolicyRecords(updateData);
        }
    }

    /**
     * @description Collects all affected Policy IDs from both new and old records.
     * @param newRecords List of new Change Request Endorsement records
     * @param oldRecords List of old Change Request Endorsement records
     * @return Set<Id> Set of affected Policy IDs
     */
    @TestVisible
    private static Set<Id> collectAffectedPolicyIds(
        VRNA__Change_Request_Endorsement__c[] newRecords,
        VRNA__Change_Request_Endorsement__c[] oldRecords
    ) {
        Set<Id> affectedPolicyIds = new Set<Id>();

        if (newRecords != null) {
            for (VRNA__Change_Request_Endorsement__c cre : newRecords) {
                if (cre.VRNA__Policy__c != null) {
                    affectedPolicyIds.add(cre.VRNA__Policy__c);
                }
            }
        }

        if (oldRecords != null) {
            for (VRNA__Change_Request_Endorsement__c cre : oldRecords) {
                if (cre.VRNA__Policy__c != null) {
                    affectedPolicyIds.add(cre.VRNA__Policy__c);
                }
            }
        }

        return affectedPolicyIds;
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
        Set<Id> affectedPolicyIds;

        @TestVisible
        PolicyUpdateData(Set<Id> policyIds) {
            this.affectedPolicyIds = policyIds;
            this.policyToLatestCancellationReason = new Map<Id, String>();
            this.policyToLatestPCHType = new Map<Id, String>();
            this.policyToEverCancelled = new Map<Id, Boolean>();

            // Initialize Ever_Cancelled__c to false for all affected policies
            for (Id policyId : policyIds) {
                this.policyToEverCancelled.put(policyId, false);
            }
        }
    }

    /**
     * @description Builds the policy update data by querying and processing Change Request Endorsements.
     * @param affectedPolicyIds Set of affected Policy IDs
     * @return PolicyUpdateData Data structure containing update information
     */
    @TestVisible
    private static PolicyUpdateData buildPolicyUpdateData(Set<Id> affectedPolicyIds) {
        PolicyUpdateData updateData = new PolicyUpdateData(affectedPolicyIds);

        List<VRNA__Change_Request_Endorsement__c> latestRecords = queryLatestChangeRequestEndorsements(
            affectedPolicyIds
        );
        processChangeRequestEndorsements(latestRecords, updateData);

        return updateData;
    }

    /**
     * @description Queries for the latest Change Request Endorsements for affected policies.
     * @param affectedPolicyIds Set of affected Policy IDs
     * @return List<VRNA__Change_Request_Endorsement__c> List of latest Change Request Endorsements
     */
    @TestVisible
    private static List<VRNA__Change_Request_Endorsement__c> queryLatestChangeRequestEndorsements(
        Set<Id> affectedPolicyIds
    ) {
        // Validate CRUD permissions before SOQL query
        if (!Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible()) {
            throw new SecurityException('Insufficient permissions to query VRNA__Change_Request_Endorsement__c');
        }

        return [
            SELECT Id, VRNA__Policy__c, VRNA__Type__c, VRNA__Cancellation_Reason__c, CreatedDate
            FROM VRNA__Change_Request_Endorsement__c
            WHERE VRNA__Policy__c IN :affectedPolicyIds AND VRNA__Is_Pushed__c = TRUE
            ORDER BY VRNA__Policy__c, CreatedDate DESC
        ];
    }

    /**
     * @description Processes Change Request Endorsements to build update data.
     * @param latestRecords List of latest Change Request Endorsements
     * @param updateData PolicyUpdateData to populate
     */
    @TestVisible
    private static void processChangeRequestEndorsements(
        List<VRNA__Change_Request_Endorsement__c> latestRecords,
        PolicyUpdateData updateData
    ) {
        for (VRNA__Change_Request_Endorsement__c cre : latestRecords) {
            processLatestPCHType(cre, updateData);
            processCancellationData(cre, updateData);
        }
    }

    /**
     * @description Processes the latest PCH type for a Change Request Endorsement.
     * @param cre Change Request Endorsement record
     * @param updateData PolicyUpdateData to update
     */
    @TestVisible
    private static void processLatestPCHType(VRNA__Change_Request_Endorsement__c cre, PolicyUpdateData updateData) {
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
    private static void processCancellationData(VRNA__Change_Request_Endorsement__c cre, PolicyUpdateData updateData) {
        if (cre.VRNA__Type__c == 'Cancellation') {
            updateData.policyToEverCancelled.put(cre.VRNA__Policy__c, true);

            if (!updateData.policyToLatestCancellationReason.containsKey(cre.VRNA__Policy__c)) {
                updateData.policyToLatestCancellationReason.put(cre.VRNA__Policy__c, cre.VRNA__Cancellation_Reason__c);
            }
        }
    }

    /**
     * @description Updates Policy records with the calculated values.
     * @param updateData PolicyUpdateData containing update information
     */
    @TestVisible
    private static void updatePolicyRecords(PolicyUpdateData updateData) {
        List<VRNA__Policy__c> policiesToUpdate = buildPolicyUpdateList(updateData);

        if (!policiesToUpdate.isEmpty()) {
            // Validate CRUD permissions before DML operation
            if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
                throw new SecurityException('Insufficient permissions to update VRNA__Policy__c records');
            }

            try {
                Database.update(policiesToUpdate, false);
            } catch (Exception e) {
                Logger.error(
                    'Error updating Policy Latest_Cancellation_Reason__c, Latest_PCH_Type__c, and Ever_Cancelled__c: ' +
                    e.getMessage()
                );
                Logger.saveLog();
            }
        }
    }

    /**
     * @description Builds the list of Policy records to update.
     * @param updateData PolicyUpdateData containing update information
     * @return List<VRNA__Policy__c> List of Policy records to update
     */
    @TestVisible
    private static List<VRNA__Policy__c> buildPolicyUpdateList(PolicyUpdateData updateData) {
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

        for (Id policyId : updateData.affectedPolicyIds) {
            VRNA__Policy__c policyToUpdate = new VRNA__Policy__c(
                Id = policyId,
                Latest_Cancellation_Reason__c = updateData.policyToLatestCancellationReason.get(policyId),
                Latest_PCH_Type__c = updateData.policyToLatestPCHType.get(policyId),
                Ever_Cancelled__c = updateData.policyToEverCancelled.get(policyId)
            );
            policiesToUpdate.add(policyToUpdate);
        }

        return policiesToUpdate;
    }
}
