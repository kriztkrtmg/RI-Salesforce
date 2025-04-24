/**
 * @description       :
 * @author            : Sandeep S
 * @group             :
 * @last modified on  : 23-04-2025
 **/
public with sharing class RI_PLScheduleHandler {

    // Constants for RecordType Developer Name and Object API name
    private static final String RECORD_TYPE_DEV_NAME = 'PL_Additional_Interest';
    private static final String OBJECT_NAME = 'VRNA__PL_Schedule__c';

    /**
     * Entry point for trigger handler. Delegates to specific methods
     * based on trigger operation type (insert, update, delete).
     */
    public static void handle(List<VRNA__PL_Schedule__c> newList, Map<Id, VRNA__PL_Schedule__c> oldMap, System.TriggerOperation operationType) {
        switch on operationType {
            when AFTER_INSERT {
                handleAfterInsert(newList);
            }
            when BEFORE_UPDATE {
                handleBeforeUpdate(newList, oldMap);
            }
            when AFTER_DELETE {
                handleAfterDelete((List<VRNA__PL_Schedule__c>) Trigger.old);
            }
        }
    }

    // Cached RecordType Id for PL_Additional_Interest to avoid repeated SOQL
    private static Id cachedRecordTypeId;

    /**
     * Retrieves and caches the RecordType Id for the target RecordType.
     */
    private static Id getRecordTypeId() {
        if (cachedRecordTypeId == null) {
            Logger.info('Fetching RecordType Id for: ' + RECORD_TYPE_DEV_NAME);
            cachedRecordTypeId = RI_Utils.getRecordTypeIdByDevName(OBJECT_NAME, RECORD_TYPE_DEV_NAME);
            Logger.info('Cached RecordType Id: ' + cachedRecordTypeId);
        }
        return cachedRecordTypeId;
    }

    /**
     * Determines if a PL Schedule is "qualified" for processing.
     */
    private static Boolean isQualifiedSchedule(VRNA__PL_Schedule__c sched) {
        Boolean isQualified = sched != null &&
                              sched.RecordTypeId == getRecordTypeId() &&
                              sched.VRNA__Mortgagee__c &&
                              sched.VRNA__Rank__c == 1 &&
                              sched.VRNA__Policy__c != null;
        Logger.info('Schedule Id: ' + sched.Id + ' isQualified: ' + isQualified);
        return isQualified;
    }

    /**
     * Maps a qualified PL Schedule to a corresponding Policy update.
     */
    private static VRNA__Policy__c mapScheduleToPolicy(VRNA__PL_Schedule__c sched) {
        Logger.info('Mapping Schedule to Policy for Schedule Id: ' + sched.Id);
        return new VRNA__Policy__c(
            Id = sched.VRNA__Policy__c,
            Mortgagee_Full_Name__c       = sched.VRNA__Full_Name__c,
            Mortgagee_Street_Address__c  = sched.VRNA__Address_Line_1__c,
            Mortgagee_City__c            = sched.VRNA__City__c,
            Mortgagee_State__c           = sched.VRNA__State__c,
            Mortgagee_Zip__c             = sched.VRNA__Zip_Code__c
        );
    }

    /**
     * Clears mortgagee-related fields on the provided Policy records.
     */
    private static void clearMortgageeFields(List<VRNA__Policy__c> policies) {
        Logger.info('Clearing mortgagee fields for ' + policies.size() + ' policies');
        for (VRNA__Policy__c policy : policies) {
            policy.Mortgagee_Full_Name__c = null;
            policy.Mortgagee_Street_Address__c = null;
            policy.Mortgagee_City__c = null;
            policy.Mortgagee_State__c = null;
            policy.Mortgagee_Zip__c = null;
        }
    }

    /**
     * Safely updates Policy records, logging any errors without halting execution.
     */
    @testVisible
    private static void safeUpdatePolicies(List<VRNA__Policy__c> policiesToUpdate) {
        if (policiesToUpdate.isEmpty()){
            return;
        }

        Logger.info('Updating ' + policiesToUpdate.size() + ' policy records');
        Database.SaveResult[] results = Database.update(policiesToUpdate, false);
        for (Integer i = 0; i < results.size(); i++) {
            if (!results[i].isSuccess()) {
                Logger.error('Failed to update Policy Id: ' + policiesToUpdate[i].Id);
                for (Database.Error err : results[i].getErrors()) {
                    Logger.error('Error: ' + err.getMessage());
                }
            }
        }

        Logger.saveLog();
    }

    /**
     * Handles AFTER INSERT trigger for PL Schedules.
     * Updates the related Policy fields if the inserted record is qualified.
     */
    public static void handleAfterInsert(List<VRNA__PL_Schedule__c> newSchedules) {
        Logger.info('handleAfterInsert called with ' + newSchedules.size() + ' records');
        Id rtId = getRecordTypeId();
        if (rtId == null) {
            Logger.error('RecordType Id is null');
            return;
        }

        Map<Id, VRNA__Policy__c> policyUpdates = new Map<Id, VRNA__Policy__c>();

        for (VRNA__PL_Schedule__c sched : newSchedules) {
            if (isQualifiedSchedule(sched)) {
                policyUpdates.put(sched.VRNA__Policy__c, mapScheduleToPolicy(sched));
            }
        }

        safeUpdatePolicies(policyUpdates.values());
    }

    /**
     * Utility method for null-safe comparison between two values.
     */
    private static Boolean valueChanged(Object a, Object b) {
        return (a == null && b != null) || (a != null && a != b);
    }

    /**
     * Handles BEFORE UPDATE trigger for PL Schedules.
     * Updates or clears policy mortgagee fields based on changes in qualification.
     */
    public static void handleBeforeUpdate(List<VRNA__PL_Schedule__c> newList, Map<Id, VRNA__PL_Schedule__c> oldMap) {
        Logger.info('handleBeforeUpdate called with ' + newList.size() + ' records');
        Id rtId = getRecordTypeId();
        if (rtId == null) {
            Logger.error('RecordType Id is null');
            return;
        }

        Map<Id, VRNA__PL_Schedule__c> changedQualified = new Map<Id, VRNA__PL_Schedule__c>();
        Set<Id> policiesToClear = new Set<Id>();

        for (VRNA__PL_Schedule__c sched : newList) {
            VRNA__PL_Schedule__c oldSched = oldMap.get(sched.Id);

            Boolean wasQualified = isQualifiedSchedule(oldSched);
            Boolean isNowQualified = isQualifiedSchedule(sched);

            Boolean hasChanged =
                valueChanged(sched.VRNA__Full_Name__c, oldSched.VRNA__Full_Name__c) ||
                valueChanged(sched.VRNA__Address_Line_1__c, oldSched.VRNA__Address_Line_1__c) ||
                valueChanged(sched.VRNA__City__c, oldSched.VRNA__City__c) ||
                valueChanged(sched.VRNA__State__c, oldSched.VRNA__State__c) ||
                valueChanged(sched.VRNA__Zip_Code__c, oldSched.VRNA__Zip_Code__c);

            if (!wasQualified && isNowQualified) {
                // Became qualified → update policy
                changedQualified.put(sched.VRNA__Policy__c, sched);
            } else if (wasQualified && !isNowQualified) {
                // No longer qualified → clear policy fields
                policiesToClear.add(oldSched.VRNA__Policy__c);
            } else if (isNowQualified && hasChanged) {
                // Still qualified and values changed → update policy
                changedQualified.put(sched.VRNA__Policy__c, sched);
            }
        }

        // Perform updates
        if (!changedQualified.isEmpty()) {
            List<VRNA__Policy__c> updates = [
                SELECT Id,
                       Mortgagee_Full_Name__c,
                       Mortgagee_Street_Address__c,
                       Mortgagee_City__c,
                       Mortgagee_State__c,
                       Mortgagee_Zip__c
                FROM VRNA__Policy__c
                WHERE Id IN :changedQualified.keySet()
            ];

            for (VRNA__Policy__c policy : updates) {
                VRNA__PL_Schedule__c sched = changedQualified.get(policy.Id);
                policy.Mortgagee_Full_Name__c       = sched.VRNA__Full_Name__c;
                policy.Mortgagee_Street_Address__c  = sched.VRNA__Address_Line_1__c;
                policy.Mortgagee_City__c            = sched.VRNA__City__c;
                policy.Mortgagee_State__c           = sched.VRNA__State__c;
                policy.Mortgagee_Zip__c             = sched.VRNA__Zip_Code__c;
            }

            safeUpdatePolicies(updates);
        }

        // Perform clears
        if (!policiesToClear.isEmpty()) {
            List<VRNA__Policy__c> policiesToUpdate = [
                SELECT Id,
                       Mortgagee_Full_Name__c,
                       Mortgagee_Street_Address__c,
                       Mortgagee_City__c,
                       Mortgagee_State__c,
                       Mortgagee_Zip__c
                FROM VRNA__Policy__c
                WHERE Id IN :policiesToClear
            ];
            clearMortgageeFields(policiesToUpdate);
            safeUpdatePolicies(policiesToUpdate);
        }
    }

    /**
     * Handles AFTER DELETE trigger for PL Schedules.
     * Clears the mortgagee fields from policies if a qualified schedule is deleted.
     */
    public static void handleAfterDelete(List<VRNA__PL_Schedule__c> oldSchedules) {
        Logger.info('handleAfterDelete called with ' + oldSchedules.size() + ' records');
        Id rtId = getRecordTypeId();
        if (rtId == null) {
            Logger.error('RecordType Id is null');
            return;
        }

        Set<Id> policyIdsToClear = new Set<Id>();

        for (VRNA__PL_Schedule__c sched : oldSchedules) {
            if (isQualifiedSchedule(sched)) {
                policyIdsToClear.add(sched.VRNA__Policy__c);
            }
        }

        if (policyIdsToClear.isEmpty()) {
            Logger.info('No qualified deleted schedules found');
            return;
        }

        List<VRNA__Policy__c> policiesToUpdate = [
            SELECT Id,
                   Mortgagee_Full_Name__c,
                   Mortgagee_Street_Address__c,
                   Mortgagee_City__c,
                   Mortgagee_State__c,
                   Mortgagee_Zip__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyIdsToClear
        ];

        clearMortgageeFields(policiesToUpdate);
        safeUpdatePolicies(policiesToUpdate);
    }
}